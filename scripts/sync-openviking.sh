#!/usr/bin/env bash
# 将 skills/ 下的 skill 校验并同步到 OpenViking。
# Git 仓库是权威源；本脚本只做手动发布，不接 pre-commit/CI。
# 通常通过 pnpm 脚本调用：
#   pnpm sync            干跑：校验 + 打印计划
#   pnpm sync:apply      实际同步到个人私有 skills
#   pnpm sync:shared     同步到团队共享根（默认 viking://agent/skills）
#
# 也可直接运行：
#   scripts/sync-openviking.sh [--apply] [--shared]
#
# 环境变量：
#   OV_SHARED_PARENT  覆盖共享目标根 URI

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

APPLY=0
SHARED=0
for arg in "$@"; do
  case "$arg" in
    --apply) APPLY=1 ;;
    --shared) SHARED=1 ;;
    *) echo "未知参数: $arg" >&2; exit 2 ;;
  esac
done

# 先跑统一校验；失败则中止，不会同步任何 skill
"$ROOT/scripts/validate-skills.sh"

SKILLS_DIR="$ROOT/skills"
shopt -s nullglob
skill_dirs=("$SKILLS_DIR"/*/)

PARENT_ARGS=()
if [ "$SHARED" -eq 1 ]; then
  SHARED_PARENT="${OV_SHARED_PARENT:-viking://agent/skills}"
  PARENT_ARGS=(--parent-auto-create "$SHARED_PARENT")
  echo "==> 目标：团队共享 $SHARED_PARENT"
else
  echo "==> 目标：当前用户私有 skills（ov add-skill 默认位置）"
fi

if [ "$APPLY" -eq 0 ]; then
  echo
  echo "干跑完成：校验通过。加 --apply（或 pnpm sync:apply）执行同步。"
  exit 0
fi

for dir in "${skill_dirs[@]}"; do
  name="$(basename "$dir")"
  [ -f "${dir}SKILL.md" ] || continue
  echo "==> 同步 $name"
  # --wait 等待索引处理完成；-y 跳过确认；同名 skill 会被更新
  ov add-skill "$dir" --wait -y "${PARENT_ARGS[@]}"
done

echo "完成。可用 'ov skills list' / 'ov skills show <name>' 验证。"
