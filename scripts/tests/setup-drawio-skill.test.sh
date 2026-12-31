#!/usr/bin/env bash
# scripts/setup-drawio-skill.sh 的离线行为测试：用 fake npx 记录调用，不访问网络。
# 覆盖：跳过 / 全新安装 / 已托管更新 / 手工副本保护 / update 硬失败 / add 后校验失败 / 未知参数。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SETUP_SCRIPT="$SCRIPT_DIR/setup-drawio-skill.sh"
TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/setup-drawio-test.XXXXXX")"
trap 'rm -rf "$TEST_ROOT"' EXIT

FAKE_BIN="$TEST_ROOT/bin"
mkdir -p "$FAKE_BIN"

# fake npx：忽略前缀 `-y skills@latest`，按 add/update/check 子命令模拟。
# 通过环境变量接收：CALL_LOG、FAKE_NPX_SCENARIO、FAKE_OC_SKILLS、FAKE_AGENTS_SKILLS。
cat > "$FAKE_BIN/npx" <<'FAKE_NPX'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >> "$CALL_LOG"

cmd=""
for a in "$@"; do
  case "$a" in
    add|update|check) cmd="$a"; break ;;
  esac
done

case "$cmd" in
  add)
    if [ "${FAKE_NPX_SCENARIO:-}" = "install_noop" ]; then
      exit 0
    fi
    mkdir -p "$FAKE_OC_SKILLS/drawio-skill" "$FAKE_AGENTS_SKILLS/drawio-skill"
    printf '# drawio-skill\n' > "$FAKE_OC_SKILLS/drawio-skill/SKILL.md"
    printf '# managed source\n' > "$FAKE_AGENTS_SKILLS/drawio-skill/SKILL.md"
    exit 0
    ;;
  update)
    if [ "${FAKE_NPX_SCENARIO:-}" = "update_fail" ]; then
      echo "fake update failure" >&2
      exit 9
    fi
    mkdir -p "$FAKE_OC_SKILLS/drawio-skill"
    printf '# drawio-skill updated\n' > "$FAKE_OC_SKILLS/drawio-skill/SKILL.md"
    exit 0
    ;;
  check)
    exit 0
    ;;
  *)
    exit 0
    ;;
esac
FAKE_NPX
chmod +x "$FAKE_BIN/npx"

PASS_COUNT=0
fail() {
  echo "FAIL: $*" >&2
  exit 1
}
ok() {
  PASS_COUNT=$((PASS_COUNT + 1))
  printf '  ok - %s\n' "$1"
}

assert_contains() {
  local file="$1" needle="$2"
  [ -f "$file" ] || fail "expected file to exist: $file"
  grep -Fq -e "$needle" "$file" || fail "expected '$needle' in $file"
}

assert_not_contains() {
  local file="$1" needle="$2"
  if [ -f "$file" ] && grep -Fq -e "$needle" "$file"; then
    fail "did not expect '$needle' in $file"
  fi
}

# 为单个用例准备独立目录并运行脚本。
# 用法：run_case <case-name> [env assignments passed via globals] -- args...
# 通过全局变量传入：CASE_SKIP、CASE_SCENARIO、CASE_PRESET（none|managed|manual）
CASE_DIR=""
CALL_LOG=""
run_case() {
  local name="$1"; shift
  CASE_DIR="$TEST_ROOT/$name"
  local oc="$CASE_DIR/oc" agents="$CASE_DIR/agents"
  local oc_skills="$oc/skills" agents_skills="$agents/skills"
  CALL_LOG="$CASE_DIR/calls.log"
  mkdir -p "$oc_skills" "$agents_skills"

  case "${CASE_PRESET:-none}" in
    managed)
      mkdir -p "$agents_skills/drawio-skill" "$oc_skills/drawio-skill"
      printf '# managed source\n' > "$agents_skills/drawio-skill/SKILL.md"
      printf '# installed copy\n' > "$oc_skills/drawio-skill/SKILL.md"
      ;;
    manual)
      mkdir -p "$oc_skills/drawio-skill"
      printf '# hand-placed copy\n' > "$oc_skills/drawio-skill/SKILL.md"
      ;;
    none) : ;;
    *) fail "unknown CASE_PRESET: $CASE_PRESET" ;;
  esac

  set +e
  OPENCODE_CONFIG_DIR="$oc" \
  AGENTS_DIR="$agents" \
  SKILLS_BIN="$FAKE_BIN/npx" \
  CALL_LOG="$CALL_LOG" \
  FAKE_NPX_SCENARIO="${CASE_SCENARIO:-}" \
  FAKE_OC_SKILLS="$oc_skills" \
  FAKE_AGENTS_SKILLS="$agents_skills" \
  SKIP_DRAWIO="${CASE_SKIP:-0}" \
  PATH="$FAKE_BIN:$PATH" \
    bash "$SETUP_SCRIPT" "$@" > "$CASE_DIR/out" 2>&1
  CASE_RC=$?
  set -e
}

echo "==> setup-drawio-skill.sh 离线测试"

# 用例 1：SKIP_DRAWIO=1 直接跳过，退出 0 且不调用 npx。
CASE_SKIP=1 CASE_PRESET=none CASE_SCENARIO=""
run_case skip
[ "$CASE_RC" -eq 0 ] || { cat "$CASE_DIR/out" >&2; fail "skip: expected rc=0, got $CASE_RC"; }
[ ! -e "$CALL_LOG" ] || fail "skip: must not invoke npx"
ok "SKIP_DRAWIO=1 跳过且不调用 npx"

# 用例 2：全新安装 -> add 精确参数，不执行 update，安装后目标存在。
CASE_SKIP=0 CASE_PRESET=none CASE_SCENARIO=""
run_case fresh
[ "$CASE_RC" -eq 0 ] || { cat "$CASE_DIR/out" >&2; fail "fresh: expected rc=0, got $CASE_RC"; }
assert_contains "$CALL_LOG" "add Agents365-ai/drawio-skill -g -a opencode -s drawio-skill --copy -y"
assert_contains "$CALL_LOG" "-a opencode"
assert_contains "$CALL_LOG" "--copy"
assert_not_contains "$CALL_LOG" "update"
[ -f "$CASE_DIR/oc/skills/drawio-skill/SKILL.md" ] || fail "fresh: target SKILL.md must exist after add"
ok "全新安装执行 add 并校验目标"

# 用例 3：已托管（中心目录存在）-> check + update，不再 add。
CASE_SKIP=0 CASE_PRESET=managed CASE_SCENARIO=""
run_case managed
[ "$CASE_RC" -eq 0 ] || { cat "$CASE_DIR/out" >&2; fail "managed: expected rc=0, got $CASE_RC"; }
assert_contains "$CALL_LOG" "check drawio-skill -g"
assert_contains "$CALL_LOG" "update drawio-skill -g -y"
assert_not_contains "$CALL_LOG" "add Agents365-ai/drawio-skill"
ok "已托管走 check + update"

# 用例 4：仅 opencode 目录存在、无中心目录 -> 判定手工副本，硬失败且不覆盖。
CASE_SKIP=0 CASE_PRESET=manual CASE_SCENARIO=""
run_case manual
[ "$CASE_RC" -ne 0 ] || fail "manual: expected non-zero rc"
assert_contains "$CASE_DIR/out" "非托管"
[ ! -e "$CALL_LOG" ] || fail "manual: must not invoke npx (would risk overwrite)"
[ -f "$CASE_DIR/oc/skills/drawio-skill/SKILL.md" ] || fail "manual: existing copy must be left untouched"
grep -Fq "hand-placed copy" "$CASE_DIR/oc/skills/drawio-skill/SKILL.md" \
  || fail "manual: existing file content changed"
ok "手工/非托管副本受保护并硬失败"

# 用例 5：托管分支 update 失败 -> 透传非零退出（硬失败）。
CASE_SKIP=0 CASE_PRESET=managed CASE_SCENARIO="update_fail"
run_case update-fail
[ "$CASE_RC" -ne 0 ] || fail "update_fail: expected non-zero rc"
assert_contains "$CALL_LOG" "update drawio-skill -g -y"
assert_contains "$CASE_DIR/out" "fake update failure"
ok "update 失败硬失败"

# 用例 6：add 返回 0 但未真正落盘 -> 安装后校验失败，硬失败并给手动命令。
CASE_SKIP=0 CASE_PRESET=none CASE_SCENARIO="install_noop"
run_case install-noop
[ "$CASE_RC" -ne 0 ] || fail "install_noop: expected non-zero rc"
assert_contains "$CALL_LOG" "add Agents365-ai/drawio-skill"
assert_contains "$CASE_DIR/out" "Agents365-ai/drawio-skill"
[ ! -f "$CASE_DIR/oc/skills/drawio-skill/SKILL.md" ] || fail "install_noop: target should not exist"
ok "add 后缺少 SKILL.md 时校验失败"

# 用例 7：未知参数 -> 退出 2。
CASE_SKIP=0 CASE_PRESET=none CASE_SCENARIO=""
run_case bad-arg --bogus
[ "$CASE_RC" -eq 2 ] || fail "bad-arg: expected rc=2, got $CASE_RC"
ok "未知参数退出 2"

echo
echo "ALL TESTS PASSED: $PASS_COUNT 个用例。"
