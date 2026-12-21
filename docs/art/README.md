# 美术文档索引（docs/art）

记录美术资产与生成工单；运行时资产在 `assets/`，SVG 源文件在 `art_src/`，图片原图在 `art_src/`；
`visual-audit/screens/` 与 `grounding_fix/` 下只有审计用截图（`docs/art/.gdignore` 已让 Godot 跳过导入）。

| 文件 | 对应版本 | 用途 | 结论 |
| --- | --- | --- | --- |
| [v2_ART_PACK.md](v2_ART_PACK.md) | v2（含 v1.1 高调白天 pass） | 矢量占位资产包说明：风格规范、资产清单、生成脚本与接入方式。 | 62 帧生成式动画包、庭院底图与 key art 已随美术线合入 `main`；旧矢量包保留作回退。 |
| [v1.0_ART_PROMPT_WORKORDERS.md](v1.0_ART_PROMPT_WORKORDERS.md) | v1.0 | 44 个资产的外部 AI 生图工单（风格前缀、负面词、逐资产提示词）。 | 自包含，可直接投喂；P0 资产优先。 |
| [v1.0_art_prompt_workorders.json](v1.0_art_prompt_workorders.json) | v1.0 | 与 Markdown 工单同源的结构化数据，供脚本读取。 | 和工单同步维护，字段含正向 / 负面提示词与优先级。 |
| [GROUNDING_FIX.md](GROUNDING_FIX.md) | 接地修复 v1 / v2 | 角色脚底锚点、纵深缩放、去过曝与科技树羊皮纸版面的两轮修复记录。 | 截图对比在 `grounding_fix/`；二轮已合入 `main`（`58bd2e9`）。 |
| [visual-audit/VISUAL_AUDIT.md](visual-audit/VISUAL_AUDIT.md) | Epic Pass（P1） | K4 角色与动画 / K5 UI 材质化：A/B 指标口径、截图采集与调参记录。 | 过曝 0.000%、p95 0.8333、静止帧 0.000%（合并后复测）；工具为 `tools/measure_visual.py` + `tools/visual_capture.gd`。 |
