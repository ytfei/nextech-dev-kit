#!/usr/bin/env bash
# 静态契约与脚本行为测试：html-report skill 引用 07 规范，检查脚本能拦截外链 CDN。
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SKILL_DIR="$ROOT/skills/team/html-report"
SKILL="$SKILL_DIR/SKILL.md"
SCRIPT="$SKILL_DIR/scripts/check-html-report.sh"

fail() {
  echo "FAIL: $*" >&2; exit 1
}
ok() { printf '  ok - %s\n' "$1"; }
contains() {
  local file="$1" needle="$2"
  [ -f "$file" ] || fail "missing file: ${file#"$ROOT"/}"
  grep -Fq -e "$needle" "$file" || fail "expected '$needle' in ${file#"$ROOT"/}"
}

echo "==> html-report skill 契约测试"

[ -f "$SKILL" ] || fail "缺少 skills/team/html-report/SKILL.md"
[ -f "$SCRIPT" ] || fail "缺少 skills/team/html-report/scripts/check-html-report.sh"

contains "$SKILL" "name: html-report"
contains "$SKILL" "description:"
if grep -q 'disable-model-invocation' "$SKILL"; then
  fail "html-report 不应禁用模型加载"
fi
contains "$SKILL" "07-html-report-style.md"
contains "$SKILL" "viking://resources/shared-engineering/07-html-report-style.md"
contains "$SKILL" "resources/shared-engineering/07-html-report-style.md"
contains "$SKILL" "check-html-report.sh"
contains "$SKILL" "无外部"
contains "$SKILL" "prefers-reduced-motion"
contains "$SKILL" "@media print"
contains "$SKILL" "CLD"
ok "skill frontmatter、07 规范引用、离线/打印/无障碍与 CLD 契约存在"

TMPDIR_TEST="$(mktemp -d)"
trap 'rm -rf "$TMPDIR_TEST"' EXIT

cat >"$TMPDIR_TEST/good.html" <<'HTML'
<!DOCTYPE html>
<html lang="zh-CN">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>离线报告</title>
  <style>
    :root { --navy-900: #0B1E36; --navy-50: #F2F6FA; --amber-500: #D4882A; }
    @media print { .no-print { display: none; } }
    @media (prefers-reduced-motion: reduce) { * { animation: none !important; } }
  </style>
</head>
<body>
  <main role="dialog" aria-modal="true" aria-label="报告">
    <svg viewBox="0 0 10 10" role="img" aria-label="示意"><circle cx="5" cy="5" r="4"></circle></svg>
  </main>
  <script>console.log('inline');</script>
</body>
</html>
HTML

bash "$SCRIPT" "$TMPDIR_TEST/good.html" >/tmp/html-report-good.log 2>&1 ||
  {
    cat /tmp/html-report-good.log >&2
    fail "合规离线 HTML 应通过检查"
  }
grep -Fq "PASSED" /tmp/html-report-good.log || fail "合规 HTML 未输出 PASSED"
ok "合规单文件离线 HTML 通过"

cat >"$TMPDIR_TEST/bad.html" <<'HTML'
<!DOCTYPE html>
<html lang="zh-CN">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>外链报告</title>
  <script src="https://cdn.tailwindcss.com/3.4.17"></script>
  <script src="https://cdn.jsdelivr.net/npm/chart.js@4.4.1/dist/chart.umd.min.js"></script>
</head>
<body><script src="https://unpkg.com/lucide@0.460.0/dist/umd/lucide.min.js"></script></body>
</html>
HTML

if bash "$SCRIPT" "$TMPDIR_TEST/bad.html" >/tmp/html-report-bad.log 2>&1; then
  fail "含外部 CDN 的 HTML 应检查失败"
fi
grep -Fq "FAILED" /tmp/html-report-bad.log || fail "失败输出缺少 FAILED"
grep -Fq "无外部 <script src>" /tmp/html-report-bad.log || fail "未报告外部脚本违规"
grep -Fq "无 Tailwind/Lucide/Chart.js/远程字体 CDN 引用" /tmp/html-report-bad.log || fail "未报告 CDN 违规"
ok "外链 CDN / 缺打印样式 HTML 被拦截"

echo "html-report skill tests passed"
