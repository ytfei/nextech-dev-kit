# 工程实践差距评估批次 1/2 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 基于 NexTech 历史项目真实证据，产出工程实践差距报告，并完成共享规范与 Python skill 的 P0 事实性勘误。

**Architecture:** 先固定证据和报告，再新增 `shared-engineering/README.md` 索引；随后按文件边界修订 `01`、`02`、`03`、`06` 与 Python skill。报告放 `docs/engineering-practices/`，不进入 `resources/` 发布；所有改动在当前 `feat/resources-openviking-sync` 分支按任务独立提交，不 push、不同步 OpenViking。

**Tech Stack:** Markdown 规范文档、OpenCode/OpenViking 只读调研、pnpm 脚本、`ov skills validate`、Shell 校验。

**Spec:** `docs/superpowers/specs/2026-12-30-engineering-practices-gap-assessment-design.md`

## Global Constraints

- 当前分支必须是 `feat/resources-openviking-sync`；不得从 `main` 新切分支。
- 本计划只覆盖设计中的批次 1/2：差距报告、共享规范索引、P0 规范勘误和 Python skill 一致性对齐；不创建 GitHub workflow、pre-commit、PR 模板、Dependabot 或 runbook 模板。
- 报告路径固定为 `docs/engineering-practices/2026-12-30-gap-assessment.md`。
- 索引路径固定为 `resources/shared-engineering/README.md`。
- 不修改 `resources/shared-engineering/04-microservice-and-async.md` 与 `05-security-and-logging.md`，除非最终链接检查证明存在必须修复的失效引用；如有，单独说明。
- 不记录、复述或搬运任何密钥、Token、真实口令、Cookie、HAR 内容、临时签名 URL 或客户数据；只记录风险类型、项目名和文件位置。
- 本机路径在报告中统一写成 `<NexTech根>/<项目>/...`；个人 OpenViking URI（`viking://user/default/...`）不作为团队共享报告引用。
- 证据等级必须标注：A=当前仓库文件直接核验；B=OpenViking 历史记录；C=推断或未复核。C 级内容必须写“待核实”。
- 不引用不存在的 `pg-migration-review` skill，也不提前引用批次 4 之后才可能创建的迁移文档；迁移检查清单直接内联到 `06`。
- 不执行 `pnpm sync:local`、`pnpm sync:team`、`pnpm sync:resources:apply`、`git push`，除非用户在本计划执行期间另行明确授权。
- 每个任务结束时工作区应干净；最终只保留本计划规定的本地提交。

## Review Focus

1. **证据失真：** 报告把历史记忆或第三方 clone 当成当前团队实践。处理：每个关键结论必须能追溯到当前自有项目文件（A）或明确标为 B/C；第三方 clone 只进入“外部参考”。
2. **秘密泄漏：** 报告引用 `law-court-bot`、`law-repay-collection`、`law-doc-process` 风险时可能复制秘密或签名 URL。处理：只写项目、文件路径和风险类型，不抄录值；提交前用秘密模式扫描 diff。
3. **破坏性规范口径：** 把 HTTP 200 包装体、Python 3.12/uv、PR 强制等写成所有存量项目的立即整改要求。处理：全部改为适用范围、基线、例外和分级门禁。
4. **新悬空引用：** 修订后仍引用不存在的 skill、迁移文档或错误相对链接。处理：全文搜索 `pg-migration-review`、未来文件路径，并运行 Markdown 本地链接检查。
5. **索引与报告不一致：** README 声称报告位于 `resources/` 或使用错误相对路径。处理：从 `resources/shared-engineering/README.md` 链接到 `../../docs/engineering-practices/2026-12-30-gap-assessment.md` 并检查文件存在。

---

## File Structure

- Create: `docs/engineering-practices/2026-12-30-gap-assessment.md`
  - 职责：保存证据型差距评估、覆盖矩阵、风险优先级和后续模板蓝图。
- Create: `resources/shared-engineering/README.md`
  - 职责：作为 6 篇共享规范、差距报告和项目形态选择的索引页。
- Modify: `resources/shared-engineering/01-api-and-naming.md`
  - 职责：修正 HTTP 包装体适用范围，移除 Java 强制命名口径。
- Modify: `resources/shared-engineering/02-postgresql-18-spec.md`
  - 职责：补充 PostgreSQL/SQLite 适用边界。
- Modify: `resources/shared-engineering/03-fullstack-conventions.md`
  - 职责：改写为 NexTech 真实主栈，把旧栈内容移到文末外部参考。
- Modify: `resources/shared-engineering/06-git-ci-and-release.md`
  - 职责：改为分级 PR/CI 门禁、真实发布形态、内联迁移检查清单和发布/回滚基线。
- Modify: `skills/team/python-dev-standards/SKILL.md`
  - 职责：对齐 Python 版本、uv 适用范围、Ruff 前置条件、HTTP 包装体范围和迁移引用。
- Create: `docs/superpowers/plans/2026-12-30-engineering-practices-gap-assessment-batch1-2.md`
  - 职责：本实施计划。

---

### Task 1: 固定证据清单与取证边界

**Files:**
- No repository file created.
- Read-only evidence sources under `/Users/mason/codebase/NexTech/`.
- Read: `docs/superpowers/specs/2026-12-30-engineering-practices-gap-assessment-design.md`.

**Interfaces:**
- Produces: Task 2 报告可直接使用的证据表，每行包含 `项目`、`证据位置（脱敏占位路径）`、`证据等级`、`可引用结论`、`不可写入内容`。

- [ ] **Step 1: 确认分支和工作区**

Run:

```bash
git branch --show-current && git status --short
```

Expected: 输出分支 `feat/resources-openviking-sync`；计划文件已作为独立 docs 提交，工作区无待处理改动。

- [ ] **Step 2: 逐项复核以下 A 级证据文件**

必须打开并核对：

```text
<NexTech根>/nda-reviewer/.github/workflows/ci.yml
<NexTech根>/nda-reviewer/apps/api/pyproject.toml
<NexTech根>/nda-reviewer/apps/web/package.json
<NexTech根>/law-auto-gen/.github/workflows/build-images.yml
<NexTech根>/law-auto-gen/backend/pyproject.toml
<NexTech根>/law-repay-collection/.github/workflows/build-images.yml
<NexTech根>/law-repay-collection/deploy/deploy.sh
<NexTech根>/law-official-site/.github/workflows/deploy.yml
<NexTech根>/law-official-site/package.json
<NexTech根>/news-agent-promptfoo/.github/workflows/prompt-eval.yml
<NexTech根>/law-doc-process/data-extractor/pyproject.toml
<NexTech根>/court-cn-extension/package.json
<NexTech根>/law-court-bot/pyproject.toml
```

若某个路径在当前机器不存在，不得删除该项目结论；将对应结论降级为 C 级并写“当前路径待核实”。

- [ ] **Step 3: 形成报告证据边界**

在执行笔记或报告草稿中固定以下分类：

1. A 级：上述当前文件能直接证明的 workflow、脚本、依赖和命令。
2. B 级：OpenViking 历史记忆能证明但当前文件未复核的发布演变、事故背景和用户偏好。
3. C 级：没有当前文件或可靠记录支持的覆盖率、branch protection、PR 历史、备份恢复演练等。

Expected: 每个关键结论都有等级；第三方 clone 不进入团队实践矩阵。

---

### Task 2: 撰写差距评估报告

**Files:**
- Create: `docs/engineering-practices/2026-12-30-gap-assessment.md`

**Interfaces:**
- Consumes: Task 1 的证据表。
- Produces: `resources/shared-engineering/README.md` 将链接的唯一报告路径：`docs/engineering-practices/2026-12-30-gap-assessment.md`。

- [ ] **Step 1: 创建报告文件和固定元信息**

文件开头必须包含：

```markdown
# 2026-12-30 共享工程规范与历史项目工程实践差距评估

> 状态：批次 1 评估稿（供团队评审）
> 评估日期：2026-12-30
> 证据口径：A=当前仓库文件可直接核验；B=OpenViking 历史记录；C=推断或待核实。
> 适用范围：NexTech 自有项目；第三方 clone 仅作外部参考。
> 保密要求：本报告不记录密钥、Token、真实口令、Cookie、HAR 或临时签名 URL。
```

- [ ] **Step 2: 写“执行摘要”和 P0 结论**

摘要必须明确：

- 现有 6 篇规范在 API、DB、安全、异步、发布原则上有基础，但可执行工程机制不足；
- 最优先问题是规范与真实栈错位、悬空 `pg-migration-review` 引用、缺少 lint/CI/PR/密钥自动化模板；
- 安全风险只概述为：`law-court-bot` 存在硬编码凭据 fallback、`law-repay-collection` 存在默认弱管理员口令、`law-doc-process` 样本含短期签名 URL；不得写出任何秘密值。

- [ ] **Step 3: 写“调研范围与证据来源”**

包含项目分类表，至少覆盖：FastAPI/Celery 业务系统、Next.js/AntD 管理端、Astro 官网、Cloudflare Worker/飞书 FaaS、浏览器扩展/本地工具、Promptfoo/评测项目。

每个项目使用 `<NexTech根>/<项目>/...` 路径格式；不得出现 `/Users/mason/...`。

- [ ] **Step 4: 写覆盖矩阵**

矩阵表头固定为：

```markdown
| 主题域 | 历史项目证据（脱敏路径） | 现有规范位置 | 覆盖状态 | 冲突/缺口 | 建议动作 | 优先级 | 后续落点 |
|---|---|---|---|---|---|---|---|
```

主题域至少包含：

1. 分支与提交；
2. PR/代码评审；
3. lint/format/typecheck；
4. pre-commit/提交前检查；
5. GitHub Actions/CI；
6. 测试分层与测试数据隔离；
7. API/OpenAPI/前后端契约；
8. 依赖管理与供应链安全；
9. 密钥扫描与秘密管理；
10. 本地开发环境；
11. 数据库迁移；
12. 容器构建与制品；
13. 部署、健康检查与回滚；
14. 备份与恢复演练；
15. 观测、日志与上线验收。

每行“覆盖状态”只能使用：`已覆盖`、`部分覆盖`、`缺失`、`存在冲突`、`待核实`。

- [ ] **Step 5: 写“可提炼的内部实践”**

至少包含以下证据型结论：

- `nda-reviewer` / `nda-lingdt` / `news-director-agent-v2`：PR CI、Ruff、mypy 基线、pytest、PostgreSQL/Redis service、ESLint/Vitest/Next build、OpenAPI 契约校验；
- `law-auto-gen`：CI 中 PostgreSQL 18、`alembic upgrade head`、pytest、GHCR 多架构构建；
- `law-repay-collection`：GHCR、Compose、一次性 migrate、健康检查、回环绑定、Nginx/certbot、`IMAGE_TAG` 回滚；
- `law-official-site`：pnpm frozen、`astro check`、Astro build、Cloudflare Pages；
- `news-agent-promptfoo`：按变更选择评测 suite、定时全量、报告 artifact、通过率 gate；
- `law-doc-process`：Ruff、录制回放、契约/评测分层、hash 发布门禁。

每条注明 A/B/C 等级和适用项目形态。

- [ ] **Step 6: 写“风险与缺口优先级”**

分为：

- P0：规范事实错误、悬空引用、会误导 Agent 的强制口径；
- P1：lint/typecheck、PR 模板、CI、密钥扫描、迁移检查、发布 runbook；
- P2：依赖安全、覆盖率策略、测试金字塔、本地开发模板、备份演练。

安全风险单独成节，注明“凭据轮换与 Git 历史清理需在对应业务仓库另行授权处理”。

- [ ] **Step 7: 写“后续模板包蓝图”**

列出设计中的 `resources/engineering/` 结构，但明确这些是后续批次，不在本批创建。说明 Python + Next 全栈优先试点。

- [ ] **Step 8: 自查报告事实和保密**

Run:

```bash
grep -nE '/Users/mason|viking://user/default|159[0-9]{8}|Jhy[0-9A-Za-z]+|ALTAK|authorization=' docs/engineering-practices/2026-12-30-gap-assessment.md || true
```

Expected: 无输出。若命中，删除或改成脱敏类别描述。

- [ ] **Step 9: Commit**

```bash
git add docs/engineering-practices/2026-12-30-gap-assessment.md
git commit -m "docs(reports): 新增工程实践差距评估报告"
```

---

### Task 3: 新增共享工程规范索引 README

**Files:**
- Create: `resources/shared-engineering/README.md`

**Interfaces:**
- Consumes: Task 2 的报告文件。
- Produces: 团队阅读 `resources/shared-engineering/` 的入口和项目形态决策表。

- [ ] **Step 1: 创建 README 头部和范围说明**

文件开头使用：

```markdown
# 共享工程规范索引

> 适用范围：NexTech 团队跨项目通用工程规范。项目级 `AGENTS.md`、可执行配置和用户当次明确要求优先于本目录的默认规范。
> 最近核对：2026-12-30
```

- [ ] **Step 2: 写规范导航表**

表格列固定为：`文件`、`主题`、`主要适用场景`、`状态`。

必须列出 `01`–`06`，并链接：

```markdown
[2026-12-30 工程实践差距评估](../../docs/engineering-practices/2026-12-30-gap-assessment.md)
```

报告状态写为“评估参考，不作为现行强制红线”。

- [ ] **Step 3: 写项目形态决策表**

至少包含：

| 项目形态 | 优先阅读 | 典型最低验证 |
|---|---|---|
| FastAPI + SQLAlchemy + Alembic + Celery | `01`、`02`、`04`、`05`、`06` + Python skill | Ruff/类型检查（如项目已配置）、pytest、迁移空库验证 |
| Next.js 14 + AntD 5 | `01`、`03`、`05`、`06` | `tsc --noEmit`/`next build`，有 ESLint/Vitest 时一并运行 |
| Astro 静态官网 | `03`、`05`、`06` | `astro check`、`pnpm build` |
| Cloudflare Worker / 飞书 FaaS | `03`、`05`、`06` | 类型检查、Vitest、部署后域名/健康冒烟 |
| Chrome 扩展/本地工具 | `03`、`05`、`06` | 类型检查、单元/回归测试、构建和制品校验 |
| SQLite 轻量项目 | `01`、`03`、`05` | 适用通用原则；PG 专有 DDL 不强制 |

- [ ] **Step 4: 检查相对链接目标存在**

Run:

```bash
test -f resources/shared-engineering/README.md && test -f docs/engineering-practices/2026-12-30-gap-assessment.md
```

Expected: exit 0，无输出。

- [ ] **Step 5: Commit**

```bash
git add resources/shared-engineering/README.md
git commit -m "docs(resources): 新增共享工程规范索引"
```

---

### Task 4: 修订 API 命名与 PostgreSQL/SQLite 适用边界

**Files:**
- Modify: `resources/shared-engineering/01-api-and-naming.md`
- Modify: `resources/shared-engineering/02-postgresql-18-spec.md`

**Interfaces:**
- Produces: 后续 `06` 与 Python skill 对齐时引用的 HTTP 包装体适用口径。

- [ ] **Step 1: 修订 `01` 的 HTTP 包装体强制范围**

把开头“所有业务接口统一返回 HTTP 200……”改为以下口径（保留 JSON 示例和错误码）：

- 本规范适用于明确采用统一业务响应协议的 NexTech 产品、网关和新建 API 版本；
- 既有纯 REST 服务（含部分 FastAPI 项目）可保持状态码 + 资源体风格，不做破坏性改造；
- 同一服务/同一 API 版本内必须统一，不得逐接口混用；
- 无论采用哪种风格，requestId、错误码语义、OpenAPI 和敏感错误信息禁止透出仍适用。

- [ ] **Step 2: 移除 `01` 中的 Java 专属强制命名**

将命名红线改为：

- Python 变量/函数/模块、数据库表名字段：`snake_case`；
- TypeScript 接口/类型/React 组件：`PascalCase`；
- JSON 字段、TypeScript 变量/方法：`camelCase`，若某既有 Python API 已固定 `snake_case` JSON，以该 API 契约为准；
- 环境变量与常量：`UPPER_SNAKE_CASE`。

删除“Java 类名”和“Java/TS 变量与方法”这类把外部栈作为团队强制要求的表述。

- [ ] **Step 3: 给 `02` 增加适用范围**

在标题下新增“适用范围”：

- PostgreSQL 18 与生产 PG 项目适用 identity、TIMESTAMPTZ、部分唯一索引、`CONCURRENTLY`、`NOT VALID`、`lock_timeout` 等 PG 能力；
- SQLite(WAL) 轻量项目适用参数化、审计字段、金额精度、命名和逻辑删除意图，但不强制 PG 专有语法；
- 使用 Alembic 同时支持 SQLite/PG 时，PG 专有 DDL 必须按方言分支或仅在 PG 迁移路径执行。

- [ ] **Step 4: 验证关键旧表述已消失或已限定**

Run:

```bash
grep -nE 'Java|所有业务接口统一返回 \*\*HTTP 200' resources/shared-engineering/01-api-and-naming.md || true
grep -n 'SQLite' resources/shared-engineering/02-postgresql-18-spec.md
```

Expected: 第一条无未限定的 Java/强制 HTTP 200 表述（允许在外部参考或适用范围说明中出现必要字样）；第二条输出 SQLite 适用范围。

- [ ] **Step 5: Commit**

```bash
git add resources/shared-engineering/01-api-and-naming.md resources/shared-engineering/02-postgresql-18-spec.md
git commit -m "docs(resources): 修正 API 协议与数据库适用范围"
```

---

### Task 5: 将全栈规范改写为 NexTech 真实技术栈

**Files:**
- Modify: `resources/shared-engineering/03-fullstack-conventions.md`

**Interfaces:**
- Consumes: 设计第 4.2-A 节和 Task 2 报告中的项目形态证据。
- Produces: Python skill 与 README 决策表一致的栈分类。

- [ ] **Step 1: 重写正文主结构**

文件正文必须按以下顺序组织：

1. Python（团队基线 3.11，新项目可 3.12）：FastAPI、SQLAlchemy 2、Pydantic v2、Alembic、Celery/Redis、uv 适用范围、Ruff/pytest；
2. Next.js 14 App Router + Ant Design 5：TypeScript strict、服务端/客户端边界、`tsc --noEmit`、`next build`、ESLint/Prettier/Vitest 按项目成熟度接入；
3. Astro static + Tailwind v4：`astro check`、Content Collections/Zod、构建期环境变量、Cloudflare Pages；
4. Cloudflare Worker / 飞书 FaaS：Worker 与 FaaS 适配层分离、Vitest、Wrangler secret、生产域名/法律页冒烟；
5. 本地工具/浏览器扩展：类型检查、单元/回归测试、构建和制品 SHA-256 校验（适用于需要外发 ZIP 的项目）。

- [ ] **Step 2: 保留仍通用的工程红线**

从旧文中保留并迁移以下要求到对应真实栈小节：

- 外部输入/输出校验、禁止 ORM Entity 直接作为 API 响应；
- 异步服务禁止阻塞 I/O 和无超时外部调用；
- TypeScript strict、未知结构用 `unknown` + 运行时校验；
- 统一错误处理、Loading/Empty/Error/Success 四态；
- 请求层和错误提示不得在页面散落重复实现，但不得强制 Redux Toolkit/Axios。

- [ ] **Step 3: 把旧 Java/Node 内容移到文末附录**

在文件末尾新增：

```markdown
## 附：外部/非当前主栈参考

以下内容来自更早的通用后端规范，不是 NexTech 当前项目的强制技术栈；仅在未来引入对应技术时参考。
```

将 Java Spring Boot/MyBatis-Plus、Node 24/NestJS/Express/Fastify、Vite + AntD + Redux Toolkit 旧正文移动到该附录；不得删除其中仍有价值的通用原则，但必须明确“非当前主栈”。

- [ ] **Step 4: 验证主栈和附录边界**

Run:

```bash
grep -nE '^## ' resources/shared-engineering/03-fullstack-conventions.md
```

Expected: 前五个二级标题对应真实栈/通用要求；文末存在“外部/非当前主栈参考”。`Next.js 14`、`Astro`、`Cloudflare Worker`、`Python` 均出现。

- [ ] **Step 5: Commit**

```bash
git add resources/shared-engineering/03-fullstack-conventions.md
git commit -m "docs(resources): 对齐全栈规范与真实技术栈"
```

---

### Task 6: 重写 Git CI 与发布规范的可执行口径

**Files:**
- Modify: `resources/shared-engineering/06-git-ci-and-release.md`

**Interfaces:**
- Consumes: Task 2 报告中的 CI/CD 证据；Task 4 的 API 与 DB 适用边界。
- Produces: 不再包含悬空 skill 引用的 PR/CI/发布规范。

- [ ] **Step 1: 保留并收紧分支与 Commit 规则**

保留 Conventional Commits 和分支命名；补充：

- 协作项目和生产部署项目默认通过短分支 + PR 合并；
- 个人本地工具或无协作项目可直接在主干提交，但提交前必须运行项目已配置的最小验证；
- 不要求所有个人项目立即配置 GitHub branch protection。

- [ ] **Step 2: 把 PR 门禁改为三级**

写入：

1. 最小门禁：空白检查、项目已有 typecheck/build、受影响测试；
2. 标准门禁：lint/format/typecheck/test、OpenAPI/契约检查、`.env.example` 同步、迁移空库验证；
3. 强门禁：覆盖率/安全扫描/评测 gate/多架构镜像构建，按项目风险启用。

明确存量项目可使用基线或增量清理，不要求一次性修复全部历史 lint 告警。

- [ ] **Step 3: 内联数据库迁移检查清单**

删除 `pg-migration-review` 引用，替换为以下清单：

- 迁移可在干净数据库执行 `alembic upgrade head`；
- 已评估 `downgrade` 或明确标注不可逆；
- 生产 PG DDL 设置 `lock_timeout`，索引使用 `CREATE INDEX CONCURRENTLY`，约束使用 `NOT VALID` + `VALIDATE CONSTRAINT`；
- 逻辑删除唯一约束使用部分唯一索引；
- 数据回填与重 DDL 分离；
- 不可逆操作前完成备份或导出；
- CI 中使用 PostgreSQL service container 验证空库迁移。

- [ ] **Step 4: 改写发布形态**

把“React 静态资源/滚动多副本”改为三类：

1. GHCR + Docker Compose：一次性 migrate 服务、healthcheck、回环端口、Nginx/TLS、`IMAGE_TAG=<short-sha>` 回滚；
2. Cloudflare Pages/Worker：`pnpm install --frozen-lockfile`、check/build、Wrangler secret、deployment 回滚、生产域名冒烟；
3. 飞书 FaaS/浏览器扩展/本地制品：测试、构建、ZIP/版本号/SHA-256、手动上传或发布后的安装/协议页/版本验证。

保留扩展-收缩原则，但说明单机 Compose 项目应通过兼容 DDL、迁移服务、健康检查和镜像 tag 回滚降低风险，不假设多副本滚动发布。

- [ ] **Step 5: 补充回滚和备份底线**

写入：

- 发布前记录当前镜像 tag/deployment/制品版本和回滚命令；
- 代码回滚不得自动回滚不可逆数据库迁移；
- 生产 PG 至少配置 `pg_dump` 或云快照；备份恢复需定期演练，未演练时标注“备份可用但恢复未验证”；
- 发布后检查 health、核心接口、错误日志和关键业务结果。

- [ ] **Step 6: 验证无悬空引用和旧理想化表述**

Run:

```bash
grep -n 'pg-migration-review' resources/shared-engineering/06-git-ci-and-release.md skills/team/python-dev-standards/SKILL.md || true
grep -nE '滚动发布新版本服务|React 静态资源' resources/shared-engineering/06-git-ci-and-release.md || true
```

Expected: 第一条无输出；第二条只允许在说明旧表述已被替代时出现，或无输出。

- [ ] **Step 7: Commit**

```bash
git add resources/shared-engineering/06-git-ci-and-release.md
git commit -m "docs(resources): 细化分级门禁与发布回滚要求"
```

---

### Task 7: 对齐 Python 研发 skill

**Files:**
- Modify: `skills/team/python-dev-standards/SKILL.md`

**Interfaces:**
- Consumes: Task 4 的 HTTP 协议口径、Task 6 的迁移清单。
- Produces: 可被 Agent 加载且不与共享规范矛盾的 Python skill。

- [ ] **Step 1: 修改 frontmatter description**

把 description 中“Python 3.12+”改为“Python 3.11+（以项目 `requires-python` 为准，新项目可使用 3.12）”；保持 1–1024 字符和原有触发场景。

- [ ] **Step 2: 修订版本、类型语法和 uv 条款**

将“强制使用 Python 3.12+ 原生类型语法”改为：

- 以项目 `requires-python` 为最高依据；
- 团队基线 Python 3.11；
- `str | None`、`list[int]` 等现代泛型写法可在 3.11 使用；若项目声明更低版本，遵循项目配置；
- uv 是新项目和已采用 uv 项目的默认工具；存量项目若使用 requirements/其他工具，先遵循项目 AGENTS.md 和锁文件，不擅自迁移。

- [ ] **Step 3: 为 Ruff 自检增加前置判断**

把完成前自检改成条件化命令：

1. 若 `pyproject.toml` 或 `ruff.toml` 已配置 Ruff：运行 `uv run ruff check .` 和 `uv run ruff format --check .`；
2. 若项目使用 uv 但未配置 Ruff：可建议最小 Ruff 配置，或经用户同意后使用 `uvx ruff check` 做增量检查；
3. 若项目不使用 uv：使用项目现有命令，不得把 `uv run` 当作唯一入口；
4. pytest 同样以项目已有测试入口为准，但新增核心逻辑应补测试。

- [ ] **Step 4: 对齐 HTTP 包装体条款**

把“Web 接口严格遵循 HTTP 200 + 统一包装体”改为与 `01` 相同的适用范围：仅在明确采用统一响应协议的产品/网关/API 版本强制；既有纯 REST 项目保持现有契约，不做破坏性改造。保留 OpenAPI、异常处理、requestId、日志脱敏要求。

- [ ] **Step 5: 替换迁移章节中的悬空 skill 引用**

删除 `pg-migration-review`，内联 Task 6 的最小迁移检查清单要点：空库 `alembic upgrade head`、回滚/不可逆标注、`lock_timeout`、并发索引、部分唯一索引、备份。

- [ ] **Step 6: 运行 skill 结构校验**

Run:

```bash
pnpm validate
```

Expected: 所有 skill 校验通过；若失败，修复 frontmatter 或目录结构后再继续。

- [ ] **Step 7: Commit**

```bash
git add skills/team/python-dev-standards/SKILL.md
git commit -m "fix(skills): 对齐 Python 规范与项目实际口径"
```

---

### Task 8: 全量验证、最终自查和交付说明

**Files:**
- No new implementation files.

**Interfaces:**
- Consumes: Task 1–7 的全部提交。

- [ ] **Step 1: 检查空白、冲突标记和敏感模式**

Run:

```bash
git diff --check
grep -RInE '<<<<<<<|=======|>>>>>>>' docs/engineering-practices resources/shared-engineering skills/team/python-dev-standards/SKILL.md || true
grep -RInE '/Users/mason|viking://user/default|159[0-9]{8}|Jhy[0-9A-Za-z]+|ALTAK|authorization=' docs/engineering-practices resources/shared-engineering skills/team/python-dev-standards/SKILL.md || true
```

Expected: 前两条无问题；第三条无秘密/本机绝对路径/个人 URI 命中。

- [ ] **Step 2: 检查悬空引用和关键路径**

Run:

```bash
grep -RIn 'pg-migration-review' resources/shared-engineering skills/team/python-dev-standards/SKILL.md docs/engineering-practices || true
test -f docs/engineering-practices/2026-12-30-gap-assessment.md
test -f resources/shared-engineering/README.md
```

Expected: 无 `pg-migration-review` 命中；两个 `test -f` 均 exit 0。

- [ ] **Step 3: 检查 Markdown 相对链接**

Run:

```bash
python3 - <<'PY'
from pathlib import Path
import re
root = Path('.')
files = [
 Path('resources/shared-engineering/README.md'),
 Path('docs/engineering-practices/2026-12-30-gap-assessment.md'),
]
for f in files:
    text = f.read_text()
    for raw in re.findall(r'\[[^\]]+\]\(([^)]+)\)', text):
        if '://' in raw or raw.startswith('#'):
            continue
        target = (f.parent / raw.split('#', 1)[0]).resolve()
        assert target.exists(), f'{f}: broken link {raw}'
print('markdown relative links ok')
PY
```

Expected: 输出 `markdown relative links ok`。

- [ ] **Step 4: 运行仓库测试与 skill 校验**

Run:

```bash
pnpm validate
pnpm test
```

Expected: 两条命令均 exit 0。`pnpm test` 覆盖资源同步脚本行为；本计划不修改脚本，但需确认没有意外破坏。

- [ ] **Step 5: 检查提交历史和工作区**

Run:

```bash
git status --short --branch
git log --oneline -8
```

Expected: 工作区干净；提交按报告、索引、`01/02`、`03`、`06`、skill 的边界清晰排列。若计划文件本身尚未提交，单独提交：

```bash
git add docs/superpowers/plans/2026-12-30-engineering-practices-gap-assessment-batch1-2.md
git commit -m "docs(plans): 新增工程规范评估批次实施计划"
```

- [ ] **Step 6: 写最终交付说明，但不发布**

最终回复必须列出：

- 新增/修改文件；
- 每个 commit hash 和 message；
- `pnpm validate`、`pnpm test`、链接检查、敏感扫描的真实结果；
- 未执行 `git push`、`pnpm sync:local`、`pnpm sync:team`、`pnpm sync:resources:apply`；
- 后续批次 3+ 仍需另行确认，尤其是模板试点和业务仓库安全应急。
