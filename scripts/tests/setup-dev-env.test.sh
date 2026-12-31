#!/usr/bin/env bash
# scripts/setup-dev-env.sh 的离线行为测试：BREW_BIN 注入与 SKIP_DRAWIO 对 brew 检查的影响。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SETUP_SCRIPT="$SCRIPT_DIR/setup-dev-env.sh"
TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/setup-dev-env-test.XXXXXX")"
trap 'rm -rf "$TEST_ROOT"' EXIT

fail() { echo "FAIL: $*" >&2; exit 1; }
assert_contains() {
  local file="$1" needle="$2"
  grep -Fq -e "$needle" "$file" || fail "expected '$needle' in $file"
}

echo "==> setup-dev-env.sh brew 检查与 SKIP_DRAWIO 测试"

# 1. SKIP_DRAWIO=1 时 brew 只是可选：无 brew 也不应阻断 init，且跳过 drawio 步骤。
set +e
SKIP_CTX7=1 SKIP_DRAWIO=1 BREW_BIN=/nonexistent/brew \
OPENCODE_CONFIG_DIR="$TEST_ROOT/oc-skip" \
  bash "$SETUP_SCRIPT" > "$TEST_ROOT/skip.out" 2>&1
skip_rc=$?
set -e
[ "$skip_rc" -eq 0 ] || { cat "$TEST_ROOT/skip.out" >&2; fail "SKIP_DRAWIO=1 不应被 brew 检查阻断（rc=$skip_rc）"; }
assert_contains "$TEST_ROOT/skip.out" "跳过 drawio-skill"
assert_contains "$TEST_ROOT/skip.out" "未安装（可选"
assert_contains "$TEST_ROOT/skip.out" "[5/5]"
[ -f "$TEST_ROOT/oc-skip/commands/dissect.md" ] || fail "SKIP_DRAWIO=1 仍应发布 commands"
assert_contains "$TEST_ROOT/oc-skip/AGENTS.md" "commit-quality-gate"

# 2. 未跳过 drawio 时，brew 缺失必须作为必需依赖硬失败。
set +e
SKIP_CTX7=1 BREW_BIN=/nonexistent/brew \
OPENCODE_CONFIG_DIR="$TEST_ROOT/oc-required" \
  bash "$SETUP_SCRIPT" > "$TEST_ROOT/required.out" 2>&1
required_rc=$?
set -e
[ "$required_rc" -ne 0 ] || fail "缺少 brew 且未跳过 drawio 时应失败"
assert_contains "$TEST_ROOT/required.out" "未安装（必需）"
[ ! -e "$TEST_ROOT/oc-required/commands/dissect.md" ] || fail "必需依赖失败时不应继续发布"

echo "  ok - SKIP_DRAWIO=1 放宽 brew 检查 / 默认仍硬失败"
echo "setup-dev-env tests passed"
