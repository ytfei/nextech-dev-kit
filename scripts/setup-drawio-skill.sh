#!/usr/bin/env bash
# 幂等安装/更新外部 skill：Agents365-ai/drawio-skill。
#
# 托管方式：skills CLI（npx skills，vercel-labs/skills）全局安装并以 --copy
# 复制到 OpenCode 技能目录；中心副本在 ~/.agents/skills，由 skills CLI 维护。
# 本脚本不把上游文件纳入本仓库 Git，也不发布到 OpenViking 共享根（MITNC 许可）。
#
# 行为：
#   - 未安装：skills add ... -g -a opencode -s drawio-skill --copy -y
#   - 已托管（中心目录存在）：skills check（仅展示）+ skills update ... -g -y
#   - 仅有 opencode 手工副本（中心目录缺失）：不覆盖，硬失败并提示先备份/移除。
#
# 用法：
#   scripts/setup-drawio-skill.sh
#
# 环境变量：
#   SKIP_DRAWIO=1              跳过本步骤（退出 0，不调用 npx）
#   OPENCODE_CONFIG_DIR        覆盖 OpenCode 配置目录（默认 ~/.config/opencode）
#   AGENTS_DIR                 覆盖 skills CLI 全局中心目录（默认 ~/.agents）
#   SKILLS_BIN                 覆盖 npx 可执行文件（测试注入 fake npx）

set -euo pipefail

SKILL_NAME="drawio-skill"
SOURCE="Agents365-ai/drawio-skill"

OC_DIR="${OPENCODE_CONFIG_DIR:-$HOME/.config/opencode}"
OC_SKILLS_DIR="$OC_DIR/skills"
AGENTS_DIR="${AGENTS_DIR:-$HOME/.agents}"
MANAGED_DIR="$AGENTS_DIR/skills/$SKILL_NAME"
TARGET_SKILL="$OC_SKILLS_DIR/$SKILL_NAME/SKILL.md"
MANAGED_SKILL="$MANAGED_DIR/SKILL.md"

# 生产调用固定前缀；测试可通过 SKILLS_PREFIX_OVERRIDE 注入（一般无需覆盖）。
if [ -n "${SKILLS_PREFIX_OVERRIDE:-}" ]; then
  # shellcheck disable=SC2206
  SKILLS_PREFIX=( $SKILLS_PREFIX_OVERRIDE )
else
  SKILLS_PREFIX=( -y skills@latest )
fi

log() { printf '%s\n' "$*"; }
err() { printf '错误：%s\n' "$*" >&2; }

usage() {
  cat <<EOF
用法：scripts/setup-drawio-skill.sh

幂等安装/更新 $SOURCE 到 OpenCode（skills CLI 托管，--copy 实体副本）。

环境变量：
  SKIP_DRAWIO=1          跳过
  OPENCODE_CONFIG_DIR    OpenCode 配置目录（默认 ~/.config/opencode）
  AGENTS_DIR             skills CLI 中心目录（默认 ~/.agents）
EOF
}

# 参数解析：当前仅支持 --help；未知参数按命令行约定退出 2。
for arg in "$@"; do
  case "$arg" in
    -h|--help) usage; exit 0 ;;
    *) err "未知参数：$arg"; usage >&2; exit 2 ;;
  esac
done

if [ "${SKIP_DRAWIO:-0}" = "1" ]; then
  log "==> 跳过 drawio-skill 安装/更新（SKIP_DRAWIO=1）"
  exit 0
fi

# 定位 npx（测试可注入 SKILLS_BIN 指向 fake）。
if [ -z "${SKILLS_BIN:-}" ]; then
  if command -v npx >/dev/null 2>&1; then
    SKILLS_BIN="$(command -v npx)"
  else
    err "未找到 npx（需要 Node.js/npm）。可手动执行："
    err "  npx -y skills@latest add $SOURCE -g -a opencode -s $SKILL_NAME --copy -y"
    exit 127
  fi
fi
if [ ! -x "$SKILLS_BIN" ]; then
  err "SKILLS_BIN 不可执行：$SKILLS_BIN"
  exit 127
fi

run_skills() {
  "$SKILLS_BIN" "${SKILLS_PREFIX[@]}" "$@"
}

# 安装后校验：OpenCode 目标必须存在 SKILL.md。
verify_install() {
  if [ ! -f "$TARGET_SKILL" ]; then
    err "安装命令已返回，但未找到 $TARGET_SKILL"
    err "请检查上方 skills CLI 输出；也可手动重试："
    err "  npx -y skills@latest add $SOURCE -g -a opencode -s $SKILL_NAME --copy -y"
    exit 1
  fi
}

log "==> 检查 $SKILL_NAME 安装状态"
log "    OpenCode 目标：$TARGET_SKILL"
log "    托管中心目录：$MANAGED_DIR"

if [ -f "$MANAGED_SKILL" ]; then
  # 已由 skills CLI 托管：报告可更新性（check 失败不致命），再执行升级（硬失败）。
  log "==> 已检测到 skills CLI 托管副本，检查更新"
  run_skills check "$SKILL_NAME" -g || true
  log "==> 更新 $SKILL_NAME"
  run_skills update "$SKILL_NAME" -g -y
  verify_install
  log "==> $SKILL_NAME 已更新：$TARGET_SKILL"
elif [ -f "$TARGET_SKILL" ]; then
  # 只有 OpenCode 副本、没有托管中心目录：可能是手工/其他工具放入，绝不覆盖。
  err "检测到非托管（非 skills CLI 管理）的同名副本：$TARGET_SKILL"
  err "为避免覆盖你的本地改动，本脚本不会自动替换它。"
  err "请先备份或移除该目录后重跑本脚本："
  err "  mv \"$OC_SKILLS_DIR/$SKILL_NAME\" \"$OC_SKILLS_DIR/${SKILL_NAME}.bak.\$(date +%Y%m%d%H%M%S)\""
  err "  bash scripts/setup-drawio-skill.sh"
  err "或改用 skills CLI 手动托管安装："
  err "  npx -y skills@latest add $SOURCE -g -a opencode -s $SKILL_NAME --copy -y"
  exit 1
else
  # 全新安装。
  log "==> 未安装，通过 skills CLI 安装（全局，仅挂 OpenCode，--copy）"
  mkdir -p "$OC_SKILLS_DIR"
  run_skills add "$SOURCE" -g -a opencode -s "$SKILL_NAME" --copy -y
  verify_install
  log "==> $SKILL_NAME 安装完成：$TARGET_SKILL"
fi

cat <<EOF

    使用说明：该 skill 上游默认 disable-model-invocation（不自动触发），
    需要时在 OpenCode 中按 ID 显式加载（如 @${SKILL_NAME}）。
    可选原生导出/布局依赖：
      brew install --cask drawio   # 导出 PNG/PDF
      brew install graphviz        # 自动布局
EOF
