# resources/ OpenViking 同步 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 建立 `resources/` 到 `viking://resources/` 的可重复、可审计、默认安全的发布流程。

**Architecture:** Bash 脚本逐文件计算 SHA256，将相对路径映射为稳定的 `viking://resources/<relative-path>`，通过 `ov add-resource --to` 更新；本地 TSV 状态文件支持跳过未变化文件和显式 prune。

**Tech Stack:** Bash 3.2 兼容脚本、OpenViking CLI v0.5.5、pnpm scripts、shell fake-command 测试。

**Spec:** `docs/superpowers/specs/2026-12-30-resources-openviking-sync-design.md`

## Global Constraints

- Git 仓库是权威源，OpenViking 是发布副本。
- 默认目标根：`viking://resources`。
- 默认只新增/更新，不删除；删除必须显式 `--prune`。
- `--prune` 只删除本地状态文件记录过的受管 URI。
- 不引入运行时依赖；macOS 自带 Bash 3.2 可运行。
- 不提交 `.openviking/resource-sync-state.tsv`。

## Review Focus

- 文件名包含空格、中文或多级目录时，路径和 `--to` URI 仍应完整传递；测试覆盖带空格文件。
- 干跑不能创建状态文件，也不能调用 `ov`。
- 未变化文件第二次运行必须跳过，避免重复语义处理。
- 本地删除文件后，不带 `--prune` 不能删除远端；带 `--prune` 只能删除状态中记录的 URI。
- 共享根中其他来源的资源不能被枚举删除。

---

### Task 1: 同步脚本与行为测试

**Files:**
- Create: `scripts/sync-resources.sh`
- Create: `scripts/tests/sync-resources.test.sh`
- Modify: `package.json`
- Modify: `.gitignore`

**Interfaces:**
- Produces: `scripts/sync-resources.sh [--apply] [--prune] [--no-wait]`
- Env: `OV_RESOURCES_PARENT`, `RESOURCES_DIR`, `RESOURCE_STATE_FILE`

- [ ] **Step 1: 写失败测试**：fake `ov` 覆盖首次发布、跳过、更新、prune 和外部资源保护。
- [ ] **Step 2: 运行测试确认失败**：`bash scripts/tests/sync-resources.test.sh`，预期因 `scripts/sync-resources.sh` 不存在而失败。
- [ ] **Step 3: 实现脚本和 pnpm 命令**：逐文件 hash、状态 TSV、干跑/apply/prune、参数与环境变量。
- [ ] **Step 4: 运行测试和语法检查**：`bash scripts/tests/sync-resources.test.sh && bash -n scripts/sync-resources.sh`。

### Task 2: 资源目录说明与仓库文档

**Files:**
- Create: `resources/README.md`
- Modify: `AGENTS.md`

- [ ] **Step 1: 编写 README**：收录范围、目录建议、安全禁令、发布命令、与 skills 的区别。
- [ ] **Step 2: 更新 AGENTS.md**：目录结构、常用命令、发布边界和状态文件说明。
- [ ] **Step 3: 检查文档命令与 `package.json` 一致**。

### Task 3: 真实验证、提交与 OpenViking 存档

**Files:**
- Modify/Create: `notes/2026-12-30-resources共享知识库同步.md`

- [ ] **Step 1: 干跑并发布 README 到真实共享根**：`pnpm sync:resources`，然后 `pnpm sync:resources:apply`。
- [ ] **Step 2: 第二次运行确认跳过未变化文件**。
- [ ] **Step 3: 临时 `OV_RESOURCES_PARENT` 真实冒烟 prune 并清理临时远端目录**。
- [ ] **Step 4: `pnpm validate`、`git diff --check`、`git status` 检查后提交**。
- [ ] **Step 5: 同步 README、脚本、AGENTS、设计/计划和笔记到 `viking://user/default/resources/nextech-dev-kit/`，并更新项目记忆**。
