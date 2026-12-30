# Git 协作、CI 门禁与发布上线规范

> 适用口径：协作项目、生产/对外服务项目采用较完整的 PR 与发布门禁；个人本地工具、探索性仓库可按本文的分级策略裁剪，但秘密管理、数据安全、发布回滚和部署后验证不得省略。

## 1. 分支与 Commit 规范

- 协作项目和生产部署项目的主干分支（`main` / `master`）应开启保护，禁止未经评审直接推送；所有变更通过 Pull Request / Merge Request 合并。
- 个人本地工具或无协作仓库允许使用短分支或主干提交，但提交前必须运行项目已配置的最小验证，并在发布/部署前完成检查清单。
- 功能/修复分支命名：`feat/<简短描述>`、`fix/<简短描述>`、`refactor/<简短描述>`、`docs/<简短描述>`、`chore/<简短描述>`。
- Commit Message 遵循 **Conventional Commits**：`<type>(<scope>): <subject>`，例如 `feat(order): 支持订单分页查询接口`、`fix(auth): 修复 token 过期处理`、`docs(resources): 更新发布检查清单`。
- 提交按关注点拆分：业务代码、测试、文档、依赖锁文件和格式化变更尽量独立成提交；不要把真实凭据、HAR、客户数据、构建产物或 `.env` 带入提交。
- 本地提交后是否 push、部署或执行生产迁移，必须以用户当次明确授权为准；自动化流程不得替代生产发布确认。

## 2. PR 分级门禁（Definition of Done）

### 2.1 最小门禁：所有项目

提交或合并前至少满足：

1. `git diff --check` 无空白错误，无冲突标记；
2. 已运行项目现有的 typecheck/build/test 命令，并阅读真实输出；
3. 未提交密钥、Token、真实密码、Cookie、HAR、客户数据或临时签名 URL；
4. 涉及配置变更时同步更新 `.env.example` 或配置说明，只放占位值；
5. 变更说明清楚描述影响范围、验证命令、风险和回滚方式。

### 2.2 标准门禁：协作项目与生产服务

在最小门禁之上，PR 应满足：

1. CI 或本地等价命令通过：lint/format/typecheck、单元测试、必要构建；
2. 涉及接口变更：OpenAPI/请求响应类型已更新，且符合 `01-api-and-naming.md` 中该服务采用的协议；
3. 涉及数据库变更：通过下文“数据库迁移检查清单”，并提供回滚或不可逆说明；
4. 涉及异步任务/消息：幂等、重试、死信、超时和外部调用隔离已说明；
5. 涉及前端页面：覆盖 Loading、Empty、Error、Success 四态，关键交互有手动或自动化验证；
6. 非脚手架 PR 控制体积，建议有效代码改动不超过 500 行；超大重构应拆分为可评审的小 PR 或先给设计文档。

### 2.3 强门禁：高风险或多协作项目

按项目风险额外启用：覆盖率或新增代码覆盖率基线、安全/密钥扫描、依赖审计、契约一致性检查、Prompt/评测 gate、多架构镜像构建、集成测试和性能/数据正确性核对。

存量项目可采用基线、棘轮或增量清理策略：CI 只阻断本次新增问题，历史告警记录为基线并逐步下调，不要求一次性修复全部存量 lint/类型债务。

## 3. 数据库迁移检查清单

新增或修改 Alembic/SQL 迁移时，PR 描述和发布说明必须覆盖：

- [ ] 迁移已在干净数据库执行 `alembic upgrade head`（CI 推荐使用 PostgreSQL service container）。
- [ ] 已验证迁移与当前应用版本兼容，遵循“先扩展、后收缩”：新增列/表/索引不破坏旧代码。
- [ ] 已评估 `downgrade`；无法自动回滚的操作明确标注“不可逆”，并给出备份、补偿或人工恢复方案。
- [ ] PostgreSQL 生产 DDL 设置 `lock_timeout`，避免长锁阻塞业务；新建索引使用 `CREATE INDEX CONCURRENTLY`。
- [ ] 不新增物理外键约束；`xxx_id` 关联字段保留索引，引用完整性、级联和孤儿数据处理由应用层保证。存量物理外键按迁移显式清理，并验证 ORM 逻辑关联与 Alembic autogenerate 忽略规则。
- [ ] 新增 CHECK 约束优先 `NOT VALID` + 单独 `VALIDATE CONSTRAINT`，避免长时间锁表；不得通过该流程新增物理外键。
- [ ] 新表和新增字段具备数据库注释（`COMMENT ON` 或 SQLAlchemy `comment=`），状态/枚举、单位、逻辑关联、加密脱敏和默认值说明完整；已有表补注释需有迁移。
- [ ] 逻辑删除表的唯一约束使用部分唯一索引（`WHERE is_deleted = 0`），不要建立普通唯一约束。
- [ ] 重数据回填与重 DDL 分离；回填脚本需限定批次、可重入、可观测，并避免在事务中长时间持有锁。
- [ ] 不可逆操作、批量删除/更新、统计口径变更前已完成备份或可恢复导出。
- [ ] SQLite 轻量项目与 PostgreSQL 专有语法隔离；Alembic 按方言分支执行，避免本地 SQLite 无法验证 PG DDL。

> 当前规范库中不存在专门的数据库迁移评审 skill，因此不得在 PR 模板或 Agent 指令中引用不存在的技能名称；在独立迁移规范或检查脚本落地前，以上清单即为审查依据。

## 4. 常见 CI 形态

### 4.1 Python/FastAPI 项目

标准步骤：`actions/checkout` → `astral-sh/setup-uv`（使用 uv 的项目）→ `uv sync --frozen` → `ruff check` → `ruff format --check`（已配置时）→ 类型检查（已配置时）→ 启动 PostgreSQL/Redis service（需要时）→ `alembic upgrade head` → `pytest`。

CI 中默认排除真实模型、真实计费 API、真实法院/第三方写入等 live 测试；这些测试通过 marker、手动 workflow 或定时任务显式运行。

### 4.2 Next.js/Ant Design 项目

标准步骤：pnpm 与 Node 版本固定 → `pnpm install --frozen-lockfile` → ESLint（已配置时）→ `tsc --noEmit` 或 `next build` → Vitest/Testing Library（已配置时）。PR 阶段只检查和构建，不执行生产部署。

### 4.3 Astro/Cloudflare Pages 项目

标准步骤：frozen install → `astro check` → `astro build`；main 分支可通过 Wrangler/Pages Action 部署。生产部署使用串行 concurrency，避免旧提交覆盖新部署。

### 4.4 Worker/FaaS/扩展与评测项目

- Worker/FaaS：类型检查、Vitest、构建、secret 检查；部署后验证自定义域名、法律页和核心入口。
- 浏览器扩展：`tsc --noEmit`、单元/E2E 回归、构建、ZIP 与 SHA-256 校验；live 测试单独触发。
- Promptfoo/评测：PR 可按变更路径选择受影响 suite，定时或手动运行全量；固定评测工具版本并上传报告 artifact。

## 5. 发布形态与上线顺序

### 5.1 GHCR + Docker Compose（单机或少量服务器）

适用于 FastAPI + Worker/Beat + PostgreSQL/Redis + Next.js 容器化项目。

1. **配置先行**：服务器 `.env`/env_file 已更新，文件权限建议 `chmod 600`；新增变量在 `.env.example` 有占位和说明。
2. **数据库扩展**：先执行兼容旧代码的迁移（新增可空列、新表、并发索引等）；生产由一次性 `migrate` 服务在数据库健康后执行 `alembic upgrade head`。
3. **服务发布**：拉取指定镜像 tag，执行 `docker compose up -d --remove-orphans`；等待 migrate、backend、worker、frontend 健康检查通过。
4. **接入层验证**：确认宿主机 Nginx/TLS、端口回环绑定、上传体积、CORS/OSS CORS 和域名配置正确。
5. **发布后冒烟**：访问 `/health` 或 `/api/health`，验证核心登录、查询、写入/上传主路径，检查 ERROR 日志、队列堆积和业务统计结果。
6. **数据库收缩**：确认线上稳定且无需回滚后，再在后续窗口清理废弃列、旧索引或旧逻辑。

单机 Compose 不等于多副本零停机滚动发布；应通过兼容 DDL、健康检查、一次性迁移服务、镜像 tag 回滚和维护窗口降低风险。

### 5.2 Cloudflare Pages / Workers

1. PR/CI 完成 check、test、build；
2. main 分支部署 Pages 或手动发布 Worker；
3. Secret 使用 Wrangler/平台 Secret，不写入 `wrangler.jsonc` 或前端 `PUBLIC_*` 变量；
4. 部署后验证生产域名、路由、CSP/CORS、表单或回调、法律/隐私页面；
5. 回滚优先使用 Cloudflare deployment/version 回退；自定义域名和 Worker route 变更需单独确认。

### 5.3 飞书 FaaS、浏览器扩展与本地制品

- 飞书 FaaS：运行测试和打包，上传 ZIP 后在平台完成字段捷径版本发布；记录平台版本、适用多维表格权限和生产域名冒烟结果。
- 浏览器扩展/客户端制品：运行 `check`、构建、ZIP/SHA-256 生成；发布前核对版本号、权限、隐私政策、安装说明和敏感数据清理。
- 本地工具/systemd/Tunnel：发布前确认配置文件权限、服务 WorkingDirectory/PATH、日志输出、Tunnel 域名、限流和安全响应头；更新后执行 `systemctl status`、健康检查和一次只读主流程验证。

## 6. 回滚、备份与应急

- 每次生产发布前必须记录当前版本：Git SHA、镜像 tag、Cloudflare deployment/version、FaaS/扩展制品版本。
- 应用层回滚优先切回上一镜像 tag 或上一部署版本；例如 Docker Compose 可使用 `IMAGE_TAG=<previous-sha> ./deploy.sh`。
- **代码回滚不等于数据库回滚**：不可逆迁移必须在发布前备份，回滚方案需说明是否需要恢复备份、补偿脚本或前向修复。
- 生产 PostgreSQL 应配置 `pg_dump`、云快照或等价备份，并定期验证恢复；尚未演练恢复时，发布文档必须明确标注“备份可用但恢复未验证”。
- 发布后若出现核心接口失败、数据错误、ERROR 激增、队列堆积或安全事件，应先回滚应用或摘除流量，再保留日志、镜像 tag、迁移版本和现场证据进行排查。
- 真实密钥、密码、Token 或客户数据进入 Git 历史时，立即轮换凭据并评估清理历史；仅删除当前文件不能消除已推送历史和远端缓存风险。

## 7. 发布记录最低字段

每次正式发布在项目 `notes/`、PR 或发布单中记录：

- 发布日期、发布人、commit SHA / 镜像 tag / 制品版本；
- 变更摘要与影响范围；
- 迁移、配置、Secret、域名/CORS/OSS 变更；
- 验证命令和发布后冒烟结果；
- 备份位置/时间（涉及数据变更时）；
- 回滚命令或上一版本号；
- 已知问题、遗留风险和后续观察项。
