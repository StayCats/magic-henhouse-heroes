# 美术文档索引（docs/art）

记录美术资产与生成工单；运行时资产在 `assets/`，SVG 源文件在 `art_src/`，本目录不放图片资源。

| 文件 | 对应版本 | 用途 | 结论 |
| --- | --- | --- | --- |
| [v2_ART_PACK.md](v2_ART_PACK.md) | v2（含 v1.1 高调白天 pass） | 矢量占位资产包说明：风格规范、资产清单、生成脚本与接入方式。 | 62 帧生成式动画包、庭院底图与 key art 已随美术线合入 `main`；旧矢量包保留作回退。 |
| [v1.0_ART_PROMPT_WORKORDERS.md](v1.0_ART_PROMPT_WORKORDERS.md) | v1.0 | 44 个资产的外部 AI 生图工单（风格前缀、负面词、逐资产提示词）。 | 自包含，可直接投喂；P0 资产优先。 |
| [v1.0_art_prompt_workorders.json](v1.0_art_prompt_workorders.json) | v1.0 | 与 Markdown 工单同源的结构化数据，供脚本读取。 | 和工单同步维护，字段含正向 / 负面提示词与优先级。 |
