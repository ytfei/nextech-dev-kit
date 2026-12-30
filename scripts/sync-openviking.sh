#!/usr/bin/env bash
# 将 skills/ 下的 skill 校验并同步到 OpenViking。
# Git 仓库是权威源；本脚本只做手动发布，不接 pre-commit/CI。
#
# 目录与目标映射：
#   skills/team/<name>      -> viking://agent/skills         （团队共享）
#   skills/personal/<name>  -> viking://user/default/skills  （个人私有）
#
# 通常通过 pnpm 脚本调用：
#   pnpm sync                 干跑：校验全部并打印发布计划
#   pnpm sync:team            发布 team/* 到团队共享空间
#   pnpm sync:personal        发布 personal/* 到个人空间
#   pnpm sync:all             发布两类
#
# 也可直接运行：
#   scripts/sync-openviking.sh [--apply] [--team|--personal|--all]
#
# 环境变量：
#   OV_TEAM_PARENT      覆盖团队目标根（默认 viking://agent/skills）
#   OV_PERSONAL_PARENT  覆盖个人目标根（默认 viking://user/default/skills）

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS_DIR="$ROOT/skills"

APPLY=0
SCOPE=""
for arg in "$@"; do
  case "$arg" in
    --apply) APPLY=1 ;;
    --team) SCOPE="team" ;;
    --personal) SCOPE="personal" ;;
    --all) SCOPE="all" ;;
    *) echo "未知参数: $arg" >&2; exit 2 ;;
  esac
done
[ -z "$SCOPE" ] && SCOPE="all"

TEAM_PARENT="${OV_TEAM_PARENT:-viking://agent/skills}"
PERSONAL_PARENT="${OV_PERSONAL_PARENT:-viking://user/default/skills}"

# 先统一校验；失败则中止，不会同步任何 skill
"$ROOT/scripts/validate-skills.sh"

# 输出某类别下含 SKILL.md 的 skill 目录（每行一个路径）
category_dirs() {
  local category="$1" cat_dir="$SKILLS_DIR/$category"
  [ -d "$cat_dir" ] || return 0
  shopt -s nullglob
  for d in "$cat_dir"/*/; do
    [ -f "${d}SKILL.md" ] || continue
    printf '%s\n' "${d%/}"
  done
}

# 检查 team/personal 同名冲突：本地发布与 OpenViking 都按 skill 名寻址，同名会互相覆盖。
# 用换行分隔的 "name=category" 列表实现（兼容 macOS Bash 3.2，无关联数组）。
name_index=""
for category in team personal; do
  while IFS= read -r dir; do
    [ -n "$dir" ] || continue
    name="$(basename "$dir")"
    if printf '%s\n' "$name_index" | grep -q "^${name}="; then
      prev="$(printf '%s\n' "$name_index" | sed -n "s/^${name}=//p" | head -1)"
      echo "错误：skill 名 '$name' 同时存在于 $prev 与 ${category}，跨类别同名会互相覆盖，请重命名。" >&2
      exit 1
    fi
    name_index="${name_index}${name}=${category}
"
  done < <(category_dirs "$category")
done

plan_category() {
  local category="$1" target="$2"
  local count=0
  while IFS= read -r dir; do
    [ -n "$dir" ] || continue
    name="$(basename "$dir")"
    echo "  [$category] $name -> $target/$name"
    count=$((count + 1))
  done < <(category_dirs "$category")
  if [ "$count" -eq 0 ]; then
    echo "  [$category] （无 skill）"
  fi
}

sync_category() {
  local category="$1" parent="$2"
  local count=0
  while IFS= read -r dir; do
    [ -n "$dir" ] || continue
    name="$(basename "$dir")"
    echo "==> 同步 [$category] $name -> $parent"
    # --wait 等待索引处理完成；-y 跳过确认；同名 skill 会被更新
    ov add-skill "$dir" --wait -y --parent-auto-create "$parent"
    count=$((count + 1))
  done < <(category_dirs "$category")
  echo "[$category] 完成：$count 个 skill"
}

echo "==> 发布计划（scope=${SCOPE}, apply=${APPLY}）"
if [ "$SCOPE" = "team" ] || [ "$SCOPE" = "all" ]; then
  echo "目标 team：$TEAM_PARENT"
  plan_category team "$TEAM_PARENT"
fi
if [ "$SCOPE" = "personal" ] || [ "$SCOPE" = "all" ]; then
  echo "目标 personal：$PERSONAL_PARENT"
  plan_category personal "$PERSONAL_PARENT"
fi

if [ "$APPLY" -eq 0 ]; then
  echo
  echo "干跑完成：校验通过，未写入。加 --apply（或 pnpm sync:team / sync:personal / sync:all）执行发布。"
  exit 0
fi

if [ "$SCOPE" = "team" ] || [ "$SCOPE" = "all" ]; then
  sync_category team "$TEAM_PARENT"
fi
if [ "$SCOPE" = "personal" ] || [ "$SCOPE" = "all" ]; then
  sync_category personal "$PERSONAL_PARENT"
fi

echo "完成。可用 'ov skills list' / 'ov skills show <name>' 验证。"
