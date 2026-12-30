#!/usr/bin/env bash
# 将仓库 resources/ 下的文件逐文件发布到 OpenViking 共享资源根。
#
# 映射规则（默认直接铺到共享根）：
#   resources/engineering/git.md -> viking://resources/engineering/git.md
#
# 设计约束：
# - Git 仓库是权威源；OpenViking 是发布副本。
# - 逐文件使用 `ov add-resource <file> --to <uri>`，避免整目录重复导入生成 *_1 副本。
# - 默认只新增/更新；只有 --prune 才删除状态文件记录过、本地已消失的 URI。
# - 不枚举删除 viking://resources 下其他来源的内容。
#
# 用法：
#   scripts/sync-resources.sh [--apply] [--prune] [--no-wait]
#
# 环境变量：
#   OV_RESOURCES_PARENT  目标根，默认 viking://resources
#   RESOURCES_DIR        源目录，默认 <repo>/resources
#   RESOURCE_STATE_FILE  状态 TSV，默认 <repo>/.openviking/resource-sync-state.tsv

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RESOURCES_DIR="${RESOURCES_DIR:-$ROOT/resources}"
PARENT="${OV_RESOURCES_PARENT:-viking://resources}"
STATE_FILE="${RESOURCE_STATE_FILE:-$ROOT/.openviking/resource-sync-state.tsv}"

APPLY=0
PRUNE=0
WAIT=1
for arg in "$@"; do
  case "$arg" in
    --apply) APPLY=1 ;;
    --prune) PRUNE=1 ;;
    --wait) WAIT=1 ;;
    --no-wait) WAIT=0 ;;
    *) echo "未知参数: $arg" >&2; exit 2 ;;
  esac
done

log() { printf '%s\n' "$*"; }
err() { printf '错误：%s\n' "$*" >&2; }

sha256_file() {
  local file="$1"
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$file" | awk '{print $1}'
  else
    shasum -a 256 "$file" | awk '{print $1}'
  fi
}

uri_join() {
  local rel="$1"
  printf '%s/%s' "${PARENT%/}" "$rel"
}

state_lookup() {
  local rel="$1"
  [ -f "$STATE_FILE" ] || return 1
  REL_KEY="$rel" awk -F '\t' '$1 == ENVIRON["REL_KEY"] { print $3 "\t" $2; found=1 } END { exit found ? 0 : 1 }' "$STATE_FILE"
}

is_managed_path() {
  local rel="$1"
  case "$rel" in
    ""|.*|*/.*|*.tmp|*.temp|*.bak|*.swp|*.DS_Store)
      err "不支持的资源路径：$rel"
      exit 2
      ;;
  esac
  if printf '%s' "$rel" | LC_ALL=C grep -q '[[:space:]]'; then
    err "路径含空白，OpenViking 会规范化 URI，请改用连字符/下划线：$rel"
    exit 2
  fi
  return 0
}

if [ ! -d "$RESOURCES_DIR" ]; then
  err "资源目录不存在：$RESOURCES_DIR"
  exit 2
fi

if [ "$APPLY" -eq 1 ] && ! command -v ov >/dev/null 2>&1; then
  err "缺少 ov CLI；请先安装并配置 OpenViking CLI。"
  exit 127
fi

log "==> 发布资源：${RESOURCES_DIR} -> ${PARENT}（apply=${APPLY}, prune=${PRUNE}）"

TMP_STATE="$(mktemp "${TMPDIR:-/tmp}/resource-sync-state.XXXXXX")"
trap 'rm -f "$TMP_STATE"' EXIT

# current_files 保存本次扫描到的相对路径，每行一个。
current_files="$(cd "$RESOURCES_DIR" && find . -type f \
  ! -path '*/.*' \
  ! -name '.DS_Store' \
  ! -name '*.tmp' \
  ! -name '*.temp' \
  ! -name '*.bak' \
  ! -name '*.swp' \
  | sed 's#^\./##' \
  | LC_ALL=C sort)"

# 先做路径校验，任何非法路径都会在写入/发布前中止。
while IFS= read -r rel; do
  [ -n "$rel" ] || continue
  is_managed_path "$rel"
done <<< "$current_files"

added=0
updated=0
unchanged=0
pending_delete=0
deleted=0

remember_state() {
  local rel="$1" uri="$2" hash="$3"
  REL_KEY="$rel" awk -F '\t' '$1 != ENVIRON["REL_KEY"]' "$TMP_STATE" > "$TMP_STATE.next" || true
  mv "$TMP_STATE.next" "$TMP_STATE"
  printf '%s\t%s\t%s\n' "$rel" "$uri" "$hash" >> "$TMP_STATE"
}

assert_managed_delete_uri() {
  local uri="$1"
  local parent_prefix="${PARENT%/}/"
  case "$uri" in
    viking://*) ;;
    *)
      err "拒绝删除非 OpenViking URI：${uri}"
      exit 2
      ;;
  esac
  case "$uri" in
    "$parent_prefix"*) return 0 ;;
    *)
      err "拒绝删除当前目标根之外的 URI：${uri}（PARENT=${PARENT}）"
      exit 2
      ;;
  esac
}

while IFS= read -r rel; do
  [ -n "$rel" ] || continue
  file="$RESOURCES_DIR/$rel"
  target_uri="$(uri_join "$rel")"
  hash="$(sha256_file "$file")"
  old_hash=""
  old_uri=""
  if old_line="$(state_lookup "$rel" 2>/dev/null)"; then
    old_hash="${old_line%%$'\t'*}"
    old_uri="${old_line#*$'\t'}"
  fi

  if [ "$old_hash" = "$hash" ] && [ "$old_uri" = "$target_uri" ]; then
    log "  跳过（未变化）：$rel"
    unchanged=$((unchanged + 1))
    if [ "$APPLY" -eq 1 ]; then
      remember_state "$rel" "$target_uri" "$hash"
    fi
    continue
  fi

  if [ -n "$old_hash" ]; then
    action="更新"
    updated=$((updated + 1))
  else
    action="新增"
    added=$((added + 1))
  fi

  log "  [$action] $rel -> $target_uri"
  if [ "$APPLY" -eq 1 ]; then
    cmd=(ov add-resource "$file" --to "$target_uri")
    [ "$WAIT" -eq 1 ] && cmd+=(--wait)
    if ! "${cmd[@]}"; then
      err "发布失败：${rel}（状态文件未更新）"
      exit 1
    fi
    # 发布成功后记录新 hash；状态文件在整轮成功结束后原子替换。
    remember_state "$rel" "$target_uri" "$hash"
  fi
done <<< "$current_files"

# 处理旧状态中有、当前源目录已没有的文件。只处理状态文件里的精确 URI。
while IFS=$'\t' read -r old_rel old_uri old_hash; do
  # 状态字段顺序：rel <TAB> uri <TAB> hash。
  [ -n "${old_rel:-}" ] || continue
  if printf '%s\n' "$current_files" | grep -Fxq -e "$old_rel"; then
    continue
  fi

  assert_managed_delete_uri "$old_uri"
  pending_delete=$((pending_delete + 1))
  if [ "$PRUNE" -eq 1 ] && [ "$APPLY" -eq 1 ]; then
    log "  [删除] $old_rel -> $old_uri"
    cmd=(ov rm "$old_uri" --recursive)
    [ "$WAIT" -eq 1 ] && cmd+=(--wait)
    if ! "${cmd[@]}"; then
      err "删除失败：${old_uri}（状态文件未更新）"
      exit 1
    fi
    deleted=$((deleted + 1))
  else
    log "  [待清理] ${old_rel} -> ${old_uri}（本地已删除；加 --apply --prune 才删除远端受管资源）"
    # 未实际删除时保留旧状态，便于以后 prune。
    printf '%s\t%s\t%s\n' "$old_rel" "$old_uri" "$old_hash" >> "$TMP_STATE"
  fi
done < <([ -f "$STATE_FILE" ] && cat "$STATE_FILE" || true)

if [ "$APPLY" -eq 1 ]; then
  mkdir -p "$(dirname "$STATE_FILE")"
  mv "$TMP_STATE" "$STATE_FILE"
  trap - EXIT
fi

log "完成：新增 ${added}，更新 ${updated}，跳过 ${unchanged}，待清理 ${pending_delete}，已删除 ${deleted}。"
if [ "$APPLY" -eq 0 ]; then
  log "干跑未写入状态、未调用 ov。确认计划后运行 pnpm sync:resources:apply。"
  if [ "$PRUNE" -eq 1 ]; then
    log "提示：--prune 仅在同时传入 --apply 时执行；当前仍为预演，不会删除任何远端资源。"
  fi
fi
