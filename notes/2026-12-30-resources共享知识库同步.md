# 2026-12-30 resources/ 共享知识库与 OpenViking 同步

## 需求

新增仓库 `resources/` 目录，作为团队共享开发规范等内容的 Git 权威源；发布到 OpenViking 共享 `viking://resources/`，供团队 Agent 检索。

用户确认：

1. `resources/*` 直接映射到 `viking://resources/*`，不再额外包项目命名空间；
2. 默认只新增/更新；显式 `--prune` 才清理本地已删除且脚本受管的远端资源；
3. 新增 `resources/README.md` 说明目录用途、命名、安全与发布方式。

## 关键探测与决议

| 项 | 结论 |
|---|---|
| 整目录重复导入 | `ov add-resource <dir> --parent viking://resources/...` 在目标父目录已存在同名目录时会生成 `<name>_1/` 副本，不适合重复同步 |
| 可重复更新方式 | 逐文件 `ov add-resource <file> --to viking://resources/<相对路径> --wait`；实测同目标 URI 可更新，不产生 `_1` 路径 |
| 空白路径 | OpenViking 会把 URI 中的空格规范化为 `_`，导致状态文件 URI 漂移；脚本拒绝含空白的相对路径，要求使用连字符/下划线 |
| 删除安全 | 本地 `.openviking/resource-sync-state.tsv` 记录 `rel <TAB> uri <TAB> sha256`；`--prune` 只删除状态文件中的精确 URI，不枚举共享根 |
| 状态文件 | 本机缓存，加入 `.gitignore`，不提交 |
| 目标覆盖 | `OV_RESOURCES_PARENT`、`RESOURCES_DIR`、`RESOURCE_STATE_FILE` 支持测试与临时目标 |
| OpenViking Assets manifest | 官方 `openviking-assets/1` 更偏 Git/连接器资产声明和实验性功能；当前本地目录逐文件同步更直接，暂不引入 |

## 变更文件

- 新增 `resources/README.md`：共享资源收录范围、目录建议、命名、敏感信息禁令、发布与 prune 说明。
- 新增 `scripts/sync-resources.sh`：干跑、逐文件发布、SHA256 跳过、状态迁移、显式 prune。
- 新增 `scripts/tests/sync-resources.test.sh`：fake `ov` 本地行为测试。
- 修改 `package.json`：新增 `pnpm test`、`sync:resources`、`sync:resources:apply`、`sync:resources:prune`。
- 修改 `.gitignore`：忽略 `.openviking/` 与 `.superpowers/`。
- 修改 `AGENTS.md`：补充 `resources/`、三类发布边界、命令和安全约束。
- 新增设计与计划：
  - `docs/superpowers/specs/2026-12-30-resources-openviking-sync-design.md`
  - `docs/superpowers/plans/2026-12-30-resources-openviking-sync.md`

## 验证记录

- RED：先写 `scripts/tests/sync-resources.test.sh`，首次运行因 `scripts/sync-resources.sh` 不存在失败。
- GREEN：实现脚本后修复 macOS Bash 3.2 兼容问题（`$变量` 后紧邻全角字符会被并入变量名，统一加 `${var}`）、TSV 字段顺序、状态重建和测试环境变量导出问题。
- `pnpm test` 通过：覆盖首次发布、未变化跳过、文件变更更新、目标根迁移、干跑不写状态、无 prune 不删除、prune 删除受管 URI、空白路径拒绝、`ov` 失败不更新状态。
- `bash -n scripts/sync-resources.sh` 通过。
- `pnpm validate` 通过；后续新增 `skills/team/python-dev-standards/` 后再次校验也通过。
- `git diff --check` 通过。
- 真实共享根发布：`pnpm sync:resources:apply` 成功发布 `resources/README.md` 到 `viking://resources/README.md`；第二次运行跳过未变化文件，状态文件记录 SHA256。
- 真实临时根 prune 冒烟：`OV_RESOURCES_PARENT=viking://resources/nextech-resources-sync-test` 下新增 `standards/smoke.md`，本地删除后 `--apply --prune` 成功调用 `ov rm ... --recursive`，随后删除临时根。

## 提交记录

分支 `feat/resources-openviking-sync`，以下提交均为本地提交、尚未推送：

| Commit | 内容 |
|---|---|
| `24b20ed` | `feat(resources): 新增共享知识库同步流程`：同步脚本、测试、README、AGENTS、设计/计划与进展笔记 |
| `707842b` | `fix(resources): 加固 prune 路径安全`：前导连字符匹配、删除 URI 作用域校验、失败状态保留与测试强化 |
| `80bdbbe` | `docs(resources): 新增共享工程规范`：`resources/shared-engineering/01..06` 六篇规范 |
| `5933fa1` | `feat(skills): 新增 Python 研发规范 skill`：`skills/team/python-dev-standards/SKILL.md` |

- 首次本地提交 `50f117b` 曾意外包含并行会话新增并已暂存的 `resources/shared-engineering/` 与 `skills/team/python-dev-standards/`；已通过 `git reset --soft 15673cf` 撤回该未推送提交并重新按逻辑拆分提交，原 `50f117b` 不再位于分支历史。
- 共享工程规范和 Python skill 随后由用户确认提交；提交前复跑 `pnpm validate`、`git diff --cached --check`，并做了空白路径与明显密钥模式扫描。

## 独立审查后的修复

- I1（Important，已修复）：旧状态匹配改用 `grep -Fxq -e "$old_rel"`，避免前导连字符文件名被 BSD grep 解析为选项后误判为本地已删除；新增 `-dash.md` + `--prune` 回归测试。
- I2（Important，已修复）：prune 前调用 `assert_managed_delete_uri`，拒绝非 `viking://` URI 和不在当前 `OV_RESOURCES_PARENT` 前缀下的删除目标；新增越权根状态回归测试。
- 测试强化：fake `ov` 显式忽略 `--wait/--no-wait`；`assert_contains/not_contains` 用 `-e` 支持前导连字符断言；失败场景改为先建立成功状态，再让新文件发布失败，并断言状态文件与失败前字节一致。
- 健壮性：`awk -v` 传文件名改为 `ENVIRON["REL_KEY"]`，避免反斜杠被 awk 转义解释；干跑同时传 `--prune` 时明确提示不会删除。
- 文档修正：状态文件是 `rel <TAB> uri <TAB> sha256` 三列，不含独立“发布状态”列；说明删除 URI 必须位于当前目标根作用域。
- 未采纳并发锁：当前定位为单机、手动、低频命令；整轮成功后原子替换状态文件，并发锁需要额外处理陈旧锁，超出本次缺陷范围。

## 最终验证

- `pnpm test` 通过（含审查新增回归用例）。
- `bash -n scripts/sync-resources.sh` 通过。
- `pnpm validate` 通过。
- `git diff --check` 通过。
- 已用隔离临时源目录仅发布更新后的 `resources/README.md` 到 `viking://resources/README.md`，避免在共享工程规范尚未提交时误发布整个 `resources/`；第二次针对同一临时源运行显示跳过未变化。
- `resources/shared-engineering/01..06` 与 `skills/team/python-dev-standards/` 已分别提交为 `80bdbbe`、`5933fa1`；共享工程规范此前已由对应会话导入 `viking://resources/shared-engineering/`。

## OpenViking 结构说明

- `ov add-resource <file> --to viking://.../<name>.md` 会把目标 URI 作为资源根节点，解析后的正文放在其下的语义化子节点；因此 `viking://resources/shared-engineering/01-api-and-naming.md` 在 `tree/list` 中呈现为目录是正常导入建模，不代表本地 Markdown 被改成目录。
- 对纯文本文件若希望维护普通文本节点，可使用 `ov write <uri> --from-file <file>`；当前同步脚本统一使用 `add-resource`，以便同时支持 Markdown、PDF、图片等资料。

## 下一步

1. 将更新后的进展笔记提交，并把本次脚本、测试、README、设计/计划、共享工程规范、Python skill 与笔记同步到 OpenViking 项目镜像 `viking://user/default/resources/nextech-dev-kit/`。
2. 推送分支或发起评审前，再完整运行 `pnpm test` 与 `pnpm validate`。
3. 后续团队规范可直接放入 `resources/engineering/`、`resources/delivery/`、`resources/shared-engineering/` 等子目录，评审合入后执行 `pnpm sync:resources:apply`。
