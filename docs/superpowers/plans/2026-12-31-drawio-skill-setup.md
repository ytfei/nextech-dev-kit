# drawio-skill 纳入 setup-dev-env 实施计划

> **For agentic workers:** 用 superpowers:executing-plans（Native，本会话顺序执行）实现本计划；步骤用 `- [ ]` 跟踪。

**Goal:** 在 `pnpm init:env`（`scripts/setup-dev-env.sh`）中增加外部 skill `Agents365-ai/drawio-skill` 的幂等检测、安装与更新，行为对齐 Context7 步骤。

**Architecture:** 新增独立、可单跑的 `scripts/setup-drawio-skill.sh`，通过 `npx -y skills@latest`（vercel-labs/skills）以 `--copy` 方式全局安装到 OpenCode；用「目标 `SKILL.md` 是否存在 + 中心托管目录 + skills CLI check/list」判定已安装，未装则 `add`，已装则 `update`。setup-dev-env.sh 在 Context7 之后调用它。脚本全部关键路径/目录/命令可用环境变量注入，配合 fake npx 做离线黑盒测试。

**Tech Stack:** Bash 3.2 兼容（macOS 自带）、`npx skills@latest`、rsync、现有 `scripts/tests/*.test.sh` 测试风格。

**Spec/背景:** OpenViking `viking://user/default/resources/nextech-dev-kit/notes/2026-12-31-引入drawio-skill方案.md`（含调研事实与方案对比）。

## 已确认决策（mason，2026-12-31）

1. **集成方式：skills CLI 托管**（方案 A），不 vendor 进 Git、不发 OpenViking 共享根。
2. **触发方式：保留上游原样** `disable-model-invocation: true`，即不自动触发、按 ID 显式加载；脚本不打 frontmatter 补丁。
3. **失败策略：硬失败**——安装/更新/安装后校验失败时，`setup-dev-env.sh` 该步返回非零并中止（与 Context7 同级）。仅 `SKIP_DRAWIO=1` 可跳过。

## Global Constraints

- 兼容 macOS Bash 3.2（不使用关联数组、`mapfile` 等）；`set -euo pipefail`。
- 脚本与注释使用中文，风格对齐 `scripts/sync-local.sh` / `sync-resources.sh`。
- 不改动 `~/.config/opencode/skills/drawio-skill` 之外的任何既有条目；遇非本工具托管（untracked/手工）的同名目录**不覆盖**，报错并给出手动处理指引（硬失败）。
- 不修改 drawio-skill 的 `SKILL.md`（保留手动触发）；不安装 drawio 桌面端 / graphviz，仅在结尾提示可选。
- 不提交上游 1.3MB 文件；不执行 `ov add-skill`/`sync:team`/`sync:personal`。
- 网络/CLI 只在真实端到端验证时访问；本地测试必须用 fake `npx` 完全离线。
- 命令入口统一走 `pnpm`；新增脚本需可被 `bash scripts/setup-drawio-skill.sh` 与 `pnpm setup:drawio` 调用。

## Review Focus

1. **未安装（目标与中心目录都不存在）**：必须执行一次 `skills add ... --copy`，且安装后校验目标 `SKILL.md` 存在；fake 未创建文件时应硬失败。
2. **已由 skills CLI 托管（中心目录存在且锁内/或 update 可用）**：走 `check`（报告）+ `update ... -y`，不再执行 `add`。
3. **仅目标目录存在但中心目录缺失（手工/untracked 副本）**：不得 `add --force` 或覆盖；硬失败并提示「先移除/备份后重跑」。
4. **`SKIP_DRAWIO=1`**：setup-dev-env 与独立脚本都应直接跳过、退出 0、不调用 npx。
5. **已安装但 update 返回非零 / npx 不存在**：硬失败、非零退出，不能静默成功；错误信息含可手动复现的命令。

---

### Task 1: 新增 `scripts/setup-drawio-skill.sh`（检测→安装/更新）

**Files:**
- Create: `scripts/setup-drawio-skill.sh`（`chmod +x`）
- Test: `scripts/tests/setup-drawio-skill.test.sh`（Task 2 先写）

**Interfaces:**
- 可注入环境变量（均有默认值）：
  - `OPENCODE_CONFIG_DIR`（默认 `$HOME/.config/opencode`）→ `OC_SKILLS_DIR="$OPENCODE_CONFIG_DIR/skills"`，目标 `$OC_SKILLS_DIR/drawio-skill`
  - `AGENTS_DIR`（默认 `$HOME/.agents`）→ 中心目录 `$AGENTS_DIR/skills/drawio-skill`
  - `SKILLS_BIN`（默认 `npx`）、`SKILLS_PKG`（默认 `-y skills@latest`，作为 `$SKILLS_BIN` 的前缀参数串）；测试用 fake `npx` + `SKILLS_PKG` 覆盖。
  - `SKIP_DRAWIO=1` 跳过。
- 内部函数（bash 函数，非导出）：`log`、`err`、`run_skills <args...>`、`is_installed`（返回 0/1）、`is_managed_copy`（中心目录存在返回 0）、`verify_install`。
- 对外契约：成功退出 0；跳过退出 0；无法识别的参数退出 2；安装/更新/校验失败退出 1。

**锁定的命令（精确值）：**
- 安装：
  `npx -y skills@latest add Agents365-ai/drawio-skill -g -a opencode -s drawio-skill --copy -y`
- 检查（已安装时，允许其非零不致命，仅展示）：
  `npx -y skills@latest check drawio-skill -g`
- 更新（硬失败）：
  `npx -y skills@latest update drawio-skill -g -y`

- [ ] **Step 1: 写脚本骨架、参数与跳过逻辑**

```bash
#!/usr/bin/env bash
# 幂等安装/更新外部 skill：Agents365-ai/drawio-skill（skills CLI 托管，复制到 OpenCode）。
set -euo pipefail
# ... ROOT、OC_SKILLS_DIR、AGENTS_DIR、SKILL_NAME=drawio-skill、SOURCE=Agents365-ai/drawio-skill
# 解析参数（当前仅接受 --help；未知参数 exit 2）
# SKIP_DRAWIO=1 -> 打印跳过并 exit 0
# 要求 npx 存在，否则 err + exit 127
```

- [ ] **Step 2: 实现判定与三条分支**

判定顺序（用文件系统，不依赖 JSON 解析，避免 CLI 结构漂移）：
1. 目标 `$OC_SKILLS_DIR/$SKILL_NAME/SKILL.md` 不存在 **且** 中心 `$AGENTS_DIR/skills/$SKILL_NAME/SKILL.md` 不存在 → **未安装**：执行锁定的 `add` 命令。
2. 目标存在但中心 `SKILL.md` 不存在 → **疑似手工副本**：`err` 说明路径与风险，给出「备份/移除 `~/.config/opencode/skills/drawio-skill` 后重跑」和手动 add 命令，`exit 1`（不覆盖）。
3. 中心存在（无论目标是否存在）→ **已托管**：先 `check`（`|| true`，输出仅参考），再执行锁定的 `update ... -y`；若 update 失败直接非零退出。

- [ ] **Step 3: 安装后/更新后校验与提示**

调用 `verify_install`：要求 `$OC_SKILLS_DIR/$SKILL_NAME/SKILL.md` 是普通文件；不存在则 `err`（含手动复现命令）并 `exit 1`。成功后打印 skill 路径、手动显式加载说明（`disable-model-invocation`，需按 ID 加载）、可选依赖提示：

```
可选：brew install --cask drawio   # 原生导出 PNG/PDF
可选：brew install graphviz        # 自动布局
```

- [ ] **Step 4: 语法自检**

Run: `bash -n scripts/setup-drawio-skill.sh`
Expected: 无输出、退出 0。

- [ ] **Step 5: 提交**

```bash
git add scripts/setup-drawio-skill.sh
git commit -m "feat(setup): add idempotent drawio-skill installer"
```

---

### Task 2: 离线测试 `scripts/tests/setup-drawio-skill.test.sh`（TDD）

**Files:**
- Create: `scripts/tests/setup-drawio-skill.test.sh`

**Interfaces:**
- fake `npx` 写到 `$TEST_ROOT/bin/npx`，记录全部参数到 `$CALL_LOG`，按 `FAKE_NPX_SCENARIO` 行为：
  - `install`：当参数含 `add` 时，创建 `$FAKE_OC/skills/drawio-skill/SKILL.md`（用环境变量把测试目录传进 fake）。
  - `update`：已存在中心目录；`update` 调用返回 0，并刷新目标文件 mtime/内容标记。
  - `update_fail`：`update` 返回 9。
  - `install_noop`：`add` 返回 0 但**不**创建文件（触发校验失败）。
- 用 `mktemp -d` 建临时 `OC_ROOT`（作为 `OPENCODE_CONFIG_DIR`）与 `AGENTS_ROOT`（作为 `AGENTS_DIR`）；`PATH` 前置 fake bin；`SKILLS_PKG` 置空串（使 `run_skills` 只调 `npx` + 参数），避免真实联网。

- [ ] **Step 1: 先写测试（此时脚本可能尚不存在或不全）**

覆盖用例（每个用例独立临时目录、独立 CALL_LOG）：
1. `SKIP_DRAWIO=1`：脚本退出 0，CALL_LOG 不存在/为空。
2. 全新安装：无目标无中心 → 退出 0；CALL_LOG 含 `add Agents365-ai/drawio-skill`、`-a opencode`、`--copy`、`-s drawio-skill`、`-y`；不含 `update`；目标 `SKILL.md` 被 fake 创建。
3. 已托管更新：预置 `$AGENTS_ROOT/skills/drawio-skill/SKILL.md` 与目标 `SKILL.md` → 退出 0；CALL_LOG 含 `check drawio-skill` 与 `update drawio-skill -g -y`；不含 `add`。
4. 手工副本保护：仅预置目标 `SKILL.md`、无中心 → 退出非零；输出含「手工/非托管」提示；CALL_LOG 不含 `add`/`update`。
5. update 失败硬失败：`FAKE_NPX_SCENARIO=update_fail`、预置中心+目标 → 退出码 9（或非零），错误可见。
6. add 后校验失败硬失败：`install_noop` 场景、无预置 → 退出非零，输出含手动命令。
7. 未知参数退出 2。

断言复用 `sync-resources.test.sh` 的 `fail/assert_contains` 风格；退出码用 `set +e; "$SCRIPT" ...; rc=$?; set -e` 捕获（注意用例在子 shell 或临时关闭 errexit）。

- [ ] **Step 2: 运行测试确认失败**

Run: `bash scripts/tests/setup-drawio-skill.test.sh`
Expected: 在 Task 1 完成前 FAIL（文件不存在/行为不符）。

- [ ] **Step 3: 实现/补齐 Task 1 脚本至全部用例通过**

Run: `bash scripts/tests/setup-drawio-skill.test.sh`
Expected: 全部用例 PASS，输出结尾 `ALL TESTS PASSED`（或等效汇总）。

- [ ] **Step 4: 回归现有测试**

Run: `pnpm test`
Expected: 原有 `sync-resources` 测试仍通过（本改动不应影响它）。

- [ ] **Step 5: 提交**

```bash
git add scripts/tests/setup-drawio-skill.test.sh
git commit -m "test(setup): cover drawio-skill install/update/guard branches"
```

---

### Task 3: 集成进 `scripts/setup-dev-env.sh` 与 `package.json`

**Files:**
- Modify: `scripts/setup-dev-env.sh`
- Modify: `package.json`

**Interfaces:**
- setup 步骤由 `[1/3]…[3/3]` 改为 `[1/4]…[4/4]`：
  1. 基础命令检查（不变；`npx` 随 node，已在）。
  2. Context7（不变，受 `SKIP_CTX7` 控制）。
  3. **drawio-skill（新）**：`if [ "${SKIP_DRAWIO:-0}" = "1" ]; then 跳过提示; else bash "$ROOT/scripts/setup-drawio-skill.sh"; fi`——不吞错误，失败即因 `set -e` 中止（硬失败）。
  4. `pnpm sync:local -- --yes`（原第 3 步）。
- 更新头部注释：步骤列表加第 3 项 drawio、`SKIP_DRAWIO=1` 说明；结尾「初始化完成」面板加一行：drawio 手动显式加载与 `SKIP_DRAWIO`、单独重跑命令。
- `package.json` scripts 增加：`"setup:drawio": "bash scripts/setup-drawio-skill.sh"`（放在 `init:env` 附近，JSON 保持合法、2 空格缩进、无尾逗号）。

- [ ] **Step 1: 改 setup-dev-env.sh 并 `bash -n` 校验**

Run: `bash -n scripts/setup-dev-env.sh && node -e "JSON.parse(require('fs').readFileSync('package.json','utf8'));console.log('package.json ok')"`
Expected: 无语法错误、`package.json ok`。

- [ ] **Step 2: 验证跳过路径不联网**

Run: `SKIP_DRAWIO=1 SKIP_CTX7=1 bash scripts/setup-dev-env.sh`（此时第 4 步 sync:local 会真实复制本仓库 skills，属正常幂等操作；若不想动本机，可只验证到跳过打印——以实际安全为准，必要时用 `bash -n` 与单独跑 `SKIP_DRAWIO=1 bash scripts/setup-drawio-skill.sh` 替代整链路）
Expected: drawio 步打印跳过、退出 0；不调用 npx。

- [ ] **Step 3: 提交**

```bash
git add scripts/setup-dev-env.sh package.json
git commit -m "feat(setup): wire drawio-skill step into init:env"
```

---

### Task 4: 真实端到端验证（联网，一次性）+ 文档/OpenViking 归档

**Files:**
- 可能微调：`scripts/setup-drawio-skill.sh`（仅当实测发现 CLI JSON/路径与假设不符）
- Modify（如需要）：`AGENTS.md`「常用命令」补充 `pnpm setup:drawio` 与 `SKIP_DRAWIO`（保持命令清单完整）。

- [ ] **Step 1: 真实执行安装（当前本机未装）**

Run: `bash scripts/setup-drawio-skill.sh`
Expected: npx 拉取 `skills`，克隆仓库，`~/.agents/skills/drawio-skill` 与 `~/.config/opencode/skills/drawio-skill/SKILL.md` 落盘，脚本退出 0 并打印路径。记录实际输出中的关键行。

- [ ] **Step 2: 幂等再跑（已安装→check/update 分支）**

Run: `bash scripts/setup-drawio-skill.sh`
Expected: 走中心目录分支，执行 `check` 与 `update`，退出 0；不应重新 `add`；确认 opencode 目标仍是含完整 `scripts/references/data` 的副本（验证 `--copy` + update 后副本确实存在；若 update 不刷新 opencode 副本，在此记录并启用预案：update 后用 `rsync -a --delete --exclude '.git/' "$AGENTS_DIR/skills/drawio-skill/" "$OC_SKILLS_DIR/drawio-skill/"` 同步中心副本，该 rsync 源是 skills CLI 托管目录、目标是受管同名目录，不触碰手工副本分支）。

- [ ] **Step 3: OpenCode 可发现性确认**

在 OpenCode 中确认该 skill 仍为「需显式加载」（不出现在自动候选属预期），按 ID 显式加载一次（新会话 `/reload` 后），确认正文与 `scripts/` 相对路径可用（可让 agent 跑 `python3 scripts/diagramctl.py doctor`，在 skill 目录下应输出环境诊断）。

- [ ] **Step 4: 全量校验**

Run: `pnpm validate && pnpm test`
Expected: 既有 team/personal skills 校验通过（drawio 在仓库外，不参与）；全部脚本测试通过。

- [ ] **Step 5: 归档**

更新 OpenViking 笔记 `notes/2026-12-31-引入drawio-skill方案.md`：把「待拍板」替换为已确认决策、记录实测命令输出要点、最终文件清单、commit hash 与遗留事项（可选 drawio/graphviz、手动触发）。如改动 AGENTS.md，一并在笔记注明。最终向 mason 汇报改动文件、验证证据与使用方式。

## Self-Review 记录

- 覆盖三条核心需求（未装安装 / 已装更新 / 检测）+ 幂等 + 可重复执行：Task 1/2/4。
- 硬失败决策落到 Task 1 分支 1/3 与 Task 3 不吞错；跳过开关两条入口都覆盖（用例 1、Task 3 Step 2）。
- Review Focus 5 类风险均有对应用例（用例 1-5/6 与 Task 4 真实链路）。
- 不 vendor、不发布共享根、保留手动触发、许可与可选依赖提示均在 Global Constraints / Task 1 Step 3。
- 测试离线（fake npx + 临时目录），真实联网仅 Task 4 一次性验证。

---

## 执行修订（2026-12-31，实施中更新，以此为准）

**原方案 A（纯 `npx skills` CLI 托管）在真实端到端验证中被推翻**，经 mason 重新确认改为**方案 B：自管浅克隆 + rsync**。

实测证据：
1. `skills add Agents365-ai/drawio-skill -g -a opencode -s drawio-skill --copy -y` 全量克隆该大仓库（大量 PNG/GIF）失败：`[SKILLS_GIT_CLONE_FAILED] RPC failed; curl 18 Transferred a partial file; early EOF; invalid index-pack output`；失败无残留、锁无记录，脚本硬失败语义正确。
2. `git clone --depth 1 --filter=blob:none` 浅克隆约 7.6s 成功（约 10M）。
3. 用本地浅克隆路径 `skills add <local> -g ...` 虽成功，但**只写 `~/.agents/skills/drawio-skill`，不写 opencode 实际读取的 `~/.config/opencode/skills/`**；且锁 `sourceType=local` 指向临时目录，`update` 不可持续。已 `skills remove` 清理该临时安装。

最终实现（提交 `ccf4d3f`，在 `b1db587`/`9588951` 之上修订）：
- `scripts/setup-drawio-skill.sh`：持久浅克隆到 `$DRAWIO_CACHE_DIR`（默认 `~/.cache/nextech-dev-kit/drawio-skill-src`），取 `skills/drawio-skill/` 用 `rsync -a --delete` 同步到 `$OPENCODE_CONFIG_DIR/skills/drawio-skill`；已装则 `git fetch --depth 1 origin main` → 比较 HEAD/FETCH_HEAD → `reset --hard FETCH_HEAD` → rsync。
- 三分支判定保持：缓存 SKILL.md 存在=已托管走更新；仅目标存在=非托管手工副本，不覆盖、硬失败；都无=全新安装。`SKIP_DRAWIO=1` 跳过；未知参数 exit 2；缺 git/rsync exit 127；安装/同步后校验 SKILL.md，缺失 exit 1。
- 测试 `scripts/tests/setup-drawio-skill.test.sh` 重写为 fake `git`/`rsync`（离线），7 用例：跳过、全新克隆+rsync、已装 fetch+rsync、手工副本保护、clone 失败、rsync 失败、未知参数。
- `setup-dev-env.sh` 第 3 步接线（4 步），`package.json` 加 `setup:drawio`，`AGENTS.md` 命令与安全边界同步。

验证证据（本会话实跑）：
- `bash scripts/tests/setup-drawio-skill.test.sh` → `ALL TESTS PASSED: 7 个用例`，rc=0；`pnpm test` → sync-resources tests passed；`pnpm validate` → 全部通过（仓库内 2 个 skill）。
- 本机真实路径：`~/.config/opencode/skills/drawio-skill` 82 文件/1.3M；`python3 scripts/diagramctl.py doctor` 通过（python3.12、git、graphviz、yaml、PIL available；drawio 桌面端 missing=可选）。
- 临时沙箱真实全新安装 rc=0、82 文件；二次执行走「已是最新（a0f91f2bf809）」幂等分支 rc=0；`SKIP_CTX7=1 SKIP_DRAWIO=1` 整条 setup 在临时 OPENCODE_CONFIG_DIR 沙箱 rc=0 且 4 步顺序正确。

遗留/说明：
- skill 默认 `disable-model-invocation`，需在 OpenCode `/reload` 后按 ID 显式加载。
- 可选系统依赖未自动安装：`brew install --cask drawio`（原生导出）、`brew install graphviz`（本机已有）。
- 上游更新由本脚本在每次 init:env / `pnpm setup:drawio` 时 fetch；不做后台定时更新。
