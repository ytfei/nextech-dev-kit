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

# 5. 权限：主 agent 允许竞品检索与 git clone；绘图 agent 允许 python3 脚本。
for perm in "webfetch" "websearch" "git clone *" "mkdir *"; do
  contains "$SOURCE_AGENT" "$perm"
done
contains "$DIAGRAM_AGENT" "python3 *"
ok "agent 权限支持检索、克隆与 drawio-skill 脚本"

# 6. 证据与推断标注要求、输出路径约定。
contains "$FRAMEWORK" "来源"
contains "$FRAMEWORK" "推断"
contains "$SOURCE_AGENT" "dissection-output"
contains "$SOURCE_AGENT" "目标仓库"
contains "$COMMAND" "agent: source-dissector"
contains "$COMMAND" '$ARGUMENTS'
ok "证据标注、输出路径与命令 frontmatter 契约存在"

echo "source-dissector assets tests passed"
