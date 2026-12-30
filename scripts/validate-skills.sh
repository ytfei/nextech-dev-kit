#!/usr/bin/env bash
# 校验 skills/ 下所有 skill（SKILL.md frontmatter 与结构）。
# 被 sync-openviking.sh 复用，也可单独运行：pnpm validate
# 任一 skill 校验失败即退出非零。

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS_DIR="$ROOT/skills"

if ! command -v ov >/dev/null 2>&1; then
  echo "错误：未找到 ov CLI（OpenViking v0.5+）。" >&2
  exit 127
fi

if [ ! -d "$SKILLS_DIR" ]; then
  echo "错误：skills 目录不存在：$SKILLS_DIR" >&2
  exit 1
fi

shopt -s nullglob
skill_dirs=("$SKILLS_DIR"/*/)
if [ "${#skill_dirs[@]}" -eq 0 ]; then
  echo "skills/ 下没有任何 skill。"
  exit 0
fi

fail=0
count=0
for dir in "${skill_dirs[@]}"; do
  name="$(basename "$dir")"
  if [ ! -f "${dir}SKILL.md" ]; then
    echo "跳过 $name：缺少 SKILL.md"
    continue
  fi
  echo "==> 校验 $name"
  if ! ov skills validate "$dir"; then
    echo "校验失败：$name" >&2
    fail=1
    break
  fi
  count=$((count + 1))
done

if [ "$fail" -eq 1 ]; then
  exit 1
fi

echo "全部通过：$count 个 skill。"
