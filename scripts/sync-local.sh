#!/usr/bin/env bash
# 将仓库内的 agents/、commands/ 与 skills/ 以实体副本发布到本机 OpenCode 全局目录：
#   ~/.config/opencode/agents
#   ~/.config/opencode/commands
#   ~/.config/opencode/skills
#
# 设计约束：
# - 只发布本仓库内容；全局 skills 下可能存在非本仓库条目（如 browseros-neo），默认绝不删除。
# - commands 逐文件发布，保留用户自定义命令；同内容跳过，变更前备份到
#   ~/.cache/nextech-dev-kit/backup/<时间戳>/。
# - 目标若是指向本仓库的软链或已有目录/文件，先整体备份到
#   ~/.cache/nextech-dev-kit/backup/<时间戳>/ 再替换为实体副本。
# - 不触碰 ~/.config/opencode/AGENTS.md（那是全局协作指令，不是本仓库文件）。
#
# 用法：
#   pnpm sync:local                 复制发布（交互确认替换）
#   pnpm sync:local -- --yes        跳过确认（init:env 内部使用）
#   pnpm sync:local -- --dry-run    只打印将要执行的 rsync 计划
#   pnpm sync:local -- --prune      额外删除全局目标中仓库已不存在的受管条目

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OC_DIR="${OPENCODE_CONFIG_DIR:-$HOME/.config/opencode}"
AGENTS_DST="$OC_DIR/agents"
COMMANDS_DST="$OC_DIR/commands"
SKILLS_DST="$OC_DIR/skills"
BACKUP_ROOT="${XDG_CACHE_HOME:-$HOME/.cache}/nextech-dev-kit/backup"

YES=0
DRY_RUN=0
PRUNE=0
for arg in "$@"; do
  case "$arg" in
    --yes|-y) YES=1 ;;
    --dry-run) DRY_RUN=1 ;;
    --prune) PRUNE=1 ;;
    --) : ;;  # pnpm 转发参数时可能带的分隔符，忽略
    *) echo "未知参数: $arg" >&2; exit 2 ;;
  esac
done

TS="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$BACKUP_ROOT/$TS"

log() { printf '%s\n' "$*"; }
run() {
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "  [dry-run] $*"
  else
    "$@"
  fi
}

# rsync 退出码 24 = 部分文件在传输中消失（空目录/无变更场景常见），视为成功。
rsync_ok() {
  set +e
  rsync "$@"
  local code=$?
  set -e
  if [ "$code" -ne 0 ] && [ "$code" -ne 24 ]; then
    echo "rsync 失败，退出码 $code" >&2
    exit "$code"
  fi
}

# 比较源目录与目标目录内容是否一致（checksum，排除噪声文件）。
# 目标为软链或不存在时一律视为不一致。
# 用法：content_same <src-dir> <dst-dir>；一致返回 0。
content_same() {
  local src="$1" dst="$2"
  [ -d "$dst" ] && [ ! -L "$dst" ] || return 1
  local out
  out="$(rsync -anc --delete \
    --exclude '.DS_Store' --exclude '__pycache__/' --exclude '.git/' \
    "$src/" "$dst/" 2>/dev/null)"
  [ -z "$out" ]
}

# 若目标已存在（含软链），备份后删除，为实体副本腾出位置。
# 用法：replace_target <path> [src-dir]
# 提供 src-dir 且与目标内容一致时，直接跳过（不备份、不替换）。
replace_target() {
  local p="$1" src="${2:-}"
  [ -e "$p" ] || [ -L "$p" ] || return 0

  if [ -n "$src" ] && [ -d "$src" ] && content_same "$src" "$p"; then
    echo "  内容未变化，跳过 $p"
    return 0
  fi

  local answer=""
  if [ "$YES" -ne 1 ] && [ "$DRY_RUN" -ne 1 ]; then
    read -r -p "目标 $p 已存在，将备份到 $BACKUP_DIR 并替换为副本，继续？[y/N] " answer
    case "$answer" in
      y|Y|yes|YES) ;;
      *) echo "已取消。"; exit 1 ;;
    esac
  fi

  if [ "$DRY_RUN" -eq 1 ]; then
    echo "  [dry-run] 将备份并移除 $p"
    return 0
  fi

  mkdir -p "$BACKUP_DIR"
  local base
  base="$(basename "$p")"
  mv "$p" "$BACKUP_DIR/$base"
  echo "  已备份 $p -> $BACKUP_DIR/$base"
}

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || { echo "错误：缺少命令 $1" >&2; exit 127; }
}
require_cmd rsync
[ "$DRY_RUN" -eq 1 ] || mkdir -p "$OC_DIR"

log "==> 发布 agents -> $AGENTS_DST"
if [ -d "$ROOT/agents" ]; then
  replace_target "$AGENTS_DST" "$ROOT/agents"
  if [ "$DRY_RUN" -eq 1 ]; then
    rsync -a --dry-run --itemize-changes \
      --exclude '.DS_Store' --exclude '__pycache__/' --exclude '.git/' \
      "$ROOT/agents/" "$AGENTS_DST/" || true
  else
    mkdir -p "$AGENTS_DST"
    rsync_ok -a --itemize-changes \
      --exclude '.DS_Store' --exclude '__pycache__/' --exclude '.git/' \
      "$ROOT/agents/" "$AGENTS_DST/"
    log "  agents 已更新（$(find "$AGENTS_DST" -type f | wc -l | tr -d ' ') 个文件）"
  fi
else
  log "  跳过：仓库无 agents/ 目录"
fi

log "==> 发布 commands -> $COMMANDS_DST"
if [ -d "$ROOT/commands" ]; then
  [ "$DRY_RUN" -eq 1 ] || mkdir -p "$COMMANDS_DST"
  published=0
  while IFS= read -r src; do
    [ -n "$src" ] || continue
    rel="${src#"$ROOT/commands"/}"
    dst="$COMMANDS_DST/$rel"
    if [ -f "$dst" ] && [ ! -L "$dst" ] && cmp -s "$src" "$dst"; then
      echo "  内容未变化，跳过 $dst"
      continue
    fi
    if [ "$DRY_RUN" -eq 1 ]; then
      if [ -e "$dst" ] || [ -L "$dst" ]; then
        echo "  [dry-run] 将备份并更新 $dst"
      else
        echo "  [dry-run] 新增 $dst"
      fi
      continue
    fi
    if [ -e "$dst" ] || [ -L "$dst" ]; then
      mkdir -p "$(dirname "$BACKUP_DIR/commands/$rel")"
      mv "$dst" "$BACKUP_DIR/commands/$rel"
      echo "  已备份 $dst -> $BACKUP_DIR/commands/$rel"
    fi
    mkdir -p "$(dirname "$dst")"
    rsync_ok -a --itemize-changes "$src" "$dst"
    published=$((published + 1))
  done < <(find "$ROOT/commands" -type f ! -name '.DS_Store' | sort)
  if [ "$DRY_RUN" -ne 1 ]; then
    log "  commands 已更新（更新 $published 个文件）"
  fi
else
  log "  跳过：仓库无 commands/ 目录"
fi

log "==> 发布 skills（team + personal 拍平到同一目录）-> $SKILLS_DST"
if [ -d "$ROOT/skills" ]; then
  [ "$DRY_RUN" -eq 1 ] || mkdir -p "$SKILLS_DST"
  shopt -s nullglob

  # 收集仓库内全部 skill（跨 team/personal）为 "name=category" 行，并做同名冲突检查。
  # 兼容 macOS Bash 3.2（不使用关联数组）。
  skill_entries=""
  for category in team personal; do
    cat_dir="$ROOT/skills/$category"
    [ -d "$cat_dir" ] || continue
    for src in "$cat_dir"/*/; do
      [ -f "${src}SKILL.md" ] || continue
      name="$(basename "$src")"
      if printf '%s\n' "$skill_entries" | grep -q "^${name}="; then
        prev="$(printf '%s\n' "$skill_entries" | sed -n "s/^${name}=//p" | head -1)"
        echo "错误：skill 名 '$name' 同时在 $prev 与 ${category}，本地拍平发布冲突，请重命名。" >&2
        exit 1
      fi
      skill_entries="${skill_entries}${name}=${category}
"
    done
  done

  # 逐项发布，不区分 team/personal；同名条目已存在时备份后替换，
  # 从而保留 browseros-neo 等非本仓库目录。
  while IFS= read -r entry; do
    [ -n "$entry" ] || continue
    name="${entry%%=*}"
    category="${entry#*=}"
    src="$ROOT/skills/$category/$name"
    dst="$SKILLS_DST/$name"
    if [ -e "$dst" ] || [ -L "$dst" ]; then
      replace_target "$dst" "$src"
    fi
    if [ "$DRY_RUN" -eq 1 ]; then
      echo "  [dry-run] rsync [$category] $src -> $dst"
      rsync -a --dry-run --itemize-changes \
        --exclude '.DS_Store' --exclude '__pycache__/' --exclude '.git/' \
        "$src/" "$dst/" || true
    else
      mkdir -p "$dst"
      rsync_ok -a --delete --itemize-changes \
        --exclude '.DS_Store' --exclude '__pycache__/' --exclude '.git/' \
        "$src/" "$dst/"
      log "  skill 已更新：${name}（${category}）"
    fi
  done <<< "$skill_entries"

  if [ "$PRUNE" -eq 1 ]; then
    log "==> --prune：删除 $SKILLS_DST 中不属于本仓库的 skill 目录（含外部 skill，慎用）"
    for dst in "$SKILLS_DST"/*/; do
      sname="$(basename "$dst")"
      if ! printf '%s\n' "$skill_entries" | grep -q "^${sname}="; then
        if [ "$DRY_RUN" -eq 1 ]; then
          echo "  [dry-run] 将删除 ${dst}（非本仓库 skill）"
        else
          rm -rf "$dst"
          log "  已删除 $dst"
        fi
      fi
    done
  fi
else
  log "  跳过：仓库无 skills/ 目录"
fi

if [ "$DRY_RUN" -eq 1 ]; then
  log "==> dry-run 完成，未做任何修改。"
else
  log "==> 完成。重启或 /reload OpenCode 会话后生效；可用 pnpm agent:run <name> \"...\" 验证。"
  if [ -d "$BACKUP_DIR" ]; then
    log "旧版本备份在：$BACKUP_DIR"
  fi
fi
