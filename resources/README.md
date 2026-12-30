# NexTech 共享知识库资源

本目录是团队共享开发规范、流程资料、参考文档和知识库内容的 **Git 权威源**。发布后，`resources/` 下的相对路径会直接映射到 OpenViking 共享资源根：

```text
resources/engineering/git.md
  -> viking://resources/engineering/git.md
```

OpenViking 是供 Agent 检索和引用的发布副本；后续修改以本仓库文件为准，不要直接在 OpenViking 中维护权威版本。

## 适合放什么

- 跨项目通用的研发规范：Git、Code Review、Python/TypeScript、API、数据库、测试、CI/CD、安全等；
- 团队流程与交付模板：PRD、技术方案、评审、发布、值班、事故复盘；
- 经过脱敏的架构说明、接入指南、常见问题、外部资料摘要；
- 希望团队所有 Agent 通过 `viking://resources/` 检索到的 Markdown、PDF、图片或其他受支持文件。

项目私有的业务代码细节、客户资料和仅属于某个仓库的文档，仍放对应项目仓库；本目录只放跨项目、可共享、可长期维护的内容。

## 目录建议

```text
resources/
  README.md
  engineering/       # 研发规范、语言/框架约定、工程实践
  delivery/          # 需求、PRD、评审、发布与项目交付
  data/              # 数据库、数据治理、报表与指标口径
  security/          # 安全、隐私、密钥与合规红线
  reference/         # 外部资料摘要、参考手册、术语表
```

目录可以按实际内容演进；新增一级目录时在本 README 补一行说明。

## 命名与格式

- 推荐文件名使用小写英文、数字、连字符：`python-error-handling.md`、`api-versioning.md`；中文文件名也可使用，但应简洁稳定。
- 文件名不能包含空格、制表符或换行，因为 OpenViking 会规范化目标 URI 中的空白，影响精确更新与删除状态。
- Markdown 文档建议在开头写明：适用范围、版本/更新日期、负责人或评审人、来源。
- 一个文件聚焦一个主题；长文档优先拆分目录和索引页。
- 引用外部资料时保留来源链接、发布方、获取日期和必要的版权说明。

## 禁止放入的内容

- 密钥、token、密码、私钥、`.env`、生产连接串；
- 真实客户个人信息、案件/合同/金融等敏感数据，除非已完成脱敏并经负责人确认；
- 未授权的内部机密资料、客户专有代码或不可共享的第三方内容；
- 临时文件、下载缓存、`.DS_Store`、日志、构建产物和大体积安装包。

如确需保存凭据，应使用 OpenViking 隐私引用（如 `{{ov_privacy:...}}`），不要把明文写入本目录。

## 发布到 OpenViking

先干跑查看计划：

```bash
pnpm sync:resources
```

确认后实际新增/更新：

```bash
pnpm sync:resources:apply
```

本地删除文件后，默认不会删除 OpenViking 中已有资源。确认要清理本脚本曾经发布、且本地已删除的受管资源时：

```bash
pnpm sync:resources:prune
```

说明：

- 同步脚本逐文件调用 `ov add-resource <file> --to viking://resources/<相对路径> --wait`，避免整目录重复导入生成 `*_1` 副本。
- 脚本在 `.openviking/resource-sync-state.tsv` 记录相对路径、目标 URI 和 SHA256 哈希（三列 TSV）；该状态文件是本机缓存，已被 `.gitignore` 忽略。
- `--prune` 只删除状态文件中记录过、且 URI 位于当前 `OV_RESOURCES_PARENT` 作用域内的精确 URI，不会枚举删除其他来源放在 `viking://resources/` 下的内容。
- 可用 `OV_RESOURCES_PARENT=viking://resources/<test-root>` 覆盖目标根，用于测试。
- `pnpm sync`、`pnpm sync:team`、`pnpm sync:personal` 仍只处理 skills；普通共享资源使用上面的 `sync:resources*` 命令。

## 维护要求

- 新增或修改规范后，通过正常 Git 评审合入；稳定内容再发布到 OpenViking。
- 文档失效时优先更新或删除本地文件，并按需要执行 `--prune`。
- 发布后可用 `ov tree viking://resources`、`ov find "<关键词>" -u viking://resources` 或 OpenViking 读取工具验证检索效果。
