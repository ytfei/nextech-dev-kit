# 全栈技术栈核心开发红线

> 适用口径：本文以 NexTech 当前真实项目栈为准。项目级 `AGENTS.md`、`pyproject.toml`、`package.json`、锁文件和 CI 配置优先；文末“外部/非当前主栈参考”仅在未来引入对应技术时使用。

## 1. Python（团队基线 3.11，新项目可 3.12）

适用：FastAPI、SQLAlchemy 2、Pydantic v2、Alembic、Celery/ARQ、Redis、PostgreSQL/SQLite 项目。

- Python 版本以项目 `requires-python` 为准；团队存量基线为 3.11，新项目可使用 3.12。`str | None`、`list[dict]` 等现代类型写法在 3.11 可用，但不得在声明更低版本的项目中使用高版本专属语法。
- 依赖管理：新项目和已采用 uv 的项目默认使用 `uv`（`pyproject.toml` + `uv.lock`，CI/Docker 中使用 `uv sync --frozen`）；存量项目若使用其他依赖管理方式，先遵循项目 `AGENTS.md` 和现有锁文件，不擅自迁移。
- 外部输入、配置和接口 DTO 使用 Pydantic v2 校验；禁止把未校验的裸 `dict` 贯穿业务层，禁止把 SQLAlchemy ORM Entity 直接作为 API 响应返回。
- SQL 使用 ORM 或参数化绑定，禁止字符串拼接用户输入；金额使用 `Decimal` 或整数分，禁止 `float` 表示金额。
- 异步路由/协程中禁止阻塞型 I/O（同步 `requests`、`time.sleep`、同步数据库驱动）；外部 HTTP/RPC 必须显式设置超时。
- Ruff 是推荐的 lint/formatter。已配置 Ruff 的项目必须运行 `ruff check` 与 `ruff format --check`；未配置的存量项目可先做增量检查或引入最小配置，不要求一次性修复全部历史告警。
- 新增或修改核心逻辑应补充 pytest 用例；单元测试禁止真实请求第三方计费/外部写入接口，使用 mock、respx、录制回放或本地隔离服务。

## 2. Next.js 14 App Router + Ant Design 5（复杂业务系统）

适用：法律业务、管理后台、案件/数据生产系统等。

- TypeScript 开启 `strict`；未知结构使用 `unknown` 配合 Zod/类型守卫或接口 Schema 收敛，避免无理由 `any`。
- 明确 Server Component、Client Component、Route Handler 和 Server Action 边界；密钥、数据库连接、内部服务地址只能在服务端使用，不得进入浏览器 bundle。
- Ant Design 5 项目遵循组件库的主题、表单、表格和消息反馈模式；业务页面保持 Loading、Empty、Error、Success 四态完整。
- 请求层统一处理基础地址、凭据、错误码和异常提示；不得在每个页面重复散落错误弹窗逻辑。若项目采用统一响应体，按 `01-api-and-naming.md` 的适用范围解包；纯 REST 存量项目按现有契约处理。
- 最低类型/构建验证为 `pnpm typecheck`（`tsc --noEmit`）或 `pnpm build`（Next 构建包含类型检查）；已配置 ESLint、Prettier、Vitest、Playwright 的项目必须运行对应命令。
- 后端 OpenAPI/类型生成链路存在时，前端类型应来自生成产物或集中的 `services/`、`types/`，避免手工复制易漂移的接口类型。

## 3. Astro static + Tailwind v4（官网与内容站）

适用：品牌官网、静态营销站、文档/内容站点。

- 默认使用 Astro static 模式与 Tailwind v4；不为静态官网默认引入 React/Vue 全量框架，交互优先使用原生 TypeScript 小岛或 Astro 官方集成。
- 内容集合使用 Content Collections + Zod schema 校验；公开内容中的电话、备案、主体、隐私政策和真实客户信息必须经过发布前核对。
- 质量验证至少运行 `pnpm check`（`astro check`）与 `pnpm build`；使用 Prettier/Astro 插件时运行格式检查。
- 注意 `PUBLIC_*` 变量在构建期注入；修改环境变量后必须重新构建，不能只重启 `astro preview` 或复用旧 `dist/`。
- Cloudflare Pages 发布应在 CI 中先 frozen install、check、build，再部署；生产域名、CSP、表单 Worker 域名和 `_headers` 需在部署后验证。

## 4. Cloudflare Worker / 飞书 FaaS 字段捷径

适用：地址标准化、企业信息查询、表单转发、飞书多维表格字段捷径等轻量服务。

- Worker 核心逻辑保持纯函数和 HTTP/FaaS 适配层分离，便于 Vitest 单测与本地 mock；FaaS 包只负责飞书协议、字段映射和 Worker 客户端。
- 使用 TypeScript strict、Vitest 和项目已有的 `typecheck`/`check` 聚合脚本；外部 API 客户端必须注入 token/配置，禁止在源码中硬编码密钥。
- Secret 使用 Wrangler secret 或平台环境变量管理；`.dev.vars`、`.env`、含 token 的本地构建配置必须 gitignore，首次提交前用 `git check-ignore` 和暂存清单复核。
- 部署后执行非破坏冒烟：自定义域名 `/help`、隐私政策/用户协议、核心查询入口、鉴权失败和限流响应；飞书 FaaS 的 ZIP/版本上传与平台发布状态需单独记录。
- 面向浏览器或第三方回调的 Worker 应配置 CORS 白名单、限流、请求体大小限制、签名校验和安全响应头；未配置白名单时不得默认允许任意 Origin 访问敏感接口。

## 5. Chrome 扩展、本地工具与评测项目

### Chrome 扩展 / 桌面或本地制品

- TypeScript 项目至少运行 `tsc --noEmit` 与单元/回归测试，再执行构建；涉及 HAR、Cookie、Authorization、客户数据的录制文件必须 gitignore，分享前脱敏。
- 对外发布的 ZIP、安装包或测试器制品应记录版本号、构建命令和 SHA-256；需要人工安装的扩展附安装说明与权限说明。
- 真实网站 live 测试必须显式标记，避免混入默认 CI 或产生真实提交/写入。

### Promptfoo / 契约 / 评测项目

- Prompt、Schema、Pydantic 契约和评测数据集是核心资产；契约/Schema 变更应触发生成产物一致性检查。
- 评测优先使用离线 fixture、录制响应和 mock；真实模型或计费测试通过显式 marker、手动 workflow 或定时任务运行。
- Promptfoo 等工具版本应固定，避免工具升级导致断言/报告语义漂移；评测报告作为 artifact 留存，gate 阈值和失败原因需可读。
- 已发布提示词/契约版本应不可手工篡改；通过发布脚本、hash 校验或版本目录保证可回滚到旧版本。

## 6. 通用工程红线

- 所有外部输入必须校验；所有 SQL 必须参数化或走 ORM；禁止把堆栈、SQL、内网地址、第三方原始错误和秘密返回给终端用户。
- 所有外部 HTTP/RPC、数据库、缓存和消息连接必须配置超时、重试边界和资源释放；非幂等写操作不得盲目重试。
- 异步视图、列表、表单和任务详情必须处理 Loading、Empty、Error、Success；长任务需要状态流转、失败原因和重试/取消入口。
- 日志使用结构化字段并携带 requestId/traceId；禁止打印密码、Token、Authorization、完整身份证/银行卡/手机号等敏感信息。
- 新增依赖需评估维护状态、许可证、体积和锁文件可复现性；CI/Docker 使用 frozen lockfile，避免构建时意外升级。

---

## 附：外部/非当前主栈参考

> 以下内容来自更早的通用后端/前端规范，**不是 NexTech 当前项目的强制技术栈**。仅在未来明确引入 Java/Spring、NestJS/Express/Fastify、Vite/Redux Toolkit 等技术时参考；不得据此要求现有 FastAPI、Next.js、Astro 或 Worker 项目做无业务价值的迁移。

### A. Java（Spring Boot 3 + MyBatis-Plus）

- 使用 Jakarta 规范（`jakarta.validation.*`），Controller 入参标注 `@Valid` / `@Validated`。
- 严禁将 MyBatis-Plus Entity 直接作为 Controller 入参或出参，必须经过 Request/Response DTO 转换。
- 构造查询条件使用 `LambdaQueryWrapper` / `LambdaUpdateWrapper`，避免硬编码数据库列名。
- 通用审计字段可由 `MetaObjectHandler` 自动填充，逻辑删除统一配置 `@TableLogic`。
- 使用 `springdoc-openapi` 维护 `@Tag`、`@Operation`、`@Schema` 接口文档。
- `@Transactional` 显式指定 `rollbackFor = Exception.class`，事务内禁止调用外部 HTTP/RPC 接口。

### B. Node.js 服务端（Node 24 + TypeScript：NestJS / Express / Fastify）

- 开启 `tsconfig.json` 严格模式（`"strict": true`），避免 `any`；未知结构使用 `unknown` + 运行时校验收敛。
- NestJS 使用 `class-validator` + `ValidationPipe(whitelist: true)` + `@nestjs/swagger`；Express/Fastify 可使用 Zod 或 TypeBox 定义 Schema 并生成 OpenAPI。
- 所有异步路由必须有统一错误捕获中间件，禁止未捕获的 `UnhandledPromiseRejection`；是否使用 HTTP 200 包装体遵循具体产品协议。

### C. React + Vite + Redux Toolkit 旧模式

- 在确实使用 Redux Toolkit 的项目中，使用带类型的 `useAppDispatch` / `useAppSelector`，避免散落的裸 `useDispatch` 类型断言。
- 请求层统一封装拦截器、错误码解包和错误提示；禁止在每个页面重复实现相同错误弹窗。
- 页面组件通过集中的 `services/` 或生成客户端访问 API，避免裸 `fetch`/URL 字符串散落；列表与异步视图覆盖 Loading、Empty、Error、Success 四态。
