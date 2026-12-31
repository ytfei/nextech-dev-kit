#!/usr/bin/env bash
# 静态契约测试：source-dissector 的 skill/agent/command/模板统一走 Draw.io + 内联 SVG。
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SKILL_DIR="$ROOT/skills/team/opensource-source-dissector"
SKILL="$SKILL_DIR/SKILL.md"
FRAMEWORK="$SKILL_DIR/references/analysis-framework.md"
TEMPLATE="$SKILL_DIR/assets/report-template.html"
SOURCE_AGENT="$ROOT/agents/source-dissector.md"
DIAGRAM_AGENT="$ROOT/agents/diagram-artist.md"
COMMAND="$ROOT/commands/dissect.md"

fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { printf '  ok - %s\n' "$1"; }
contains() {
  local file="$1" needle="$2"
  grep -Fq -e "$needle" "$file" || fail "expected '$needle' in ${file#"$ROOT"/}"
}
not_contains() {
  local file="$1" needle="$2"
  if grep -Fqi -e "$needle" "$file"; then
    fail "did not expect '$needle' in ${file#"$ROOT"/}"
  fi
}

echo "==> source-dissector 资产静态契约测试"

for f in "$SKILL" "$FRAMEWORK" "$TEMPLATE" "$SOURCE_AGENT" "$DIAGRAM_AGENT" "$COMMAND"; do
  [ -f "$f" ] || fail "missing file: $f"
done

# 1. 模板必须离线自包含，且不再有 Mermaid 残留。
for needle in "cdn.jsdelivr.net" "mermaid"; do
  if grep -Fqi -e "$needle" "$TEMPLATE"; then
    fail "template must not reference '$needle'"
  fi
done
for p in '{{PROJECT_NAME}}' '{{PROJECT_ONE_LINER}}' '{{PRIMARY_LANGUAGE}}' '{{PROJECT_VERSION}}' '{{LICENSE}}' '{{REPO_URL}}' '{{ANALYSIS_DATE}}' '{{SECTION_1_CONTENT}}' '{{SECTION_12_CONTENT}}'; do
  contains "$TEMPLATE" "$p"
done
ok "HTML 模板离线自包含且保留完整占位符契约"

# 2. skill / framework / agent / command 不再残留 Mermaid 输出要求。
for f in "$SKILL" "$FRAMEWORK" "$SOURCE_AGENT" "$DIAGRAM_AGENT" "$COMMAND"; do
  not_contains "$f" "mermaid"
done
ok "skill/framework/agent/command 已统一为 Draw.io 管线"

# 3. 核心 + 补充图谱清单在 skill、framework、主 agent 中一致。
DIAGRAMS=(
  "01-concept-map"
  "02-architecture-boundary"
  "03-reading-map"
  "04-execution-flow"
  "05-data-model"
  "06-extension-map"
  "07-usecase-"
)
for d in "${DIAGRAMS[@]}"; do
  contains "$SKILL" "$d"
  contains "$FRAMEWORK" "$d"
  contains "$SOURCE_AGENT" "$d"
done
ok "7 类图谱（5 核心 + extension + usecase）契约一致"

# 4. Diagram IR / diagramctl / validate 契约。
contains "$SKILL" "drawio-skill/diagram-ir/v1"
contains "$SKILL" "03_diagram_specs.json"
contains "$FRAMEWORK" "drawio-skill/diagram-ir/v1"
contains "$SOURCE_AGENT" "drawio-skill/diagram-ir/v1"
contains "$SOURCE_AGENT" "03_diagram_specs.json"
contains "$SOURCE_AGENT" "provenance"
contains "$DIAGRAM_AGENT" "diagramctl.py"
contains "$DIAGRAM_AGENT" "--from ir"
contains "$DIAGRAM_AGENT" "validate.py"
contains "$DIAGRAM_AGENT" "--embed-svg-images"
ok "Diagram IR / diagramctl / validate 契约存在"

# 5. 权限：source-dissector 默认放行常用命令、限制工作目录、网络/安全命令 ask；
#    绘图 agent 允许 python3 与绝对路径 drawio；edit/skill 先 deny 再放行受控路径。
assert_rule() {
  local file="$1" action="$2" resource="$3" effect="$4"
  awk -v action="$action" -v resource="$resource" -v effect="$effect" '
    BEGIN { a=""; r=""; e=""; found=0 }
    /^  - action:/ { if (a == action && r == resource && e == effect) found=1; a=$0; sub(/^  - action: /, "", a); r=""; e=""; next }
    /^    resource:/ { r=$0; sub(/^    resource: /, "", r); next }
    /^    effect:/ { e=$0; sub(/^    effect: /, "", e); next }
    END { if (a == action && r == resource && e == effect) found=1; exit(found?0:1) }
  ' "$file"
}
# 默认 shell 规则必须是 "*" allow；后续同 action 的例外才生效（last matching rule wins）。
awk '
  /- action: shell/ { found=1; getline r; getline e; print r "|" e; exit }
  END { exit(found?0:1) }
' "$SOURCE_AGENT" | grep -Fq 'resource: "*"|    effect: allow' \
  || fail "source-dissector first shell rule must be resource '*' allow"
assert_rule "$SOURCE_AGENT" "external_directory" '"*"' "deny"
assert_rule "$SOURCE_AGENT" "external_directory" '"$HOME/.config/opencode/skills/opensource-source-dissector/*"' "allow"
assert_rule "$SOURCE_AGENT" "webfetch" '"*"' "allow"
assert_rule "$SOURCE_AGENT" "websearch" '"*"' "allow"
for perm in "security *" "sudo *" "su *" "doas *" "rm -rf *" "rm -fr *" "dd *" "diskutil *" "mkfs*" "shutdown *" "reboot *"; do
  assert_rule "$SOURCE_AGENT" "shell" "\"$perm\"" "ask" \
    || fail "source-dissector must ask for dangerous shell rule '$perm'"
done
# 网络与 git 操作不要逐一设为 ask，默认放行。
for perm in "curl *" "wget *" "ssh *" "git clone *" "git push *" "brew *" "npm *" "pnpm *" "pip *" "uv *"; do
  if grep -Fq "resource: \"$perm\"" "$SOURCE_AGENT"; then
    fail "source-dissector should not keep granular ask rule for '$perm'"
  fi
done
contains "$DIAGRAM_AGENT" "python3 *"
contains "$DIAGRAM_AGENT" "*/drawio *"
for f in "$SOURCE_AGENT" "$DIAGRAM_AGENT"; do
  awk '/- action: edit/{n++} n==1 && /resource: "\*"/{star=1} n==1 && /effect: deny/{deny=1} END{exit (star&&deny)?0:1}' "$f" \
    || fail "${f#"$ROOT"/} must deny edit '*' before allowing output paths"
done
awk '/- action: skill/{n++} n==1 && /resource: "\*"/{star=1} n==1 && /effect: deny/{deny=1} END{exit (star&&deny)?0:1}' "$SOURCE_AGENT" \
  || fail "source-dissector must deny skill '*' before allowing its skill"
ok "agent 权限收窄 edit/skill、支持检索克隆与绝对路径 drawio"

# 6. 证据与推断标注要求、输出路径约定、HTML 图源链接路径。
contains "$FRAMEWORK" "来源"
contains "$FRAMEWORK" "推断"
contains "$SOURCE_AGENT" "dissection-output"
contains "$SOURCE_AGENT" "目标仓库"
contains "$COMMAND" "agent: source-dissector"
contains "$COMMAND" '$ARGUMENTS'
contains "$SKILL" "./diagrams/<diagram-id>.drawio"
contains "$SOURCE_AGENT" "./diagrams/<diagram-id>.drawio"
if grep -Fq './<diagram-id>.drawio' "$SKILL" || grep -Fq './<diagram-id>.drawio' "$SOURCE_AGENT"; then
  fail "diagram-source link must point to ./diagrams/<diagram-id>.drawio"
fi
contains "$TEMPLATE" "diagrams/"
ok "证据标注、输出路径、图源链接与命令 frontmatter 契约存在"

echo "source-dissector assets tests passed"
