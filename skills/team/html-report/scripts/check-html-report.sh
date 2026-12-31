#!/usr/bin/env bash
# 静态检查单文件离线 HTML 报告是否符合 07-html-report-style.md 的硬性约束。
# 用法：bash scripts/check-html-report.sh <report.html>
set -euo pipefail

FILE="${1:-}"
if [ -z "$FILE" ] || [ "${FILE#-}" != "$FILE" ]; then
  echo "用法：bash scripts/check-html-report.sh <report.html>" >&2
  exit 2
fi
if [ ! -f "$FILE" ]; then
  echo "错误：找不到 HTML 文件：$FILE" >&2
  exit 2
fi

fail=0
warned=0
ok() { printf '  ok   - %s\n' "$1"; }
warn() {
  printf '  warn - %s\n' "$1"
  warned=1
}
bad() {
  printf '  FAIL - %s\n' "$1" >&2
  fail=1
}

must_match() {
  local regex="$1" label="$2"
  if grep -Eqi -- "$regex" "$FILE"; then ok "$label"; else bad "缺少：$label"; fi
}
must_not_match() {
  local regex="$1" label="$2"
  if grep -Eqi -- "$regex" "$FILE"; then bad "$label"; else ok "$label"; fi
}
should_match() {
  local regex="$1" label="$2"
  if grep -Eqi -- "$regex" "$FILE"; then ok "$label"; else warn "建议补充：$label"; fi
}
must_contain() {
  local needle="$1" label="$2"
  if grep -Fq -- "$needle" "$FILE"; then ok "$label"; else bad "缺少：$label"; fi
}

echo "==> HTML 报告静态检查：$FILE"

# 1. 文档基础结构
[ -s "$FILE" ] || bad "文件为空"
must_match '<!DOCTYPE html>' "包含 <!DOCTYPE html>"
must_match '<html[^>]+lang=' "<html> 包含 lang 属性"
must_match '<meta[^>]+charset="?utf-8' "meta charset=UTF-8"
must_match '<meta[^>]+name="?viewport' "meta viewport（响应式必需）"
must_match '<meta[^>]+content="[^"]*width=device-width' "viewport 包含 width=device-width"
must_match '<title>[^<]+</title>' "包含非空 <title>"

# 2. 离线自包含：禁止外部脚本、样式、字体、图片与图表库 CDN
must_not_match '<script[^>]+src=' "无外部 <script src>"
must_not_match '<link[^>]+href=.*https?://' "无远程 <link href>"
must_not_match '<(img|iframe|source|video|audio|embed)[^>]+src=["'"'"']?https?://' "无远程媒体 src"
must_not_match '@import[[:space:]]+url|url\(["'"'"']?https?://' "CSS 无远程 @import/url()"
must_not_match 'cdn\.tailwindcss\.com|unpkg\.com|cdn\.jsdelivr\.net|cdnjs\.cloudflare\.com|fonts\.googleapis\.com|fonts\.gstatic\.com' "无 Tailwind/Lucide/Chart.js/远程字体 CDN 引用"
must_match '<style[^>]*>' "包含内联 <style> 样式表"

# 3. 打印与动效降级
must_contain '@media print' "@media print 打印样式"
must_contain 'prefers-reduced-motion' "prefers-reduced-motion 动效降级"

# 4. 07 规范视觉 tokens（若项目/用户指定品牌可覆盖，缺失时仅提示）
if grep -Eqi '#0B1E36|--navy-900' "$FILE"; then ok "存在 navy-900 主色 token"; else warn "未检测到 navy-900（#0B1E36 或 --navy-900）"; fi
if grep -Eqi '#D4882A|#B8711D|--amber-500|--amber-600' "$FILE"; then ok "存在 amber 强调色 token"; else warn "未检测到 amber 强调色（#D4882A/#B8711D 或 --amber-500/600）"; fi
if grep -Eqi '#F2F6FA|#F3F6FA|--navy-50' "$FILE"; then ok "存在 navy-50 页面底色 token"; else warn "未检测到 navy-50（#F2F6FA 或 --navy-50）"; fi

# 5. 可访问性与交互提示
if grep -Eqi 'role="dialog"|aria-modal=' "$FILE"; then ok "包含弹窗无障碍标记"; else warn "未检测到 dialog/aria-modal（含弹窗时必需）"; fi
if grep -Eqi '<svg' "$FILE"; then ok "包含内联 SVG（图标/图表/图示）"; else warn "未检测到内联 SVG（若使用图标/图示建议内联 SVG）"; fi

# 6. 体积提示（避免 base64 大图拖慢离线打开）
BYTES="$(wc -c <"$FILE" | tr -d ' ')"

if [ "$fail" -eq 1 ]; then
  echo "结果：FAILED（存在硬性约束未通过）" >&2
  exit 1
fi
if [ "$warned" -eq 1 ]; then
  echo "结果：PASSED（有提示项，请人工确认）文件大小：${BYTES} bytes"
else
  echo "结果：PASSED 文件大小：${BYTES} bytes"
fi
