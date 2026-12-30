#!/usr/bin/env bash
# 将 skills/ 下的 skill 校验并同步到 OpenViking。
# Git 仓库是权威源；本脚本只做手动发布，不接 pre-commit/CI。
#
# 用法：
#   scripts/sync-openviking.sh                  # 干跑：校验 + 打印计划
#   scripts/sync-openviking.sh --apply          # 实际同步到个人私有 skills
#   scripts/sync-openviking.sh --apply --shared # 同步到团队共享根（默认 viking://agent/skills）
#
# 环境变量：
#   OV_SHARED_PARENT  覆盖共享目标根 URI

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS_DIR="$ROOT/skills"

APPLY=0
SHARED=0
for arg in "$@"; do
  case "$arg" in
    --apply) APPLY=1 ;;
    --shared) SHARED=1 ;;
    *) echo "未知参数: $arg" >&2; exit 2 ;;
  esac
done

if ! command -v ov >/dev/null 2>&1; then
  echo "错误：未找到 ov CLI（OpenViking v0.5+）。" >&2
  exit 127
fi

if [ ! -d "$SKILLS_DIR" ]; then
  echo "错误：skills 目录不存在：$SKILLS_DIR" >&2
  exit 1
fi

PARENT_ARGS=()
if [ "$SHARED" -eq 1 ]; then
  SHARED_PARENT="${OV_SHARED_PARENT:-viking://agent/skills}"
  PARENT_ARGS=(--parent-auto-create "$SHARED_PARENT")
  echo "==> 目标：团队共享 $SHARED_PARENT"
else
  echo "==> 目标：当前用户私有 skills（ov add-skill 默认位置）"
fi

shopt -s nullglob
skill_dirs=("$SKILLS_DIR"/*/)
if [ "${#skill_dirs[@]}" -eq 0 ]; then
  echo "skills/ 下没有任何 skill，退出。"
  exit 0
fi

fail=0
for dir in "${skill_dirs[@]}"; do
  name="$(basename "$dir")"
  if [ ! -f "${dir}SKILL.md" ]; then
    echo "跳过 $name：缺少 SKILL.md"
    continue
  fi
  echo "==> 校验 $name"
  if ! ov skills validate "$dir"; then
    echo "校验失败：$name（已中止，不会同步任何 skill）" >&2
    fail=1
    break
  fi
done

if [ "$fail" -eq 1 ]; then
  exit 1
fi

if [ "$APPLY" -eq 0 ]; then
  echo
  echo "干跑完成：${#skill_dirs[@]} 个 skill 校验通过。加 --apply 执行同步。"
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
