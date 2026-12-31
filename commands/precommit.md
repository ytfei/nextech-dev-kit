---
description: 按 commit-quality-gate 规则对当前改动执行全类型 format、lint 与提交前安全检查
---

按 `commit-quality-gate` skill 与 `resources/shared-engineering/06-git-ci-and-release.md` §1.1 执行提交前质量门禁。

检查范围与附加要求：$ARGUMENTS

若未提供参数，检查当前工作区的已暂存/已修改文件；先识别项目配置与文件类型，再执行 format、lint、密钥与基础卫生检查，并汇报「文件类型 → 工具 → 命令 → 结果」。只执行检查与必要的格式化，不自动执行 `git commit`，除非用户另行明确要求。
