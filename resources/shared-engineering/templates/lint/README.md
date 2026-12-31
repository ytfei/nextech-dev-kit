# 分语言最小 lint / format 配置模板

> 使用顺序：**项目已有配置优先**；只有项目缺少某语言配置时，才从本目录补最小配置。所有命令优先使用项目本地依赖（`uv run` / `pnpm exec` / 项目脚本），不要假设全局已安装最新工具。

## Python：Ruff

- 识别配置：`pyproject.toml` 的 `[tool.ruff]` 或 `ruff.toml`。
- 检查命令：
  ```bash
  uv run ruff format <变更的 .py 文件>
  uv run ruff check --fix <变更的 .py 文件>
  uv run ruff check <变更的 .py 文件>
  ```
  非 uv 项目使用项目 venv 中的 `ruff` 等价命令。
- 最小 `ruff.toml` 示例（按项目实际情况调整行宽/规则；存量项目只用增量基线）：
  ```toml
  target-version = "py311"
  line-length = 120

  [lint]
  select = ["E", "F", "I", "UP", "B"]
  ```
- 类型检查：项目已有 mypy / pyright 时按项目脚本执行，通常放 CI / pre-push；不要在未确认时新增一整仓类型检查导致历史债务阻塞提交。

## TypeScript / JavaScript：ESLint + Prettier（默认）

- 识别配置：`package.json` scripts、`eslint.config.*` / `.eslintrc*`、`.prettierrc*` / `prettier.config.*`。
- 命令示例（项目已有脚本时直接运行脚本）：
  ```bash
  pnpm exec prettier --write <变更的 ts/tsx/js/jsx/json/css/md/yaml 文件>
  pnpm exec eslint --fix <变更的 ts/tsx/js/jsx 文件>
  pnpm exec eslint <变更的 ts/tsx/js/jsx 文件>
  pnpm typecheck   # 或 tsc --noEmit / next build / astro check
  ```
- Next.js 14 项目保留项目自带 `next lint` 或 ESLint 配置；Astro 项目至少运行 `astro check` 并保留 Prettier 配置。
- 已采用 Biome 的项目沿用 `biome check --write`；新纯 TS 项目可选 Biome，但团队默认仍为 ESLint + Prettier。

## Shell：shfmt + ShellCheck

- 安装：`brew install shfmt shellcheck`。
- 命令：
  ```bash
  shfmt -w <变更的 .sh 文件>
  shellcheck <变更的 .sh 文件>
  bash -n <变更的 .sh 文件>
  ```
- 保持项目既有缩进/风格；macOS 自带 Bash 3.2 兼容性由项目测试或 ShellCheck 约束。

## Rust：rustfmt + Clippy

```bash
cargo fmt -- <变更的 .rs 文件或 --check>
cargo clippy --all-targets
```

存量项目若已有 Clippy 告警基线，允许按项目基线只阻断新增问题。

## SQL：sqlfluff（仅仓库存在 `.sql` 时）

```bash
sqlfluff fix --dialect postgres <变更的 .sql 文件>
sqlfluff lint --dialect postgres <变更的 .sql 文件>
```

Alembic 的 Python 迁移脚本归 Ruff 管理；只在确有 `.sql` 文件时引入 sqlfluff。

## 通用文件与安全

- 基础 hooks：`trailing-whitespace`、`end-of-file-fixer`、`check-yaml`、`check-json`、`check-toml`、`check-merge-conflict`、`check-added-large-files`。
- 密钥扫描：`gitleaks git --pre-commit --redact --staged`（安装：`brew install gitleaks`）。
- 空白/冲突标记：`git diff --check`。
- 锁文件、构建产物、生成代码和第三方目录应通过 `.pre-commit-config.yaml` 的 `exclude` 排除，不强行格式化。

## 接入方式

复制 `../pre-commit/pre-commit-config.yaml` 到目标仓库根目录为 `.pre-commit-config.yaml`，按实际使用的语言按需删除不适用 hook；然后执行：

```bash
pre-commit install
pre-commit run --files <本次变更文件列表>
```

CI 在 PR / 主干阶段运行同一套命令的全仓检查；本地提交默认只检查 staged 文件。
