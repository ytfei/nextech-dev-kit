# 2026-12-30 共享工程规范与历史项目工程实践差距评估

> 状态：批次 1 评估稿（供团队评审）
> 评估日期：2026-12-30
> 证据口径：A=当前仓库文件可直接核验；B=OpenViking 历史记录；C=推断或待核实。
> 适用范围：NexTech 自有项目；第三方 clone（如 langfuse、opencode、llama_index、openclaw）仅作外部参考，不计入团队既有实践矩阵。
> 保密要求：本报告不记录密钥、Token、真实口令、Cookie、HAR、临时签名 URL 或客户数据；涉及安全事件只写风险类型、项目与文件位置。
> 效力说明：本报告是评估参考，不替代 `resources/shared-engineering/` 中的现行规范；如报告摘要与规范正文后续修订不一致，以规范正文和项目级 `AGENTS.md`/可执行配置为准。

## 1. 执行摘要

`resources/shared-engineering/` 现有 6 篇规范在 API 契约、PostgreSQL、安全红线、幂等/异步、日志和发布原则方面形成了较好的“代码内红线”，`skills/team/python-dev-standards/SKILL.md` 也补充了 Python 开发要求。但从 NexTech 自有项目的真实配置看，规范仍偏原则摘要，缺少可复制、可执行、可被 CI 或 pre-commit 承载的工程机制。

最需要优先处理的不是继续增加抽象条款，而是：

1. **修正规范与真实技术栈的错位**：旧规范包含较多 Java/Spring、Node 24、NestJS/Express/Fastify、Redux Toolkit 内容；真实主线是 Python 3.11 基线 + FastAPI/SQLAlchemy 2/Alembic/Celery、Next.js + Ant Design、Astro static + Tailwind v4、Cloudflare Worker/Pages 与飞书 FaaS。
2. **消除悬空引用和过度强制口径**：`06` 与 Python skill 曾引用一个 Git 源中不存在的数据库迁移评审 skill；HTTP 200 统一包装体、Python 3.12+/uv 等要求需要标明适用范围和存量例外。
3. **把已验证实践模板化**：`nda-reviewer` / `nda-lingdt` / `news-director-agent-v2` 的 PR CI、`law-auto-gen` 的迁移+测试+镜像串联、`law-repay-collection` 的 Compose/GHCR/回滚、`law-official-site` 的 Cloudflare Pages、`news-agent-promptfoo` 的评测 gate，都可脱敏提炼为团队模板。
4. **补齐提交前与 PR 自动化**：自有项目基本没有 pre-commit、PR/Issue 模板、CODEOWNERS、Dependabot/Renovate、密钥扫描；CI 覆盖率在项目间差异很大。
5. **单独处理已发现的安全风险**：`law-court-bot` 跟踪文件中存在硬编码登录凭据 fallback；`law-repay-collection` 存在默认弱管理员口令且缺少环境变量覆盖；`law-doc-process` 样本中存在短期签名 URL。这些属于安全应急，不在本规范评估中搬运秘密值或直接修改业务仓库。

## 2. 调研范围与证据来源

### 2.1 已深入核对的自有项目

| 项目 | 主要形态 | 本次证据重点 | 证据等级 |
|---|---|---|---|
| `nda-reviewer` / `nda-lingdt` / `news-director-agent-v2` | FastAPI + ARQ/Celery 风格后端、Next.js 前端、OpenAPI 契约 | PR CI、Ruff、mypy 基线、pytest、PG/Redis service、ESLint/Vitest/Next build、契约一致性 | A |
| `law-auto-gen` | FastAPI + SQLAlchemy + Alembic + Celery、Next.js、Promptfoo 评测 | CI 中 PostgreSQL 18、空库迁移、pytest、GHCR 多架构镜像 | A/B |
| `law-repay-collection` | FastAPI + SQLAlchemy + Alembic、Next.js、Docker Compose 生产部署 | GHCR、多架构镜像、一次性 migrate 服务、健康检查、回环绑定、Nginx/certbot、镜像 tag 回滚 | A/B |
| `law-official-site` | Astro 静态官网 + Cloudflare Pages、独立 Worker | pnpm frozen、`astro check`、build、Wrangler 部署、concurrency | A |
| `news-agent-promptfoo` | Promptfoo 评测项目 | PR 按变更选择 suite、定时全量、报告 artifact、通过率 gate | A |
| `law-doc-process` | Python 契约/解析流水线 + Promptfoo 评测 | Ruff、pytest、录制回放、契约/schema/hash 发布门禁 | A/B |
| `court-cn-extension` | Chrome MV3 扩展 + TypeScript | typecheck、Node test runner、E2E/live 脚本、构建和 ZIP/SHA-256 制品流程 | A/B |
| `law-court-bot` | Python + Rust 本地工具、SQLite、systemd/Tunnel | pytest 标记、Rust 测试、部署/安全加固历史、硬编码凭据风险位置 | A/B |
| `address-normalize-faas` / `corp-info-faas` | 飞书 FaaS + Cloudflare Worker | Vitest、Wrangler secret、生产域名冒烟、法律页/隐私页、无 GitHub Actions | A/B |
| `boss-zhipin-skill` | pnpm monorepo + WXT/React 扩展 | 构建脚本、HAR/敏感文件 gitignore、首次提交前脱敏检查；无 lint/test/CI | B/C |

表中的项目名为逻辑项目名；部分项目在本机位于 monorepo 或子目录（例如 FaaS 项目位于 `basetable_test_plugin/` 下、独立 Worker 可能位于官网项目子目录），引用具体文件时以实际仓库相对路径为准。

### 2.2 证据规则

- **A 级**：当前机器 `<NexTech根>/<项目>/` 下的 workflow、`pyproject.toml`、`package.json`、部署脚本等文件可直接核验。
- **B 级**：OpenViking 历史轨迹、项目实体、peer 偏好或验收记录能证明当时做过、跑过或决定过，但当前报告未逐项复核远端状态。
- **C 级**：没有当前文件或可靠记录支持，例如 GitHub branch protection 实际规则、PR 评审历史、覆盖率服务、Dependabot、备份恢复演练等；本报告统一标为“待核实”，不写成已具备。
- 本机绝对路径不进入共享报告；统一使用 `<NexTech根>/<项目>/<相对路径>`。个人 OpenViking URI 仅作为本次调研底稿，不作为团队共享报告引用。

## 3. 项目形态分类与适用规范

| 项目形态 | 代表项目 | 典型技术与交付方式 | 优先规范 | 最低验证基线 |
|---|---|---|---|---|
| FastAPI + 数据库 + 异步任务业务系统 | law-auto-gen、law-repay-collection、nda 系 | Python、FastAPI、SQLAlchemy 2、Alembic、Celery/ARQ、PG、Redis、GHCR/Compose | 01、02、04、05、06 + Python skill | 项目已有测试、迁移空库验证、lint/typecheck（如已配置）、健康检查 |
| Next.js 管理端/复杂业务前端 | law-repay、law-auto-gen、nda 系 | Next.js App Router/Pages 混合、Ant Design 或 Tailwind、pnpm、Vitest/ESLint 成熟度不一 | 01、03、05、06 | `tsc --noEmit` 或 `next build`，有 ESLint/Vitest 时一并运行 |
| Astro 静态官网 | law-official-site、ai-interview-site | Astro static、Tailwind v4、Content Collections/Zod、Cloudflare Pages | 03、05、06 | `astro check`、`pnpm build`、生产域名冒烟 |
| Cloudflare Worker / 飞书 FaaS | address-normalize-faas、corp-info-faas、lead-worker | TypeScript、Wrangler、Vitest、飞书字段捷径、secret | 03、05、06 | 类型检查、单测、构建、部署后 `/help`/法律页/核心入口验证 |
| Chrome 扩展/本地制品 | court-cn-extension、boss-zhipin-skill | TypeScript、WXT/esbuild、HAR/录制、ZIP、SHA-256 | 03、05、06 | typecheck、单元/回归测试、build、制品校验 |
| Python/Rust 本地数据工具 | law-court-bot、量化/爬虫项目 | SQLite、CLI、systemd、Tunnel、可选浏览器依赖 | 01、03、05 | pytest/cargo test、只读/非破坏集成测试、敏感文件权限检查 |
| Prompt/评测与契约项目 | law-doc-process、news-agent-promptfoo、law-auto-gen/evals | Promptfoo、录制回放、JSON Schema、hash 门禁 | 01、04、05、06 | 离线测试、schema drift check、评测 gate、报告 artifact |

## 4. 工程机制覆盖矩阵

| 主题域 | 历史项目证据（脱敏路径） | 现有规范位置 | 覆盖状态 | 冲突/缺口 | 建议动作 | 优先级 | 后续落点 |
|---|---|---|---|---|---|---|---|
| 分支与提交 | 多数项目使用 Conventional Commits 中文描述；nda/law-auto-gen 有特性分支，多个个人项目直接提交 main（B） | `06` §1 | 部分覆盖 | 规范要求主干保护和 PR，但未区分协作项目与个人工具；历史实践混合 | 保留 Conventional Commits；补充分级分支策略和个人项目例外 | P0 | `06` 修订 |
| PR/代码评审 | 未发现自有项目 PR 模板、CODEOWNERS 或评审记录（C）；nda CI 已在 PR 触发 | `06` §2 | 部分覆盖 | DoD 是文字清单，PR 界面无模板承载；个人/小团队 PR 强度未定 | 后续新增 PR 模板；协作/生产项目强制 PR，个人工具允许主干+本地验证 | P1 | `resources/engineering/templates/github/` |
| lint/format/typecheck | nda 系有 Ruff/ESLint/Prettier/mypy；law-doc-process 有 Ruff；law-official-site 有 Prettier/Astro check；law 主项目多数无 Ruff/ESLint（A） | `03`、Python skill、`06` | 存在冲突 | Python skill 假设 `uv run ruff` 可用，但多个项目未配置 Ruff；前端规范写的是 NestJS/Redux 等非真实栈 | P0 修正版本/工具适用范围；P1 提供 Ruff/ESLint/Prettier/tsconfig 基线模板和增量策略 | P0/P1 | `03`、Python skill、`engineering/lint-format-typecheck.md` |
| pre-commit/提交前检查 | 自有项目未发现 husky、lint-staged、pre-commit、gitleaks；第三方 clone 中有（A/C） | 无 | 缺失 | 提交前扫描靠人工，真实凭据和签名 URL 曾进入暂存或 Git 历史 | 后续提供 pre-commit 框架与 husky/lint-staged 两种等价方案，先接空白、大文件、密钥、Ruff/前端检查 | P1 | `engineering/pre-commit.md` |
| GitHub Actions/CI | nda 系 `ci.yml`；law-auto-gen/law-repay `build-images.yml`；law-official `deploy.yml`；promptfoo `prompt-eval.yml`（A） | `06` 仅原则 | 部分覆盖 | 已上线 FaaS、law-court-bot、law-doc-process、court-cn-extension 等无 CI；现有镜像 CI 不一定跑 lint/test | 提炼 Python/Next/Astro/Worker/GHCR/Prompt 六类 workflow 模板；PR 与 push main 触发分离 | P1 | `engineering/templates/github/workflows/` |
| 测试分层与数据隔离 | nda 用 marker 排除 `llm`；law-doc-process 录制回放；corp/address 有 mock/集成测试；law-court-bot 区分 live integration（A/B） | Python skill §6、`06` DoD | 部分覆盖 | 缺测试金字塔、fixture/PG service、计费/真实第三方隔离、覆盖率策略；前端测试覆盖低 | 新增测试策略：unit/contract/integration/e2e/live/eval 分层，CI 默认禁真实计费和外部写操作 | P1 | `engineering/testing-strategy.md` |
| API/OpenAPI/契约 | nda 系有 OpenAPI 导出 `--check` 与前端生成产物 `git diff --exit-code`；共享规范要求 OpenAPI 注解（A） | `01` §3、Python skill §4 | 部分覆盖 | 统一 HTTP 200 包装体与真实 REST FastAPI 项目存在口径冲突；契约生成未模板化 | 明确包装体适用范围；保留 OpenAPI/requestId/错误码；后续沉淀契约一致性 CI | P0/P1 | `01`、Python skill、CI 模板 |
| 依赖管理与供应链 | Python 项目用 uv/PEP 735 或 pyproject；CI 用 `uv sync --frozen`；JS 项目用 pnpm frozen；无 Dependabot/pip-audit/pnpm audit 证据（A/C） | `03`、Python skill | 部分覆盖 | Python 3.11/3.12 与 uv 强制性表述冲突；缺依赖更新、漏洞扫描、Actions 固定和最小权限基线 | P0 修正 uv/版本口径；P1 增加 Dependabot、audit、lockfile 和 Actions 权限模板 | P0/P1 | Python skill、`engineering/dependency-security.md` |
| 密钥扫描与秘密管理 | `.env`/`.dev.vars` 普遍 gitignore；Wrangler secret、服务器 env_file、chmod 600 有实践；但 law-court-bot 存在硬编码凭据 fallback，law-repay 有默认弱口令，law-doc-process 有短期签名 URL（A/B） | `05` §2、`resources/README.md` | 部分覆盖/有风险 | 缺少 gitleaks、push protection、`.env.example` 占位审查、泄露应急流程和弱口令启动校验 | 立即把凭据应急列为独立任务；后续补密钥扫描、secret 模板、泄露处置 runbook | P0 风险/P1 工具 | `engineering/secret-management.md` |
| 本地开发环境 | law-auto-gen/law-repay 有 Makefile、compose、`.env.example`；nda 系有 `.python-version`/`.nvmrc`/scripts；其他项目分散（A/B） | 无专门规范 | 缺失 | 新机器初始化、SQLite 轻量模式与 PG/Redis 完整模式未分层 | 新增本地开发规范与 Makefile/compose/env 模板，提炼 `infra/dev/migrate/test/lint/smoke/clean` | P2 | `engineering/local-development.md` |
| 数据库迁移 | law-auto-gen CI 跑 `alembic upgrade head`；law-repay 生产用一次性 migrate 服务；规范有 PG DDL 红线；多处迁移未设置 `lock_timeout`（A/B） | `02` §3、`06` §3 | 存在冲突/部分覆盖 | `06`/Python skill 曾引用不存在的迁移评审技能；SQLite/PG 双轨未说明；downgrade/备份演练不足 | P0 内联迁移检查清单并补 SQLite 边界；P1 新增 Alembic 迁移 runbook 和 CI 模板 | P0/P1 | `02`、`06`、`engineering/database-migrations.md` |
| 容器构建与制品 | law-repay/law-auto-gen 使用 QEMU/buildx、amd64+arm64、GHCR、short-sha/latest、GHA cache；court 扩展有 ZIP/SHA-256（A） | `06` 发布原则 | 部分覆盖 | 模板只存在于业务仓库；PR 不应推镜像；制品签名/保留策略未统一 | 提炼 GHCR workflow、Dockerfile 基线、扩展/插件制品校验模板 | P1/P2 | CI 与发布 runbook |
| 部署、健康检查与回滚 | law-repay `deploy.sh` 检查 `.env`、GHCR、compose up、`/api/health`，支持 `IMAGE_TAG=<tag>`；law-official 部署 Pages；FaaS 手动上传（A/B） | `06` §5–6 | 部分覆盖 | 旧规范假设多副本/React 静态资源，真实多为单机 Compose、Pages/Worker、FaaS 手动发布 | 重写为三类发布形态和回滚决策树，保留扩展-收缩原则 | P0 | `06` 修订 |
| 备份与恢复演练 | law-repay 部署文档有 pg_dump/cron 设计和回滚说明；未发现恢复演练证据（B/C） | `06` §6 | 部分覆盖 | 备份是否真实存在、是否可恢复、保留周期和异地策略待核实 | 发布 runbook 增加备份、恢复演练和“未演练”标注；生产发布前检查 | P1 | `engineering/release-rollback-runbook.md` |
| 观测、日志与验收 | 规范要求 JSON 日志、requestId、脱敏；law 项目有健康检查、部署后 smoke、验收手册；结构化程度不一（A/B） | `05` §3、`06` §5–7 | 部分覆盖 | 日志规范缺工具配置；发布后冒烟和业务结果验收未形成统一清单 | 后续补健康检查、smoke、错误日志/业务指标核对清单 | P1/P2 | 发布 runbook |

## 5. 可提炼的内部实践

### 5.1 nda 系：最完整的 PR CI 原型（A）

`<NexTech根>/nda-reviewer/.github/workflows/ci.yml`、`<NexTech根>/nda-lingdt/.github/workflows/ci.yml` 与 `<NexTech根>/news-director-agent-v2/.github/workflows/ci.yml` 展示了同一套较成熟模式：

- `pull_request` 与 `push main` 触发，同分支新运行取消旧运行；
- `permissions: contents: read` 最小权限；
- Python 使用 `astral-sh/setup-uv`、`uv sync --frozen --all-extras`；
- 后端运行 `ruff check`、`ruff format --check`、mypy 基线、pytest；
- CI 启动 PostgreSQL/pgvector 与 Redis service container；
- 通过 marker 排除真实 LLM 调用，避免计费和外部不稳定；
- 前端运行 ESLint、`tsc --noEmit`、Vitest 和 Next build；
- OpenAPI 导出与前端生成产物通过 `git diff --exit-code` 做契约一致性检查。

注意：`<NexTech根>/nda-reviewer/apps/web/package.json` 当前显示 Next 16/React 19，而法律业务线主要是 Next 14/AntD 5；模板应抽象步骤，不把 nda 系的框架版本误写成所有项目版本。

### 5.2 law-auto-gen：迁移、测试、镜像串联（A/B）

`<NexTech根>/law-auto-gen/.github/workflows/build-images.yml` 在构建镜像前执行 `smoke-backend`：

1. 启动 `postgres:18-alpine`；
2. 安装 uv 和 Python；
3. `uv sync --frozen`；
4. `alembic upgrade head` 验证空库迁移；
5. `pytest -q`；
6. 通过后矩阵构建 backend/frontend 的 amd64/arm64 镜像并推 GHCR。

这是“质量门禁失败则不发布制品”的直接参考，但当前未包含 Ruff/mypy，前端也没有独立 lint/test job。

### 5.3 law-repay-collection：单机生产部署与回滚（A/B）

`<NexTech根>/law-repay-collection/deploy/deploy.sh` 与 `deploy/docker-compose.prod.yml` 体现：

- 部署前检查 `.env`，提示权限应为 600；
- 检查 GHCR 私有镜像访问；
- `docker compose pull` 后 `up -d --remove-orphans`；
- Compose 依赖健康 PostgreSQL 和一次性 migrate 服务；
- 部署后请求 `127.0.0.1:<port>/api/health`；
- 可通过 `IMAGE_TAG=short-<sha> ./deploy.sh` 指定版本或回滚；
- 生产端口回环绑定，宿主机 Nginx + certbot 终结 TLS。

局限：这是单机 Docker Compose，不是多副本零停机滚动发布；数据库回滚、备份恢复演练和默认口令治理仍需补强。

### 5.4 law-official-site：Cloudflare Pages 质量前置（A）

`<NexTech根>/law-official-site/.github/workflows/deploy.yml` 在 push main 时：

- `pnpm install --frozen-lockfile`；
- `pnpm check`（`astro check`）；
- `pnpm build`；
- 使用 Wrangler Action 部署 Pages；
- 对生产部署 concurrency 使用排队而不是取消，保持 main 部署顺序。

该模式适合静态官网；PR 阶段应只运行 check/build，不部署生产。

### 5.5 news-agent-promptfoo：评测回归门禁（A）

`<NexTech根>/news-agent-promptfoo/.github/workflows/prompt-eval.yml` 展示：

- PR 按 `prompts/`、`evals/`、`scripts/` 等路径过滤；
- 用 `scripts/changed-suites.mjs` 选择受影响 suite；
- 定时任务运行全量；
- 固定 Promptfoo 版本，避免工具语义漂移；
- 每个 suite 产出 JSON 报告并上传 artifact；
- `scripts/summary.mjs --gate` 按阈值统一判定。

该模式可复用到 `law-doc-process`、`law-auto-gen/evals` 等提示词/评测项目。

### 5.6 law-doc-process：契约、回放与不可变发布（A/B）

`<NexTech根>/law-doc-process/data-extractor/pyproject.toml` 已配置 Ruff（line-length 140，target py311，选择 E/F/I/UP/B）。历史记录显示该项目还采用：

- Pydantic/JSON Schema 契约作为单一事实源；
- fixtures 录制回放替代真实 OCR/LLM；
- Promptfoo 分阶段评测；
- 发布脚本校验 prompt/schema hash、测试与报告完整性；
- 已发布提示词不可手改，回滚等于重发旧版本；
- 每个真实错误补充回归用例。

### 5.7 扩展、FaaS 与本地工具的轻量门禁（A/B）

- `court-cn-extension/package.json` 有 `typecheck`、`test`、`test:e2e`、`test:live` 与 `check` 聚合脚本，并在打包流程中生成 ZIP/SHA-256。
- `address-normalize-faas` / `corp-info-faas` 使用 TypeScript + Vitest + Wrangler，secret 通过 Wrangler 管理，部署后验证生产域名和法律页。
- `law-court-bot/pyproject.toml` 使用 pytest marker 区分 live integration；其 Python/Rust 双语言测试和本地 systemd/Tunnel 部署说明适合整理成本地工具发布清单。

## 6. 风险与缺口优先级

### P0：规范事实错误与误导性口径

1. **技术栈错位**：`03-fullstack-conventions.md` 的 Java/Spring、Node 24/NestJS/Express/Fastify、Vite + Redux Toolkit 与 NexTech 当前主栈不一致。处理：改写为真实栈，旧内容移到文末“外部/非当前主栈参考”。
2. **Python 版本和 uv 强制过度**：Python skill 写 3.12+、强制 uv；实际多个项目为 `requires-python >=3.11`，且部分项目没有 Ruff 配置。处理：以项目配置为最高依据，团队基线 3.11，新项目可 3.12；uv 对新项目和已采用项目默认，存量迁移需单独确认。
3. **HTTP 200 统一包装体适用范围不清**：真实 FastAPI 项目多为 REST 风格。处理：限定到明确采用统一响应协议的产品/网关/API 版本，存量纯 REST 不做破坏性改造。
4. **悬空迁移评审技能引用**：旧规范引用了一个 Git 源和团队共享 skill 中均不存在的迁移评审技能名称。处理：批次 2 内联最小迁移检查清单，不引用未来文件。
5. **SQLite/PostgreSQL 双轨未说明**：PG 专有 identity、部分唯一索引、`CONCURRENTLY`、`lock_timeout` 不能直接套到 SQLite 小工具。处理：在 `02` 中增加适用范围和方言策略。

### P1：可执行工程机制缺口

1. lint/format/typecheck 配置模板与增量/基线策略；
2. pre-commit、密钥扫描和提交前检查；
3. PR/Issue 模板与分级 CI 门禁；
4. Python/Next/Astro/Worker/GHCR/Prompt 六类 GitHub Actions 模板；
5. 测试分层、外部调用隔离、覆盖率与 marker 规范；
6. Alembic 迁移 runbook、空库迁移和回滚/备份检查；
7. 分形态发布回滚 runbook 与发布后冒烟清单。

### P2：体系化与结构优化

1. Dependabot/Renovate、依赖审计、Actions SHA 固定；
2. 本地开发 Makefile/compose/env 模板；
3. 备份恢复演练和运维巡检；
4. 规范元信息、索引、按项目形态选择指南；
5. 将成熟模板试点到 Python + Next 全栈项目，再推广到 Astro、Worker/FaaS 和扩展项目。

### 安全风险（需独立授权处理）

- `law-court-bot`：当前跟踪文件中存在硬编码法院登录凭据 fallback（A）。建议立即轮换该账号密码、清理 Git 历史、改为仅环境变量注入，并检查远端克隆/缓存。本报告不记录具体值。
- `law-repay-collection`：存在默认管理员弱口令且缺少环境变量覆盖（A/B）。建议增加首次启动强制改密或 `ADMIN_PASSWORD` 必填策略，生产 `.env.example` 增加显著警告。
- `law-doc-process`：样本文件包含第三方对象存储短期签名 URL（A）。建议确认是否仍有效、移除或替换为脱敏 fixture，仓库共享/推送前清理历史。
- 多个项目缺少自动化 secret scanning；在工具落地前，应保留暂存清单审查、`git check-ignore`、敏感文件模式扫描和提交前人工确认。

## 7. 后续模板包蓝图

后续批次建议在 `resources/engineering/` 下分层落地，与 `resources/shared-engineering/` 的红线规范区分：

```text
resources/engineering/
  README.md
  lint-format-typecheck.md
  pre-commit.md
  testing-strategy.md
  local-development.md
  dependency-security.md
  release-rollback-runbook.md
  database-migrations.md
  secret-management.md
  templates/
    github/workflows/ci-python.yml
    github/workflows/ci-next.yml
    github/workflows/ci-astro.yml
    github/workflows/ci-worker.yml
    github/workflows/build-ghcr.yml
    github/workflows/prompt-eval.yml
    github/PULL_REQUEST_TEMPLATE.md
    github/ISSUE_TEMPLATE/bug_report.md
    github/ISSUE_TEMPLATE/feature_request.md
    github/dependabot.yml
    python/ruff-pyproject.toml
    web/eslint.flat.config.mjs
    web/prettier.json
    web/tsconfig.strict.json
    make/Makefile.python-fullstack.example
    env/env.example.template
```

实施顺序建议：

1. 先完成本报告与 P0 规范勘误（当前批次）；
2. 批次 3 产出 Ruff/前端质量配置、PR 模板和最小 CI 模板；
3. 选择 Python + Next 全栈项目试点，优先参考 nda 系与 law-auto-gen；
4. 试点验证后再补密钥扫描、Dependabot、迁移 runbook、发布回滚和本地开发模板；
5. 所有模板在 `nextech-dev-kit` 评审通过后，再由用户授权同步到 OpenViking 或复制到业务项目。

## 8. 待核实事项

以下事项在本次只读调研中没有充分证据，不应在规范中写成“已有”：

- GitHub 仓库 branch protection、required checks、PR 评审人数和 CODEOWNERS；
- 各生产项目备份的实际频率、保留周期、异地存储和恢复演练结果；
- Dependabot、Renovate、CodeQL、dependency-review、secret scanning/push protection 是否在 GitHub 远端启用；
- 各项目覆盖率真实阈值、覆盖率服务和历史趋势；
- `law-repay-collection` 线上域名、HTTPS 续期和最终上线状态；
- `corp-info-faas` 外部 API 权限/额度阻塞是否已解除；
- `boss-zhipin-skill` 首次提交、远端可见性和文档脱敏最终闭环；
- 个人 OpenViking 历史记录中提到但当前本地路径或远端状态无法复核的 CI/部署细节。

## 9. 结论

NexTech 团队并不缺少工程实践素材：CI 门禁、迁移验证、多架构镜像、Compose 部署、Cloudflare 发布、评测 gate、契约校验和测试隔离都已有真实项目原型。当前主要问题是这些实践分散在业务仓库、部署文档和历史记忆中，且共享规范部分内容来自更早的通用/外部技术栈，未与真实项目同步。

因此，最稳妥的路径是先修正规范口径和索引，再把已验证实践脱敏、抽象成按项目形态选用的模板；对存量项目采用分级门禁和增量改进，而不是一次性要求所有项目达到同一套强 CI、覆盖率和 PR 流程。
