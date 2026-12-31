## 提交前质量检查（NexTech 通用规则）

任何 `git commit` 前，必须先按项目配置和 `resources/shared-engineering/06-git-ci-and-release.md` §1.1 对本次变更涉及的全部代码类型执行 format 与 lint，并完成密钥、空白和冲突标记检查：

- 先读取项目 `AGENTS.md`、`pyproject.toml`、`package.json`、`.pre-commit-config.yaml` 等配置；项目已有 `pre-commit` 或聚合脚本优先使用。
- 默认检查本次变更 / staged 文件；全仓检查放在 CI。format 自动修复后只重新暂存本次范围内文件，不得带入未暂存的其他改动。
- lint 剩余错误必须修复或阻断提交；项目缺少对应文件类型的 lint 配置时，按共享 `templates/lint/README.md` 补最小配置并执行；无法覆盖的类型必须在汇报中注明，不得声称全部通过。
- 提交前执行项目 `pre-commit`（如 `pre-commit run --files ...`）或按语言矩阵逐类型检查，并汇报「文件类型 → 工具 → 命令 → 结果」。
- 禁止用 `git commit --no-verify` 绕过检查，除非用户明确要求并记录原因。
- 检查未通过不得提交；遇到用户要求 commit 时，先完成检查再执行提交。需要显式触发时可加载 `commit-quality-gate` skill 或使用 `/precommit`。
