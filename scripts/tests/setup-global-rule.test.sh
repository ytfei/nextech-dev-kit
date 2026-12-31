#!/usr/bin/env bash
# scripts/setup-global-rule.sh 的离线行为测试：保留已有 AGENTS.md、幂等写入标记块、更新旧块。
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCRIPT="$ROOT/scripts/setup-global-rule.sh"
TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/setup-global-rule-test.XXXXXX")"
trap 'rm -rf "$TEST_ROOT"' EXIT

fail() { echo "FAIL: $*" >&2; exit 1; }
assert_contains() {
  local file="$1" needle="$2"
  [ -f "$file" ] || fail "expected file: $file"
  grep -Fq -e "$needle" "$file" || fail "expected '$needle' in $file"
}
marker_count() {
  local file="$1" marker="$2"
  grep -Fc -e "$marker" "$file" 2>/dev/null || true
}
run_setup() {
  OPENCODE_CONFIG_DIR="$1" bash "$SCRIPT" > "$2" 2>&1
}

echo "==> setup-global-rule.sh 测试"

# 1. 空目录：创建 AGENTS.md 并写入标记块。
OC_EMPTY="$TEST_ROOT/oc-empty"
run_setup "$OC_EMPTY" "$TEST_ROOT/empty.out"
AGENTS="$OC_EMPTY/AGENTS.md"
assert_contains "$AGENTS" "<!-- nextech-dev-kit:commit-quality-gate:start -->"
assert_contains "$AGENTS" "git commit"
assert_contains "$AGENTS" "pre-commit"
assert_contains "$AGENTS" "<!-- nextech-dev-kit:commit-quality-gate:end -->"

# 2. 重复执行幂等：不重复追加、内容不变。
cp "$AGENTS" "$TEST_ROOT/agents-once.md"
run_setup "$OC_EMPTY" "$TEST_ROOT/empty2.out"
cmp -s "$AGENTS" "$TEST_ROOT/agents-once.md" || fail "second run must be idempotent"
[ "$(marker_count "$AGENTS" '<!-- nextech-dev-kit:commit-quality-gate:start -->')" = "1" ] \
  || fail "marker must appear once"

# 3. 已有自定义内容：保留原内容并追加标记块。
OC_EXISTING="$TEST_ROOT/oc-existing"
mkdir -p "$OC_EXISTING"
printf '# 用户的全局指令\n\n- 保留这段内容\n' > "$OC_EXISTING/AGENTS.md"
run_setup "$OC_EXISTING" "$TEST_ROOT/existing.out"
assert_contains "$OC_EXISTING/AGENTS.md" "用户的全局指令"
assert_contains "$OC_EXISTING/AGENTS.md" "保留这段内容"
assert_contains "$OC_EXISTING/AGENTS.md" "<!-- nextech-dev-kit:commit-quality-gate:start -->"

# 4. 已存在旧标记块：原地替换且标记只保留一份。
OC_STALE="$TEST_ROOT/oc-stale"
mkdir -p "$OC_STALE"
cat > "$OC_STALE/AGENTS.md" <<'EOF'
# 头部

<!-- nextech-dev-kit:commit-quality-gate:start -->
STALE CONTENT
<!-- nextech-dev-kit:commit-quality-gate:end -->

# 尾部
EOF
run_setup "$OC_STALE" "$TEST_ROOT/stale.out"
if grep -Fq 'STALE CONTENT' "$OC_STALE/AGENTS.md"; then
  fail "stale block content should be replaced"
fi
assert_contains "$OC_STALE/AGENTS.md" "头部"
assert_contains "$OC_STALE/AGENTS.md" "尾部"
[ "$(marker_count "$OC_STALE/AGENTS.md" '<!-- nextech-dev-kit:commit-quality-gate:start -->')" = "1" ] \
  || fail "replaced block must appear once"

echo "  ok - 创建 / 幂等 / 保留既有内容 / 替换旧块"
echo "setup-global-rule tests passed"
