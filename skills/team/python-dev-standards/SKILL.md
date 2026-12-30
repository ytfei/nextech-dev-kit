---
name: python-dev-standards
description: 当用户要求编写、重构、审查 Python 后端代码、服务模块、脚本、异步任务、Pydantic 模型或配置 Python 依赖与单元测试时加载此技能。遵循项目 requires-python（团队基线 Python 3.11，新项目可 3.12）、项目现有依赖工具、Ruff 校验、类型安全与团队 API/数据库红线。
version: 1.0.0
---

# Python 3.11+ 研发规范与代码审查技能

## 执行前检查（必须）
1. 读取当前项目根目录的 `AGENTS.md` 与 `pyproject.toml`，确认项目框架（如 FastAPI / Celery / CLI）、Python 版本及现有目录结构。
2. 若涉及对外接口或数据库表变更，同步查阅 OpenViking 中的：
   - `viking://resources/shared-engineering/01-api-and-naming.md`
   - `viking://resources/shared-engineering/02-postgresql-18-spec.md`

## 核心开发规范

### 1. 环境与依赖管理（以项目配置为准）
- 先读取项目 `AGENTS.md`、`pyproject.toml`、锁文件和现有脚本，确认依赖工具与命令入口。
- 新项目和已采用 uv 的项目默认使用 `uv`（`uv add` / `uv remove` / `uv run`），锁文件为 `uv.lock`；CI/Docker 中优先使用 `uv sync --frozen`。
- 存量项目若使用 `requirements.txt`、pip-tools、Poetry 或其他方式，遵循项目现有约定，不擅自迁移依赖管理工具。
- 不得绕过项目锁文件和虚拟环境直接安装依赖；新增或升级依赖需说明影响并更新对应锁文件/依赖清单。

### 2. 类型系统与现代语法（Python 3.11 基线）
- Python 版本以项目 `requires-python` 为最高依据；团队存量基线为 Python 3.11，新项目可使用 3.12。
- `str | None`、`list[int]`、`dict[str, Any]` 等现代泛型与联合类型写法可在 Python 3.11 使用；若项目声明更低版本，遵循项目配置，不得使用高版本专属语法。
- 所有公开函数、Service 方法、接口入参/出参必须补齐完整类型标注。
- 外部输入、配置项及接口 DTO **强制使用 Pydantic v2（`BaseModel`）** 进行校验与序列化，严禁直接传递未校验的裸 `dict` 贯穿业务层。
- 严禁将 ORM Model（如 SQLAlchemy Model）直接作为 API 响应返回。

### 3. 异步与并发红线
- 在 `async def` 路由或协程中，**严禁调用同步阻塞 I/O**（如 `requests`、`time.sleep`、同步数据库驱动）；必须使用 `httpx.AsyncClient`、`asyncio.sleep` 及异步驱动（如 `psycopg[binary]` v3 / `asyncpg`）。
- 外部 HTTP/RPC 调用必须显式设置 `timeout`，禁止无限等待。
- 涉及后台长任务或文件流处理时，注意资源释放（优先使用 `async with` 上下文管理器）。

### 4. API、异常处理与日志
- 仅在明确采用统一业务响应协议的产品、网关或 API 版本中使用 HTTP 200 + 统一包装体 `{ code, message, data, requestId }`；既有纯 REST 服务可保持标准 HTTP 状态码与资源响应体，不做破坏性改造。同一服务/API 版本内不得逐接口混用。
- 无论采用哪种响应风格，都应补齐 OpenAPI `summary`、`description` 与 `response_model`，并保证 requestId、错误码语义和错误响应结构一致。
- 禁止使用裸 `except:` 或静默 `except Exception: pass` 吞掉异常；业务异常应抛出项目统一的自定义 `AppException`（携带团队分段错误码）。
- 禁止使用 `print()` 输出业务日志；统一使用结构化日志（`logging` / `structlog`），包含 `request_id` 与核心业务 ID，严禁打印密码、Token、身份证/手机号等敏感信息。

### 5. 数据库与迁移（PostgreSQL 18）
- SQL 查询必须使用参数化绑定或 ORM，严禁字符串拼接 SQL（防注入）。
- 金额计算使用 `decimal.Decimal` 或整数分（`int`），禁止使用 `float`。
- 时间统一使用带时区的 UTC `datetime`（`datetime.now(timezone.utc)`），禁止使用已废弃的 `datetime.utcnow()`。
- 若使用 Alembic 生成迁移脚本，必须人工核对最小迁移清单：干净数据库可执行 `alembic upgrade head`；评估 `downgrade` 或标注不可逆；PostgreSQL DDL 设置 `lock_timeout`，索引使用 `CREATE INDEX CONCURRENTLY`，CHECK 约束使用 `NOT VALID` + `VALIDATE CONSTRAINT`；逻辑删除唯一约束使用部分唯一索引；重数据回填与重 DDL 分离；不可逆操作前完成备份；SQLite 与 PostgreSQL 专有 DDL 按方言隔离。
- 业务库禁止创建物理外键约束。SQLAlchemy 模型可保留 `ForeignKey(...)` 作为 ORM 逻辑关联和 relationship/join 元数据，但 Alembic `env.py` 必须忽略 `foreign_key_constraint`，迁移不得创建外键；存量物理外键通过迁移显式删除，引用完整性、级联和孤儿数据处理由 Service/巡检/补偿保证。
- 每张新表和每个新增字段必须声明数据库可读注释：SQLAlchemy 使用 `__table_args__ = {"comment": ...}` 与 `mapped_column(..., comment=...)`，已有表/字段通过 Alembic 迁移或 `COMMENT ON` 补注释；状态枚举、单位、逻辑关联、加密脱敏和默认值必须说明。SQLite 可只保留模型注释。

### 6. 测试规范（pytest）
- 新增或修改核心逻辑必须补充 `pytest` 单元测试（异步用例使用 `pytest-asyncio`）。
- 至少覆盖：正常路径、参数校验失败（Pydantic ValidationError / 业务码 `10001`）、核心异常/边界条件。
- 单元测试中禁止直接请求真实外部第三方接口，必须使用 `Mock` / `respx` / 本地测试库隔离。

## 完成前自检（Verification）
交付代码前必须实际执行项目已配置的检查并阅读真实输出，禁止凭印象跳过：

1. **Ruff 已配置**（`pyproject.toml` 或 `ruff.toml` 中存在 Ruff 配置）：运行 `uv run ruff check .` 与 `uv run ruff format --check .`；若项目不使用 uv，改用项目锁文件/脚本中的等价命令。
2. **Ruff 未配置但项目使用 uv**：可建议新增最小 Ruff 配置，或经用户同意后用 `uvx ruff check` 做增量检查；不得把一次性检查伪装成项目既有门禁。
3. **类型检查已配置**（如 mypy、pyright）：运行项目脚本或对应命令；存量基线项目只要求本次变更不引入新增错误。
4. **测试**：运行项目现有 pytest 入口（如 `uv run pytest`、`pytest` 或 `pnpm`/`make` 封装脚本），新增核心逻辑应补充测试；若无法运行，说明原因、已执行的替代验证和遗留风险。
5. 向用户汇报变更文件列表、核心设计点及上述命令的实际运行结果；不得在未执行时声称全绿。
