---
name: commit-quality-gate
description: 在任何 git commit / 提交代码前，对本次变更涉及的全部代码类型执行 format、lint、密钥与基础卫生检查，并汇报命令与结果。当用户要求提交、commit、运行 format/lint、配置 pre-commit 或检查提交前质量门禁时加载。
---

# Commit Quality Gate（提交前 format / lint 门禁）

任何 `git commit` 前都必须执行本流程；人工提交由仓库 pre-commit hook 拦截，Agent 代为提交时也必须先执行同一套检查，不得用 `--no-verify` 或仅凭提示词跳过。

权威规范：`viking://resources/shared-engineering/06-git-ci-and-release.md` §1.1（本地仓库路径为 `resources/shared-engineering/06-git-ci-and-release.md`）。

## 1. 检测项目配置与变更

1. 查看 `git status --short`、`git diff --cached --name-only` 与未暂存变更，列出本次变更涉及的全部文件类型。
2. 读取项目 `AGENTS.md`、`pyproject.toml` / `ruff.toml`、`package.json`、ESLint/Prettier/Biome 配置、`Cargo.toml`、`.pre-commit-config.yaml` 与项目聚合脚本（`make lint`、`pnpm lint` 等）。
3. 现有项目配置和脚本优先于默认工具矩阵。

## 2. 默认工具矩阵

| 文件类型 | format | lint / 检查 |
|---|---|---|
| Python | `ruff format`（`uv run ruff format`） | `ruff check --fix` 后 `ruff check`；mypy/pyright 按项目配置 |
| TS / JS / TSX / JSX | Prettier `--write`（已用 Biome 则 `biome check --write`） | ESLint（或 `next lint`）；`tsc --noEmit` / `astro check` 按项目 |
| Shell | `shfmt -w` | `shellcheck`，必要时 `bash -n` |
| Rust | `cargo fmt` | `cargo clippy --all-targets` |
| SQL（存在 `.sql` 时） | `sqlfluff fix --dialect postgres` | `sqlfluff lint --dialect postgres` |
| YAML / JSON / TOML / Markdown | 项目已配置 Prettier 时格式化；否则基础空白/换行 hooks | `check-yaml` / `check-json` / `check-toml`；可选 `markdownlint` |
| 通用安全 | `git diff --check` | `gitleaks git --pre-commit --redact --staged`、冲突标记与大文件检查 |

不在本次变更范围内的文件不强制全仓格式化；CI 负责全仓复核。锁文件、生成物和第三方目录不强行格式化。

## 3. 执行步骤

1. 若项目有 `.pre-commit-config.yaml` 且已安装 `pre-commit`，优先运行 `pre-commit run --files <本次变更文件>`（或项目聚合脚本）。
2. 否则按上表对**本次变更/staged 文件**逐类型执行 format 与 lint；命令优先项目本地入口（`uv run` / `pnpm exec` / 项目脚本）。
3. missing 配置：变更涉及某类型但项目无 lint 配置时，按共享 `resources/shared-engineering/templates/lint/README.md` 补最小配置后再执行；若用户明确拒绝改配置，必须报告该类型为“未覆盖”，不得声称全部通过。
4. format 自动修复后，只重新暂存本次范围内已被修改的文件；不要 `git add` 无关文件或用户未暂存改动。
5. 复跑 lint / 检查直到通过；剩余错误必须修复，或明确阻断提交并汇报原因。
6. 执行基础安全与卫生检查：`git diff --cached --check`、`gitleaks`、冲突标记、大文件；检查未通过不得 commit。
7. 仅在全部必需检查通过且用户要求提交时执行 `git commit`；不得使用 `git commit --no-verify`，除非用户明确要求并记录例外原因。

## 4. 汇报格式

向用户输出简短表格与残余风险：

- 文件类型 → 使用的工具 → 执行的命令 → 结果（pass / fixed N files / fail / skipped + 原因）
- 若有失败或未覆盖类型，明确列出；不得在未执行时声称“已检查通过”。
