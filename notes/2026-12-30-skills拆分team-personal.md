# 2026-12-30 skills 拆分 team/personal 目录与发布路由

## 背景

此前所有 skill 平铺在 `skills/<name>/`，OpenViking 同步只有「个人私有（默认）/ 团队共享（--shared）」两种模式，无法在仓库目录层面区分团队共用与个人 skill。本次按用户要求拆分为两类，并区分 OpenViking 发布目标；本机发布仍合并。

## 决议

| 项 | 旧 | 新 |
|---|---|---|
| 团队 skill 源路径 | `skills/<name>/` | `skills/team/<name>/` |
| 个人 skill 源路径 | 无（全部默认按私有发布） | `skills/personal/<name>/`（目录保留 `.gitkeep`） |
| team 的 OpenViking 目标 | `--shared` → `viking://agent/skills`（`OV_SHARED_PARENT`） | `pnpm sync:team` → `viking://agent/skills`（`OV_TEAM_PARENT`） |
| personal 的 OpenViking 目标 | 默认 `sync:apply`（具体父根未显式固定） | `pnpm sync:personal` → `viking://user/default/skills`（`OV_PERSONAL_PARENT`，已实测存在且可写） |
| 全量发布 | `sync:apply` + `sync:shared` 两条 | `pnpm sync:all`（= `--apply --all`） |
| 本机发布 | 遍历 `skills/*` | 遍历 `skills/team/*` + `skills/personal/*`，**拍平合并**到 `~/.config/opencode/skills/<name>`，不区分来源 |

- team 与 personal **不允许同名 skill**：本机拍平与 OpenViking 都按 skill 名寻址，同名会互相覆盖。两个同步脚本都在任何写入/复制前做跨类别重名检测并中止。
- `pnpm sync` 仍是**干跑**（先全量校验，再打印两类目标计划，不写入）；真正写入必须显式 `sync:team` / `sync:personal` / `sync:all`。
- 本机 `sync:local` 的安全边界不变：agents 整体替换并备份；skills 逐项复制、保留 `browseros-neo` 等外部条目，仅 `--prune` 清理。

## 实现要点（踩坑）

- macOS 自带 Bash 3.2 **不支持 `declare -A` 关联数组**：`validate-skills.sh` 无需 map；两个 sync 脚本改用换行分隔的 `name=category` 字符串 + `grep`/`sed` 做重名检测。
- Bash 变量后**直接跟全角字符**（如 `$APPLY）`、`$category，`）在当前 locale 下会把多字节字节并入变量名，触发 `unbound variable`；统一用 `${APPLY}` 花括号界定。可用
  `perl -ne 'print "$ARGV:$.: $_" if /\$[A-Za-z_]\w*[^\x00-\x7F]/' scripts/*.sh` 排查。
- `validate-skills.sh` 改为遍历 `skills/{team,personal}/*/SKILL.md`，输出展示名 `team/<name>` / `personal/<name>`。
- `sync-openviking.sh` 参数：`[--apply] [--team|--personal|--all]`；父根 `--parent-auto-create`；先跑全量校验，任一失败即中止。

## 验证（均已实跑）

- `bash -n` 四个脚本语法通过；`pnpm validate` 通过（当前仅 `team/prd-workflow` 1 个）。
- `pnpm sync` 干跑正确打印：team → `viking://agent/skills/prd-workflow`，personal 为空。
- 用临时 `skills/personal/probe-temp` 验证 personal 路由计划与本机 dry-run 拍平路径，验证后已删除（未提交）。
- 人为在 team/personal 放同名 `prd-workflow`，本地与 OpenViking 脚本均正确报「跨类别同名冲突」并退出；已清理。
- 实跑 `pnpm sync:local -- --yes`：`~/.config/opencode/skills/prd-workflow`（含 references 两个模板）与 `browseros-neo` 均在，内容完整。
- 未执行任何真实 OpenViking `--apply` 发布；`prd-workflow` 目前仍只在本机，团队共享空间尚未发布。

## 变更文件

- `git mv skills/prd-workflow skills/team/prd-workflow`（含 references 两个文件，Git 识别为 rename）。
- 新增 `skills/personal/.gitkeep`。
- 改：`scripts/validate-skills.sh`、`scripts/sync-openviking.sh`、`scripts/sync-local.sh`、`scripts/setup-dev-env.sh`、`package.json`。
- 文档：`AGENTS.md`（目录结构/命令表/发布边界/路径）、`docs/reference-repos.md`（模板路径）。
- 旧笔记 `notes/2026-12-30-建库与AGENTS.md.md` 中的旧命令/旧路径属历史记录，保留不改写。

## 下一步

1. 提交本次重构：`refactor(skills): 拆分 team/personal 目录与发布目标`。
2. 需要团队共享时，经确认后执行 `pnpm sync:team`（首次向 `viking://agent/skills` 发布 `prd-workflow`，可能需要共享写权限）。
3. 后续新增 skill 先判断团队/个人归属再落到对应目录；个人 skill 同样进 Git（含可能的私有流程，注意不要放密钥/客户数据）。
