#!/usr/bin/env bash
# 将 NexTech 通用“提交前质量检查”规则作为标记块写入 OpenCode 全局 AGENTS.md。
# 只维护标记块内部内容，保留文件其余用户内容；可重复执行。
#
# 目标文件：$OPENCODE_CONFIG_DIR/AGENTS.md（默认 ~/.config/opencode/AGENTS.md）
# 规则源：resources/shared-engineering/templates/global/commit-rule.md

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OC_DIR="${OPENCODE_CONFIG_DIR:-$HOME/.config/opencode}"
AGENTS_FILE="$OC_DIR/AGENTS.md"
RULE_SRC="${GLOBAL_RULE_SRC:-$ROOT/resources/shared-engineering/templates/global/commit-rule.md}"
START='<!-- nextech-dev-kit:commit-quality-gate:start -->'
END='<!-- nextech-dev-kit:commit-quality-gate:end -->'

if [ ! -f "$RULE_SRC" ]; then
  echo "错误：找不到全局规则模板：$RULE_SRC" >&2
  exit 1
fi

if [ -f "$AGENTS_FILE" ]; then
  start_count="$(grep -Fc -e "$START" "$AGENTS_FILE" || true)"
  end_count="$(grep -Fc -e "$END" "$AGENTS_FILE" || true)"
  if [ "$start_count" != "$end_count" ] || [ "$start_count" -gt 1 ]; then
    echo "错误：$AGENTS_FILE 中 commit-quality-gate 标记块数量异常（start=$start_count, end=$end_count），请先手动检查。" >&2
    exit 1
  fi
fi

mkdir -p "$OC_DIR"
tmp="$(mktemp "${TMPDIR:-/tmp}/nextech-global-rule.XXXXXX")"
trap 'rm -f "$tmp"' EXIT

if [ -f "$AGENTS_FILE" ]; then
  awk -v start="$START" -v end="$END" -v rule="$RULE_SRC" '
    function emit_rule(  line) {
      print start
      while ((getline line < rule) > 0) print line
      close(rule)
      print end
    }
    BEGIN { in_block=0; replaced=0; printed=0 }
    $0 == start {
      if (!replaced) { emit_rule(); replaced=1 }
      in_block=1
      next
    }
    in_block {
      if ($0 == end) in_block=0
      next
    }
    { print; printed++ }
    END {
      if (!replaced) {
        if (printed > 0) print ""
        emit_rule()
      }
    }
  ' "$AGENTS_FILE" > "$tmp"
else
  awk -v start="$START" -v end="$END" -v rule="$RULE_SRC" '
    function emit_rule(  line) {
      print start
      while ((getline line < rule) > 0) print line
      close(rule)
      print end
    }
    BEGIN { emit_rule() }
  ' > "$tmp"
fi

if [ -f "$AGENTS_FILE" ] && cmp -s "$tmp" "$AGENTS_FILE"; then
  echo "==> 全局 commit 质量规则已是最新：$AGENTS_FILE"
else
  if [ -f "$AGENTS_FILE" ]; then
    cat "$tmp" > "$AGENTS_FILE"
  else
    mv "$tmp" "$AGENTS_FILE"
  fi
  echo "==> 已更新全局 commit 质量规则：$AGENTS_FILE"
fi
