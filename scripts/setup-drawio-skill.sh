#!/usr/bin/env bash
# 幂等安装/更新外部 skill：Agents365-ai/drawio-skill。
#
# 托管方式（自管浅克隆 + rsync）：
#   1. 持久浅克隆上游仓库到本机缓存（--depth 1 --filter=blob:none），
#      规避该大仓库（含大量 PNG/GIF）全量克隆时的断流（curl 18 / early EOF）；
#   2. 取仓库内 skills/drawio-skill/ 用 rsync --delete 同步到 OpenCode 技能目录。
# 不依赖 skills CLI 的克隆/落盘行为；不把上游文件纳入本仓库 Git，
# 也不发布到 OpenViking 共享根（上游为 MITNC-1.0，含再分发限制）。
#
# 状态分支（只依据文件系统，不依赖 CLI JSON）：
#   - 缓存中的 SKILL.md 已存在：fetch 检查更新 → reset 到 FETCH_HEAD → rsync 同步；
#   - 仅 OpenCode 目标有同名副本、无缓存：判定为手工/非托管副本，绝不覆盖，硬失败；
#   - 两者都不存在：浅克隆 → rsync 安装。
#
# 用法：scripts/setup-drawio-skill.sh
#
# 依赖：
#   本脚本还会通过 Homebrew 幂等安装并校验两个必需依赖：
#     - graphviz（dot，自动布局）
#     - draw.io（brew install --cask drawio，原生导出 SVG/PNG）
#   Homebrew 缺失或安装失败均硬失败；SKIP_DRAWIO=1 时跳过（含依赖安装）。
#
# 环境变量：
#   SKIP_DRAWIO=1           跳过本步骤（退出 0，不调用 git/rsync/brew）
#   OPENCODE_CONFIG_DIR     OpenCode 配置目录（默认 ~/.config/opencode）
#   DRAWIO_CACHE_DIR        上游浅克隆缓存（默认 ~/.cache/nextech-dev-kit/drawio-skill-src）
#   DRAWIO_REPO_URL         上游 Git URL（默认 https://github.com/Agents365-ai/drawio-skill.git）
#   BREW_BIN                Homebrew 可执行文件（默认 brew；测试可注入 fake）

set -euo pipefail

SKILL_NAME="drawio-skill"
REPO_SUBDIR="skills/drawio-skill"
REPO_URL="${DRAWIO_REPO_URL:-https://github.com/Agents365-ai/drawio-skill.git}"
BREW_BIN="${BREW_BIN:-brew}"

OC_DIR="${OPENCODE_CONFIG_DIR:-$HOME/.config/opencode}"
OC_SKILLS_DIR="$OC_DIR/skills"
TARGET_DIR="$OC_SKILLS_DIR/$SKILL_NAME"
TARGET_SKILL="$TARGET_DIR/SKILL.md"

CACHE_DIR="${DRAWIO_CACHE_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/nextech-dev-kit/drawio-skill-src}"
SOURCE_SKILL="$CACHE_DIR/$REPO_SUBDIR"
CACHE_SKILL="$SOURCE_SKILL/SKILL.md"

log() { printf '%s\n' "$*"; }
err() { printf '错误：%s\n' "$*" >&2; }

usage() {
  cat <<EOF
用法：scripts/setup-drawio-skill.sh

幂等安装/更新 $REPO_URL 中的 $SKILL_NAME 到 OpenCode（浅克隆 + rsync）。

环境变量：
  SKIP_DRAWIO=1          跳过（含 brew 依赖安装）
  OPENCODE_CONFIG_DIR    OpenCode 配置目录（默认 ~/.config/opencode）
  DRAWIO_CACHE_DIR       上游浅克隆缓存目录
  DRAWIO_REPO_URL        上游 Git URL
  BREW_BIN               Homebrew 可执行文件（默认 brew）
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

for cmd in git rsync; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    err "未找到必需命令 $cmd。可手动安装后重试，或手动克隆并复制 $REPO_SUBDIR 到 $TARGET_DIR。"
    exit 127
  fi
done

# Homebrew 依赖为初始化必装项：graphviz（dot）与 draw.io 桌面端（SVG 导出）。
# 任一缺失则安装，安装后重新确认；失败硬中止。幂等。
ensure_brew_deps() {
  if ! command -v "$BREW_BIN" >/dev/null 2>&1; then
    err "未找到 Homebrew（${BREW_BIN}）。drawio-skill 依赖 graphviz 与 draw.io，请先安装 Homebrew："
    err "  https://brew.sh"
    err "或设置 BREW_BIN 指向可用的 brew 后重试；也可用 SKIP_DRAWIO=1 临时跳过本步骤。"
    exit 127
  fi

  log "==> 检查 Homebrew 依赖（graphviz / draw.io）"
  if "$BREW_BIN" list --versions graphviz >/dev/null 2>&1; then
    log "    graphviz 已安装"
  else
    log "    正在安装 graphviz（brew install graphviz）"
    "$BREW_BIN" install graphviz
    if ! "$BREW_BIN" list --versions graphviz >/dev/null 2>&1; then
      err "graphviz 安装后仍未检测到；请手动执行：brew install graphviz"
      exit 1
    fi
  fi

  if "$BREW_BIN" list --cask --versions drawio >/dev/null 2>&1; then
    log "    draw.io 已安装"
  else
    log "    正在安装 draw.io（brew install --cask drawio）"
    "$BREW_BIN" install --cask drawio
    if ! "$BREW_BIN" list --cask --versions drawio >/dev/null 2>&1; then
      err "draw.io 安装后仍未检测到；请手动执行：brew install --cask drawio"
      exit 1
    fi
  fi
}

ensure_brew_deps

# 把缓存中的 skill 子目录实体同步到 OpenCode 技能目录（--delete 清除上游已删文件）。
# 守卫：源缺 SKILL.md 时绝不执行 rsync --delete，否则空/残缺源会清空受管目标。
sync_to_opencode() {
  if [ ! -f "$SOURCE_SKILL/SKILL.md" ]; then
    err "源不完整（缺少 $SOURCE_SKILL/SKILL.md），拒绝 rsync --delete 以防清空目标：$TARGET_DIR"
    err "请检查上游仓库结构或缓存 $CACHE_DIR 后重试；目标目录保持不变。"
    exit 1
  fi
  mkdir -p "$OC_SKILLS_DIR"
  rsync -a --delete "$SOURCE_SKILL/" "$TARGET_DIR/"
}

verify_install() {
  if [ ! -f "$TARGET_SKILL" ]; then
    err "同步已结束，但未找到 $TARGET_SKILL"
    err "请检查上方 git/rsync 输出；也可手动执行："
    err "  git clone --depth 1 --filter=blob:none $REPO_URL \"$CACHE_DIR\""
    err "  rsync -a --delete \"$SOURCE_SKILL/\" \"$TARGET_DIR/\""
    exit 1
  fi
}

log "==> 检查 $SKILL_NAME 安装状态"
log "    OpenCode 目标：$TARGET_SKILL"
log "    上游缓存目录：$CACHE_DIR"

if [ -f "$CACHE_SKILL" ]; then
  # 已通过本脚本托管：fetch 检查并升级到最新 main，再同步到 OpenCode。
  log "==> 已安装，检查上游更新（浅克隆 fetch）"
  before="$(git -C "$CACHE_DIR" rev-parse HEAD 2>/dev/null || echo unknown)"
  git -C "$CACHE_DIR" fetch --depth 1 origin main
  after="$(git -C "$CACHE_DIR" rev-parse FETCH_HEAD 2>/dev/null || echo unknown)"
  if [ "$before" = "$after" ]; then
    log "    已是最新（${before:0:12}）"
  else
    log "    更新：${before:0:12} -> ${after:0:12}"
  fi
  # 浅克隆工作区可能有残留/漂移，直接对齐到刚 fetch 的提交。
  git -C "$CACHE_DIR" reset --hard FETCH_HEAD >/dev/null
  sync_to_opencode
  verify_install
  log "==> $SKILL_NAME 已同步到最新：$TARGET_DIR"
elif [ -f "$TARGET_SKILL" ]; then
  # 只有 OpenCode 副本、没有本脚本的缓存：可能是手工或其他工具放入，绝不覆盖。
  err "检测到非托管（非本脚本浅克隆管理）的同名副本：$TARGET_SKILL"
  err "为避免覆盖你的本地改动，本脚本不会自动替换它。"
  err "请先备份或移除该目录后重跑："
  err "  mv \"$TARGET_DIR\" \"${TARGET_DIR}.bak.\$(date +%Y%m%d%H%M%S)\""
  err "  bash scripts/setup-drawio-skill.sh"
  exit 1
else
  # 全新安装：浅克隆到持久缓存，再同步 skill 子目录。
  # 若上次克隆中断留下非空缓存（无有效 SKILL.md），git clone 会因目标已存在永久失败；
  # 先把残留改名备份（不盲目 rm -rf），再重新克隆，保证可重复执行。
  if [ -e "$CACHE_DIR" ]; then
    backup="${CACHE_DIR}.partial.$(date +%Y%m%d%H%M%S)"
    log "==> 发现未完成的克隆残留，备份到 $backup 后重试"
    mv "$CACHE_DIR" "$backup"
  fi
  log "==> 未安装，浅克隆上游仓库（--depth 1 --filter=blob:none）"
  mkdir -p "$(dirname "$CACHE_DIR")"
  git clone --depth 1 --filter=blob:none "$REPO_URL" "$CACHE_DIR"
  sync_to_opencode
  verify_install
  log "==> $SKILL_NAME 安装完成：$TARGET_DIR"
fi

cat <<EOF

    使用说明：该 skill 上游默认 disable-model-invocation（不自动触发），
    需要时在 OpenCode 中按 ID 显式加载（如 @${SKILL_NAME}）。
    已确认 Brew 依赖：graphviz（自动布局）+ draw.io（原生 SVG/PNG 导出）。
EOF
