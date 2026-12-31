#!/usr/bin/env bash
# scripts/sync-local.sh 的离线行为测试：在临时 OPENCODE_CONFIG_DIR 中验证 commands 发布。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SYNC_SCRIPT="$SCRIPT_DIR/sync-local.sh"
TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/sync-local-test.XXXXXX")"
trap 'rm -rf "$TEST_ROOT"' EXIT

OC_DIR="$TEST_ROOT/opencode"
mkdir -p "$OC_DIR/commands"
printf '# user custom command\n' > "$OC_DIR/commands/custom.md"

fail() { echo "FAIL: $*" >&2; exit 1; }
assert_contains() {
  local file="$1" needle="$2"
  [ -f "$file" ] || fail "expected file: $file"
  grep -Fq -e "$needle" "$file" || fail "expected '$needle' in $file"
}

echo "==> sync-local.sh commands 发布测试"

# 1. 干跑不写入、不创建任何目录（全新配置目录应保持不存在）。
DRY_OC="$TEST_ROOT/dry-opencode"
OPENCODE_CONFIG_DIR="$DRY_OC" bash "$SYNC_SCRIPT" --dry-run > "$TEST_ROOT/dry-run.out"
[ ! -e "$DRY_OC" ] || fail "dry-run 不应创建 OPENCODE_CONFIG_DIR 或其子目录"
[ ! -e "$OC_DIR/commands/dissect.md" ] || fail "dry-run 不应写入 commands/dissect.md"
assert_contains "$TEST_ROOT/dry-run.out" "dry-run"

# 2. 实际发布：仓库 commands 同步，用户自定义命令保留。
OPENCODE_CONFIG_DIR="$OC_DIR" bash "$SYNC_SCRIPT" --yes > "$TEST_ROOT/apply1.out"
[ -f "$OC_DIR/commands/dissect.md" ] || fail "commands/dissect.md 未发布"
cmp -s "$REPO_ROOT/commands/dissect.md" "$OC_DIR/commands/dissect.md" \
  || fail "commands/dissect.md 内容不一致"
[ -f "$OC_DIR/commands/custom.md" ] || fail "用户自定义命令被删除"
cmp -s <(printf '# user custom command\n') "$OC_DIR/commands/custom.md" \
  || fail "用户自定义命令被改写"
# skill 必须平铺到 skills/<name>/，不能嵌套成 skills/<name>/<name>/。
[ -f "$OC_DIR/skills/opensource-source-dissector/SKILL.md" ] \
  || fail "skill 未平铺发布到 skills/opensource-source-dissector/SKILL.md"
[ ! -e "$OC_DIR/skills/opensource-source-dissector/opensource-source-dissector" ] \
  || fail "skill 被错误嵌套为 skills/<name>/<name>/"

# 3. 重复执行幂等：内容未变化时跳过。
OPENCODE_CONFIG_DIR="$OC_DIR" bash "$SYNC_SCRIPT" --yes > "$TEST_ROOT/apply2.out"
assert_contains "$TEST_ROOT/apply2.out" "内容未变化，跳过 $OC_DIR/commands/dissect.md"

echo "  ok - dry-run / 发布 / 保留用户命令 / 幂等"
echo "sync-local tests passed"
