# 共享工程规范索引

> 适用范围：NexTech 团队跨项目通用工程规范。项目级 `AGENTS.md`、仓库可执行配置和用户当次明确要求优先于本目录的默认规范。
>
> 最近核对：2026-12-31

## 规范导航

| 文件 | 主题 | 主要适用场景 | 状态 |
|---|---|---|---|
| [01-api-and-naming.md](./01-api-and-naming.md) | API 契约、错误码、OpenAPI、命名 | 所有 HTTP/RPC 接口与跨语言命名；统一包装体按产品协议适用 | 现行规范 |
| [02-postgresql-18-spec.md](./02-postgresql-18-spec.md) | PostgreSQL 18 表结构、索引、DDL 与迁移红线 | 使用 PostgreSQL 的业务系统；SQLite 轻量项目仅适用通用原则 | 现行规范 |
| [03-fullstack-conventions.md](./03-fullstack-conventions.md) | Python/FastAPI、Next.js/AntD、Astro、Cloudflare/FaaS 等栈约定 | NexTech 真实主栈；文末外部栈仅作参考 | 现行规范 |
| [04-microservice-and-async.md](./04-microservice-and-async.md) | 超时重试、幂等、MQ/Celery、契约兼容 | 跨服务调用、异步任务、Webhook 与消费者 | 现行规范 |
| [05-security-and-logging.md](./05-security-and-logging.md) | 鉴权、越权、注入、密钥、结构化日志 | 所有对外接口、生产服务和日志处理 | 现行规范 |
| [06-git-ci-and-release.md](./06-git-ci-and-release.md) | 分支/Commit、提交前 format/lint 门禁与 pre-commit、分级 PR 门禁、CI、迁移与发布回滚 | 所有代码仓库；个人工具按分级策略裁剪 | 现行规范 |
| [07-html-report-style.md](./07-html-report-style.md) | 深海军蓝 + 琥珀金 HTML 报告视觉规范：tokens、布局、组件、交互、交互式 CLD 因果图与参数推演、响应式、打印与离线自包含 | 内部/客户交付的单文件离线 HTML 报告、白皮书、手册、产研认知文档与系统动力学/战略推演报告 | 现行规范 |

## 评估与调研材料

- [2026-12-30 工程实践差距评估](../../docs/engineering-practices/2026-12-30-gap-assessment.md)：基于 NexTech 自有项目当前配置与历史记录整理的覆盖矩阵、缺口和后续模板蓝图。该报告是评估参考，不替代本目录中的现行强制规范。

## 按项目形态选择规范

| 项目形态 | 优先阅读 | 典型最低验证 |
|---|---|---|
| FastAPI + SQLAlchemy + Alembic + Celery/ARQ | `01`、`02`、`04`、`05`、`06` + `python-dev-standards` skill | 项目已有测试、迁移空库验证、Ruff/类型检查（如已配置）、健康检查 |
| Next.js 管理端 / 复杂业务前端 | `01`、`03`、`05`、`06` | `tsc --noEmit` 或 `next build`；有 ESLint/Vitest 时一并运行 |
| Astro 静态官网 | `03`、`05`、`06` | `astro check`、`pnpm build`、生产域名冒烟 |
| Cloudflare Worker / 飞书 FaaS | `03`、`05`、`06` | 类型检查、Vitest、构建、部署后核心入口与法律页验证 |
| Chrome 扩展 / 本地制品工具 | `03`、`05`、`06` | 类型检查、单元/回归测试、构建、ZIP/SHA-256 制品校验 |
| Python/Rust + SQLite 本地工具 | `01`、`03`、`05`、`06` | pytest/cargo test、只读或非破坏集成测试、敏感文件权限检查 |
| Prompt/评测与契约项目 | `01`、`04`、`05`、`06` | 离线测试、schema/契约 drift check、评测 gate、报告留存 |
| 单文件 HTML 报告/白皮书/手册/CLD 推演 | `07`、`05`、`06` | 断网打开无外部依赖、交互与打印验收、图表键盘/摘要降级、敏感数据与转义检查 |

## 使用原则

1. **现场依据优先**：修改具体项目前先读该项目的 `AGENTS.md`、`pyproject.toml`、`package.json`、workflow 和部署脚本；共享规范提供默认基线，不覆盖项目明确约定。
2. **存量项目渐进对齐**：lint、类型严格度、覆盖率和 PR 门禁可采用基线/棘轮/增量清理策略，不要求一次性修复全部历史问题。
3. **安全红线不裁剪**：密钥不入库、真实凭据不入日志/报告、SQL 参数化、鉴权与水平越权检查、生产发布回滚路径属于强制项。
4. **模板与规范分离**：可复制的 workflow、配置、PR 模板和 runbook 放入 `resources/shared-engineering/templates/`；本目录规范正文只保留跨项目长期规范与索引。提交前检查模板见 `templates/pre-commit/` 与 `templates/lint/README.md`。
