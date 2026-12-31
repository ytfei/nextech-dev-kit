#!/usr/bin/env bash
# 静态契约测试：每个 mode: primary 的 agent 至少有一个对应的 commands/*.md（frontmatter agent: <id>）。
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
fail() { echo "FAIL: $*" >&2; exit 1; }

echo "==> primary agent → command 覆盖测试"
primary_count=0

for agent in "$ROOT"/agents/*.md; do
  [ -f "$agent" ] || continue
  grep -q '^mode: primary' "$agent" || continue
  primary_count=$((primary_count + 1))
  id="$(basename "$agent" .md)"
  found=""
  for cmd in "$ROOT"/commands/*.md; do
    [ -f "$cmd" ] || continue
    if grep -q "^agent: ${id}$" "$cmd"; then
      found="$cmd"
      break
    fi
  done
  [ -n "$found" ] || fail "primary agent '${id}' 缺少对应 command（commands/*.md 中应有 agent: ${id}）"
  grep -Fq '$ARGUMENTS' "$found" || fail "command ${found#"$ROOT"/} 未使用 \$ARGUMENTS"
  printf '  ok - %s -> %s\n' "$id" "${found#"$ROOT"/}"
done

[ "$primary_count" -gt 0 ] || fail "未找到任何 mode: primary 的 agent"
echo "commands coverage tests passed（$primary_count 个 primary agent）"
