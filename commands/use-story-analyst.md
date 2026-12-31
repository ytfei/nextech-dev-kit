---
description: 从材料中提炼用户角色、真实场景、用户故事与故事地图，输出 Markdown 和自包含 HTML
agent: use-story-analyst
---

基于以下主题、材料或链接提炼用户故事与故事地图：$ARGUMENTS

若未提供具体材料，先盘点当前工作目录中的访谈、文档、用例和系统说明。按 use-story-analyst 的完整工作流程输出角色画像、业务全景、场景覆盖、编号用户故事、待验证问题与访谈建议；默认同时生成 Markdown 与自包含 HTML 文档（存在 `docs/` 时写入 `docs/user-stories/`，否则写入当前目录 `user-stories/`），并在回复中说明文件路径与关键结论。
