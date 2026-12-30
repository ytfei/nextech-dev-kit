#!/usr/bin/env bash
# 校验 skills/ 下所有 skill（SKILL.md frontmatter 与结构）。
# 目录约定：skills/team/<name>（团队共享）与 skills/personal/<name>（个人）。
# 被 sync-openviking.sh 复用，也可单独运行：pnpm validate
# 任一 skill 校验失败即退出非零。

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS_DIR="$ROOT/skills"
CATEGORIES=(team personal)

if ! command -v ov >/dev/null 2>&1; then
  echo "错误：未找到 ov CLI（OpenViking v0.5+）。" >&2
  exit 127
fi

if [ ! -d "$SKILLS_DIR" ]; then
  echo "错误：skills 目录不存在：$SKILLS_DIR" >&2
  exit 1
fi

# 收集 skills/<category>/<name> 下含 SKILL.md 的目录
skill_dirs=()
for category in "${CATEGORIES[@]}"; do
  cat_dir="$SKILLS_DIR/$category"
  [ -d "$cat_dir" ] || continue
  shopt -s nullglob
  for d in "$cat_dir"/*/; do
    [ -f "${d}SKILL.md" ] || continue
    skill_dirs+=("$d")
  done
done

if [ "${#skill_dirs[@]}" -eq 0 ]; then
  echo "skills/team 与 skills/personal 下没有任何 skill。"
  exit 0
fi

fail=0
count=0
for dir in "${skill_dirs[@]}"; do
  # 展示名：category/name
  rel="${dir#"$SKILLS_DIR"/}"
  rel="${rel%/}"
  echo "==> 校验 $rel"
  if ! ov skills validate "$dir"; then
    echo "校验失败：$rel" >&2
    fail=1
    break
  fi
  count=$((count + 1))
done

if [ "$fail" -eq 1 ]; then
  exit 1
fi

echo "全部通过：$count 个 skill（team + personal）。"
