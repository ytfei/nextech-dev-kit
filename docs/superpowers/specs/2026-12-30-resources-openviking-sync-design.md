# resources/ 共享知识库与 OpenViking 同步设计

日期：2026-12-30

## 目标与背景

仓库新增 `resources/` 目录，作为团队共享开发规范、参考资料和知识库内容的 Git 权威源；发布后对应 OpenViking 共享根 `viking://resources/`，供团队跨项目检索。

当前 `scripts/sync-openviking.sh` 只负责 skills 的校验与发布，不能覆盖普通资料。已实测：对同一父目录重复执行整目录 `ov add-resource <dir> --parent ...` 会生成 `<name>_1/` 副本，不适合作为可重复同步机制。

## 已确认决议

| 决策点 | 决议 |
|---|---|
| 目标映射 | `resources/<相对路径>` 直接映射到 `viking://resources/<相对路径>`，不额外包一层 `nextech-dev-kit/` |
| 更新策略 | 逐文件使用 `ov add-resource <file> --to <target-uri> --wait`，保证目标 URI 稳定且可重复更新 |
| 删除策略 | 默认只新增/更新；仅 `--prune` 删除“本地已不存在且状态文件记录由本脚本发布”的精确 URI |
| 首次内容 | 新增 `resources/README.md`，说明收录范围、命名、安全要求和发布命令 |
| 状态文件 | `.openviking/resource-sync-state.tsv`，记录相对路径、目标 URI、SHA256；本地状态不提交 Git |
| 目标覆盖 | 支持 `OV_RESOURCES_PARENT`（默认 `viking://resources`）和测试用源/状态路径覆盖 |

## 非目标

- 不做 `viking://resources` 全量镜像；其他来源或手工放入共享根的内容绝不删除。
- 不自动发布 `resources/` 之外的文件。
- 不处理 skills/agents 的发布，它们继续使用既有命令。
- 不引入 Node/Python 运行时依赖；同步脚本继续使用 Bash + 系统 `shasum`/`sha256sum`。

## 方案对比

1. **整目录 `--parent` 导入**：命令最少，但重复导入产生 `_1` 副本，删除和更新不可控，排除。
2. **逐文件 `--to` 发布 + 本地状态**：目标路径稳定，可按哈希跳过未变化文件，`--prune` 只清理受管 URI；采用。
3. **OpenViking Assets manifest**：适合声明 Git/连接器资产集合，但当前本地目录逐文件映射和删除状态仍需额外编排，且协议标注实验性；本次不采用，后续若要接入 Git 远端数据源可再评估。

## 脚本接口

新增 `scripts/sync-resources.sh`：

```bash
scripts/sync-resources.sh [--apply] [--prune] [--no-wait]
```

- 无参数：干跑，打印新增、更新、跳过和待删除计划。
- `--apply`：实际调用 `ov add-resource`。
- `--prune`：仅在 `--apply` 下生效；删除状态文件中存在、但本地源文件已消失的目标 URI。
- `--no-wait`：透传时不给 `ov` 加 `--wait`，主要用于测试。
- 环境变量：
  - `OV_RESOURCES_PARENT`：默认 `viking://resources`
  - `RESOURCES_DIR`：默认 `<repo>/resources`
  - `RESOURCE_STATE_FILE`：默认 `<repo>/.openviking/resource-sync-state.tsv`

`package.json` 增加：

- `sync:resources`：干跑
- `sync:resources:apply`：实际发布/更新
- `sync:resources:prune`：实际发布并清理受管孤儿

## 安全边界

- `resources/` 禁止放密钥、token、客户真实个人数据和未脱敏资料；README 明确说明。
- `--prune` 只能删除状态文件中记录过的 URI；没有状态或状态不匹配的远端路径只提示，不删除。
- 路径必须限制在 `resources/` 内；状态文件使用 TSV，URI 和相对路径不允许制表符/换行。

## 验证

- `bash -n scripts/sync-resources.sh`。
- 用 fake `ov` 做本地脚本测试：首次发布、未变化跳过、变更更新、干跑不写状态、`--prune` 删除受管孤儿但不删除外部资源。
- 真实干跑并发布 `resources/README.md` 到 `viking://resources/README.md`。
- 第二次真实运行确认 README 哈希未变时跳过。
- 用临时 `OV_RESOURCES_PARENT=viking://resources/nextech-sync-test` 做真实路径冒烟，完成后删除临时目录。
