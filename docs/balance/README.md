# 平衡文档索引（docs/balance）

本目录只保留 Day 10 平衡的**最终结论**。Day 10 的版本迭代已收敛到 v1.7，v1.1–v1.6 的过程报告、
逐局 CSV 与原始 stdout 日志均已清理（可再生成，见文末）。文件命名统一为 `<版本前缀>_<文档名>`。

## 文件说明

| 文件 | 对应版本 | 用途 | 结论 |
| --- | --- | --- | --- |
| [v1.7_BALANCE_FINAL.md](v1.7_BALANCE_FINAL.md) | v1.7 | 定稿报告：Boss 改口径的完整推导、20 局逐局结果、200 局采样结论、阈值调整依据、复现命令。 | 5 项进门门槛 5/5 通过，可以合 `main`；Boss HP 545、一锤第 6 局起。 |
| [v1.7_ACCEPTANCE.md](v1.7_ACCEPTANCE.md) | v1.7 | 最终验收表：5 项进门门槛 + 15 项细化验收，含定稿与合 main 后复跑两列，以及定稿关键参数。 | 20 局链 20/20 时间到、0/20 零耐久、守恒 20/20、首局 TTK ≥9.5s、一锤第 6 局起。 |
| [v1.3-v1.7_VERSION_HISTORY.md](v1.3-v1.7_VERSION_HISTORY.md) | v1.3–v1.7 | 版本演进记录：每版一句话结论 + 关键参数变化 + 关键转折。 | 从 AI 修复后难度过冲，到投喂模型修复，再到 Boss 门槛改口径定稿。 |
| [data/v1.7_balance_run20.csv](data/v1.7_balance_run20.csv) | v1.7 | 最终 20 局逐局明细（20 行，UTF-8 BOM，含击杀 / 收入 / 蛋 / 耐久 / Boss TTK / 锤伤 / 科技花费等列）。 | 最终验收的原始数据，供单局核对。 |

## 口径提醒

- 进门门槛「时间到 ≥18/20」「零耐久 ≤1/20」只在 20 局链上判。
- 局号级阈值（第 1/2/3/4/10 局收入、蛋数等）来自 20 条独立 10 局链（每局号 20 个样本）；该 200 局采样 CSV 属过程产物，未入库。
- 第 11 局起购买 `hourglass` 后为 90s 局，与 60s 局不可直接横比；Boss 固定在第 5 波（50.5s）出场，TTK 口径不受局时长影响。

## 已清理内容

| 内容 | 原因 |
| --- | --- |
| `balance_p0a_run10.*`、`balance_p0b_run10.*`（v1.1） | 早期 10 局复跑，阈值口径已被 v1.3 取代，结论已并入 `v1.3-v1.7_VERSION_HISTORY.md`。 |
| `balance_p0a_v12_run10.*`、`balance_p0b_v12_run10.*`（v1.2） | 同上，属过程产物。 |
| `balance_p0a_v13_run20.*`、`balance_p0b_v13_run20.*`（v1.3） | 单链 20 局，局号级不可验收；结论已并入版本演进记录。 |
| `balance_p0_v14_run20.*`（v1.4） | 未通过的过程版本，报告结论已压缩记录。 |
| `balance_p0_v15_run20.*`（v1.5） | 未通过的过程版本，报告结论已压缩记录。 |
| `balance_p0_v16_run20.*`、`balance_p0_v16_chains.csv`（v1.6） | 被 v1.7 取代的上一版，关键参数与结论已记录。 |
| `balance_p0_v17_chains.csv`（200 局采样） | 体积 27 KB 的过程采样，结论已写在定稿报告 §4/§6；需要时按报告 §9 重跑。 |

## 重新生成采样

```bash
# 20 局链（验收主口径）
godot --headless --path . -- --autoplay --reset-save --runs=20

# 20 条独立 10 局链（每局号 20 个样本）
for i in $(seq 1 20); do
  XDG_DATA_HOME=/tmp/balance-chain-$i godot --headless --path . -- --autoplay --reset-save --runs=10
done
```

原始日志不入库；需要时重跑后自行保留在仓库外。
