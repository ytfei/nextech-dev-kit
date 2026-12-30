# Git 协作、CI 门禁与发布上线规范

## 1. 分支与 Commit 规范
- 主干分支（`main` / `master`）开启保护，**禁止直接 `git push`**，所有变更必须通过 Pull Request / Merge Request 合并。
- 功能/修复分支命名：`feat/<简短描述>`、`fix/<简短描述>`、`refactor/<简短描述>`。
- Commit Message 遵循 **Conventional Commits**：`<type>(<scope>): <subject>`（如 `feat(order): 支持订单分页查询接口`、`fix(auth): 修复 token 过期未返回 20001`）。

## 2. PR 合并门禁（Definition of Done）
提交 PR 前必须满足：
1. 本地及 CI 的静态检查（Lint / Type Check）与单元测试全部通过。
2. 涉及接口变更：已更新 Swagger/OpenAPI 注解，且符合 HTTP 200 统一包装体规范。
3. 涉及 PostgreSQL 18 变更：已通过 `pg-migration-review` 检查，并附带回滚 SQL。
4. 涉及配置变更：已同步更新 `.env.example` 并在 PR 描述中显式标注待新增的环境变量。
5. 控制单次 PR 体积，非脚手架初始化避免超过 500 行有效代码改动。

## 3. 零停机发布顺序（扩展-收缩原则）
涉及数据库、后端与前端联动上线时，严格按以下顺序执行：
1. **配置先行**：先在部署环境补齐新增环境变量/配置项。
2. **数据库扩展（Expand）**：先执行兼容旧代码的 DDL（如新增可空列、并发建索引 `CONCURRENTLY`）。
3. **后端发布**：滚动发布新版本服务，确认健康检查（`/health`）与核心接口日志无 `ERROR` 激增。
4. **前端发布**：发布新版 React 静态资源。
5. **数据库收缩（Contract）**：确认线上稳定且无需回滚后，再在后续窗口清理废弃列或旧逻辑。

## 4. 回滚预案
- 每次生产发布前必须明确回滚路径：代码层面支持一键切回上一版本镜像/制品；数据库 DDL 若含不可逆操作，发布前必须完成目标表逻辑备份。
