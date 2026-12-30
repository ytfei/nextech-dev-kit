#!/usr/bin/env bash
# 初始化 NexTech 研发开发环境（一次性 / 可重复执行）。
# 前提：opencode、pnpm 已安装；本脚本只检查，不替你安装它们。
#
# 步骤：
#   1. 检查 opencode / pnpm / node / rsync / ov（ov 仅 skill 校验需要，缺失给警告）
#   2. npx -y ctx7@latest setup --opencode -y
#      配置 Context7 MCP 与规则；已配置时幂等跳过；认证由 ctx7 自行交互（OAuth/key）
#   3. 执行 pnpm sync:local -- --yes，把仓库 agents/skills 复制到 ~/.config/opencode
#
# 用法：pnpm init:env
# 可选环境变量：
#   SKIP_CTX7=1   跳过 Context7 配置
#   OPENCODE_CONFIG_DIR  覆盖 OpenCode 配置目录（默认 ~/.config/opencode）

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

OC_DIR="${OPENCODE_CONFIG_DIR:-$HOME/.config/opencode}"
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

echo "==> [1/3] 检查基础命令"
check node
check pnpm
check opencode
check rsync
check ov optional

if [ "$fail" -ne 0 ]; then
  echo "缺少必需命令，请先安装 node/pnpm/opencode 后重试。" >&2
  exit 127
fi

echo "    OpenCode 配置目录：$OC_DIR"
mkdir -p "$OC_DIR"

if [ "${SKIP_CTX7:-0}" = "1" ]; then
  echo "==> [2/3] 跳过 Context7（SKIP_CTX7=1）"
else
  echo "==> [2/3] 配置 Context7（npx ctx7 setup --opencode）"
  echo "    若提示登录/授权，请按 ctx7 输出完成；该步骤不接收、不写入任何硬编码 key。"
  # -y 跳过 ctx7 自身确认；未登录时它会给出 OAuth/API key 交互指引
  npx -y ctx7@latest setup --opencode -y
fi

echo "==> [3/3] 发布本仓库 agents/skills 到 $OC_DIR"
bash "$ROOT/scripts/sync-local.sh" --yes

cat <<'EOF'

==> 初始化完成
- 重启或在 OpenCode TUI 执行 /reload 后，新 agent/skill 生效。
- 校验 skills：pnpm validate
- 后续更新本机副本：pnpm sync:local
- 发布到 OpenViking：pnpm sync:team（团队共享）/ pnpm sync:personal（个人）/ pnpm sync:all
EOF
