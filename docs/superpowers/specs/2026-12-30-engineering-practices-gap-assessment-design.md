# 共享工程规范与历史项目工程实践评估设计

日期：2026-12-30
状态：待用户最终批准（关键方案选择已确认）
分支：已确认继续在 `feat/resources-openviking-sync` 上按独立提交推进。该分支包含尚未合并/推送的 `resources/shared-engineering/` 6 篇规范与 `skills/team/python-dev-standards/`，不从 `main` 另切分支。

## 1. 背景与问题

`resources/shared-engineering/` 已有 6 篇规范，覆盖 API、PostgreSQL、全栈红线、微服务/异步、安全日志、Git CI 与发布；`skills/team/python-dev-standards/SKILL.md` 补充了 Python 开发与自检要求。这些内容在“代码内红线”上较完整，但主要是原则性文本，缺少可复制配置、GitHub Actions、PR 模板、检查脚本和发布 runbook。

与此同时，`/Users/mason/codebase/NexTech` 下的历史项目已经沉淀了大量真实工程实践：

- `nda-reviewer`、`nda-lingdt`、`news-director-agent-v2` 的 PR CI、Ruff/mypy、pytest、ESLint/Vitest、OpenAPI 契约校验；
- `law-auto-gen` 的 PostgreSQL service container、Alembic 空库迁移、pytest 与 GHCR 镜像构建串联；
- `law-repay-collection` 的 GHCR 多架构镜像、Docker Compose、一次性 migrate 服务、健康检查、Nginx/certbot 与镜像 tag 回滚；
- `law-official-site` 的 Astro check/build 与 Cloudflare Pages 部署；
- `news-agent-promptfoo` 的评测套件选择、定时回归、报告 artifact 与通过率 gate；
- `law-doc-process` 的 Ruff、录制回放、契约测试和 prompt/schema hash 发布门禁。

第一轮调研结论已存入 OpenViking：

`viking://user/default/resources/nextech-dev-kit/notes/2026-12-30-共享工程规范评估调研.md`

本设计只确定评估报告、P0 规范勘误和后续模板包的实施方式；批准前不修改现有规范、不新增模板、不提交代码。

## 2. 目标、非目标与反目标

### 2.1 目标

1. 形成一份基于真实项目证据的工程实践差距评估报告，而不是通用行业清单。
2. 建立“主题域 × 历史项目实践 × 现有规范覆盖 × 缺口/冲突 × 建议动作 × 优先级”的覆盖矩阵。
3. 先修正会误导 Agent 和开发者的 P0 事实性问题：技术栈错位、Python 版本/uv 口径、HTTP 包装体适用范围、悬空 skill 引用、SQLite/PostgreSQL 双轨说明。
4. 为 P1 可执行工程机制提供文件蓝图：lint/format/typecheck、pre-commit、GitHub Actions、PR/Issue 模板、依赖安全、测试分层、本地开发、迁移、密钥扫描和发布回滚。
5. 所有新增模板优先从 NexTech 已验证实现脱敏提炼，减少抽象设计和重复造轮子。

### 2.2 非目标

- 不在本阶段修改业务项目代码或业务项目 CI。
- 不直接处理 `law-court-bot` 已进入 Git 历史的真实凭据；该事项属于独立安全应急，需要用户明确授权后在对应业务仓库处理。
- 不把第三方 clone 项目（langfuse、opencode、llama_index、openclaw 等）的复杂流程直接作为团队强制规范；它们只作为外部参考。
- 不在规范中强制个人/小团队立即采用完整 GitFlow、CODEOWNERS、严格覆盖率或多环境发布体系。
- 不自动发布 OpenViking；Git 评审与提交仍是权威源，`pnpm sync:resources` / `pnpm sync:team` 由用户授权后手动执行。

### 2.3 反目标

- 不产出无人维护、无法复制运行的长篇“理想流程”。
- 不把所有项目统一到同一套工具或同一覆盖率阈值；需按项目形态分级。
- 不复制密钥、Token、真实客户数据、HAR、签名 URL 或服务器信息到报告、模板和 OpenViking。
- 不让规范继续引用不存在的 skill、脚本或 CI 能力。

## 3. 已确认的交付方案

用户已选择 **方案 B：评估报告 + P0 修订设计/蓝图**，并确认以下实施口径：

- 分支：继续使用 `feat/resources-openviking-sync`，按批次独立提交；
- 报告位置：`docs/engineering-practices/2026-12-30-gap-assessment.md`，不进入共享资源发布；
- 旧栈内容：Java/Spring、NestJS/Express/Fastify、Redux Toolkit 等移到 `03-fullstack-conventions.md` 文末“外部/非当前主栈参考”小节，不直接删除，也不新增独立文件；
- PR 强度：分级要求。协作/生产项目强制 PR；个人工具允许短分支或主干提交，但必须完成本地验证、部署检查和回滚路径；
- 模板试点：后续优先提炼 Python 后端 + Next.js 管理端全栈 CI/质量门禁；该选择不改变批次 1/2 范围。

最终设计批准后的第一批实施将只包含：

1. 一份差距评估报告；
2. 对 P0 规范勘误的具体修订；
3. P1/P2 模板包的目录、来源、优先级和验收标准；
4. 一份实施计划，拆成可独立评审和提交的小批次。

完整模板文件（workflow、配置、PR 模板、脚本等）属于后续批次，不在第一批直接落地，除非用户在评审本设计时明确扩大范围。

## 4. 交付物设计

### 4.1 差距评估报告

已确认路径：

`docs/engineering-practices/2026-12-30-gap-assessment.md`

该报告只进入 Git 评审与项目文档，不随 `pnpm sync:resources` 发布到团队共享 OpenViking 资源根。报告文件头部必须标注“评估时点、证据来源、后续以规范正文为准”；`resources/shared-engineering/README.md` 若引用该报告，使用从 `resources/shared-engineering/` 到 `docs/engineering-practices/` 的相对链接（`../../docs/engineering-practices/2026-12-30-gap-assessment.md`）。

备选但本次不采用：`resources/shared-engineering/07-engineering-practices-gap-assessment.md`（会随共享知识库发布）。

#### 证据范围与引用规则

1. 报告以第一阶段已深入核对的自有活跃项目为主：`nda-reviewer`、`nda-lingdt`、`news-director-agent-v2`、`law-auto-gen`、`law-repay-collection`、`law-official-site`、`news-agent-promptfoo`、`law-doc-process`、`law-court-bot`、`court-cn-extension`、`address-normalize-faas`、`corp-info-faas`、`boss-zhipin-skill`。
2. `/Users/mason/codebase/NexTech` 下其余自有小项目只在发现可复用实践或明显风险时抽样列入；`langfuse`、`opencode`、`llama_index`、`openclaw` 等第三方 clone 只作为外部方法论参考，不计入团队既有实践覆盖矩阵。
3. 文件证据统一使用 `<NexTech根>/<项目>/<相对路径>` 占位写法，不写入本机绝对路径；报告发布到共享 OpenViking 时，个人空间 `viking://user/default/...` URI 对团队成员不可见，因此只在“调研底稿/本机证据”说明中概括为“OpenViking 个人项目记忆”，不把个人 URI 当作共享报告的权威引用。共享资源 URI（`viking://resources/...`）可以保留。
4. 证据等级：A=当前仓库文件可直接核验；B=OpenViking 历史记录中有提交、命令或验收结果；C=记忆推断或当前未复核。C 级条目必须显式标注“待核实”，不得写成已落地事实。
5. 批次 1 写作时必须逐项打开报告引用的 workflow、`pyproject.toml`、`package.json`、部署脚本等文件复核；OpenViking 记录用于解释背景和演变，不能替代当前文件证据。

报告结构：

1. **摘要与优先级**：P0 失实条款、P1 可执行机制缺口、P2 结构优化。
2. **调研范围与证据等级**：
   - A：本地仓库当前可执行文件（workflow、`pyproject.toml`、`package.json`、脚本、部署文件）；
   - B：OpenViking 中带提交、命令或验收结果的历史记录；
   - C：无直接文件证据的推断，明确标为待核实。
3. **项目形态分类**：
   - FastAPI + Celery + PostgreSQL 业务系统；
   - Next.js 14 + AntD 5 管理端；
   - Astro 静态官网；
   - Cloudflare Worker / 飞书 FaaS 字段捷径；
   - Chrome/浏览器扩展与本地工具；
   - Python/Rust 本地数据工具；
   - 评测/Promptfoo 项目。
4. **工程机制覆盖矩阵**：

| 主题域 | 历史项目证据（脱敏路径） | 现有规范位置 | 覆盖状态 | 冲突/缺口 | 建议动作 | 优先级 | 落点 |
|---|---|---|---|---|---|---|---|

主题域至少包含：分支与提交、PR 评审、lint/format/typecheck、pre-commit、CI、测试、契约、依赖与供应链、密钥扫描、本地环境、数据库迁移、容器构建、部署、回滚、备份恢复、观测与验收。

5. **真实项目实践提炼**：每项只保留可复用结论、来源项目和适用条件，不复制大段业务代码。
6. **风险清单**：区分“规范失真风险”“工程能力缺口”“需独立处理的安全应急”。
7. **后续模板包蓝图**：文件路径、来源项目、前置条件、验收方式和建议批次。
8. **待用户决策项**：无法由调研单独决定的流程偏好，例如个人项目是否强制 PR、是否启用 Dependabot、是否要求覆盖率硬门槛。

报告中引用本地项目时使用项目名与相对路径，不记录秘密值；引用 OpenViking 时附 `viking://` URI。

### 4.2 P0 规范勘误范围

#### A. `resources/shared-engineering/03-fullstack-conventions.md`

重构为 NexTech 真实栈口径：

1. **Python（基线 3.11，新项目可 3.12）**
   - FastAPI、SQLAlchemy 2、Pydantic v2、Alembic、Celery/Redis；
   - uv 作为新项目和已采用 uv 项目的默认依赖工具；存量项目以各自 `pyproject.toml`/lockfile 为准，不做无评审迁移；
   - Ruff 为推荐 lint/formatter，存量项目可先增量清理，不要求一次性修复全部历史告警。
2. **Next.js 14 App Router + Ant Design 5**
   - TypeScript strict、App Router、服务端/客户端边界、AntD 5；
   - `tsc --noEmit`/`next build` 是最低类型门禁，ESLint/Prettier/Vitest 按项目成熟度逐步接入；
   - 不把未使用的 Redux Toolkit、Axios 或 Vite 写成强制项。
3. **Astro static + Tailwind v4**
   - `astro check`、content collections/Zod、构建期环境变量、Cloudflare Pages 部署注意事项。
4. **Cloudflare Worker / 飞书 FaaS**
   - Worker 与 FaaS 适配层分离、Vitest、`wrangler` secret、法律页/隐私页和生产域名冒烟。
5. **外部技术栈附录**
   - 现有 Java/Spring、NestJS/Express/Fastify、Redux Toolkit 内容若仍有参考价值，移到“外部/非当前主栈参考”小节；不得作为 NexTech 项目强制要求。

#### B. `resources/shared-engineering/01-api-and-naming.md`

- 去掉或降级 Java 命名要求，保留跨语言通用命名和 Python/TypeScript 规则。
- 明确 HTTP 200 + `{code,message,data,requestId}` 包装体的适用范围：适用于明确要求统一业务响应协议的产品/网关；既有纯 REST 项目不强制进行破坏性改造，新增接口或新版本 API 再按架构决策执行。
- 保留错误码、幂等、OpenAPI、请求 ID 等不依赖包装体的通用要求。

#### C. `resources/shared-engineering/06-git-ci-and-release.md`

- 将“React 静态资源/滚动多副本”改写为三类真实发布形态：
  1. GHCR + 单机 Docker Compose + 一次性 migrate 服务；
  2. Cloudflare Pages/Worker + Wrangler；
  3. 飞书 FaaS / Chrome 扩展 / 本地工具包等制品发布。
- 把悬空的 `pg-migration-review` 引用替换为**本文件内联的最小迁移检查清单**（迁移可在空库执行、升级/回滚路径、锁超时、并发索引、部分唯一索引、备份与不可逆操作标注），不得引用本方案批次 4 之后才可能创建的文件或 skill。后续若新增独立迁移规范，再由单独提交替换为正式链接。
- PR 门禁改为分级：最小门禁、标准门禁、强门禁，避免所有存量项目被一刀切。
- 补充个人/小团队现实：主干保护、短分支、本地验证、推送/部署授权和可选 PR 评审。

#### D. `skills/team/python-dev-standards/SKILL.md`

批次 2 对该 skill 做**一致性对齐**，不仅修改版本号：

- Python 版本改为“以项目 `requires-python` 为准；团队基线 3.11，新项目可使用 3.12”；现代类型语法按项目版本说明（`str | None` 等在 3.11 可用，标题不得误写成强制 3.12+）。
- uv 改为“新项目默认；已有 pip/requirements 或其他流程的存量项目先遵循项目 AGENTS.md，迁移需单独确认”。
- 自检命令增加前置判断：若项目尚未配置 Ruff，应先建议最小配置或使用 `uvx ruff check`，不能假设 `uv run ruff` 已存在。
- API/HTTP 包装体条款与修订后的 `01` 保持同一适用范围：统一包装体仅在明确采用该协议的产品/网关强制；纯 REST 存量项目不做破坏性改造。
- 数据库迁移章节改为内联最小检查清单或引用当时已存在的规范文件，不再引用不存在的 `pg-migration-review` skill。
- description 中“Python 3.12+”同步调整，避免技能检索和实际规范冲突。

#### E. `resources/shared-engineering/02-postgresql-18-spec.md`

- 增加适用范围：PostgreSQL 18 条款适用于 PG 生产/开发库；SQLite(WAL) 轻量项目只适用通用命名、参数化、审计字段等可迁移原则，identity、部分唯一索引、`CONCURRENTLY`、`NOT VALID` 等 PG 专有语法不强制。
- 说明 Alembic 双后端兼容策略：迁移需按方言分支或避免在 SQLite 上执行 PG 专有 DDL。

#### F. 索引与元信息

- `resources/shared-engineering/README.md` 索引固定在批次 1 创建，避免批次 1/2 重复修改同一文件；内容包括：
  - 6 篇规范 + 评估报告的导航；
  - 按项目形态选择规范的决策表；
  - 标注版本/评估日期、适用范围和“以项目 AGENTS.md/可执行配置为最高现场依据”。
- 批次 2 只在必要时更新索引中受勘误影响的摘要描述。
- 给现有规范补统一的状态头（适用范围、最近核对日期、来源），但不虚构负责人或生效日期；状态头可随批次 2 各文件修订一并更新。

### 4.3 P1/P2 模板包蓝图（本阶段只写蓝图，不创建全部文件）

后续模板包优先放在 `resources/engineering/`，与 `resources/shared-engineering/` 的红线规范分层：前者放可复制模板、命令和 runbook，后者放团队长期规范。迁移专题最终路径在实施到该批次时二选一：`resources/engineering/database-migrations.md`（推荐）或 `resources/shared-engineering/08-database-migrations.md`；在文件真实创建前，现有规范只能内联检查清单，不能提前引用编号。

建议后续新增结构：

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
    github/
      workflows/
        ci-python.yml
        ci-next.yml
        ci-astro.yml
        ci-worker.yml
        build-ghcr.yml
        prompt-eval.yml
      PULL_REQUEST_TEMPLATE.md
      ISSUE_TEMPLATE/
        bug_report.md
        feature_request.md
      dependabot.yml
      codeowners.example
    python/
      ruff-pyproject.toml
    web/
      eslint.flat.config.mjs
      prettier.json
      tsconfig.strict.json
    make/
      Makefile.python-fullstack.example
    env/
      env.example.template
```

模板必须满足：

- 以真实项目中已运行的配置为来源，文件头注明来源项目和脱敏/泛化点；
- 占位符统一使用 `<...>` 或 `example`，不得包含真实域名以外的敏感信息（公开文档域名可保留）；
- 每个模板配“适用项目、复制位置、必填变量、本地验证命令、CI 验证方式、回滚/移除方法”；
- 不直接覆盖业务项目现有配置，先以参考模板进入 `nextech-dev-kit`，再由项目级任务试点。

## 5. 方案比较

### 方案 A：只做差距评估报告

- 做法：只产出矩阵和建议，不修订现有规范。
- 优点：最快、变更最小，适合先形成共识。
- 缺点：已确认的失实条款仍会继续误导 Agent 和后续项目，lint/CI 落地路径不明确。
- 不推荐作为最终选择；其报告内容被方案 B 包含。

### 方案 B：报告 + P0 勘误设计/蓝图（已选择）

- 做法：先产出证据型报告，同时修订事实性错误和适用范围；P1 模板只给蓝图和优先级，批准后分批实施。
- 优点：先纠正错误口径，再建设可执行机制；每批可独立评审、验证和回滚；符合“方案确认后再实施”的团队流程。
- 缺点：需要用户两次确认（设计批准、实施计划批准），短期不会立刻得到全部 workflow 模板。
- 推荐并已被用户选择。

### 方案 C：一次性完整工程化模板包

- 做法：报告、规范修订、全部 workflow、pre-commit、PR 模板、Dependabot、runbook 一次做完。
- 优点：交付物看起来完整，新项目可直接复制。
- 缺点：跨 Python/Next/Astro/Worker/扩展多种形态，单次 diff 过大；缺少试点验证，容易产生无人使用的模板；也会越过当前“先设计批准”的范围。
- 不推荐现在执行；其内容拆入后续批次。

## 6. 实施批次（设计批准并生成实施计划后执行）

1. **批次 1：评估报告与索引**
   - 逐项复核报告引用的当前文件证据（workflow、`pyproject.toml`、`package.json`、部署脚本等），C 级证据显式标注；
   - 新增报告 `docs/engineering-practices/2026-12-30-gap-assessment.md`；
   - 新增 `resources/shared-engineering/README.md` 索引和项目形态决策表，并链接到上述 docs 报告；
   - 校验 Markdown 链接、`git diff --check`。
2. **批次 2：P0 规范勘误**
   - 修订 `01`、`02`、`03`、`06` 和 Python skill（含 skill 内与新口径冲突的 HTTP 包装体、版本/类型语法一致性）；
   - 运行 `pnpm validate`，必要时运行 `pnpm test`；
   - 检查不再存在指向不存在 skill/文件的悬空引用；
   - 单独提交，避免与报告或模板混合。
   - 本批次“完成”的 Git 边界是提交到当前分支；`pnpm sync:local`、`pnpm sync:team`、`pnpm sync:resources` 只做 dry-run 或在用户明确授权后执行，不在提交后自动发布。
3. **批次 3：lint/typecheck/PR 最小模板**
   - Ruff、前端 ESLint/Prettier/tsconfig 示例；
   - PR 模板和最小 CI workflow 蓝图转实际模板；
   - 先在一个试点项目验证，再标记为推荐。
4. **批次 4：CI、迁移、依赖与密钥**
   - Python/Next/Astro/Worker workflow；
   - Alembic/PostgreSQL service、Dependabot、密钥扫描和 `.env.example` 规范。
5. **批次 5：发布回滚与本地开发**
   - GHCR/Compose、Cloudflare、FaaS/扩展发布 runbook；
   - Makefile/compose/健康检查/备份恢复说明。

每个批次应独立提交；提交信息使用 Conventional Commits 中文描述。是否 push、发布 OpenViking 或同步团队 skill，由用户在对应批次完成后明确授权。

## 7. 验证方式

设计文档本身不涉及代码行为，实施时按批次验证：

- `pnpm validate`：校验 skill frontmatter 与 skill 结构；
- `pnpm test`：确认资源同步脚本行为未受影响；
- `git diff --check`：检查空白和冲突标记；
- Markdown 链接与引用路径检查：确认不再引用不存在的 `pg-migration-review`；
- 模板语法检查：workflow YAML 可解析，Python/JS 示例可通过对应语法检查；
- 试点项目验证：模板复制到一个真实或新建样例项目后，至少运行对应 lint/typecheck/test/CI 命令；
- OpenViking 发布前先 dry-run `pnpm sync:resources`，确认新增/更新/跳过计划，避免重复导入既有资源根。

## 8. 风险与处理

1. **规范与项目现场冲突**：以项目 `AGENTS.md`、可执行配置和用户当次指令为准；共享规范提供默认值和新建设项目基线。
2. **存量项目无法一次达到强门禁**：采用基线/棘轮/增量清理策略，允许记录历史问题和例外。
3. **模板过于理想化**：每个模板必须标注来源项目和已验证命令；没有实际验证的内容标记为“建议/待试点”。
4. **OpenViking 重复导入风险**：现有远端资源可能是资源根 + 语义化子节点；发布前核对同步状态和 dry-run，不直接全量 apply。
5. **安全敏感信息**：报告与模板只记录文件位置和风险类型，不复制秘密值；真实凭据泄露应急在对应业务仓库单独授权处理。
6. **范围蔓延**：业务代码修复、历史 Git 清理、Dependabot 启用和分支保护配置均不属于本设计的自动实施范围。

## 9. 已确认决策与遗留事项

### 已确认

1. 分支基线：继续在当前 `feat/resources-openviking-sync` 分支追加提交。
2. 报告路径：`docs/engineering-practices/2026-12-30-gap-assessment.md`，仅 Git 评审，不随 `resources/` 发布。
3. 旧栈内容：移动到 `03-fullstack-conventions.md` 文末“外部/非当前主栈参考”小节，保留但明确非 NexTech 强制栈。
4. PR 强度：按项目协作/生产属性分级，不要求所有个人工具强制 PR。
5. 模板试点：后续优先 Python 后端 + Next.js 管理端全栈。

### 遗留事项

1. `law-court-bot` 真实凭据轮换与 Git 历史清理属于独立安全应急，不在本设计自动实施范围；本报告仅记录风险类型与文件位置，不记录秘密值。是否另开任务处理，由用户后续明确授权。
2. 批次 3 之后的具体 workflow 模板参数（项目名、工作目录、Postgres 端口、覆盖率阈值）需在试点项目计划中基于可执行配置确定，不在本设计中猜定。

## 10. 批准后的下一步

用户批准本设计后，按 superpowers 流程进入实施计划编写（`writing-plans`），把批次 1 和批次 2 拆成明确文件、任务、验证命令和提交边界；计划再次经用户确认后才修改现有规范。
