#!/usr/bin/env bash
# 初始化 NexTech 研发开发环境（一次性 / 可重复执行）。
# 前提：opencode、pnpm 已安装；本脚本只检查，不替你安装它们。
#
# 步骤：
#   1. 检查 opencode / pnpm / node / git / rsync / brew / ov（ov 仅 skill 校验需要，缺失给警告）
#   2. npx -y ctx7@latest setup --opencode -y
#      配置 Context7 MCP 与规则；已配置时幂等跳过；认证由 ctx7 自行交互（OAuth/key）
#   3. 安装/更新外部 skill drawio-skill，并用 Homebrew 幂等安装必需依赖
#      graphviz 与 draw.io（浅克隆上游 + rsync；任一失败硬中止）
#   4. 执行 pnpm sync:local -- --yes，把仓库 agents/commands/skills 复制到 ~/.config/opencode
#   5. 将通用“提交前质量检查”规则写入 OpenCode 全局 AGENTS.md 标记块（保留其余内容）
#
# 用法：pnpm init:env
# 可选环境变量：
#   SKIP_CTX7=1    跳过 Context7 配置
#   SKIP_DRAWIO=1  跳过 drawio-skill 安装/更新及 brew 依赖（graphviz/draw.io）
#   BREW_BIN       Homebrew 可执行文件（默认 brew）
#   OPENCODE_CONFIG_DIR  覆盖 OpenCode 配置目录（默认 ~/.config/opencode）

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

OC_DIR="${OPENCODE_CONFIG_DIR:-$HOME/.config/opencode}"
BREW="${BREW_BIN:-brew}"
fail=0

check() {
  local cmd="$1" required="${2:-required}"
  if command -v "$cmd" >/dev/null 2>&1; then
    printf '  ✓ %-10s %s\n' "$cmd" "$(command -v "$cmd")"
  elif [ "$required" = "required" ]; then
    printf '  ✗ %-10s 未安装（必需）\n' "$cmd"
    fail=1
  else
    printf '  ! %-10s 未安装（可选，相关功能不可用）\n' "$cmd"
  fi
}

echo "==> [1/5] 检查基础命令"
check node
check pnpm
check opencode
check git
check rsync
if [ "${SKIP_DRAWIO:-0}" = "1" ]; then
  check "$BREW" optional
else
  check "$BREW"
fi
check ov optional

if [ "$fail" -ne 0 ]; then
  echo "缺少必需命令，请先安装 node/pnpm/opencode/git/rsync/brew 后重试。" >&2
  exit 127
fi

echo "    OpenCode 配置目录：$OC_DIR"
mkdir -p "$OC_DIR"

if [ "${SKIP_CTX7:-0}" = "1" ]; then
  echo "==> [2/5] 跳过 Context7（SKIP_CTX7=1）"
else
  echo "==> [2/5] 配置 Context7（npx ctx7 setup --opencode）"
  echo "    若提示登录/授权，请按 ctx7 输出完成；该步骤不接收、不写入任何硬编码 key。"
  # -y 跳过 ctx7 自身确认；未登录时它会给出 OAuth/API key 交互指引
  npx -y ctx7@latest setup --opencode -y
fi

if [ "${SKIP_DRAWIO:-0}" = "1" ]; then
  echo "==> [3/5] 跳过 drawio-skill（SKIP_DRAWIO=1）"
else
  echo "==> [3/5] 安装/更新 drawio-skill，并安装/检查 brew 依赖（graphviz + draw.io）"
  # 脚本内部完成 检测→brew 依赖→安装/更新→校验；set -e 下其非零退出会中止 init:env（硬失败）。
  bash "$ROOT/scripts/setup-drawio-skill.sh"
fi

echo "==> [4/5] 发布本仓库 agents/commands/skills 到 $OC_DIR"
bash "$ROOT/scripts/sync-local.sh" --yes

echo "==> [5/5] 安装/更新全局 OpenCode commit 质量规则"
bash "$ROOT/scripts/setup-global-rule.sh"

cat <<'EOF'

==> 初始化完成
- 重启或在 OpenCode TUI 执行 /reload 后，新 agent/skill 生效。
- 校验 skills：pnpm validate
- 后续更新本机副本：pnpm sync:local
- 单独安装/更新 drawio-skill 及 brew 依赖（graphviz + draw.io）：pnpm setup:drawio（跳过：SKIP_DRAWIO=1 pnpm init:env）
- drawio-skill 默认不自动触发，需要时在 OpenCode 中按 ID 显式加载（@drawio-skill）。
- 提交前质量检查：commit-quality-gate skill / `/precommit`；全局规则已写入 OpenCode 配置目录的 AGENTS.md 标记块。
- 发布到 OpenViking：pnpm sync:team（团队共享）/ pnpm sync:personal（个人）/ pnpm sync:all
EOF
