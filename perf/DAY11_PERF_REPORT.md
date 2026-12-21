# 《魔法鸡舍骑士团》Day 11 性能冲刺报告（200 单位同屏）

## 1. 口径

| 项 | 值 |
| --- | --- |
| 分支 | `perf/day11`（基线 `balance/p0-v1.3` @ `d591cdf`） |
| 引擎 | Godot 4.8.stable.official（headless，`gl_compatibility`） |
| 负载 | **200 敌人 + 40 英雄同屏**；churn 30 击杀/秒、3 下蛋/秒、12 砸蛋/秒 |
| 采样 | 预热 120 帧 + 采样 600 帧 × 3 轮，取中位数；另有 120 帧功能自检 |
| 度量 | 帧间 wall-clock（`Time.get_ticks_usec`）、对象数 / 孤儿节点 / 静态内存（`Performance`） |
| 单帧预算 | 60 FPS = 16.667 ms |
| 说明 | headless 只计 **CPU 侧（脚本 + 物理 + 引擎帧开销）**，不含 GPU 渲染；本环境无 GPU，软件光栅（llvmpipe）数字无参考价值，故不作为结论 |

## 2. 结论

200 单位同屏从「贴着 60 FPS 掉帧」变为「稳定落在 60 FPS 预算内」：

| 指标 | 优化前（`balance/p0-v1.3`） | 优化后（`perf/day11`） | 变化 |
| --- | --- | --- | --- |
| 帧时间均值 | 16.04 ms | **10.23 ms** | **−36%** |
| p95 | 16.64 ms | **11.74 ms** | −29% |
| p99 | 18.17 ms | **12.65 ms** | −30% |
| 峰值 | 21.46 ms | 15.68 ms | −27% |
| CPU 帧率上限（1000/avg） | 62.3 FPS | **97.8 FPS** | +57% |
| 预算占用（avg / 16.667ms） | 96.3% | **61.4%** | −35 pt |
| 超 16.7ms 帧数（600 帧内） | 30 | **0** | −100% |

三轮原始数据（`perf/day11/bench_*_r<N>.json`），两轮独立批次的结论一致：

| 轮 | before avg | before p99 | before 掉帧 | after avg | after p99 | after 掉帧 |
| --- | --- | --- | --- | --- | --- | --- |
| r1 | 16.60 | 29.37 | 85 | 10.23 | 12.65 | 1 |
| r2 | 16.04 | 18.17 | 30 | 10.23 | 11.85 | 0 |
| r3 | 15.99 | 16.98 | 17 | 10.20 | 13.73 | 0 |
| 中位数 | 16.04 | 18.17 | 30 | 10.23 | 12.65 | 0 |

> 另一批次实测：before 中位 16.35 / p99 27.06 / 掉帧 44，after 中位 10.37 / p99 16.64 / 掉帧 5。
> 机器噪声对 p99 影响较大（before 单轮 p99 在 17~29 波动），但两批的均值差距稳定在 5.8~6.1 ms。

## 3. 帧时间归因（各 600 帧）

同一条压测脚本、同一份负载开关，只改同屏单位数量：

| 负载 | before avg | after avg | 说明 |
| --- | --- | --- | --- |
| 空载（0 敌 / 0 英雄） | 6.90 ms | 6.90 ms | 底图 + 光照 + HUD + 母鸡的固定开销，改动前后一致 |
| 200 敌人 | 9.92 ms | **6.90 ms** | 敌人侧 O(N²) 分离/索敌全部换成分级物理查询后，已落到固定开销之下 |
| 200 敌人 + 40 英雄 | 15.39 ms | **11.73 ms** | 英雄索敌 / 溅射 / 分离同样走物理查询 |

- 单位相关开销（总帧时间 − 6.90 ms 固定开销）：纯站桩 8.49 ms → **4.83 ms（−43%）**；全量 churn 下 9.14 ms → **3.33 ms（−64%）**。
- 英雄侧残余开销主要来自受击跳字（`FloatingText` 每次刷新都要做字体量宽 + Label shaping），属于 Day 12 的表现层优化项，本任务未动。

## 4. 分配 / GC 观测

GDScript 没有 GC，用对象数与静态内存监控代替：

| 指标 | before（中位） | after（中位） |
| --- | --- | --- |
| 对象数增量（600 帧） | +13 | +9 |
| 孤儿节点 | 0 → 0 | 0 → 0 |
| 静态内存增长 | +0.17 MB / 600 帧 | +0.26 MB / 600 帧 |
| 采样窗口内新建实例 | — | **0**（四个池 `created_during_window = 0`） |

对象池预热 392 个节点（蛋 16 / 英雄 64 / 敌人 216 / 掉落物 96），600 帧窗口内共复用：
敌人 422 次、掉落物 263 次、英雄 78 次、蛋 22 次，**新建次数为 0**。
优化前同样的工作量（222 次 bench 击杀 → 约 660 个掉落物 + 222 个敌人 + 蛋 / 英雄）全部是 `instantiate()` + `queue_free()`。

## 5. 功能等价性

压测脚本自带 120 帧功能自检（火法 + 4 只贴在一起的敌人 + 砸蛋 3 下），两个版本输出完全一致：

```json
{"splash_damage": 37.1, "damaged_targets": 4, "hero_damage_taken": 23.0,
 "hammer_hits": 3, "egg_hatched": true}
```

- `SmokeTest`：**135 项全过，失败 0**
- `--autoplay --reset-save` 连跑 4 局：0 脚本报错，击杀 42 / 43 / 48 / 54，鸡舍耐久 3/3
- 局末批量清场的重复回收做了幂等保护：`release_all()` 后再由实体自身回调一次，池内空闲数仍等于容器子节点数（40 = 40）

## 6. 改动

新增：

| 文件 | 作用 |
| --- | --- |
| `scenes/battle/CombatQuery.gd` | `PhysicsDirectSpaceState2D.intersect_shape_into` 封装：复用 `PhysicsShapeQueryParameters2D` + `PhysicsIntersectShapeResult2D` + `CircleShape2D`，查询过程零临时分配 |
| `scenes/battle/EntityPool.gd` | 蛋 / 英雄 / 敌人 / 掉落物对象池：预热、取用、幂等回收、局末 `release_all()` |
| `tools/stress_bench.gd` + `tools/StressBench.tscn` | 200 单位压测场景（含功能自检、帧时间 / 对象 / 内存采样、JSON + CSV 落盘） |
| `tools/run_stress_bench.sh` | 一键复现脚本（多轮 + 中位数汇总，可选归因跑） |

修改（全部落在实体与战斗查询相关文件）：

| 文件 | 改动 |
| --- | --- |
| `scenes/battle/BattleScene.gd` | 四类实体改走对象池；`try_hammer` / `_on_hammer_splash` 换成物理点选 / 圆查询；新增 `release_*`、`prewarm_pools`、`pool_stats`、局末 `_bulk_clear_world()` |
| `scenes/entities/HeroUnit.gd` | 根节点改 `Area2D` + 查询用碰撞圆；索敌改分级圆查询（260 / 620 / 1400 / 2200，命中即停）；溅射与分离改圆查询；池化回调；闪白参数与信息层重绘按需触发 |
| `scenes/entities/EnemyUnit.gd` | 同上（索敌 420 / 分离 52 / Boss 碰撞圆 58）；池化回调；去掉每帧 `queue_redraw` 与空写 shader 参数 |
| `scenes/entities/Egg.gd` | 命中圆按体型同步到 `HitShape`（不再共用场景里的 SubResource）；池化回调；tween 复用前 kill；去掉每帧 `queue_redraw` |
| `scenes/entities/LootOrb.gd` | 池化回调；`setup` 多一个可选 `battle_ref`，拾取后归还池 |
| `scenes/entities/{HeroUnit,EnemyUnit,Egg}.tscn` | 英雄 / 敌人根节点改 `Area2D`；三个场景统一 `monitoring = false`、`collision_mask = 0`，碰撞层只在池取出时按类型打开 |

碰撞层约定（写进 `CombatQuery`）：蛋 = `1<<3`（沿用 Egg 场景原有 layer 8）、英雄 = `1<<4`、敌人 = `1<<5`。

## 7. 复现

```bash
# 主对比（200 敌 / 40 英雄 / 600 帧 × 3 轮）
GODOT_BIN=/path/to/godot tools/run_stress_bench.sh

# 归因跑（空载 / 只敌人 / 敌人+英雄）
BENCH_ATTR=1 GODOT_BIN=/path/to/godot tools/run_stress_bench.sh

# 单跑一次、自定义规模
godot --headless --path . res://tools/StressBench.tscn -- \
  --units=200 --heroes=40 --frames=600 --warmup=120 --label=myrun
```

对比基线：把同一份 `tools/stress_bench.gd`、`tools/StressBench.tscn` 拷进 `balance/p0-v1.3` 的工作区，用同样参数跑即可（脚本只调用两个版本都存在的公开接口）。

## 8. 已知边界

- **查询坐标落后一个物理步**：物理空间的变换按物理步同步，查询中心最多滞后 1 个物理步（满速敌人约 1.7px）。所有调用点都用 `QUERY_MARGIN = 6px` 放大宽相位半径，再用实时坐标做一次精确距离判定，结果与旧的数组遍历一致；代价是刚生成 / 刚移动的实体在同一帧内可能被宽相位漏掉（最多 1 帧），对命中判定无实感影响。
- **常驻池节点**：池化节点留在各自容器下（隐藏 + 关处理 + 碰撞层 0），因此 `World/Loot` 的 `get_child_count()` 包含池内休眠节点，做统计时要用 `pool_stats()`。
- **数值平衡零改动**：奖励、波次、难度曲线、伤害/血量公式均未触碰；压测仅旁路调用既有接口。
- **未覆盖渲染侧**：本环境无 GPU，GPU 提交 / 填充率未纳入测量；软件光栅 1920×1080 下 200 单位约 66ms/帧，只能说明"渲染是下一个瓶颈"，不能当作性能结论。
- 下一步（Day 11 收尾 / Day 12）：受击跳字的字体量宽缓存、HUD 每帧 `text` + `add_theme_color_override` 刷新、以及把英雄"分级索敌"的半径档位做成可调常量。
