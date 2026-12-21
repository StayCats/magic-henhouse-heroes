# 文档索引（docs）

记录类文档按主题分目录，文件名统一为 `<版本/阶段前缀>_<文档名>`；原始数据放各主题的 `data/` 或工具输出目录。
每个主题目录内有一份 `README.md`，列明每份文件的用途、结论与对应版本。
文档正文中的仓库路径（如 `assets/`、`art_src/`、`tools/art/`、`perf/day11/`）均按**仓库根目录**解析。

| 主题 | 目录 | 内容 |
| --- | --- | --- |
| 平衡 | [balance/](balance/README.md) | v1.7 定稿报告、最终验收表、v1.3–v1.7 版本演进、20 局逐局明细。 |
| 美术 | [art/](art/README.md) | v2 矢量占位资产包说明、v1.0 美术提示词工单（Markdown + JSON）。 |
| 性能 | [perf/](perf/README.md) | Day 11 200 单位压测报告；原始采样在 `perf/day11/`（工具输出目录，未移动）。 |
| 体验/质感 | [feel/](feel/README.md) | 玩家体验与「史诗感」分析：反馈通道矩阵、单局情绪曲线、问题清单与量化验收指标。 |

## 未纳入 docs 的文档

- `README.md`：仓库说明与运行方式（根目录保留）。
- `PROJECT_STATUS.md`：项目状态看板（根目录保留，团队约定位置）。
- `design/magichenhouse_godot_prototype_spec.md`：原型规格，与参考图同放 `design/`，避免移动美术参考资产。
