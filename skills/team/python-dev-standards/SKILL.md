---
name: python-dev-standards
description: 当用户要求编写、重构、审查 Python 后端代码、服务模块、脚本、异步任务、Pydantic 模型或配置 Python 依赖与单元测试时加载此技能。强制遵循 Python 3.12+、uv 依赖管理、Ruff 校验、类型安全与团队 API/数据库红线。
version: 1.0.0
---

# Python 3.12+ 研发规范与代码审查技能

## 执行前检查（必须）
1. 读取当前项目根目录的 `AGENTS.md` 与 `pyproject.toml`，确认项目框架（如 FastAPI / Celery / CLI）、Python 版本及现有目录结构。
2. 若涉及对外接口或数据库表变更，同步查阅 OpenViking 中的：
   - `viking://resources/shared-engineering/01-api-and-naming.md`
   - `viking://resources/shared-engineering/02-postgresql-18-spec.md`

## 核心开发规范

### 1. 环境与依赖管理（uv 强约束）
- **强制使用 `uv`** 管理环境与依赖（`uv add` / `uv remove` / `uv run`），锁文件为 `uv.lock`。
- **禁止**手动编辑 `requirements.txt` 或直接执行 `pip install`。
- 所有命令执行必须通过 `uv run <cmd>` 运行，确保环境一致。

### 2. 类型系统与现代语法（Python 3.12+）
- 必须使用 Python 3.12+ 原生类型语法：`str | None`、`list[int]`、`dict[str, Any]`，禁止引入已废弃的 `typing.List`、`typing.Optional`。
- 所有公开函数、Service 方法、接口入参/出参必须补齐完整类型标注。
- 外部输入、配置项及接口 DTO **强制使用 Pydantic v2（`BaseModel`）** 进行校验与序列化，严禁直接传递未校验的裸 `dict` 贯穿业务层。
- 严禁将 ORM Model（如 SQLAlchemy Model）直接作为 API 响应返回。

### 3. 异步与并发红线
- 在 `async def` 路由或协程中，**严禁调用同步阻塞 I/O**（如 `requests`、`time.sleep`、同步数据库驱动）；必须使用 `httpx.AsyncClient`、`asyncio.sleep` 及异步驱动（如 `psycopg[binary]` v3 / `asyncpg`）。
- 外部 HTTP/RPC 调用必须显式设置 `timeout`，禁止无限等待。
- 涉及后台长任务或文件流处理时，注意资源释放（优先使用 `async with` 上下文管理器）。

### 4. API、异常处理与日志
- Web 接口严格遵循 HTTP 200 + 统一包装体 `{ code, message, data, requestId }`，并补齐 OpenAPI `summary`、`description` 与 `response_model`。
- 禁止使用裸 `except:` 或静默 `except Exception: pass` 吞掉异常；业务异常应抛出项目统一的自定义 `AppException`（携带团队分段错误码）。
- 禁止使用 `print()` 输出业务日志；统一使用结构化日志（`logging` / `structlog`），包含 `request_id` 与核心业务 ID，严禁打印密码、Token、身份证/手机号等敏感信息。

### 5. 数据库与迁移（PostgreSQL 18）
- SQL 查询必须使用参数化绑定或 ORM，严禁字符串拼接 SQL（防注入）。
- 金额计算使用 `decimal.Decimal` 或整数分（`int`），禁止使用 `float`。
- 时间统一使用带时区的 UTC `datetime`（`datetime.now(timezone.utc)`），禁止使用已废弃的 `datetime.utcnow()`。
- 若使用 Alembic 生成迁移脚本，必须人工核对并结合 `pg-migration-review` 技能检查 `lock_timeout`、并发索引与逻辑删除部分唯一索引。

### 6. 测试规范（pytest）
- 新增或修改核心逻辑必须补充 `pytest` 单元测试（异步用例使用 `pytest-asyncio`）。
- 至少覆盖：正常路径、参数校验失败（Pydantic ValidationError / 业务码 `10001`）、核心异常/边界条件。
- 单元测试中禁止直接请求真实外部第三方接口，必须使用 `Mock` / `respx` / 本地测试库隔离。

## 完成前自检（Verification）
交付代码前必须实际执行以下命令并确认全绿（禁止凭印象跳过）：
1. `uv run ruff check .`（静态规则检查无报错）
2. `uv run ruff format --check .`（代码格式合规）
3. `uv run pytest`（新增及存量关联测试全部通过）
4. 向用户汇报变更文件列表、核心设计点及上述命令的实际运行结果。
