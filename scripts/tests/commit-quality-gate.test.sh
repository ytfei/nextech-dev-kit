#!/usr/bin/env bash
# 静态契约测试：commit 前 format/lint 通用规则、模板、skill、command 与全局规则嵌入点。
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DOC="$ROOT/resources/shared-engineering/06-git-ci-and-release.md"
INDEX="$ROOT/resources/shared-engineering/README.md"
PRECOMMIT_TPL="$ROOT/resources/shared-engineering/templates/pre-commit/pre-commit-config.yaml"
LINT_TPL="$ROOT/resources/shared-engineering/templates/lint/README.md"
GLOBAL_TPL="$ROOT/resources/shared-engineering/templates/global/commit-rule.md"
SKILL="$ROOT/skills/team/commit-quality-gate/SKILL.md"
COMMAND="$ROOT/commands/precommit.md"
GLOBAL_SCRIPT="$ROOT/scripts/setup-global-rule.sh"
SETUP="$ROOT/scripts/setup-dev-env.sh"

fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { printf '  ok - %s\n' "$1"; }
contains() {
  local file="$1" needle="$2"
  [ -f "$file" ] || fail "missing file: ${file#"$ROOT"/}"
  grep -Fq -e "$needle" "$file" || fail "expected '$needle' in ${file#"$ROOT"/}"
}

echo "==> commit-quality-gate 资产静态契约测试"

for f in "$DOC" "$INDEX" "$PRECOMMIT_TPL" "$LINT_TPL" "$GLOBAL_TPL" "$SKILL" "$COMMAND" "$GLOBAL_SCRIPT" "$SETUP"; do
  [ -f "$f" ] || fail "missing file: ${f#"$ROOT"/}"
done

# 1. 06 规范正文覆盖工具矩阵与提交前门禁，不新增 07 文件。
[ ! -e "$ROOT/resources/shared-engineering/07-format-lint-and-commit.md" ] || fail "不应新增 07-format-lint-and-commit.md"
for needle in "pre-commit" "Ruff" "ESLint" "Prettier" "shfmt" "shellcheck" "gitleaks" "staged" "format" "lint" "templates/pre-commit"; do
  contains "$DOC" "$needle"
done
contains "$INDEX" "06-git-ci-and-release.md"
ok "06 规范与索引包含提交前 format/lint 门禁"

# 2. 模板存在且含关键工具/阶段。
for needle in "pre-commit-hooks" "ruff" "prettier" "eslint" "shfmt" "shellcheck" "gitleaks"; do
  contains "$PRECOMMIT_TPL" "$needle"
done
contains "$LINT_TPL" "Ruff"
contains "$LINT_TPL" "ESLint"
contains "$GLOBAL_TPL" "git commit"
contains "$GLOBAL_TPL" "pre-commit"
ok "pre-commit / lint / 全局规则模板存在"

# 3. skill 与 command 契约。
contains "$SKILL" "name: commit-quality-gate"
contains "$SKILL" "description:"
if grep -q 'disable-model-invocation' "$SKILL"; then
  fail "commit-quality-gate 不应禁用模型加载"
fi
for needle in "06-git-ci-and-release.md" "git diff --cached" "pre-commit" "gitleaks" "format" "lint"; do
  contains "$SKILL" "$needle"
done
contains "$COMMAND" "description:"
contains "$COMMAND" '$ARGUMENTS'
contains "$COMMAND" "commit-quality-gate"
ok "commit-quality-gate skill 与 /precommit command 契约存在"

# 4. setup-dev-env 接入全局规则步骤。
contains "$GLOBAL_SCRIPT" "OPENCODE_CONFIG_DIR"
contains "$SETUP" "setup-global-rule.sh"
contains "$SETUP" "[5/5]"
ok "init:env 接入全局规则安装步骤"

echo "commit-quality-gate tests passed"
