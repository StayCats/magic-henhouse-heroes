# 《魔法鸡舍骑士团》项目状态看板

> 团队共享文档，记录当前阶段、已完成内容、进行中事项与下一步计划。
> 最后更新：2026-12-21（四线整合合入 `main`；平衡文档归档整理）

## 当前阶段

Week 1 + Week 2 + Day 10/11/12 已完成，**四条线（平衡 / 性能 / 收尾 / 美术）已全部合入 `main` 并推送 `origin/main`**。
`main` 处于**可发布原型状态**：核心闭环可玩、平衡验收 5/5 通过、200 单位压测在 60 FPS 预算内、本地化与伪本地化检查通过、62 帧生成式动画包已接入。

## 已完成

### 玩法闭环
- 核心闭环全链路跑通：喂食 → 下蛋 → 砸蛋 → 英雄 → 波次 → 掉落 → 结算 → 科技树 → 下一局
- 6 种饲料、Boss 战、两两合成、19 个科技节点、3 点鸡舍耐久

### Day 10 平衡（v1.7，已合入 `main`）

| 进门门槛 | 要求 | v1.7 定稿（20 局链） | 合 main 后复跑（20 局） |
| --- | --- | --- | --- |
| 时间到 | ≥18/20 | 20/20 | **20/20** ✓ |
| 零耐久 | ≤1/20 | 0/20 | **0/20** ✓（1/3×1、2/3×6、3/3×13） |
| 守恒 | 逐局差 = 0 | 20/20 | **20/20** ✓ |
| 首局 Boss TTK | ≥5s | ≥9.5s（未击破，承伤 93%） | **≈8s** ✓（承伤 91.4%，Boss 活到局末） |
| 一锤锤伤≥3 | 第 6 局起 | 第 6 局起 | **第 6 局起** ✓（第 6–20 局锤伤 3） |

关键参数（`scenes/battle/BattleScene.gd`、`tools/autopilot.gd`、`resources/tech_nodes/*.tres`）：

| 项目 | 数值 |
| --- | --- |
| Boss 基础 HP | **545**（Boss HP = 105×(1+t/42)×(545/105)×(1+0.15×(run−1))） |
| Boss run 曲线 | **1 + 0.15×(run−1)** |
| 小怪 HP 系数 | 0.06（上限 1.60） |
| 同屏上限 | 26 |
| 移速曲线 | 第 8 局起固定 1.7× |
| 人类玩家模型 | 0.75s/次，一次投喂「一把」≤5 份 |
| 满腹值 / 金玉米 | 60 / +30 |
| 一锤链价 | 320（丰收 25 / 铁锤 45 / 元素 50 / 震荡波 80 / 重击 120） |

合 main 后与定稿数据的偏差在随机波动范围内（同一驱动、同一参数，单条 20 局链）：击杀 1662 vs 1689（−1.6%）、
金羽毛 5312 vs 5395（−1.5%）、下蛋 1304 vs 1314（−0.8%）、投喂 2474 vs 2496（−0.9%）。
完整验收表见 [`docs/balance/v1.7_ACCEPTANCE.md`](docs/balance/v1.7_ACCEPTANCE.md)，200 局采样结论见
[`docs/balance/v1.7_BALANCE_FINAL.md`](docs/balance/v1.7_BALANCE_FINAL.md) §4/§6。

### Day 11 性能（已合入 `main`）
- `CombatQuery` 零分配物理查询：蛋点选 / 溅射、敌人索敌与分离、英雄索敌与分离全部走宽相位 + 复用查询器
- `EntityPool` 对象池：蛋 / 英雄 / 敌人 / 掉落物四池预热，局内 `acquire`/`release` 不再实例化；局末批量归池
- 200 单位压测（`tools/stress_bench.gd`，600 帧 ×3 轮）：合并前 avg 16.04ms / 62.3 FPS / 预算 96.3% / 超 16.7ms 30 帧；
  合并后 **avg 10.71ms / p50 10.71 / p95 12.18 / p99 14.59 / 93.3 FPS / 预算 64.3% / 超 16.7ms 4 帧**

### Day 12 收尾（已合入 `main`）
- 蛋槽排队：12 格全满时排队等待，砸开空槽后补位，不再两颗蛋叠在一格
- 本地化：`locale/en.po`（代码 msgid 115 + 数据文案 70 = 185 条）、`PseudoLocale` 伪本地化
- 静音与倍速：`autoload/GameSettings.gd` + 顶部栏开关，状态存 `user://settings.cfg`
- `gold_plunder` 改为 `level_values` 配置（1.25 / 1.55 / 1.9）

### 美术（已合入 `main`）
- 62 帧生成式动画包（母鸡 idle/lay/peck/happy/hurt/alert、英雄 idle/attack/hurt、敌人 idle/walk/attack/hurt、Boss 哥布林王全套）
- 庭院底图重制 + 鸟窝道具 + key art
- `AnimatedSprite2D` 接入母鸡 / 英雄 / 敌人，`ArtLibrary` 提供 `hen_frames` / `hero_frames` / `enemy_frames`
- 矢量占位包 + 高调白天风格 + PR #1 美术工程整合保留

### 四线合并记录（`main`）

| 顺序 | 分支 | 合并提交 | 处理要点 |
| --- | --- | --- | --- |
| 1 | `balance/p0-v1.7`（bundle，HEAD `1d11cfb`） | `cc2a632` | 数值与验收全量采纳；`PROJECT_STATUS.md` 取平衡线版本；v1.3–v1.7 已推 `origin` |
| 2 | `perf/day11`（`d8dc5bf`） | `e864bea` | 查询 / 对象池结构全量保留 |
| 3 | `polish/day12`（`9a22144`） | `77359ca` | 蛋槽排队 + 池化归并（先归池再广播）、本地化文案与金玉米 +30 对齐、`project.godot` 合并两边 autoload |
| 4 | `art/gen-sprites`（`2fb238d`） | `e4918af` | 实体动画取美术线，碰撞圆与查询体取性能线 |

合并后修复（`0cb6c27`）：实体碰撞圆被自动合并进 `_on_anim_finished`（循环动画不触发），导致英雄无 `LAYER_HERO` 命中体、
敌人索敌全空、20 局链 8/20 零耐久；已改回 `_ready` 建立，并在 `setup()` 刷新帧后重播 `idle`。

## 回归结果（`main`，2026-12-21）

引擎：Godot **4.8.stable.official.6b1d9928d**，`--headless`。

| 项目 | 命令 | 结果 |
| --- | --- | --- |
| SmokeTest | `godot --headless --path . res://tools/SmokeTest.tscn` | **PASS**，163 项检查 0 失败 |
| LocaleCheck（伪本地化） | `godot --headless --path . res://tools/LocaleCheck.tscn` | **PASS**，翻译全覆盖、66 + 57 个文本控件无爆框 |
| 20 局数值回归 | `godot --headless --path . -- --autoplay --reset-save --runs=20` | 20/20 时间到、0/20 零耐久、守恒 20/20、一锤第 6 局起、首局 Boss TTK ≈8s |
| 200 单位压测 | `GODOT_BIN=<godot> tools/run_stress_bench.sh` | avg 10.71ms / p99 14.59ms / 93.3 FPS / 预算 64.3% |

四条线各自合入后均单独跑过一次 SmokeTest；合并过程中就地修掉的问题：v1.7 一锤链价断言过期（`5567e13`）、
金玉米文案与语言包不一致、实体碰撞圆被并进动画回调（`0cb6c27`）。

## 未完成

### 打磨与发布
- Day 13：Windows / Web 打包、10 人盲测、商店素材
- Day 14：终调、FuzzySearch 内容计划

### 美术缺口
- 法线贴图（光照层次仍靠 `ArtLighting` 的叠色近似）
- wav 音效与 BGM（当前全部为程序化音效）
- 商店素材（截图 / 宣传图 / 图标多尺寸）

### 技术债
- `Egg` 直接读 `MetaProgress`（应改为注入或事件）
- 无独立 `HammerSystem`（砸蛋逻辑仍耦合在场景内）
- 存档写入无 temp+rename（存在写坏风险）
- `ArtLibrary` 硬 preload（启动开销 / 耦合高）
- 科技图标未配 mipmaps（缩放模糊）
- 压测 p99 距 16.7ms 预算余量约 2ms，合并后出现 4/600 抖动帧（动画开销，Day 14 复核）

## 关键位置

| 内容 | 位置 |
| --- | --- |
| 可玩版本 | `main`（四线整合后） |
| 平衡文档（定稿） | [`docs/balance/v1.7_BALANCE_FINAL.md`](docs/balance/v1.7_BALANCE_FINAL.md)、[`docs/balance/v1.7_ACCEPTANCE.md`](docs/balance/v1.7_ACCEPTANCE.md) |
| 平衡逐局明细（v1.7） | [`docs/balance/data/v1.7_balance_run20.csv`](docs/balance/data/v1.7_balance_run20.csv) |
| 平衡版本演进（v1.3–v1.7） | [`docs/balance/v1.3-v1.7_VERSION_HISTORY.md`](docs/balance/v1.3-v1.7_VERSION_HISTORY.md)；索引见 [`docs/balance/README.md`](docs/balance/README.md) |
| 性能数据 | `perf/day11/bench_before_r*.json`（基线）、`bench_after_r*.json`（优化后） |
| 本地化 | `locale/en.po`、`autoload/PseudoLocale.gd`、`tools/locale_check.gd` |
| 美术工单 / 资产说明 | [`docs/art/v1.0_ART_PROMPT_WORKORDERS.md`](docs/art/v1.0_ART_PROMPT_WORKORDERS.md)、[`docs/art/v1.0_art_prompt_workorders.json`](docs/art/v1.0_art_prompt_workorders.json)、[`docs/art/v2_ART_PACK.md`](docs/art/v2_ART_PACK.md) |
| 性能报告 | [`docs/perf/day11_PERF_REPORT.md`](docs/perf/day11_PERF_REPORT.md) |

## 下一步

1. Day 13：Windows / Web 打包 + 10 人盲测，确认安装包体与首局引导
2. 补齐音效（wav）与 BGM，校对动画帧到技能事件的同步
3. Day 14：终调（压测抖动帧、Boss 首局存活率）+ FuzzySearch 内容计划
