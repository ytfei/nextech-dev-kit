# AGENTS.md — nextech-dev-kit

本仓库是 NexTech 研发团队的**规范知识库 + skill 工具源**，不是业务应用：不放业务代码、不装依赖、没有构建/测试流水线。内容覆盖需求获取、用例设计、PRD、开发规范、测试、数据库、CI/CD、前端等全栈主题。

## 两层结构（先搞清这一层）

- `skills/<skill-name>/`：**权威源**，OpenCode 项目级 skill 格式（`.opencode/skills` 同构），随 Git 评审、版本化。
- `docs/`：供人阅读的规范正文、模板、评审材料（按主题分子目录）。
- `scripts/sync-openviking.sh`：把稳定版 skill 同步到 OpenViking，供跨机器/跨项目的 agent 检索加载。Git 是评审与变更源头，OpenViking 只是分发副本；**改 skill 改 Git 源，不要直接改 OpenViking 里的副本**。

> 团队各业务项目（law-repay-collection、law-auto-gen、address-normalize-faas 等）的具体命令、架构、部署细节以各项目自己的 `AGENTS.md` 与可执行配置为准；本仓库只放跨项目通用规范，不复制项目私有细节。

## Agents（自定义子代理）

- 定义放在仓库 `agents/<name>.md`（入口文件名即 agent ID），模板等附属文件放 `agents/templates/`（非 `.md` 不会被当成 agent）。
- 本机通过软链全局生效：`~/.config/opencode/agents -> <本仓库>/agents`，因此在任意目录启动 OpenCode 都能用到；团队其他成员 clone 后需各自建同样的软链（或在项目内放 `.opencode/agents/`）。
- Markdown frontmatter 走 V2 schema：必填 `description`、`mode`（`primary` / `subagent` / `all`），`model` 用 `provider/model`；`permissions` 是 V2 有序数组，action 用 `read`/`edit`/`shell`/`webfetch`/`subagent` 等新名（旧 `write`/`bash`/`task` 已改名）。
- 排障先看日志 `~/.local/share/opencode/log/opencode.log`，搜 `agent file skipped`；frontmatter 不合法时文件会被**静默跳过**（只留 WARN）。改完 agent 定义后，已运行的 TUI 会话需 `/reload` 或重启才能在 agent 选择器/子代理列表看到；命令行验证用 `opencode --standalone run --agent <name> "..."`。

## Skill 编写硬规则

- 一个 skill 一个目录：`skills/<name>/SKILL.md`，配套文件放同级 `references/`、`scripts/`、`assets/`。
- `name` 必须与目录名一致，正则 `^[a-z0-9]+(-[a-z0-9]+)*$`（小写、数字、单连字符），长度 1–64。
- frontmatter 必填 `name`、`description`（1–1024 字符）；`description` 要写清「做什么 + 什么场景触发」，agent 靠它决定是否加载。可选项仅 `license`、`compatibility`、`metadata`（string→string），其他字段会被忽略。
- 嵌套 skill 的入口文件名必须是大写 `SKILL.md`；目录内引用路径相对该 `SKILL.md` 所在目录。
- 写完先本地校验再提交：`ov skills validate skills/<name>`（`ov` 由 OpenViking CLI 提供，v0.5+）。
- 每个 skill 保持精简高信噪比：只写「不看就容易踩坑」的流程、约束、模板与示例；通用软件常识、长篇教程、显而易见的语言约定不进 skill，长材料拆到 `references/` 按需加载。
- 规范类文档默认采用「问题 → 现状 → 方案对比 → 推荐项 → 风险」五段式，优先用表格承载变更点与决议项。

## 同步到 OpenViking

```bash
scripts/sync-openviking.sh                 # 干跑：仅校验 + 打印将同步的 skill
scripts/sync-openviking.sh --apply         # 同步到个人私有 skills（默认）
scripts/sync-openviking.sh --apply --shared # 同步到团队共享 viking://agent/skills
```

- 同步是**手动触发**，没有 pre-commit/CI 自动发布；只有内容稳定、经过评审的 skill 才 `--apply`。
- 脚本逐个执行 `ov skills validate`，任一校验失败即中止；同步用 `ov add-skill <dir> --wait -y`。
- 目标 URI 可用环境变量 `OV_SHARED_PARENT` 覆盖；默认共享根为 `viking://agent/skills`（写入需相应权限，失败时改同步到私有空间并提示管理员）。

## 团队既定协作流程（agent 必须遵守）

- 产品类需求严格按 **PRD 确认 → 技术方案设计 → 原型确认 → 编码实施** 推进：PRD 未确认不进入方案设计，方案未确认不写实现代码。见 `skills/prd-workflow/`。
- 评审/方案文档用表格汇总变更点与决议项，明确每条决议的落点（文件/模块/任务）。
- 项目文档约定：方案放该项目 `docs/`；进展与决策放 `notes/`，按日期命名（如 `notes/2026-12-30-立项.md`）。本仓库自身沿用此约定。
- 密钥、token、真实个人履历/客户数据不得提交；OpenViking 凭据用隐私引用（`{{ov_privacy:...}}`），不写明文。

## NexTech 实际技术栈口径（写规范时以此为准，勿换成未采用的栈）

- 前端：pnpm + TypeScript（strict）；官网/静态站用 Astro（static 模式 + Tailwind v4）；复杂业务系统用 Next.js 14 App Router + Ant Design 5；不随意引入 React/Vue 全量框架到静态官网。
- 后端：Python 3.11 + FastAPI + SQLAlchemy 2；小项目 SQLite(WAL)，正式生产 PostgreSQL + Alembic；异步任务 Celery + Redis。
- 基础设施：Cloudflare Pages/Workers、阿里云 OSS（私有桶 + 签名 URL）、Docker Compose / GHCR；飞书生态含多维表格 FaaS 字段捷径、自定义同步插件与群机器人。
- 各项目的确切版本、脚本与部署命令**不在本文件猜测**，需要时读对应项目的 `package.json` / `pyproject.toml` / `AGENTS.md` 等可执行来源。
