# 参考仓库（外部方法论与工具）

> 本文件记录 nextech-dev-kit 建设时重点参考的外部开源项目。只记录**可核实的定位与借鉴点**，不盲目照搬；引入其内容前先评估与本库既有约定（PRD→方案→原型→编码、pnpm 入口、OpenViking 分发）的关系。
>
> 信息核实日期：2026-12-30（star 数等会随时间变化，以仓库实时页面为准）。

| 仓库 | 定位 | 形态 | 与本库的关系 |
|---|---|---|---|
| [obra/superpowers](https://github.com/obra/superpowers) | 面向编码 agent 的可组合 skills 框架 + 软件开发方法论 | Shell 为主，提供 OpenCode 等多 harness 安装方式 | 本库已在使用其 skills（brainstorming、systematic-debugging、TDD、writing-plans 等）；是「skill 如何组织、如何自动触发、子代理驱动开发」的直接参考 |
| [github/spec-kit](https://github.com/github/spec-kit) | GitHub 官方的规格驱动开发（SDD）工具包：流程、可复用模板、命令与扩展机制 | Python 为主，支持多 coding agent（含 OpenCode 集成） | 可借鉴其 spec/plan/tasks 工件结构、模板与「流程作为可安装扩展/Preset」的产品化思路，用于补强本库 PRD 与需求→任务拆解 skill |

## 1. obra/superpowers

- 核心理念：agent 接到「构建类」任务时不直接写代码，先通过对话澄清出 spec，分块确认设计，再产出足够明确的实现计划（强调真 red/green TDD、YAGNI、DRY），经批准后用 subagent-driven-development 逐任务执行并评审。
- 组成：一组**自动触发**的 composable skills + 初始指令；覆盖 brainstorming、writing-plans、executing-plans、test-driven-development、systematic-debugging、requesting/receiving-code-review、using-git-worktrees、finishing-a-development-branch 等。
- 对本库可直接参考的点：
  - skill 的高信噪比写法、`SKILL.md` + 同级 `references/`/`scripts/` 渐进式披露结构（本库 `prd-workflow` 已采用同构布局）。
  - 流程类 skill 的阶段门禁（如「设计未批准不进入实现」）与本库既定的 PRD→方案→原型→编码顺序一致，可对照补齐门禁措辞。
  - 子代理编排（dispatching-parallel-agents、subagent-driven-development）用于后续在本库沉淀团队用例分析/评审类 agent。
- 边界：它是**通用方法论上游**，本库只吸收适合 NexTech 全栈团队的部分；不整体 vendor 进仓库，避免与已安装的 superpowers 重复与版本漂移。需要升级时走其官方安装方式。

## 2. github/spec-kit

- 核心理念：给编码 agent 一套结构化流程、可复用模板和可记录的产出（documented outcomes）。内置四条独立入口：规格驱动开发（SDD，核心）、Bug 修复、想法评估（go/clarify/stop）、自定义流程；后两者以扩展形式按需安装。
- 关键机制：Integration（接入/切换 agent）、Extension（命令、质量门禁、完整流程、外部工具集成、生命周期事件与 hook）、Preset（改写模板/命令/术语/方法论，用于落地组织或合规标准）。
- 对本库可参考的点：
  - SDD 的工件链 `spec → plan → tasks → 收敛验证`，可作为本库 `prd-workflow` 之后「技术方案 + 任务拆解」skill 的结构参照（注意本库在 PRD 与编码之间还有**原型确认**环节，需保留）。
  - 模板与检查清单的产品化组织方式（templates、presets、extensions 分离），对应本库 `docs/`（人读规范）+ `skills/{team,personal}/<name>/references/`（agent 按需加载）+ `agents/`（子代理）的分层。
  - 「组织/监管标准通过 Preset 强制」的思路，适合未来把 NexTech 的数据库、CI/CD、合规规范做成可分发 preset/skill 包。
- 边界：spec-kit 是带 CLI 与自己命令体系的独立工具链（Python）。本库当前**不引入其 CLI 作为依赖**，只借鉴结构与模板；若团队决定在项目中实际启用，再单独评估安装、与 OpenCode 命令/`pnpm` 脚本的共存及升级策略。

## 待评估 / 下一步

- [ ] 对比 superpowers 的 spec/plan 模板与本库 `skills/team/prd-workflow/references/prd-template.md`，补缺（如验收标准、任务拆解粒度），但保持中文与 NexTech 评审表格偏好。
- [ ] 调研 spec-kit 的 OpenCode Integration 具体写入哪些文件，确认是否与本库 `init:env`（ctx7 + sync:local）冲突，再决定是否增加 `pnpm init:spec-kit` 之类的可选脚本（默认不装）。
- [ ] 参考仓库仅作知识记录；是否把其中内容转化为本库自有 skill，需走对应 skill 的评审与 `pnpm validate`，不直接复制其文件入库（许可证与来源归属另行确认）。
