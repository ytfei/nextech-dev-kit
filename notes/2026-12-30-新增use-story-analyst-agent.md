# 2026-12-30 新增 use-story-analyst 用户故事分析 Agent

## 需求

新增 `agents/use-story-analyst.md`，用于从访谈纪要、行业知识、开发用例、现有系统和公开资料中提炼用户故事。目标是帮助团队形成一致业务理解：服务什么客户/角色、解决什么真实需求、有哪些高频主场景、常见变体与独特/边缘场景。

用户确认的关键选择：

1. 默认同时产出 **Markdown + HTML**；
2. 资料来源既支持本地材料，也允许联网检索行业知识（agent 配置 `webfetch`/`websearch`）。

## 设计决议

| 项 | 决议 |
|---|---|
| Agent ID | `use-story-analyst`，文件 `agents/use-story-analyst.md` |
| 定位 | 产品发现 / 业务分析；输出用户故事、角色模型、故事地图、场景覆盖、待验证假设 |
| 与 `case-analyst` 边界 | `use-story-analyst` 回答“谁在什么场景下需要什么业务价值”；`case-analyst` 输出系统交互、异常流和可测试用例 |
| 与 `prd-workflow` 关系 | 用户故事共识 → PRD → 用例/技术方案/原型/编码 |
| 默认产物 | `<主题>.md` 权威评审版 + 同名自包含 `.html` 展示/打印版；默认目录 `docs/user-stories/`，无 `docs/` 时用 `user-stories/` |
| 模板 | 新增 `agents/templates/user-story-template.md` 与 `user-story-template.html` |
| 模型/模式 | 沿用 `case-analyst`：`mode: all`、`model: opencode-go/deepseek-v4.1-flash` |
| 权限 | `read *`、`webfetch *`、`websearch *`；编辑先 `edit * deny`，再允许当前目录 `./**/*.md`、`./**/*.html` 与 `./.opencode/**`，避免误改其他文件 |

## 用户故事规范（已写入 agent）

标准句式：

> 作为 **\<具体角色/客户细分\>**，当 **\<触发场景/上下文\>**，我希望 **\<用户目标/行为/能力\>**，以便 **\<业务或个人价值\>**。

每个故事包含：ID、故事地图位置、角色、场景与触发、当前替代方案与痛点、用户目标与期望结果、主旅程、变体/边缘场景、业务规则/约束、用户价值、业务/风险价值、优先级建议、确认方式、来源依据、置信度。

质量要求：符合 INVEST；事实/访谈、业务资料、系统事实、行业知识、分析推断、待验证假设必须分开；按“业务目标 → 阶段 → 用户任务 → 故事 → 场景变体”组织，不按页面/接口/数据表组织。

## 验证记录

- 参考 OpenCode V2 Agents 文档核对 frontmatter：`description`、`mode: all`、`model: provider/model`、V2 `permissions` action 均合法。
- `pnpm sync:local -- --yes` 已将 agent 与两个模板实体复制到 `~/.config/opencode/agents/`。
- `opencode --standalone run --agent use-story-analyst --auto ...` 最小冒烟通过，头部显示 `use-story-analyst · deepseek-v4.1-flash`，日志无 `agent file skipped`。
- 在临时目录用一份催收审核访谈样本做端到端冒烟：生成 `docs/user-stories/2026-12-30-smoke-user-stories.md` 与 `.html`，共 3 个故事（US-001~US-003）；HTML 无外部 `http(s)` 资源引用，Markdown 含来源、置信度、待验证、后续访谈问题。
- 冒烟过程中模型自行把仓库/全局 `agents/case-analyst.md` 的 HTML 权限从 `./*.html` 改成 `./templates/*.html`，属于测试副作用；已 `git checkout` 恢复仓库文件并复制恢复全局副本。据此把新 agent 的编辑权限收紧为显式 deny + Markdown/HTML 白名单，复检启动正常。
- `pnpm validate` 通过（当前仅 `team/prd-workflow` 1 个 skill）。
- 临时冒烟目录位于 `/private/var/folders/.../opencode/use-story-e2e`，不在仓库内；仓库 `git status` 仅含本次目标文件。

## 变更文件

- 新增 `agents/use-story-analyst.md`
- 新增 `agents/templates/user-story-template.md`
- 新增 `agents/templates/user-story-template.html`
- 修改 `AGENTS.md`：Agents 小节补充两个分析 agent 的分工、链路和模板位置

## 下一步

1. 提交：`feat(agents): 新增用户故事分析 agent 与模板`。
2. 在当前 TUI `/reload` 后可通过 `pnpm agent:run use-story-analyst "<材料/任务>"` 或子代理方式调用。
3. 若后续高频使用，再考虑把“用户故事方法”沉淀为 `skills/team/user-story-workflow/`，与 agent 分离；当前 agent 内嵌规范已足够，暂不额外增加 skill。
