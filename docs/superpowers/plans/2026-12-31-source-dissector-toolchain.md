# source-dissector 发布链路与 Draw.io 管线实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 让 `commands/` 随本机发布链路同步、`pnpm init:env` 强制安装 drawio/graphviz 的 brew 依赖，并把 `opensource-source-dissector` 的 skill/agent/command/template 统一为自包含的 Draw.io + 内联 SVG 报告管线。

**Architecture:** 先补齐基础设施（sync-local 发布 `commands/`、setup-drawio-skill.sh 必装 brew 依赖），再统一 source-dissector 相关文档/模板/agent 契约，最后用静态契约测试 + `pnpm validate` + `pnpm test` 验证。

**Tech Stack:** Bash 3.2、rsync、Homebrew、OpenCode agents/commands/skills/frontmatter、drawio-skill（Diagram IR v1 + diagramctl.py）、HTML 模板。

**Spec/背景:** `viking://user/default/resources/nextech-dev-kit/notes/2026-12-31-source-dissector评审.md`

## Global Constraints

- 兼容 macOS Bash 3.2（不用关联数组/mapfile），`set -euo pipefail`，中文注释/输出。
- 不改动用户原有未跟踪文件之外的内容；本计划会修改用户未提交的 `commands/dissect.md`、`agents/source-dissector.md`、`agents/diagram-artist.md`、`skills/team/opensource-source-dissector/*`，这是用户确认的调整范围。
- `pnpm test` 必须继续覆盖全部 `scripts/tests/*.test.sh`；所有离线测试不得访问网络或改动真实 `$HOME/.config/opencode`。
- 不 vendor drawio-skill，不发布 drawio-skill 到 OpenViking；`commands/`、`agents/` 仅本地发布。
- 保持 `SKIP_DRAWIO=1` 跳过 drawio 相关步骤（含 brew 依赖安装）；未知参数退出 2；失败硬中止。

## Review Focus

1. `sync-local.sh` 发布 commands 时是否保留用户自己的 `~/.config/opencode/commands/` 其他文件，重复执行是否幂等，`--dry-run` 是否不写入。
2. fake brew 场景下：已装跳过、未装安装、安装失败硬失败；`SKIP_DRAWIO=1` 不调用任何 brew。
3. skill/framework/agent/模板是否还存在 Mermaid 残留/矛盾，模板是否完全无外网依赖且占位符契约清晰。
4. Diagram IR 是否符合 drawio-skill v1 schema（含 `schema/metadata/nodes/edges` 与 provenance），agent 权限是否允许运行 drawio-skill 脚本。
5. 输出路径、Git clone、web 检索等 agent 权限是否既能完成任务又不越界写目标仓库源码。

---

### Task 1: `commands/` 接入本机发布

**Files:**
- Modify: `scripts/sync-local.sh`
- Modify: `AGENTS.md`
- Create: `scripts/tests/sync-local.test.sh`

- [ ] 写失败测试：在临时 `OPENCODE_CONFIG_DIR` 中预置自定义 `commands/custom.md`，执行 `sync-local.sh --yes`，断言 `commands/dissect.md` 已发布、`custom.md` 保留；`--dry-run` 不写入。
- [ ] 运行 `bash scripts/tests/sync-local.test.sh`，确认因 commands 未发布而失败。
- [ ] 在 `sync-local.sh` 增加 `commands/` 逐文件发布（保留非仓库命令、已有同内容跳过、变更前备份）。
- [ ] 更新头部注释与 AGENTS.md（`commands/` 发布位置与安全边界）。
- [ ] 运行 `bash scripts/tests/sync-local.test.sh` 与 `pnpm test` 通过。

### Task 2: brew 依赖纳入初始化必装

**Files:**
- Modify: `scripts/setup-drawio-skill.sh`
- Modify: `scripts/setup-dev-env.sh`
- Modify: `scripts/tests/setup-drawio-skill.test.sh`
- Modify: `AGENTS.md`

- [ ] 在 `setup-drawio-skill.test.sh` 增加 fake `brew`（支持已装/未装/失败/缺失模拟），新增用例：未装时安装 `graphviz` 与 `--cask drawio`；已装时跳过安装；安装失败硬失败；`SKIP_DRAWIO=1` 不调用 brew。
- [ ] 运行测试确认新增用例失败。
- [ ] 在 `setup-drawio-skill.sh` 实现 `ensure_brew_deps`（`BREW_BIN` 可注入；检查/安装/安装后校验；失败 hard fail；`SKIP_DRAWIO=1` 已提前退出）。
- [ ] 在 `setup-dev-env.sh` 第 1 步增加 `check brew`、头注释与完成面板同步。
- [ ] 更新 AGENTS.md 初始化步骤/依赖说明（drawio + graphviz 为必需）。
- [ ] 运行 `pnpm test`，并用 `SKIP_CTX7=1 SKIP_DRAWIO=1` 沙箱验证 init 链路。

### Task 3: 统一 Draw.io/SVG 管线与模板

**Files:**
- Modify: `skills/team/opensource-source-dissector/SKILL.md`
- Modify: `skills/team/opensource-source-dissector/references/analysis-framework.md`
- Modify: `skills/team/opensource-source-dissector/assets/report-template.html`
- Modify: `agents/source-dissector.md`
- Modify: `agents/diagram-artist.md`
- Create: `scripts/tests/source-dissector-assets.test.sh`

- [ ] 写静态契约测试（先失败）：模板无 `cdn.jsdelivr.net`/`mermaid`；skill/framework/agent 中不残留与 Mermaid 输出要求冲突的指令；核心 7 类图谱（5 核心 + extension + usecase）在 skill/framework/agent 有定义；agent/command 的 frontmatter 基本字段存在。
- [ ] 重写 `SKILL.md`、`analysis-framework.md`：统一为 Draw.io Diagram IR v1 + 内联 SVG 报告；补充证据/推断标注、竞品来源、图谱清单、交付前自检。
- [ ] 重写 `report-template.html`：移除 Mermaid CDN/CSS/初始化；保留并增强 diagram-box 样式；明确所有 meta/section 占位符。
- [ ] 更新 `source-dissector.md`：4 阶段与 IR/manifest 契约、补充图谱、输出路径/占位符自检、权限增加 `webfetch/websearch`（竞品证据）、`git clone *`、`mkdir *`。
- [ ] 更新 `diagram-artist.md`：读取 IR 清单，调用 drawio-skill 的 `diagramctl.py build --from ir`、`validate.py`、drawio CLI 导出 SVG；权限允许 `python3 *`；说明 drawio 缺失时行为。
- [ ] 运行静态测试、`pnpm validate`、`pnpm test` 通过。

### Task 4: 整体验证与文档收尾

- [ ] 在临时 `OPENCODE_CONFIG_DIR` 沙箱跑 `SKIP_CTX7=1 SKIP_DRAWIO=1 bash scripts/setup-dev-env.sh`，确认 commands/agents/skills 发布且步骤/提示正确。
- [ ] 用真实 `pnpm sync:local -- --yes` 发布到本机（含 `commands/dissect.md`）并确认 `~/.config/opencode/commands/dissect.md` 存在。
- [ ] 运行 `pnpm test`、`pnpm validate`；记录提交与结果。
- [ ] 更新 OpenViking 评审/进展笔记。
