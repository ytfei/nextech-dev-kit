# 四端技术栈核心开发红线

## 1. Java（Spring Boot 3 + MyBatis-Plus）
- 使用 Jakarta 规范（`jakarta.validation.*`），Controller 入参必须标注 `@Valid` / `@Validated`。
- **严禁将 MyBatis-Plus Entity 直接作为 Controller 入参或出参**，必须经过 Request/Response DTO 转换。
- 构造查询条件**必须使用 `LambdaQueryWrapper` / `LambdaUpdateWrapper`**，禁止在字符串里硬编码数据库列名。
- 通用审计字段（`created_at` / `updated_at` / `created_by` / `updated_by`）统一由 `MetaObjectHandler` 自动填充；逻辑删除统一配置 `@TableLogic`。
- 使用 `springdoc-openapi`（`@Tag`、`@Operation`、`@Schema`）维护接口文档。
- `@Transactional` 必须显式指定 `rollbackFor = Exception.class`，且事务内禁止调用外部 HTTP/RPC 接口。

## 2. Python（3.12+ & uv）
- 依赖管理**强制使用 `uv`**（`pyproject.toml` + `uv.lock`），禁止手动维护 `requirements.txt` 或直接 `pip install`。
- 强制使用 Python 3.12+ 现代类型标注（如 `str | None`、`list[dict]`），外部入参/出参强制使用 Pydantic v2 校验。
- 异步服务中禁止调用阻塞型 I/O（如同步 `requests`、`time.sleep`）；静态检查统一过 `ruff check` + `ruff format`。

## 3. Node.js（Node 24 + TypeScript：NestJS / Express / Fastify）
- 强制开启 `tsconfig.json` 严格模式（`"strict": true`），**禁止使用 `any`**（未知结构用 `unknown` + 运行时校验收敛）。
- 入参校验与 OpenAPI：
  - **NestJS**：`class-validator` + `ValidationPipe(whitelist: true)` + `@nestjs/swagger`。
  - **Express / Fastify**：使用 `zod` 或 `TypeBox` 定义 Schema，并同步生成 OpenAPI 文档。
- 所有异步路由必须有统一错误捕获中间件，将异常转换为标准 HTTP 200 包装体，禁止未捕获的 `UnhandledPromiseRejection`。

## 4. React（Vite + Ant Design + Redux）
- Redux 强制使用 **Redux Toolkit (RTK)**，组件内只允许使用带类型的 `useAppDispatch` / `useAppSelector`。
- 请求层（Axios/Fetch）统一封装拦截器：自动解包 HTTP 200 `{ code, message, data }`；`code !== 0` 时统一触发 AntD `message.error` 或错误边界，**禁止在每个页面散落重复的错误弹窗判断**。
- 页面组件严禁直接写裸 `fetch` / URL 字符串，必须通过 `src/services/`（优先基于后端 OpenAPI 自动生成类型）调用。
- 列表与异步视图必须处理完整四态：Loading、Empty、Error、Success。
