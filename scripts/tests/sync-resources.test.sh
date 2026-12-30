#!/usr/bin/env bash
# scripts/sync-resources.sh 的本地行为测试：用 fake ov 记录调用，不访问网络。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SYNC_SCRIPT="$SCRIPT_DIR/sync-resources.sh"
TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/sync-resources-test.XXXXXX")"
trap 'rm -rf "$TEST_ROOT"' EXIT

FAKE_BIN="$TEST_ROOT/bin"
SRC="$TEST_ROOT/resources"
STATE="$TEST_ROOT/state.tsv"
CALL_LOG="$TEST_ROOT/ov-calls.log"
PARENT="viking://resources/test-parent"

mkdir -p "$FAKE_BIN" "$SRC/standards" "$SRC/team-dir"

cat > "$FAKE_BIN/ov" <<'FAKE_OV'
#!/usr/bin/env bash
set -euo pipefail
args=()
for arg in "$@"; do
  case "$arg" in
    --wait|--no-wait) ;;
    *) args+=("$arg") ;;
  esac
done
printf '%s\n' "${args[*]}" >> "$OV_CALL_LOG"
if [ "${OV_FAKE_FAIL:-0}" = "1" ]; then
  echo "fake ov failure" >&2
  exit 7
fi
exit 0
FAKE_OV
chmod +x "$FAKE_BIN/ov"

export PATH="$FAKE_BIN:$PATH"
export OV_CALL_LOG="$CALL_LOG"
export OV_RESOURCES_PARENT="$PARENT"
export RESOURCES_DIR="$SRC"
export RESOURCE_STATE_FILE="$STATE"

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

assert_contains() {
  local file="$1" needle="$2"
  grep -Fq -e "$needle" "$file" || fail "expected '$needle' in $file"
}

assert_not_contains() {
  local file="$1" needle="$2"
  if [ -f "$file" ] && grep -Fq -e "$needle" "$file"; then
    fail "did not expect '$needle' in $file"
  fi
}

assert_call_count() {
  local expected="$1"
  local actual=0
  [ -f "$CALL_LOG" ] && actual="$(wc -l < "$CALL_LOG" | tr -d ' ')"
  [ "$actual" = "$expected" ] || fail "expected $expected ov calls, got $actual"
}

# 1. 干跑不调用 ov、不写状态。
printf '# One\n' > "$SRC/a.md"
printf '# Two\n' > "$SRC/standards/b.md"
"$SYNC_SCRIPT" > "$TEST_ROOT/dry-run.out"
assert_contains "$TEST_ROOT/dry-run.out" "新增"
assert_contains "$TEST_ROOT/dry-run.out" "$PARENT/a.md"
assert_contains "$TEST_ROOT/dry-run.out" "$PARENT/standards/b.md"
assert_call_count 0
[ ! -e "$STATE" ] || fail "dry-run must not create state file"

# 2. Apply 首次发布：逐文件 --to，保留中文路径。
printf '# 中文文件\n' > "$SRC/team-dir/规范.md"
: > "$CALL_LOG"
"$SYNC_SCRIPT" --apply --no-wait > "$TEST_ROOT/apply1.out"
assert_call_count 3
assert_contains "$CALL_LOG" "add-resource $SRC/a.md --to $PARENT/a.md"
assert_contains "$CALL_LOG" "add-resource $SRC/standards/b.md --to $PARENT/standards/b.md"
assert_contains "$CALL_LOG" "add-resource $SRC/team-dir/规范.md --to $PARENT/team-dir/规范.md"
[ -f "$STATE" ] || fail "apply must write state file"
awk -F '\t' -v p="$PARENT" '$1=="a.md" && $2==p"/a.md" && $3 ~ /^[0-9a-f]{64}$/ {ok=1} END{exit ok?0:1}' "$STATE" \
  || fail "state should contain a.md, target URI and SHA256"
assert_contains "$STATE" "team-dir/规范.md"

# 3. 第二次未变化运行跳过全部文件。
: > "$CALL_LOG"
"$SYNC_SCRIPT" --apply --no-wait > "$TEST_ROOT/apply2.out"
assert_call_count 0
assert_contains "$TEST_ROOT/apply2.out" "跳过"

# 4. 修改一个文件后只发布该文件。
sleep 1
printf '# One changed\n' > "$SRC/a.md"
: > "$CALL_LOG"
"$SYNC_SCRIPT" --apply --no-wait > "$TEST_ROOT/apply3.out"
assert_call_count 1
assert_contains "$CALL_LOG" "add-resource $SRC/a.md --to $PARENT/a.md"

# 4b. 目标根变化时，即使文件哈希未变也应发布到新 URI 并更新状态。
# 使用独立状态，避免父根迁移改变后续删除/prune 场景的 URI。
NEW_PARENT="viking://resources/test-parent-moved"
PARENT_STATE="$TEST_ROOT/parent-state.tsv"
: > "$CALL_LOG"
OV_RESOURCES_PARENT="$NEW_PARENT" RESOURCE_STATE_FILE="$PARENT_STATE" "$SYNC_SCRIPT" --apply --no-wait > "$TEST_ROOT/apply-parent.out"
assert_contains "$CALL_LOG" "add-resource $SRC/a.md --to $NEW_PARENT/a.md"
awk -F '\t' -v p="$NEW_PARENT" '$1=="a.md" && $2==p"/a.md" {ok=1} END{exit ok?0:1}' "$PARENT_STATE" \
  || fail "state URI should migrate when OV_RESOURCES_PARENT changes"

# 5. 本地删除后，不带 --prune 不调用 rm，也不重发未变化文件。
rm "$SRC/standards/b.md"
: > "$CALL_LOG"
"$SYNC_SCRIPT" --apply --no-wait > "$TEST_ROOT/delete-no-prune.out"
assert_call_count 0
assert_contains "$TEST_ROOT/delete-no-prune.out" "待清理"
assert_contains "$TEST_ROOT/delete-no-prune.out" "$PARENT/standards/b.md"

# 6. --prune 删除状态记录过的孤儿；外部资源由调用方通过现有远端状态保护，本脚本不枚举远端。
: > "$CALL_LOG"
"$SYNC_SCRIPT" --apply --prune --no-wait > "$TEST_ROOT/prune.out"
assert_contains "$CALL_LOG" "rm $PARENT/standards/b.md --recursive"
assert_not_contains "$STATE" "standards/b.md"

# 7. 含空白的相对路径会被拒绝，因为 OpenViking 会规范化 URI 并破坏精确状态映射。
mkdir -p "$SRC/bad dir"
printf '# bad name\n' > "$SRC/bad dir/file.md"
set +e
"$SYNC_SCRIPT" --apply --no-wait > "$TEST_ROOT/bad-path.out" 2>&1
bad_code=$?
set -e
[ "$bad_code" -ne 0 ] || fail "whitespace paths should be rejected"
assert_contains "$TEST_ROOT/bad-path.out" "空白"
rm -rf "$SRC/bad dir"

# 8. 本地仍存在的前导连字符文件不能被 grep 选项解析误判为孤儿，prune 不得删除它。
printf '# Dash name\n' > "$SRC/-dash.md"
: > "$CALL_LOG"
"$SYNC_SCRIPT" --apply --prune --no-wait > "$TEST_ROOT/dash-prune.out"
assert_not_contains "$CALL_LOG" "rm "
assert_contains "$CALL_LOG" "add-resource $SRC/-dash.md --to $PARENT/-dash.md"
assert_contains "$STATE" "-dash.md"

# 9. 状态文件中的 URI 若不在当前 OV_RESOURCES_PARENT 作用域内，prune 必须拒绝删除。
OUT_OF_SCOPE_SRC="$TEST_ROOT/out-of-scope-resources"
OUT_OF_SCOPE_STATE="$TEST_ROOT/out-of-scope-state.tsv"
mkdir -p "$OUT_OF_SCOPE_SRC"
printf 'gone.md\tviking://resources/other-root/gone.md\t%s\n' "$(printf 'x' | shasum -a 256 | awk '{print $1}')" > "$OUT_OF_SCOPE_STATE"
: > "$CALL_LOG"
set +e
RESOURCES_DIR="$OUT_OF_SCOPE_SRC" RESOURCE_STATE_FILE="$OUT_OF_SCOPE_STATE" "$SYNC_SCRIPT" --apply --prune --no-wait > "$TEST_ROOT/out-of-scope.out" 2>&1
scope_code=$?
set -e
[ "$scope_code" -ne 0 ] || fail "out-of-scope prune URI should be rejected"
assert_not_contains "$CALL_LOG" "rm viking://resources/other-root/gone.md"
assert_contains "$TEST_ROOT/out-of-scope.out" "当前目标根之外"

# 10. ov 发布失败时保留失败前已落盘的完整状态，且不记录失败文件。
cp "$STATE" "$TEST_ROOT/state-before-failure.tsv"
printf '# Fail me\n' > "$SRC/fail.md"
export OV_FAKE_FAIL=1
set +e
"$SYNC_SCRIPT" --apply --no-wait > "$TEST_ROOT/fail.out" 2>&1
code=$?
set -e
export OV_FAKE_FAIL=0
[ "$code" -ne 0 ] || fail "script should fail when ov fails"
assert_not_contains "$STATE" "fail.md"
cmp -s "$STATE" "$TEST_ROOT/state-before-failure.tsv" \
  || fail "state file must remain unchanged after a failed publish"

echo "sync-resources tests passed"
