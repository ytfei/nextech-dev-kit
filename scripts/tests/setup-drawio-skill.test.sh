#!/usr/bin/env bash
# scripts/setup-drawio-skill.sh 的离线行为测试：用 fake git/rsync/brew 记录调用，不访问网络。
# 覆盖：跳过 / 全新浅克隆安装 / 已安装检查更新并同步 / 手工副本保护 /
#       克隆失败硬失败 / 同步后校验失败硬失败 / 未知参数 / brew 依赖必装。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SETUP_SCRIPT="$SCRIPT_DIR/setup-drawio-skill.sh"
TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/setup-drawio-test.XXXXXX")"
trap 'rm -rf "$TEST_ROOT"' EXIT

FAKE_BIN="$TEST_ROOT/bin"
mkdir -p "$FAKE_BIN"

# ---- fake git：只识别 clone / fetch / rev-parse，其余静默成功 ----
cat > "$FAKE_BIN/git" <<'FAKE_GIT'
#!/usr/bin/env bash
set -euo pipefail
printf 'git %s\n' "$*" >> "$CALL_LOG"
sub=""
for a in "$@"; do
  case "$a" in clone|fetch|rev-parse|reset) sub="$a"; break ;; esac
done
case "$sub" in
  clone)
    # 最后一个参数是目标目录
    target="${!#}"
    if [ "${FAKE_GIT_FAIL:-0}" = "1" ]; then
      # 模拟传输中断：已创建叶子目录并留下残文件，但没有有效 SKILL.md。
      echo "fake git clone failure" >&2
      mkdir -p "$target"
      printf 'partial\n' > "$target/.partial-marker"
      exit 18
    fi
    mkdir -p "$target/skills/drawio-skill"
    printf '# drawio-skill\n' > "$target/skills/drawio-skill/SKILL.md"
    ;;
  rev-parse)
    if [ "${FAKE_GIT_FAIL:-0}" = "1" ]; then exit 128; fi
    echo "${FAKE_GIT_SHA:-abc123}"
    ;;
  fetch)
    if [ "${FAKE_GIT_FAIL:-0}" = "1" ]; then exit 128; fi
    ;;
  reset)
    # 模拟上游重构/源丢失：reset 后删除托管源里的 SKILL.md。
    if [ "${FAKE_RESET_DELETE:-0}" = "1" ] && [ -n "${FAKE_SOURCE_SKILL:-}" ]; then
      rm -f "$FAKE_SOURCE_SKILL"
    fi
    ;;
  *) : ;;
esac
exit 0
FAKE_GIT

# ---- fake rsync：把 <src>/ 复制到 <dst>/，并记录完整参数 ----
cat > "$FAKE_BIN/rsync" <<'FAKE_RSYNC'
#!/usr/bin/env bash
set -euo pipefail
printf 'rsync %s\n' "$*" >> "$CALL_LOG"
if [ "${FAKE_RSYNC_FAIL:-0}" = "1" ]; then
  echo "fake rsync failure" >&2
  exit 23
fi
src="" dst=""
for a in "$@"; do
  case "$a" in
    -*) : ;;
    *) if [ -z "$src" ]; then src="$a"; else dst="$a"; fi ;;
  esac
done
[ -n "$src" ] && [ -n "$dst" ] || exit 0
mkdir -p "$dst"
cp -R "$src/." "$dst/"
exit 0
FAKE_RSYNC
# ---- fake brew：模拟 list/install，状态由环境变量与 state 文件驱动 ----
cat > "$FAKE_BIN/brew" <<'FAKE_BREW'
#!/usr/bin/env bash
set -euo pipefail
printf 'brew %s\n' "$*" >> "$CALL_LOG"
cmd="${1:-}"
case "$cmd" in
  list)
    pkg="${!#}"
    if [ "$pkg" = "graphviz" ]; then
      if [ "${FAKE_BREW_GRAPHVIZ_INSTALLED:-1}" = "1" ] || [ -f "${FAKE_BREW_STATE_DIR:-/nonexistent}/graphviz" ]; then
        echo "graphviz 15.0.0"
        exit 0
      fi
      exit 1
    elif [ "$pkg" = "drawio" ]; then
      if [ "${FAKE_BREW_DRAWIO_INSTALLED:-1}" = "1" ] || [ -f "${FAKE_BREW_STATE_DIR:-/nonexistent}/drawio" ]; then
        echo "drawio 30.0.0"
        exit 0
      fi
      exit 1
    fi
    exit 1
    ;;
  install)
    if [ "${FAKE_BREW_INSTALL_FAIL:-0}" = "1" ]; then
      echo "fake brew install failure" >&2
      exit 1
    fi
    pkg="${!#}"
    if [ -n "${FAKE_BREW_STATE_DIR:-}" ]; then
      mkdir -p "$FAKE_BREW_STATE_DIR"
      : > "$FAKE_BREW_STATE_DIR/$pkg"
    fi
    exit 0
    ;;
  *) : ;;
esac
exit 0
FAKE_BREW
chmod +x "$FAKE_BIN/git" "$FAKE_BIN/rsync" "$FAKE_BIN/brew"

PASS_COUNT=0
fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { PASS_COUNT=$((PASS_COUNT + 1)); printf '  ok - %s\n' "$1"; }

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

# 用例运行器：通过环境变量传预置/故障，参数透传给脚本。
CASE_DIR="" CALL_LOG="" CASE_RC=0
run_case() {
  local name="$1"; shift
  CASE_DIR="$TEST_ROOT/$name"
  local oc="$CASE_DIR/oc" cache="$CASE_DIR/cache"
  CALL_LOG="$CASE_DIR/calls.log"
  mkdir -p "$oc/skills" "$cache"

  case "${CASE_PRESET:-none}" in
    installed)
      # 已安装：缓存是 git 仓库，opencode 目标有旧副本。
      mkdir -p "$cache/skills/drawio-skill" "$cache/.git" "$oc/skills/drawio-skill"
      printf '# cached skill\n' > "$cache/skills/drawio-skill/SKILL.md"
      printf '# old installed copy\n' > "$oc/skills/drawio-skill/SKILL.md"
      ;;
    manual)
      # 仅 opencode 手工副本，无缓存。
      mkdir -p "$oc/skills/drawio-skill"
      printf '# hand-placed copy\n' > "$oc/skills/drawio-skill/SKILL.md"
      ;;
    none) : ;;
    *) fail "unknown CASE_PRESET: $CASE_PRESET" ;;
  esac

  set +e
  OPENCODE_CONFIG_DIR="$oc" \
  DRAWIO_CACHE_DIR="$cache" \
  SKIP_DRAWIO="${CASE_SKIP:-0}" \
  BREW_BIN="${CASE_BREW_BIN:-brew}" \
  CALL_LOG="$CALL_LOG" \
  FAKE_GIT_FAIL="${CASE_GIT_FAIL:-0}" \
  FAKE_RSYNC_FAIL="${CASE_RSYNC_FAIL:-0}" \
  FAKE_RESET_DELETE="${CASE_RESET_DELETE:-0}" \
  FAKE_SOURCE_SKILL="$cache/skills/drawio-skill/SKILL.md" \
  FAKE_BREW_GRAPHVIZ_INSTALLED="${CASE_BREW_GRAPHVIZ:-1}" \
  FAKE_BREW_DRAWIO_INSTALLED="${CASE_BREW_DRAWIO:-1}" \
  FAKE_BREW_INSTALL_FAIL="${CASE_BREW_FAIL:-0}" \
  FAKE_BREW_STATE_DIR="$CASE_DIR/brew-state" \
  PATH="$FAKE_BIN:$PATH" \
    bash "$SETUP_SCRIPT" "$@" > "$CASE_DIR/out" 2>&1
  CASE_RC=$?
  set -e
}

echo "==> setup-drawio-skill.sh 离线测试（浅克隆 + rsync）"

# 用例 1：SKIP_DRAWIO=1 跳过，退出 0，不调用 git/rsync。
CASE_SKIP=1 CASE_PRESET=none CASE_GIT_FAIL=0 CASE_RSYNC_FAIL=0
run_case skip
[ "$CASE_RC" -eq 0 ] || { cat "$CASE_DIR/out" >&2; fail "skip rc=$CASE_RC"; }
[ ! -e "$CALL_LOG" ] || fail "skip: must not invoke git/rsync/brew"
ok "SKIP_DRAWIO=1 跳过且不调用 git/rsync/brew"

# 用例 2：全新安装 -> 浅克隆 + rsync，目标落盘，不执行 fetch 更新。
CASE_SKIP=0 CASE_PRESET=none CASE_GIT_FAIL=0 CASE_RSYNC_FAIL=0
run_case fresh
[ "$CASE_RC" -eq 0 ] || { cat "$CASE_DIR/out" >&2; fail "fresh rc=$CASE_RC"; }
assert_contains "$CALL_LOG" "git clone --depth 1 --filter=blob:none"
assert_contains "$CALL_LOG" "skills/drawio-skill"
assert_contains "$CALL_LOG" "rsync -a --delete"
assert_not_contains "$CALL_LOG" "git fetch"
[ -f "$CASE_DIR/oc/skills/drawio-skill/SKILL.md" ] || fail "fresh: 目标 SKILL.md 必须存在"
ok "全新安装浅克隆并 rsync 到 opencode"

# 用例 3：已安装 -> 走 fetch 检查更新 + rsync，不重新 clone；旧副本被刷新。
CASE_SKIP=0 CASE_PRESET=installed CASE_GIT_FAIL=0 CASE_RSYNC_FAIL=0
run_case installed
[ "$CASE_RC" -eq 0 ] || { cat "$CASE_DIR/out" >&2; fail "installed rc=$CASE_RC"; }
assert_contains "$CALL_LOG" "git -C"
assert_contains "$CALL_LOG" "fetch"
assert_contains "$CALL_LOG" "rsync -a --delete"
assert_not_contains "$CALL_LOG" "clone"
assert_contains "$CASE_DIR/oc/skills/drawio-skill/SKILL.md" "cached skill"
ok "已安装走 fetch 更新并重新同步"

# 用例 4：仅 opencode 手工副本、无缓存 -> 保护，硬失败且不覆盖、不联网。
CASE_SKIP=0 CASE_PRESET=manual CASE_GIT_FAIL=0 CASE_RSYNC_FAIL=0
run_case manual
[ "$CASE_RC" -ne 0 ] || fail "manual: expected non-zero"
assert_contains "$CASE_DIR/out" "非托管"
if [ -f "$CALL_LOG" ] && grep -Eq '^(git|rsync) ' "$CALL_LOG"; then
  fail "manual: must not invoke git/rsync"
fi
grep -Fq "hand-placed copy" "$CASE_DIR/oc/skills/drawio-skill/SKILL.md" || fail "manual: 原文件被改动"
ok "手工/非托管副本受保护并硬失败"

# 用例 5：clone 失败 -> 硬失败、非零退出。
CASE_SKIP=0 CASE_PRESET=none CASE_GIT_FAIL=1 CASE_RSYNC_FAIL=0
run_case clone-fail
[ "$CASE_RC" -ne 0 ] || fail "clone-fail: expected non-zero"
assert_contains "$CALL_LOG" "clone"
assert_contains "$CASE_DIR/out" "fake git clone failure"
ok "克隆失败硬失败"

# 用例 6：rsync 失败（或同步后缺文件）-> 硬失败。
CASE_SKIP=0 CASE_PRESET=none CASE_GIT_FAIL=0 CASE_RSYNC_FAIL=1
run_case rsync-fail
[ "$CASE_RC" -ne 0 ] || fail "rsync-fail: expected non-zero"
assert_contains "$CALL_LOG" "rsync"
ok "同步失败硬失败"

# 用例 7：未知参数 -> 退出 2。
CASE_SKIP=0 CASE_PRESET=none CASE_GIT_FAIL=0 CASE_RSYNC_FAIL=0
run_case bad-arg --bogus
[ "$CASE_RC" -eq 2 ] || fail "bad-arg rc=$CASE_RC"
ok "未知参数退出 2"

# 用例 8：update 分支 reset 后源 SKILL.md 丢失（模拟上游重构/TOCTOU），
#         必须在 rsync --delete 前拒绝并保留目标已有文件。
CASE_SKIP=0 CASE_PRESET=installed CASE_GIT_FAIL=0 CASE_RSYNC_FAIL=0 CASE_RESET_DELETE=1
run_case missing-source
[ "$CASE_RC" -ne 0 ] || fail "missing-source: expected non-zero"
assert_contains "$CASE_DIR/out" "源不完整"
# 守卫必须发生在 rsync 之前（不允许调用 rsync --delete 清空目标）。
if [ -f "$CALL_LOG" ] && grep -Fq "rsync" "$CALL_LOG"; then
  fail "missing-source: must not invoke rsync when source incomplete"
fi
grep -Fq "old installed copy" "$CASE_DIR/oc/skills/drawio-skill/SKILL.md" \
  || fail "missing-source: 目标既有文件被破坏"
ok "rsync 前校验源完整性，拒绝清空目标"

# 用例 9：首次 clone 中断留下非空残留，重跑应把残留挪走后成功（幂等可恢复）。
PART_DIR="$TEST_ROOT/partial-retry"
PART_OC="$PART_DIR/oc"; PART_CACHE="$PART_DIR/cache"; PART_LOG="$PART_DIR/calls.log"
mkdir -p "$PART_OC/skills"
run_part() {
  set +e
  OPENCODE_CONFIG_DIR="$PART_OC" \
  DRAWIO_CACHE_DIR="$PART_CACHE" \
  CALL_LOG="$PART_LOG" \
  FAKE_GIT_FAIL="$1" \
  FAKE_RSYNC_FAIL=0 FAKE_RESET_DELETE=0 \
  FAKE_SOURCE_SKILL="$PART_CACHE/skills/drawio-skill/SKILL.md" \
  PATH="$FAKE_BIN:$PATH" \
    bash "$SETUP_SCRIPT" > "$PART_DIR/out$2" 2>&1
  PART_RC=$?
  set -e
}
run_part 1 first
[ "$PART_RC" -ne 0 ] || fail "partial-retry: 首次 clone 失败应非零"
[ -f "$PART_CACHE/.partial-marker" ] || fail "partial-retry: 前置残留标记未建立"
# 第二次：git 恢复正常，脚本应隔离残留目录并重新克隆成功。
run_part 0 second
[ "$PART_RC" -eq 0 ] || { cat "$PART_DIR/outsecond" >&2; fail "partial-retry: 重跑应成功"; }
[ -f "$PART_OC/skills/drawio-skill/SKILL.md" ] || fail "partial-retry: 重跑后目标缺失"
assert_contains "$PART_LOG" "clone"
# 残留被挪到 .partial.<时间戳> 备份，而不是被盲目 rm -rf。
ls -d "$PART_DIR"/cache.partial.* >/dev/null 2>&1 || fail "partial-retry: 残留目录应被备份挪走"
ok "中断残留可在重跑时隔离并恢复成功"

# 用例 10：brew 依赖未装 -> 安装 graphviz 与 drawio cask。
CASE_SKIP=0 CASE_PRESET=none CASE_GIT_FAIL=0 CASE_RSYNC_FAIL=0 CASE_BREW_GRAPHVIZ=0 CASE_BREW_DRAWIO=0
run_case brew-install
[ "$CASE_RC" -eq 0 ] || { cat "$CASE_DIR/out" >&2; fail "brew-install rc=$CASE_RC"; }
assert_contains "$CALL_LOG" "brew install graphviz"
assert_contains "$CALL_LOG" "brew install --cask drawio"
ok "缺少 brew 依赖时自动安装 graphviz 与 drawio"

# 用例 11：brew 依赖已装 -> 只检查、不重复安装。
CASE_SKIP=0 CASE_PRESET=none CASE_GIT_FAIL=0 CASE_RSYNC_FAIL=0 CASE_BREW_GRAPHVIZ=1 CASE_BREW_DRAWIO=1
run_case brew-installed
[ "$CASE_RC" -eq 0 ] || { cat "$CASE_DIR/out" >&2; fail "brew-installed rc=$CASE_RC"; }
assert_contains "$CALL_LOG" "brew list --versions graphviz"
assert_contains "$CALL_LOG" "brew list --cask --versions drawio"
assert_not_contains "$CALL_LOG" "brew install"
ok "brew 依赖已装时跳过安装"

# 用例 12：brew install 失败 -> 硬失败。
CASE_SKIP=0 CASE_PRESET=none CASE_GIT_FAIL=0 CASE_RSYNC_FAIL=0 CASE_BREW_GRAPHVIZ=0 CASE_BREW_DRAWIO=0 CASE_BREW_FAIL=1
run_case brew-install-fail
[ "$CASE_RC" -ne 0 ] || fail "brew-install-fail: expected non-zero"
assert_contains "$CASE_DIR/out" "fake brew install failure"
ok "brew 安装失败硬失败"

# 用例 13：brew 不存在 -> 硬失败，且不启动 git/rsync 安装 skill。
CASE_SKIP=0 CASE_PRESET=none CASE_GIT_FAIL=0 CASE_RSYNC_FAIL=0 CASE_BREW_BIN=/nonexistent/brew
run_case brew-missing
[ "$CASE_RC" -ne 0 ] || fail "brew-missing: expected non-zero"
assert_contains "$CASE_DIR/out" "未找到 Homebrew"
if [ -f "$CALL_LOG" ] && grep -Eq '^(git|rsync) ' "$CALL_LOG"; then
  fail "brew-missing: must not invoke git/rsync before brew check"
fi
ok "brew 缺失时硬失败且不开始安装 skill"

echo
echo "ALL TESTS PASSED: $PASS_COUNT 个用例。"
