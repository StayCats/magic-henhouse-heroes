# 性能文档索引（docs/perf）

| 文件 | 对应阶段 | 用途 | 结论 |
| --- | --- | --- | --- |
| [day11_PERF_REPORT.md](day11_PERF_REPORT.md) | Day 11 | 200 单位同屏压测报告：口径、优化前后对比、抖动帧与剩余余量。 | 优化后 avg 10.71ms / p99 14.59ms / 93.3 FPS / 预算 64.3%，在 60 FPS 预算内。 |

原始采样（`bench_*_r*.json`、`*_frames.csv`）保留在工具输出目录 `perf/day11/`，由 `tools/run_stress_bench.sh` 生成，未随报告移动。
