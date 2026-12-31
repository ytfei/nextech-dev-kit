# AGENTS.md — nextech-dev-kit

本仓库是 NexTech 研发团队的**规范知识库 + skill 工具源**，不是业务应用：不放业务代码、不装依赖、没有构建/测试流水线。内容覆盖需求获取、用例设计、PRD、开发规范、测试、数据库、CI/CD、前端等全栈主题。

## 目录结构（先搞清这一层）

- `skills/team/<name>/`：**团队共用 skill**（权威源），随 Git 评审、版本化；发布到 OpenViking 团队共享根 `viking://agent/skills`。
- `skills/personal/<name>/`：**个人 skill**（权威源），同样进 Git 版本化，但发布到 OpenViking 个人空间 `viking://user/default/skills`，不对团队共享。
  - 两类 skill 在**本机发布时拍平合并**到同一个 `~/.config/opencode/skills/<name>`，OpenCode 不区分 team/personal；因此 team 与 personal 之间**不允许同名 skill**（脚本会报错中止）。
- `docs/`：供人阅读的规范正文、模板、评审材料（按主题分子目录）；`docs/reference-repos.md` 记录外部方法论参考仓库（superpowers、spec-kit）及借鉴边界，新增参考来源先登记到那里。
- `resources/`：团队共享知识库资料（开发规范、流程资料、脱敏参考文档等）的 Git 权威源；发布时 `resources/<相对路径>` 直接映射到共享资源根 `viking://resources/<相对路径>`。目录用途、命名与安全要求见 `resources/README.md`。
- `agents/<name>.md` / `commands/<name>.md`：OpenCode 自定义 agent 与 slash command 的 Git 权威源；`commands/` 下 `.md` 的 frontmatter 支持 `description`/`agent`，正文用 `$ARGUMENTS`，发布到 `~/.config/opencode/commands/`。
- `scripts/validate-skills.sh` / `scripts/sync-openviking.sh`：校验 skill、按 team/personal 分流同步到 OpenViking；`scripts/sync-resources.sh`：把 `resources/` 逐文件发布到 `viking://resources`，用本地哈希状态跳过未变化文件并支持显式 prune；`scripts/setup-dev-env.sh` / `scripts/sync-local.sh`：初始化本机环境、把 `agents/`+`commands/`+`skills/{team,personal}` 以**实体副本**发布到 `~/.config/opencode`。统一通过 `pnpm` 脚本调用（见下）。Git 是评审与变更源头，任何分发副本（`~/.config/opencode`、OpenViking）都不是源头；**改动只改 Git 源，再重新发布，不要直接改副本**。
- 本仓库用 pnpm 管理命令入口（`package.json` 为 `private`，无运行时依赖、无 node_modules）；所有脚本执行统一走 `pnpm <script>`，不要直接记裸 `bash`/`ov` 命令作为首选入口。脚本底层依赖 `opencode`、`rsync`、`npx`（Node/pnpm），`ov` CLI（OpenViking v0.5+）仅 skill 校验与 OpenViking 同步需要；未安装时对应命令不可用。

> 团队各业务项目（law-repay-collection、law-auto-gen、address-normalize-faas 等）的具体命令、架构、部署细节以各项目自己的 `AGENTS.md` 与可执行配置为准；本仓库只放跨项目通用规范，不复制项目私有细节。

## Agents（自定义子代理）

- 定义放在仓库 `agents/<name>.md`（入口文件名即 agent ID），模板等附属文件放 `agents/templates/`（非 `.md` 不会被当成 agent）。
- 现有 agent 分工：`use-story-analyst` 从访谈、行业资料、开发用例和系统事实提炼**用户故事/故事地图**，默认产出 Markdown + 自包含 HTML，解决“团队是否理解同一批客户与场景”；`case-analyst` 产出**可测试用例说明 HTML**，解决“系统与参与者如何交互、异常流和验收点是什么”。典型链路：`use-story-analyst` 形成业务共识 → `prd-workflow` 写 PRD → `case-analyst` 补系统用例。三个 primary agent 均有对应 slash command：`/use-story-analyst`、`/case-analyst`、`/dissect`（source-dissector）。
- 用户故事模板：`agents/templates/user-story-template.md`（权威可评审 Markdown 结构）与 `agents/templates/user-story-template.html`（离线展示/打印副本）；用例模板仍为 `agents/templates/use-case-template.html`。
- 本机全局生效方式是**复制发布**（不是软链）：`pnpm sync:local` 把 `agents/` 整体 rsync 到 `~/.config/opencode/agents`、`commands/` 逐文件发布到 `~/.config/opencode/commands/`（保留用户自定义命令）、把 `skills/team/*` 与 `skills/personal/*` **拍平合并**逐项复制到 `~/.config/opencode/skills/<name>`（不区分来源类别）；仓库改动后需重新 `pnpm sync:local`，并在 TUI `/reload`。早期曾用目录软链，已被 sync 脚本备份后替换为实体目录。团队成员 clone 后跑 `pnpm init:env` 完成同样的初始化。
- Markdown frontmatter 走 V2 schema：必填 `description`、`mode`（`primary` / `subagent` / `all`），`model` 用 `provider/model`；`permissions` 是 V2 有序数组，action 用 `read`/`edit`/`shell`/`webfetch`/`subagent` 等新名（旧 `write`/`bash`/`task` 已改名）。
- 排障先看日志 `~/.local/share/opencode/log/opencode.log`，搜 `agent file skipped`；frontmatter 不合法时文件会被**静默跳过**（只留 WARN）。改完 agent 定义后，已运行的 TUI 会话需 `/reload` 或重启才能在 agent 选择器/子代理列表看到；命令行验证用 `pnpm agent:run <name> "..."`（等价 `opencode --standalone run --agent <name> "..."`，参数直接追加）。
- 提交前质量门禁：规范见 `resources/shared-engineering/06-git-ci-and-release.md` §1.1，操作流程见团队 skill `commit-quality-gate` 与命令 `/precommit`；`/precommit` 随 `commands/` 发布。`pnpm init:env` 通过 `scripts/setup-global-rule.sh` 把简短全局规则写入 `$OPENCODE_CONFIG_DIR/AGENTS.md` 标记块（只维护标记块，保留其他内容）；模板位于 `resources/shared-engineering/templates/{pre-commit,lint,global}/`。

## Skill 编写硬规则

- 一个 skill 一个目录：团队 skill 放 `skills/team/<name>/SKILL.md`，个人 skill 放 `skills/personal/<name>/SKILL.md`；配套文件放同级 `references/`、`scripts/`、`assets/`。
- `name` 必须与目录名一致，正则 `^[a-z0-9]+(-[a-z0-9]+)*$`（小写、数字、单连字符），长度 1–64。
- frontmatter 必填 `name`、`description`（1–1024 字符）；`description` 要写清「做什么 + 什么场景触发」，agent 靠它决定是否加载。可选项仅 `license`、`compatibility`、`metadata`（string→string），其他字段会被忽略。
- 嵌套 skill 的入口文件名必须是大写 `SKILL.md`；目录内引用路径相对该 `SKILL.md` 所在目录。
- 写完先本地校验再提交：`pnpm validate`（遍历 `skills/team/*` 与 `skills/personal/*` 调 `ov skills validate`；单目录手动校验可用 `ov skills validate skills/team/<name>`）。
- 每个 skill 保持精简高信噪比：只写「不看就容易踩坑」的流程、约束、模板与示例；通用软件常识、长篇教程、显而易见的语言约定不进 skill，长材料拆到 `references/` 按需加载。
- 规范类文档默认采用「问题 → 现状 → 方案对比 → 推荐项 → 风险」五段式，优先用表格承载变更点与决议项。

## 常用命令（统一用 pnpm）

```bash
# 新人/新机器初始化（前提：opencode、pnpm 已装）
pnpm init:env      # 检查依赖 → ctx7 配置 → drawio-skill + brew 依赖(graphviz/draw.io) → pnpm sync:local
SKIP_CTX7=1 pnpm init:env    # 已配好 Context7 时跳过该步
SKIP_DRAWIO=1 pnpm init:env  # 跳过 drawio-skill 安装/更新及 graphviz/draw.io 依赖
pnpm setup:drawio            # 单独幂等安装/更新外部 drawio-skill（浅克隆 + rsync + brew 依赖）

# 发布到本机 OpenCode（~/.config/opencode，实体副本）
pnpm sync:local             # 复制 agents/、commands/，并把 skills/team + skills/personal 拍平复制到全局目录（交互确认替换）
pnpm sync:local -- --yes    # 跳过确认（init:env 内部使用）
pnpm sync:local -- --dry-run  # 只打印 rsync 计划，不改动
pnpm sync:local -- --prune  # 额外删除全局 skills 中仓库已不存在的条目（慎用，会动外部 skill）

# 校验与发布 skills 到 OpenViking（按 team/personal 分流，跨机器/团队）
pnpm validate         # 校验 skills/team 与 skills/personal 下全部 skill（提交前必跑）
pnpm test             # 运行仓库测试（覆盖 resources 同步、本机发布、drawio-skill 安装脚本、source-dissector 资产契约）
pnpm sync             # 干跑：先校验，再打印两类 skill 的目标计划，不写入
pnpm sync:team        # 实际发布 skills/team/* 到团队共享根 viking://agent/skills
pnpm sync:personal    # 实际发布 skills/personal/* 到个人空间 viking://user/default/skills
pnpm sync:all         # 上面两者都发布

# 发布 resources/ 共享知识库到 viking://resources
pnpm sync:resources          # 干跑：打印新增/更新/跳过/待清理计划，不写入
pnpm sync:resources:apply    # 逐文件发布/更新 resources/ 到 viking://resources
pnpm sync:resources:prune    # 发布并删除状态文件记录过、本地已删除的受管远端资源

pnpm agent:run <agent-name> "<prompt>"   # 用 standalone 服务端到端验证某个 agent
```

### 三类「发布」不要混淆

| 命令 | 目标 | 形态 | 用途 |
|---|---|---|---|
| `pnpm sync:local` | `~/.config/opencode/agents`、`.../commands`、`.../skills`（team+personal 拍平） | 本机实体副本（rsync） | 当前机器所有项目立即可用，需 `/reload` |
| `pnpm sync:team` | `viking://agent/skills` | 团队共享服务端 skill | 跨机器、跨会话与团队共享，由 agent 检索加载 |
| `pnpm sync:personal` | `viking://user/default/skills` | 个人私有服务端 skill | 仅本人跨机器/会话使用 |
| `pnpm sync:all` | 上述两个 OpenViking skills 目标 | 服务端 skill | 一次性发布两类 skills |
| `pnpm sync:resources*` | `viking://resources` | 团队共享普通资料/规范 | 发布 `resources/` 中的知识库文档，供 Agent 语义检索 |

- `sync:local` 的安全边界：agents 目录整体替换（旧目录先备份到 `~/.cache/nextech-dev-kit/backup/<时间戳>/`）；commands **逐文件**复制，**保留** `~/.config/opencode/commands/` 中非本仓库的用户自定义命令，同内容跳过、变更前备份；skills **逐项**复制，**不会删除** `browseros-neo` 等非本仓库条目，只有显式 `--prune` 才清理。team/personal 同名时脚本在复制前直接报错中止。
- `sync:resources` 的安全边界：只扫描仓库 `resources/`，逐文件映射到 `viking://resources/`；默认只新增/更新，本地删除不会自动删远端。`--prune` 仅删除 `.openviking/resource-sync-state.tsv` 记录过且本地已消失的精确 URI，不枚举清理共享根中的其他来源。资源路径不允许空白字符，避免 OpenViking URI 规范化导致状态映射漂移。
- `sync:local` **不复制根 `AGENTS.md`**：`~/.config/opencode/AGENTS.md` 是全局协作指令（含 OpenViking 规则），覆盖它会让本仓库规则泄漏到所有项目。
- `init:env` 调用 `npx -y ctx7@latest setup --opencode -y` 配置 Context7 MCP/规则；该命令幂等，认证（OAuth/key）由 ctx7 自行交互完成，脚本不接收、不硬编码任何 API key。
- `init:env` 第 3 步 `scripts/setup-drawio-skill.sh` 安装外部 skill `Agents365-ai/drawio-skill`：持久浅克隆（`--depth 1 --filter=blob:none`，规避该大仓库全量克隆断流）到 `~/.cache/nextech-dev-kit/drawio-skill-src`，再 rsync `skills/drawio-skill/` 到 `~/.config/opencode/skills/drawio-skill`；已装则 `git fetch` 更新后重新同步。该脚本同时用 Homebrew 幂等安装并校验必需依赖 `graphviz` 与 `drawio`（`brew install --cask drawio`），Homebrew 缺失或安装失败硬中止。该 skill **不**进本仓库 Git、**不**发 OpenViking（上游 MITNC-1.0 含再分发限制），且默认 `disable-model-invocation`，需按 ID 显式加载。检测到只有 opencode 副本而无浅克隆缓存时视为手工/非托管副本，脚本不覆盖、硬失败；可用 `SKIP_DRAWIO=1` 跳过（含依赖安装）。
- OpenViking 同步为**手动触发**，没有 pre-commit/CI 自动发布；只有稳定、经评审的 skill 才 `sync:team`/`sync:personal`。同步前先跑 `scripts/validate-skills.sh`（逐个 `ov skills validate`），任一失败即中止；实际发布用 `ov add-skill <dir> --wait -y --parent-auto-create <目标根>`，同名 skill 为更新覆盖。
- 目标根可用环境变量覆盖：team 用 `OV_TEAM_PARENT`（默认 `viking://agent/skills`，写入需权限，失败则改发个人空间），personal 用 `OV_PERSONAL_PARENT`（默认 `viking://user/default/skills`）。
- 也可绕过 pnpm 直接执行 `scripts/*.sh`（`sync-openviking.sh` 支持 `--apply --team|--personal|--all`），但文档与日常操作以 pnpm 入口为准。

## 团队既定协作流程（agent 必须遵守）

- 产品类需求严格按 **PRD 确认 → 技术方案设计 → 原型确认 → 编码实施** 推进：PRD 未确认不进入方案设计，方案未确认不写实现代码。见 `skills/team/prd-workflow/`。
- 评审/方案文档用表格汇总变更点与决议项，明确每条决议的落点（文件/模块/任务）。
- 项目文档约定：方案放该项目 `docs/`；进展与决策放 `notes/`，按日期命名（如 `notes/2026-12-30-立项.md`）。本仓库自身沿用此约定。
- 密钥、token、真实个人履历/客户数据不得提交；OpenViking 凭据用隐私引用（`{{ov_privacy:...}}`），不写明文。

## NexTech 实际技术栈口径（写规范时以此为准，勿换成未采用的栈）

- 前端：pnpm + TypeScript（strict）；官网/静态站用 Astro（static 模式 + Tailwind v4）；复杂业务系统用 Next.js 14 App Router + Ant Design 5；不随意引入 React/Vue 全量框架到静态官网。
- 后端：Python 3.11 + FastAPI + SQLAlchemy 2；小项目 SQLite(WAL)，正式生产 PostgreSQL + Alembic；异步任务 Celery + Redis。
- 基础设施：Cloudflare Pages/Workers、阿里云 OSS（私有桶 + 签名 URL）、Docker Compose / GHCR；飞书生态含多维表格 FaaS 字段捷径、自定义同步插件与群机器人。
- 各项目的确切版本、脚本与部署命令**不在本文件猜测**，需要时读对应项目的 `package.json` / `pyproject.toml` / `AGENTS.md` 等可执行来源。
