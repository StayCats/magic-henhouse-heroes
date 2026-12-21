# 《魔法鸡舍骑士团》技术侧质感上限分析

> 分析对象：`main` @ `214ac34`（可玩代码与 `perf/day11` 数据同源）
> 引擎：Godot **4.8.stable.official.6b1d9928d**，`gl_compatibility`，设计分辨率 1920×1080
> 性质：**只读分析，不改代码**。本文是新增的独立分析文档，仓库内 `.gd/.tscn/.tres` 零改动。
> 方法：源码审阅 + 复跑压测（headless CPU）+ Godot 4.8 源码能力核对 + llvmpipe 相对渲染基准 + 音频/资源容量测算。

---

## 0. 结论先行

### 0.1 三句话

1. **当前架构足以撑起“精致的 2D 割草 + 强打击感 Boss 战”，不足以撑起“重后处理的电影感”。** 现有没有任何后处理管线（无 WorldEnvironment、无 BackBufferCopy、无 CanvasGroup），辉光是三张大加法贴图，景深是常驻全屏 9-tap 模糊。Compatibility 下可补的是“调色 + 选择性辉光 + 屏幕形变 + 粒子”，不是“DOF/运动模糊/实时阴影”。
2. **真实局的 CPU 余量非常大，200 单位压测的余量很小，二者不是一回事。** 去掉 headless 的 6.9ms 睡眠地板后：真实局（26 敌 + 20 英雄）CPU **1.00ms**；200 敌 + 40 英雄 **11.01ms**；200 敌 + 80 英雄 **17.57ms**（已超 16.67）。200 单位下 CPU 是主瓶颈，特效的 CPU 预算应按 **≤0.5ms 均值 / ≤1.0ms p99** 设计。
3. **最高性价比路线不需要改大架构：** 屏幕调色 + 选择性辉光 + 特效池/导演 + 相机打击感 + 粒子池 + 音频总线与分层 BGM，合计 **CPU < 0.5ms、GPU 约 1.3–2.8ms @720p**，可把观感从“原型”拉到“可发布独立游戏”。法线光照、全屏 HDR bloom、200 单位实时阴影属于第二优先级或建议放弃。

### 0.2 一页决策表

| 结论 | 内容 |
| --- | --- |
| **现在就能做（不动架构）** | 全屏调色/暗角/颗粒、单 pass 冲击形变、选择性辉光（Environment Glow 或 480×270 发光层）、特效对象池 + 特效导演、CPUParticles 池（≤1000 live）、trauma 震屏 + 局部顿帧、共享材质 + 实例参数合批、HUD 脏标记、音频 8 总线/48 voice/分层 BGM |
| **要改架构（L 级改动面）** | 世界层/UI 层分离的后处理管线、2D 法线贴图 + 分层光照、实时 2D 阴影（仅 Boss）、动画曲线/事件轨 + 4–8 帧动作、数据驱动 VFX（`.tres`）、GPU 帧时间进入 CI |
| **建议放弃** | DOF / 运动模糊 / SSAO / SSIL / 体积光（Compatibility 无实现）、200 单位实时 2D 阴影、每单位独立 `ShaderMaterial`、常驻全屏 9-tap 前景模糊、程序化 BGM、4K + 全特效 + 低端机 60FPS |

### 0.3 本次最重要的测量发现

Day 11 报告里的“空载 6.90ms / 200 敌人 6.90ms”不是场景开销，而是 **headless 的帧休眠地板**：

- `DisplayServerHeadless::window_can_draw()` 恒为 `false`（`servers/display/display_server_headless.h:142`）；
- `OS::add_frame_delay()` 因此在每帧末尾睡眠 `application/run/low_processor_mode_sleep_usec`，4.8 默认 **6900µs**（`main/main.cpp:2256`）；
- 结果：任何低于 6.9ms 的负载都会被垫到 6.90ms。

去掉地板后重测（同一提交、同一机器、600 帧 × 120 预热）：

| 场景 | Day 11 文档 | 本次复跑（去睡眠地板） |
| --- | --- | --- |
| 空载（0 敌 / 0 英雄） | 6.90ms（被地板垫平） | **0.26ms** |
| 200 敌人 / 0 英雄 | 6.90ms（被地板垫平） | **5.26ms** |
| 200 敌 + 40 英雄，站桩 | 11.73–12.48ms | **12.57ms** |
| 200 敌 + 40 英雄，churn | 10.71 / p99 14.59 | **11.01 / p99 17.79**（另一次 10.84 / 14.04） |
| 26 敌 + 20 英雄（真实局） | 未测 | **1.00 / p99 1.60** |
| 200 敌 + 80 英雄 | 未测 | **17.57 / p99 22.92（超预算）** |

**推论：** 真实局的 15ms 余量是真实的；200 单位压测的 5.6ms 均值余量也是真实的，但 p99 已经在 14–19ms 之间抖动，**新增特效必须按 p99 而不是均值做预算**。另外，主成本不是渲染，而是 **英雄索敌查询在 200 敌密度下的膨胀**（40 英雄约 7.3ms，约 182µs/英雄）。

---

## 1. 口径、环境与边界

### 1.1 运行环境

| 项 | 值 |
| --- | --- |
| 引擎 | Godot 4.8.stable.official.6b1d9928d（与仓库文档同构建） |
| 渲染器 | `gl_compatibility`（GLES3） |
| 设计分辨率 | 1920×1080，`window/stretch/mode="canvas_items"` |
| 默认窗口 | 1280×720（`window_width_override` / `window_height_override`），实际渲染视口 1280×720（0.92MP） |
| 全屏 1080p | 像素量为默认窗口的 **2.25×**，所有 GPU 估算按此线性放大 |
| 本机 GPU | 无，llvmpipe 软件光栅；只用于“相对代价”，不作为绝对帧时间 |
| CPU 基准 | headless，`Time.get_ticks_usec()` 帧间 wall-clock，600 帧采样 |

### 1.2 已有基准数据

- `perf/day11/bench_after_r1..r3.json`：avg 10.20–10.23ms、p99 11.85–13.73ms。
- `perf/day11/attr_*`：空载 / 纯敌人 / 敌人+英雄归因（受 6.9ms 地板影响，空载与纯敌人不可用）。
- `docs/perf/day11_PERF_REPORT.md`：结论与归因表。

### 1.3 本文的成本口径

- **成本**用“改动面 S/M/L + 回归面”表示，不写工期。
  - S：单文件/单系统，回归面限于战斗场景。
  - M：跨 2–4 个系统，需回归 SmokeTest + 20 局 + 压测。
  - L：触及场景结构/渲染管线/资源管线，需新增测试与质量档。
- **风险**分低/中/高，指视觉回归、平台兼容、维护复杂度。
- 所有 GPU 数字标注“估算”，因为本环境无 GPU；CPU 数字标注“实测”。
- **“GC 峰值”口径：** Godot/GDScript 没有分代 GC，本文用 `Performance.OBJECT_COUNT` 与 `Performance.MEMORY_STATIC` 的增量作为等价指标；峰值取单帧最大对象增量，稳态取 600 帧累计。

---

## 2. 当前渲染与表现架构的事实基线

### 2.1 场景层级（`scenes/battle/BattleScene.tscn`）

```
BattleScene (Node2D)
├── Camera2D（zoom 1.08）
├── Backdrop（CourtyardBackdrop.gd：1 张 1920×1080 底图 + 每帧自绘动态层）
├── Lighting（ArtLighting.gd：1 平行光 + 3 点光 + 3 层加法光斑）
├── World
│   ├── Nests / Eggs / Heroes / Enemies / Loot / Vfx
├── Foreground（ForegroundBlur.gd：全屏 9-tap 模糊前景）
└── UI (CanvasLayer) └── BattleHUD（913 行代码构建）
```

没有任何 `WorldEnvironment`、`BackBufferCopy`、`CanvasGroup`、`SubViewport`、粒子节点。全项目唯一的“后处理”是 `BattleHUD.flash_screen()` 的全屏 `ColorRect` 闪白（`scenes/battle/BattleHUD.gd:746`）。

### 2.2 渲染/表现清单与每帧成本

| 模块 | 实现 | 每帧成本性质 | 备注 |
| --- | --- | --- | --- |
| 底图 | 1 张 1920×1080 `Sprite2D`，`light_mask=0` | 1 次全屏采样 | 已烘焙明暗 |
| 底图动态层 | `_draw` 虚线框/四角/6 段文字/箭头，`_process` 每帧 `queue_redraw()`（`CourtyardBackdrop.gd:38`） | CPU：约 100+ 绘制命令/帧 + `tr()` 文本 shaping | 当前总空载仅 0.26ms，量级可接受；扩展性差 |
| 前景 | 全屏 `Sprite2D` + 9-tap 模糊 shader（`foreground_blur.gdshader:13-21`） | **全屏 9 次纹理采样/帧**，无早期退出 | 最大的一项“可优化固定 GPU 成本” |
| 光斑 | 3 个加法 `Sprite2D`，256 纹理，scale 6.4 / 3.1 / 1.9 | 约 **3.55M 设计像素**混合/帧（≈1.7 个 1080p 屏） | `ArtLighting.gd:95-117` |
| 2D 光照 | 1 `DirectionalLight2D` + 3 `PointLight2D`，无阴影 | 每个 `light_mask=1` 的 item 在 shader 内循环 4 盏灯 | 角色全吃光，背景/前景 `light_mask=0` |
| 单位 | `AnimatedSprite2D` + 自绘信息层（阴影/血条/星级/护盾） | 每单位 2 个 CanvasItem、约 4–8 条绘制命令 | 每单位独立 `ShaderMaterial`（闪白） |
| 蛋 | 2 个 `Sprite2D`（蛋体/裂纹）+ 自绘 pips | 每蛋 3 个 CanvasItem | `Egg.gd:52-72` |
| 掉落 | `Sprite2D` + 自绘光晕 | 每掉落 2 个 CanvasItem | 池化 96 |
| VFX | 5 种 `Node2D` 自绘，`instantiate()` + `queue_free()` | 每次事件新建节点；单波 48 段圆弧 ×2 + 10 条线 | **未池化** |
| 跳字 | 64 个 `FloatingText` 池 | 每次刷新做字体量宽 + `draw_string` 两遍（描边） | 池满时随机复用 |
| 粒子 | **无** | 0 | 全部靠 `_draw` 模拟 |
| UI | 单 CanvasLayer，全代码构建 | 每帧写计时/波次/击杀/羽毛文本 + `add_theme_color_override` | 当前成本低，扩展性差 |
| 音频 | 12 个 `AudioStreamPlayer`，22050Hz 单声道，Master | 13 个程序化音效，round-robin 抢占 | 详见第 5 节 |

### 2.3 画布项、材质与批次（估算）

以 200 敌 + 40 英雄 + 12 蛋 + 96 掉落 + 80 VFX + HUD 为例：

| 项 | 估算 |
| --- | --- |
| 可见 `CanvasItem` | 约 **800–900**（敌 400、英雄 80、蛋 36、掉落 192、VFX 80–104、HUD 约 80、场景层约 10） |
| 绘制命令 | 约 **1500–2500 条**（自绘血条/阴影/圆弧多） |
| 独立 `ShaderMaterial` | **240 个**（每个敌/英雄一份闪白材质，`HeroUnit.gd:83-93`、`EnemyUnit.gd:127-135`） |
| 纹理 | 每种动画帧单独 PNG（128/256），`AnimatedSprite2D` 切帧即换纹理 |
| 光照 | 4 盏灯/帧，`MAX_LIGHTS_PER_ITEM = 16`（`drivers/gles3/rasterizer_canvas_gles3.h:90`） |

**批次问题：** Compatibility 的 canvas 合批只在“同裁剪、同材质、同混合模式、相邻”时成立（`drivers/gles3/rasterizer_canvas_gles3.cpp:590-640`）。当前每个单位有独立材质、精灵与自绘信息层交替、动画帧换纹理，**批次会被持续打断**。这是当前最容易被低估的 GPU/驱动侧风险（本环境无法测 draw submission）。

### 2.4 Compatibility 能力边界（Godot 4.8 源码核对）

| 能力 | Compatibility 可用性 | 代价/限制 | 结论 |
| --- | --- | --- | --- |
| `Environment` 亮度/对比度/饱和度 | **可用**（`rasterizer_scene_gles3.cpp:2475`，2D 需 `BG_CANVAS`） | 1 次全屏 post pass | 推荐，最便宜的调色 |
| 3D LUT 颜色校正 | **可用**（`color_correction` 纹理，`rasterizer_scene_gles3.cpp:3087`） | 1 次全屏 pass + 3D 纹理采样；需 LUT 资源 | 推荐做“日/黄昏/夜/Boss”四套 LUT |
| Glow / Bloom | **可用但只有 4 级**（`RenderSceneBuffersGLES3::glow.levels[4]`，`render_scene_buffers_gles3.cpp:594`） | 提取 + 3 次降采样 + 3 次升采样 + 合成；`hdr_2d` 会翻倍带宽 | 可用，但性价比低于自定义低分辨率辉光 |
| `BackBufferCopy` / `hint_screen_texture` | **可用** | 1 次全屏拷贝 + 1 次全屏绘制 | 屏幕调色/形变的基础 |
| `CanvasGroup` | **可用**，实现为“按 group rect 拷贝 backbuffer + 单独渲染子项”（`rasterizer_canvas_gles3.cpp:464-516`） | 全屏 group ≈1 次全屏拷贝；多个 group 会重复 clear/copy | 只给模态 UI/单层辉光用，别给 200 单位包 group |
| 2D 光照 | **可用**，每 item 最多 **16 盏**（`canvas.glsl:764`） | 每盏灯逐像素；超过 16 盏被截断 | 4 盏当前很轻；6–8 盏可接受 |
| 2D 法线贴图 | **可用**（`canvas.glsl:646`，`CanvasTexture.normal_texture`） | 每盏灯多一次 normal 采样 + 光照 ALU | 需要美术产法线图；中优先级 |
| 2D 阴影 | **可用**（`canvas_light_set_shadow_enabled`，`renderer_canvas_cull.cpp:2266`） | 阴影 atlas（默认 2048）+ 每盏灯额外 pass | **200 单位下建议放弃**，Boss 单灯可试 |
| `GPUParticles2D` | 桌面 GLES3 可用（transform feedback，`particles_storage.cpp:1051`） | 粒子填充 + 驱动兼容性；Web/移动需验证 | 高配可选，默认用 CPUParticles |
| `CPUParticles2D` | **可用** | 每粒子 CPU 更新 | 2D 小粒子量首选 |
| 2D MSAA | **不可用**（GLES3 无 `msaa_2d` 实现） | — | 用 shader 抗锯齿/描边替代 |
| SSAO / SSIL / DOF / 运动模糊 | **不可用**（GLES3 只有 API 存根，无渲染实现；`grep ssao/dof/motion_blur` 无 pass） | — | **放弃** |
| 2D HDR（`hdr_2d`） | 可用（RGBA16F） | 带宽约 2× | 只在确有 glow 需求时开 |
| `RenderingServer` 绘制统计 | **GLES3 不实现**（`get_rendering_info` 返回 0） | — | 需 RenderDoc 或引擎补丁，CI 里只能统计 CanvasItem 数 |

> 已用 llvmpipe 实机验证：在 2D 场景加 `WorldEnvironment(BG_CANVAS)` 后，BCS 与 Glow 都实际改变了像素（与基准帧的平均差 0.074 / 0.025，最大差 1.71 / 2.74），说明这两条 Compatibility 2D 路径不是“只接受参数不生效”。

### 2.5 现有渲染的相对代价（llvmpipe，1280×720，0 单位）

> 绝对值不可用；比值可用于判断“谁是大头”。每次运行 90 帧、预热 20 帧。

| 变体 | 帧时间（软件光栅） | 相对空场景 | 折算“全屏拷贝”数 |
| --- | --- | --- | --- |
| 空场景（战斗场景 0 单位） | 34.28ms | — | — |
| 关闭前景 | 26.90ms | **−7.38ms** | 0.81× |
| 关闭底图 | 29.23ms | −5.05ms | 0.56× |
| 加 `Environment` Glow | 53.01ms | **+18.73ms** | **2.06×** |
| 加 `Environment` 调色（BCS） | 41.82ms | +7.54ms | 0.83× |
| 加全屏 `screen_texture` 拷贝 | 43.35ms | +9.07ms | 1.00×（基准） |
| 26 敌 + 20 英雄 | 42.20ms | +7.92ms | 0.87× |
| 200 敌 + 40 英雄 | 73.76ms | **+39.48ms** | **4.35×** |
| 200 敌 + 40 英雄，关前景 | 69.18ms | +34.90ms | 3.85× |

**可迁移结论：**

- 200 单位 ≈ **4–5 个全屏的填充量**（与按贴图面积手算的 ~4.9 屏一致）。
- Glow 4 级 ≈ **2 个全屏拷贝**；全屏 9-tap 前景 ≈ **0.8 个**；BCS ≈ **0.8 个**。
- 在 720p、单次全屏拷贝约 0.3–0.5ms 的 iGPU 上：200 单位填充约 **1.3–2.2ms**，Glow 约 **0.6–1.0ms**，前景约 **0.25–0.4ms**。1080p 全部 ×2.25。
- 因此 **GPU 不是 200 单位的主要瓶颈**；主要瓶颈是 CPU 的索敌/查询与 p99 抖动，以及未测的 draw submission。

### 2.6 当前架构的观感上限（结论）

| 维度 | 现在能到的级别 | 现在到不了的级别 |
| --- | --- | --- |
| 画面风格 | 精致 2D 割草/塔防：高调白天、统一矢量描边、烘焙明暗 + 加法光斑 | 电影级 HDR、体积光、景深、动态天气 |
| 角色表现 | 1–3 帧卡通动画 + 挤压/闪白/击退 | 骨骼动画、网格变形、4–8 帧动作演出 |
| 光照 | 平坦 4 灯、无法线、无阴影 | 角色法线体积感、实时 2D 阴影、昼夜连续过渡 |
| 特效 | `_draw` 波纹/破壳/锤击 + 跳字 | 千级粒子、屏幕形变、选择性 bloom |
| 打击感 | 震屏 + 全局顿帧 + 闪白 | 方向冲击、局部顿帧、镜头推近、慢动作 |
| 音频 | 13 个程序化短音、12 voice、无 BGM | 分层 BGM、48 voice、空间化、动态压缩 |
| 综合 | **“可发布独立游戏”的底子** | **“3A 电影感”** |

**瓶颈排序（对观感的影响）：** 后处理缺失 > 动画帧数/事件轨 > 材质与批次 > 音频单薄 > 光照层次。美术风格本身不是瓶颈，表现系统才是。

---

## 3. 200 单位帧预算与特效余量

### 3.1 预算表（60 FPS = 16.67ms）

| 场景 | avg | p99 | 均值余量 | p99 余量 | 判定 |
| --- | --- | --- | --- | --- | --- |
| 空载 | 0.26 | 0.28 | 16.41 | 16.39 | 固定开销可忽略 |
| 200 敌 / 0 英雄 | 5.26 | 6.79 | 11.41 | 9.88 | 敌人侧很宽裕 |
| 200 敌 + 40 英雄（站桩） | 12.57 | 21.03 | 4.10 | **−4.36** | 英雄侧已破 p99 |
| 200 敌 + 40 英雄（churn） | 11.01 | 17.79 | 5.66 | **−1.12** | 均值可、p99 不可 |
| 200 敌 + 80 英雄 | 17.57 | 22.92 | **−0.90** | **−6.25** | 不可用 |
| 26 敌 + 20 英雄（真实局） | 1.00 | 1.60 | 15.67 | 15.07 | 余量巨大 |
| 26 敌 + 40 英雄（真实局上限） | 1.54 | 2.14 | 15.13 | 14.53 | 余量巨大 |

> 200+40 的 p99 在三次运行中为 14.04 / 17.79 / 18.94ms，波动来自机器噪声与英雄/敌人聚集度。文档的 14.59ms 是偏乐观的一次采样。
>
> **按你们给的 10.7 / 14.6 口径：** 均值余量 **5.97ms**、p99 余量 **2.07ms**；按本次最差 17.8ms，p99 已 **超预算 1.1ms**。因此特效预算应按 **p99 ≤2.0ms** 设计（推荐 ≤1.0ms），并且先把英雄索敌的 p99 抖动压下去，否则任何特效都会把长尾推过 16.7ms。

### 3.2 CPU 成本结构

| 观察 | 数字 | 解释 |
| --- | --- | --- |
| 每敌人 | 约 **25µs/帧** | 含 1 次索敌查询 + 1 次分离查询 + 精灵位姿 + 自绘命令 |
| 每英雄 @200 敌密度 | 约 **182µs/帧** | 分级索敌（最多 4 次圆查询）+ 分离 + 攻击/溅射/跳字 |
| 每英雄 @26 敌密度 | 约 **17µs/帧** | 候选少，查询很快返回 |
| 80 英雄增量 | +6.56ms | 与 40 英雄的 7.3ms 同量级，近似线性 |
| 空载 | 0.26ms | 底图/前景/HUD/母鸡/相机合计 |

**结论：** 单位成本不是“每个单位固定 X µs”，而是 **随查询半径内的候选数增长**。`CombatQuery` 每个英雄/敌人各持一个 `max_intersections=256` 的结果对象（`CombatQuery.gd:27-33`），200 敌聚集时一次查询可能返回上百个候选，再逐个做距离判定。优化英雄索敌（缓存目标 2–4 帧、合并分离查询、把 256 降到 32–64）可释放 **3–5ms**，比任何特效优化都值钱。

### 3.3 特效可以拿多少

| 口径 | 可用 CPU 预算 | 建议 |
| --- | --- | --- |
| 真实局（26 敌 / ≤40 英雄） | >15ms | 特效 CPU 可放到 ≤2ms，仍远低于预算 |
| 200 单位压测（目标 p99 ≤16.0ms） | 均值 ≤0.8ms；**p99 ≤1.0ms** | 必须池化 + 限流；禁止每事件 `instantiate()` |
| 200 单位 + 1080p | 推荐组合目标 GPU ≤4ms（A–E 上限约 6.3ms） | 先测目标机；超了降档或按 720p 渲染再放大 |
| 200 单位 + 80 英雄 | **0** | 先修英雄查询，否则任何特效都无意义 |

### 3.4 不同特效组合的帧时间成本

> CPU 为实测/按实测外推；GPU 为 720p iGPU 估算，1080p 乘 2.25。所有 GPU 数字需目标机用 RenderDoc/引擎 profile 复核。

| 组合 | 组成 | CPU 增量 | GPU 增量 @720p | GPU 增量 @1080p | 判定 |
| --- | --- | --- | --- | --- | --- |
| **A 基础打击** | trauma 震屏 + 局部顿帧 + 闪白 + 现有跳字/波纹 | <0.05ms | ≈0 | ≈0 | 现在做 |
| **B 屏幕调色** | 1 次 `screen_texture` pass：BCS + 暗角 + 颗粒 | 0.02ms | 0.3–0.5ms | 0.7–1.1ms | 现在做 |
| **C 选择性辉光** | 480×270 SubViewport + 2 次模糊 + 加法合成 | 0.05ms | 0.3–0.6ms | 0.7–1.3ms | 现在做（先测） |
| **D 粒子层** | 600 个 CPUParticles2D live，4 个池化发射器 | 0.2–0.4ms | 0.3–0.6ms | 0.7–1.4ms | 现在做 |
| **E 冲击形变** | 全屏径向形变/色散（1 pass） | 0.02ms | 0.4–0.7ms | 0.9–1.6ms | 现在做 |
| **F 全屏 Bloom** | `Environment` Glow 4 级 + `hdr_2d` | ≈0 | 0.8–1.5ms | 1.8–3.4ms | 需实测/改架构 |
| **G 法线光照** | 4–6 盏灯 + 角色法线图 | +0.2–0.4ms | 1.0–2.0ms | 2.2–4.5ms | 改架构 |
| **H 2D 阴影** | 1–4 盏带阴影灯，atlas 2048 | +0.1ms | 2–4ms | 4.5–9ms | 放弃（200 单位） |
| **I 全屏 UI 模糊** | 模态时 1 个全屏 `CanvasGroup` | 0.05ms | 0.3–0.5ms | 0.7–1.1ms | 仅模态用 |
| **J 现有前景 9-tap** | 常驻全屏 9 采样 | 0.02ms | 0.25–0.4ms | 0.6–0.9ms | 建议替换为预模糊贴图 |

**推荐组合（A+B+C+D+E）：** CPU 约 **0.3–0.5ms**，GPU 约 **1.3–2.8ms @720p / 2.9–6.3ms @1080p**。在 200 单位（CPU 11ms）+ 720p 下，总帧时间仍约 11.3ms；1080p 下 GPU 约 3–6ms，与 CPU 重叠后仍有机会守住 16.7ms，但必须实测 p99。

### 3.5 测量缺口（必须补）

1. **无 GPU 时间**：headless 只测 CPU。现有 CI 无法发现“填充/批次”回归。
2. **GLES3 无 draw call 统计**：`RenderingServer.get_rendering_info()` 在 GLES3 返回 0。只能用 CanvasItem 数、材质数、纹理数做代理指标。
3. **headless 睡眠地板**：所有基准脚本应在 `_ready()` 首行加 `OS.low_processor_usage_mode_sleep_usec = 0`，否则空载/低负载数据全部失真。
4. **建议新增质量门禁**：在目标机（Windows 集显 + Web）跑 26 敌 / 200 敌两档，记录 `avg/p95/p99`、CanvasItem 数、材质数、对象增量、静态内存；p99 超过 16.0ms 即失败。

---

## 4. Compatibility 下的“史诗感”效果能力矩阵

> 这一节直接回答“哪些可用、哪些代价高、哪些别碰”。

### 4.1 后处理

| 效果 | 可用 | 代价 | 建议 |
| --- | --- | --- | --- |
| 亮度/对比度/饱和度 | 是 | 低（1 pass） | **首选**，做全局色调 |
| 3D LUT 调色 | 是 | 低–中（1 pass + 3D 纹理） | 做 4 套 LUT：白天/黄昏/夜/Boss |
| 暗角/颗粒/色散 | 是（自定义 shader） | 低（同 pass 内） | 与调色合并到 1 个 pass |
| Glow / Bloom | 是（4 级） | **中–高**（≈2 个全屏拷贝） | 低分辨率自定义辉光优先；全屏 Glow 仅高配，且会连带 HUD 一起发光 |
| 屏幕径向形变 | 是 | 低（1 pass） | 推荐，用于破壳/击杀/Boss 登场 |
| 全屏模糊（前景/UI） | 是 | 中（9-tap ≈0.8 屏拷贝） | 前景改预模糊贴图；UI 仅模态 |
| DOF / 运动模糊 | **否** | — | 放弃 |
| SSAO / SSIL / 体积光 | **否** | — | 放弃 |
| 2D MSAA | **否** | — | 用描边/像素对齐替代 |

### 4.2 2D 光照与法线

| 项 | 现状 | 可用上限 | 代价 | 建议 |
| --- | --- | --- | --- | --- |
| 平行光 | 1 盏，无阴影 | 1–2 盏 | 低 | 保留 |
| 点光 | 3 盏，无阴影 | 6–8 盏/场景 | 中 | 分层：环境 2 + 角色 4 + VFX 2 |
| 法线贴图 | 无 | 角色/蛋/Boss 可上 | 中（每灯多一次采样） | P1，先给 Boss 与金蛋 |
| 2D 阴影 | 无 | 每 item 16 盏内 | **高**（atlas + 额外 pass） | 只给 Boss 单灯；200 单位放弃 |
| 光照分层 | 背景/前景 `light_mask=0` | 3–4 个 mask 层 | 低 | 立刻可做，提升层次感 |

### 4.3 粒子

| 项 | 可用 | 上限建议 | 代价 | 建议 |
| --- | --- | --- | --- | --- |
| CPUParticles2D | 是 | **1000 live / 256 每系统 / 16 每爆发** | CPU 0.2–0.4ms | 默认方案 |
| GPUParticles2D | 桌面是，Web/移动需验证 | 2000 live | GPU 1.5–3ms | 高配可选，提供 CPU 降级 |
| 粒子受光 | 2D 粒子不逐粒子吃 2D 灯 | — | — | 用加法混合/自发光贴图模拟 |
| 粒子池 | 无 | 4 个发射器池 | 低 | 与 VFX 池统一管理 |

### 4.4 镜头与时间

| 效果 | 现状 | 问题 | 建议 |
| --- | --- | --- | --- |
| 屏幕震动 | `_world.position` 随机抖动（`BattleScene.gd:309-331`） | 世界层位移，不是相机；无方向/衰减曲线；最大 14px；点击判定与画面有 ≤14px 偏差 | 改 `Camera2D.offset` + trauma 模型（`trauma²`、1.8/s 衰减、方向冲击、最大 18px、旋转 ±0.015rad） |
| 顿帧 | 全局 `Engine.time_scale`（`BattleScene.gd:1003-1011`） | 影响所有 Tween/UI/物理；与倍速耦合；只支持一种时长 | 保留但加冷却/上限；UI Tween `set_ignore_time_scale(true)`；或只暂停 `World` 节点 40–60ms |
| 慢动作 | 无 | — | 用 `Engine.time_scale` 0.25 持续 0.4s，配合音频低通 |
| 相机推近 | 无 | Camera2D 固定 zoom 1.08 | Boss 登场 zoom 1.25 + 回弹，0 成本 |

---

## 5. 音频侧：现状、容量与扩容方案

### 5.1 现状（`autoload/AudioManager.gd`）

| 项 | 值 | 影响 |
| --- | --- | --- |
| 并发 voice | **12**（`POOL_SIZE`） | 100+ 事件/s 时严重抢占 |
| 采样率/声道 | 22050Hz / 单声道 | 高频发闷，金属感不足 |
| 音效数量 | 13 个程序化音色 | 只有单振荡器 + 线性滑音 + 指数衰减 |
| 总线 | 只有 Master | 无法分 Music/SFX/UI 音量，无法压缩/限幅 |
| BGM | 无 | 史诗感缺失的最大项之一 |
| 空间化 | 无（全部 `AudioStreamPlayer`） | 200 单位时无法靠声像区分战场 |
| 静音 | Master mute | 可用，但会把 BGM 一起静音（当前无 BGM，未来需分 bus） |
| 池策略 | round-robin，直接改 `stream` | 会切断正在播放的长音，产生爆音 |

`assets/audio/sfx_manifest.json` 已经定义了 13 个 SFX 的目标 WAV（44.1k）与 2 首 BGM（battle 104 BPM / tech 84 BPM），但实现仍是 22050Hz 程序化，**清单与实现未对齐**。

### 5.2 需求 vs 供给

| 事件 | 频率（200 单位 churn） | 声音 |
| --- | --- | --- |
| 击杀 | 30/s | coin |
| 英雄攻击 | 40/s（40 英雄 / 1s） | hit |
| 砸蛋 | 12/s | crack_1..3 |
| 下蛋 | 3/s | lay |
| 掉落拾取 | 30–60/s | coin |
| 合成/升星/Boss | 峰值 5/s | craft/merge/tech |
| **合计** | **约 120–150 事件/s** | 当前 12 voice 必然抢占 |

按平均音长 0.2s 计算，12 voice 的理论吞吐约 60 事件/s；实际 round-robin 会让长音被腰斩。**目标 48 voice + 每 key 限流** 才能覆盖 150/s 的峰值而不爆音。

### 5.3 目标总线图

```
Master (HardLimiter, -1 dBFS)
├── Music (Compressor, sidechain = SFX_Combat)
│   ├── BGM_Base / BGM_Drums / BGM_Melody / BGM_Boss   ← AudioStreamSynchronized（最多 32 流）
│   └── Stinger（Boss 登场/过关）
├── SFX_Combat (Compressor)       24 voice
├── SFX_Egg                        6 voice
├── SFX_Loot                       8 voice
├── UI                             4 voice
├── Ambience                       2 voice
└── Reverb send（Boss 咆哮/洞穴）
```

- 总线数：**8**（Master + Music + 5 个 SFX 子总线 + Reverb send）。
- 并发 voice：**48**（24 + 6 + 8 + 4 + 2 + 4 层 BGM）。
- 动态压缩：Master 用 `AudioEffectHardLimiter`（峰值 ≤ −1dBFS）；Music 用 `AudioEffectCompressor`，`sidechain` 指向 `SFX_Combat`，战斗音效触发时 BGM 衰减 **−6 至 −9dB**，attack 10ms / release 250ms。
- 空间化：16 个 `AudioStreamPlayer2D`（Combat/Loot），`max_distance=900`、`attenuation=1.5`；UI/蛋/下蛋保持非空间。
- 每 key 限流：同一 `id` 最小间隔 60ms、最多 3 个并发；全局 48；超出时按“优先级 + 最旧”抢占。
- 音频内存：WAV SFX 44.1k 单声道约 0.27MB（13 个合计），BGM 用 OGG（60s 立体声约 1–1.5MB/层，4 层约 4–6MB）。

### 5.4 接口设计（可直接落地）

```gdscript
# autoload/AudioManager.gd（扩展现有）
enum Bus { MASTER, MUSIC, SFX_COMBAT, SFX_EGG, SFX_LOOT, UI, AMBIENCE }

func play_sfx(id: StringName, pos: Variant = null, pitch: float = 1.0, priority: int = 0) -> void
func play_bgm(state: StringName, fade_beats: float = 2.0) -> void   # calm / battle / boss / tech
func set_bgm_layer_volume(layer: int, db: float, fade_s: float = 0.5) -> void
func duck_music(db: float = -8.0, hold_s: float = 0.25) -> void
func set_bus_volume(bus: Bus, db: float) -> void
func voice_stats() -> Dictionary  # {active, dropped, per_bus, per_key}
```

内部结构建议：

```gdscript
class Voice:
    var player: Node          # AudioStreamPlayer 或 AudioStreamPlayer2D
    var key: StringName
    var priority: int
    var started_ms: int
    var bus: int

var _voices: Array[Voice]          # 48
var _key_last_ms: Dictionary        # 限流
var _key_active: Dictionary         # 每 key 并发计数
```

### 5.5 程序化音效能扩到什么程度

**能扩：**

- 双振荡器（sine/square/tri/saw）+ 白噪声；
- 4 段 ADSR（attack/decay/sustain/release）；
- 音高包络（上行/下行/滑音）；
- 一阶低通/高通、bitcrush、软削波；
- 随机微调（±6%）与 2–3 个变体缓存；
- 44.1kHz 单声道，40–60 个 SFX 变体，内存约 1–2MB。

**不能扩：**

- 真实乐器/管弦/人声；
- 复杂混响/合唱/失真吉他；
- 高质量 BGM。GDScript 逐样本合成 44.1k 立体声约 0.5–3ms/帧（取决于声部/滤波），且难以做采样级调度。

**结论：** 程序化合成适合“打击/UI/金币/破壳”这类短音，能把“听得出来”做到“有质感”；**BGM 必须用 OGG**，程序化只做 stinger 或变体。

### 5.6 BGM 分层方案

| 方案 | 实现 | 适用 | 限制 |
| --- | --- | --- | --- |
| A. `AudioStreamSynchronized` | 4–8 个同步 stem（base/drums/melody/boss），`set_sync_stream_volume()` 实时推子 | 纵向分层（平静→战斗→Boss） | 最多 32 流；所有 stem 必须同 BPM/长度 |
| B. `AudioStreamInteractive` | 63 个 clip + 转场（淡入淡出按拍） | 横向状态机（菜单/战斗/科技树/Boss） | 需要同 BPM 或可接受交叉淡入 |
| C. 多 `AudioStreamPlayer` 手工同步 | `get_playback_position()` 对齐 | 原型验证 | 易漂移，不推荐长期 |

推荐：**A + B 组合**。战斗 BGM 用 4 个 stem（base/drums/melody/boss），由 `AudioStreamSynchronized` 保证采样对齐；菜单/科技树用 `AudioStreamInteractive` 做状态转场。Boss 登场用 `AudioStreamInteractive` 的 stinger clip + 1 拍静默，再切 boss stem。

### 5.7 动态压缩与响度

| 项 | 目标 |
| --- | --- |
| Master 峰值 | ≤ −1dBFS（HardLimiter） |
| 战斗响度 | 约 −14 LUFS（短时） |
| 菜单/科技树 | 约 −16 LUFS |
| BGM duck | −6 至 −9dB，attack 10ms / release 250ms |
| SFX 低切 | 80Hz 高通，避免与 BGM 低频打架 |
| 同时播放上限 | 48 voice；每 key ≤3；全局丢事件 <1% |

### 5.8 落地顺序

| 阶段 | 内容 | 改动面 | 风险 | 指标 |
| --- | --- | --- | --- | --- |
| P0 | 8 总线 + 48 voice + 每 key 限流 + WAV 替换（保持 key 不变） | M | 低 | 峰值 ≤−1dBFS；丢事件 <1%；12→48 voice |
| P1 | BGM 分层（Synchronized 4 stem）+ 侧链 duck + Boss stinger | M | 中 | BGM 内存 ≤6MB；切换无爆音；duck −8dB |
| P2 | 程序化合成 v2（ADSR/噪声/滤波）+ 16 个 2D 空间 voice + reverb send | M | 中 | SFX 变体 ≥40；音频 CPU <2ms；空间 voice ≤16 |

---

## 6. 架构阻碍“史诗感”的瓶颈清单

> 严重度：S0 = 直接封顶；S1 = 高成本/高风险；S2 = 中等；S3 = 低（但会累积）。

| ID | 现象 | 证据 | 影响 | 严重度 |
| --- | --- | --- | --- | --- |
| **B1** | 没有任何后处理管线 | 全项目无 `WorldEnvironment` / `BackBufferCopy` / `CanvasGroup` / `SubViewport`；唯一“后处理”是 HUD 闪白 `BattleHUD.gd:746` | 无法做调色、辉光、形变、暗角；所有“史诗感”只能靠贴图和 `_draw` | **S0** |
| **B2** | 前景常驻全屏 9-tap 模糊 | `foreground_blur.gdshader:13-21`；`ForegroundBlur.gd` 全屏 Sprite | 固定 GPU 成本（≈0.8 屏拷贝），且没有换挡；吃掉本可用于辉光的预算 | S1 |
| **B3** | 3 层超大加法光斑 + 4 盏灯 | `ArtLighting.gd:95-150`；光斑约 3.55M 设计像素 | 与 bloom 功能重叠；加灯光/法线后 fill 进一步上升 | S1 |
| **B4** | 每单位独立 `ShaderMaterial` + 单帧 PNG | `HeroUnit.gd:83-93`、`EnemyUnit.gd:127-135`；`ArtLibrary` 每种动画帧单独 PNG（128/256） | 240 个材质、批次持续打断；draw submission 风险未被测量 | **S1** |
| **B5** | VFX 未池化，与实体池不一致 | `BattleScene.gd:917-951` 每次 `instantiate()` + `queue_free()`；实体池 `EntityPool.gd` 只覆盖 4 类实体 | 战斗高峰期对象/内存抖动；与“已有对象池”的架构承诺冲突 | **S1** |
| **B6** | 无特效导演/预算层 | `spawn_splash` / `spawn_hit_spark` / `spawn_hammer_vfx` 分散在 `BattleScene`，实体直接调用 `battle.spawn_*` | 无法全局限流、优先级、质量降级；Boss 战容易瞬间刷爆 | **S1** |
| **B7** | 镜头反馈耦合世界位移 + 全局 time_scale | `_update_camera` 改 `_world.position`（`BattleScene.gd:309-331`）；顿帧改 `Engine.time_scale`（`1003-1011`） | 震屏无方向/曲线；顿帧影响 UI/Tween；点击判定与画面最多差 14px | S2 |
| **B8** | 动画只有 1–3 帧、固定 fps、无事件轨 | `ArtLibrary.HEN_ANIM_FRAMES` / `HERO_ANIM_FRAMES` / `ENEMY_ANIM_FRAMES`；`AnimatedSprite2D` 直接 `play()` | 动作没有“起势/命中/收势”，史诗感上限低；技能与音效/粒子难同步 | **S2** |
| **B9** | 2D 光照无法线、无阴影、mask 粗放 | `ArtLighting.gd`；角色 `light_mask=1`，背景/前景 `light_mask=0` | 角色像“贴纸”，缺少体积与材质层次 | S2 |
| **B10** | UI 单层、每帧写文本、无 UI 后处理 | `BattleHUD.gd:688-714` 每帧 `text` + `add_theme_color_override`；单 CanvasLayer | 当前成本低（空载 0.26ms），但无法做 UI 模糊/描边/缩放层次；文本量增大后会抖 | S3（当前）/ S1（扩展后） |
| **B11** | 度量缺口：GPU 未测 + headless 地板 | `docs/perf/day11_PERF_REPORT.md` 明确“未覆盖渲染侧”；本次发现 6.9ms 睡眠地板 | 无法判断特效是否超预算；优化可能打错靶 | **S0（流程）** |
| **B12** | 资源硬 preload + 科技图标无 mipmap | `ArtLibrary.gd:6-205` 全量 `preload`；`PROJECT_STATUS.md` 技术债 | 启动/首包内存偏高；科技树缩放模糊，影响“精致感” | S3 |

### 6.1 对象池与新特效的具体冲突

| 冲突 | 现状 | 新特效接入时必须做的事 |
| --- | --- | --- |
| 池覆盖不全 | `EntityPool` 只管 `Enemy/Hero/Egg/LootOrb` 四类（`BattleScene.gd:209-213`），VFX 不在池内 | 新 VFX 必须走 `VfxDirector`，禁止在实体里 `instantiate()` |
| 局末清场 | `_bulk_clear_world()` 遍历 `World/*`，把非 `pooled` 子节点全部 `queue_free()`（`BattleScene.gd:1121-1139`） | 池化 VFX 打 `pooled` 标记并跳过；`VfxDirector` 放在 `World` 而不是 `World/Vfx` |
| 单位身上的持续特效 | 单位池化后 `visible=false / process=false`，挂在单位下的特效会一起消失或复用脏状态 | 持续特效挂 `VfxDirector`，用 `unit_id` 绑定；`on_pool_release` 解绑并回池 |
| 状态残留 | 池化节点保留上一次的 Tween、材质参数、`_elapsed`、`modulate` | 每个池化 VFX 实现 `reset()`：kill Tween、重置 elapsed/材质/可见性/缩放 |
| 材质合批 | 新特效若各自 `ShaderMaterial.new()`，会抵消 R8 的合批收益 | 统一共享材质 + `set_instance_shader_parameter()` |
| 粒子节点堆积 | 当前无粒子；若用 `queue_free()` 等 `finished`，高峰期会堆积 | 发射器池化，`restart()` 复用，`emitting=false` 即回池 |

> 一句话：**实体池解决的是“单位复用”，VFX 池解决的是“事件复用”，两者必须共用一套生命周期约定，否则新特效会把已经消掉的抖动重新引回来。**

### 6.2 UI 与 HUD 的表现限制

| 限制 | 证据 | 影响 | 可做/不可做 |
| --- | --- | --- | --- |
| 单 `CanvasLayer`、全代码构建 | `BattleHUD.gd` 913 行；`UI` 层只放 HUD | 无法按层做后处理；UI 与 HUD 特效耦合 | 可加 R1 的“世界层调色”，不可做“UI 层模糊”除非新增层/RT |
| 拉伸模式 | `canvas_items`，1920×1080 设计、1280×720 渲染 | 非整数缩放，细字/图标可能发虚 | 可改 `viewport` 拉伸或提高渲染分辨率；需测 UI 清晰度 |
| 字体 | NotoSansSC 16MB，动态 glyph cache | 首次生僻字/伪本地化会有一次性卡顿 | 可预烘焙常用字形/子集化 |
| 每帧写文本 | `_process` 每帧写 4 个标签 + 主题覆盖（`BattleHUD.gd:688-714`） | 当前成本低，扩展后线性增长 | 可做脏标记（R9） |
| 无 UI 模糊/描边/遮罩 | 只有全屏 `ColorRect` 闪白 | 结算/暂停没有“玻璃感” | 可做模态 `CanvasGroup`（R2 C），成本 1 个全屏拷贝 |
| 无安全区/超宽适配 | HUD 绝对坐标 | 21:9/刘海屏可能裁切 | 需要锚点/安全区改造 |

**结论：** HUD 当前不是性能瓶颈，但它是“质感”的短板（没有 UI 后处理、字体发虚、无动效曲线）。在不改架构的前提下，R1 + R9 + 共享 Tween 曲线就能明显改善；UI 模糊/描边需要新增 CanvasGroup 或独立 UI Viewport，属于 L 级改动。

---

## 7. 改造方案（可直接落地到 GDScript / .tscn / .tres）

> 每项写清：做法、接口、文件位置、成本/风险、量化指标、降级。

### R1 屏幕后处理管线（P0，最先做）

**目标：** 用 1 个 pass 完成调色 + 暗角 + 颗粒 + 冲击形变，替代“没有后处理”的现状；不引入 HDR/Glow。

**做法：**

- 新增 `scenes/battle/PostFX.tscn`（独立 `CanvasLayer`，`layer=1`；现有 `UI` CanvasLayer 提到 `layer=2`）+ `PostFX.gd`。
- 子节点：全屏 `ColorRect`，材质 `assets/shaders/post_grade.gdshader`，使用 `hint_screen_texture`（自动触发 BackBufferCopy）。
- Shader 内合并：`brightness/contrast/saturation`、`vignette`、`grain`、`radial_distortion`、`chromatic_aberration`；所有参数走 uniform，单 pass。
- 预设：`daylight / dusk / night / boss`，以及 `impact(strength, center)`。

**接口：**

```gdscript
class_name PostFX extends CanvasLayer

func set_grade(preset: StringName, blend: float = 0.3) -> void
func impact(strength: float = 0.5, center: Vector2 = Vector2(0.5, 0.5)) -> void
func set_quality(tier: int) -> void          # 0=off, 1=grade only, 2=grade+distortion
func flash(tint: Color, duration: float = 0.3) -> void   # 替代 HUD.flash_screen
```

**文件：**

- `scenes/battle/PostFX.tscn` / `PostFX.gd`
- `assets/shaders/post_grade.gdshader`
- `BattleScene.tscn` 增加 `PostFX` 实例，并把 `UI` 的 `layer` 从 1 改为 2；`BattleScene.gd` 在 `_ready()` 注入预设，在 `spawn_splash`/`_on_boss_defeated` 调 `impact()`。

**成本/风险：**

- 改动面 **S–M**；回归面：战斗画面、HUD 闪白、结算。
- 风险：BackBufferCopy 会打断合批并复制一次全屏；必须放在 UI 之下，避免 UI 被调色；低端档要能一键关闭。

**指标：**

- 新增 1 个全屏 pass，CanvasItem +2；CPU ≤0.05ms；GPU ≤0.5ms @720p / ≤1.1ms @1080p。
- p99 增量 ≤0.4ms；关闭档 0 开销。
- 视觉验收：四套预设色温/对比可区分；Boss 冲击时径向形变不糊 UI。

**降级：** 质量档 Low 直接 `visible=false`，保留 HUD 闪白。

---

### R2 选择性辉光（低分辨率优先，P0/P1）

**目标：** 让金蛋/科技树/掉落/Boss 有“发光”感，但不用全屏 HDR Glow。

**Compatibility 现实：** 引擎没有“只对高亮像素做 bloom”的廉价内建路径，只有三条路：

| 路径 | 做法 | 成本 | 复杂度 |
| --- | --- | --- | --- |
| A. `Environment` Glow | `WorldEnvironment` + `BG_CANVAS` + `glow_enabled`（4 级） | 0.8–1.5ms @720p；开 `hdr_2d` 再翻倍带宽 | 低（一个节点） |
| B. 发光副本 + 低分辨率 RT | `SubViewport` 480×270，只放发光物副本，2 次模糊后加法合成 | 0.3–0.6ms @720p；0.5MB | 中（副本变换同步） |
| C. `CanvasGroup` + 模糊材质 | 把发光层包成 group，按 group rect 拷 backbuffer 后模糊 | 约 1 个全屏拷贝 + 模糊；多 group 会重复 clear | 中 |

**推荐：** 先上 A（改动最小、可立刻验证观感），用 R11 的目标机门禁测帧；若 A 超预算，再换 B（只给金蛋/Boss/掉落建发光副本，普通小怪不发光）。C 只在“UI 局部辉光”时用。

**做法（B 路径）：**

- 新增 `scenes/battle/GlowLayer.tscn`：`SubViewport` 480×270（`transparent_bg=true`、`update_mode=UPDATE_ALWAYS`），只渲染“自发光层”（金蛋、Boss 核心、掉落、合并光柱）。
- 发光层节点由 `GlowLayer.register(source)` 创建轻量副本（`Sprite2D`/`Polygon2D`），每帧只同步 `position/scale/modulate`，不复制逻辑。
- 2 次高斯模糊（水平/垂直），再用加法 `Sprite2D`/`ColorRect` 合成到主画面。

**接口：**

```gdscript
class_name GlowLayer extends Node2D
func register(source: CanvasItem, texture: Texture2D, color: Color) -> int
func unregister(id: int) -> void
func set_intensity(value: float) -> void
func set_quality(tier: int) -> void   # 0=off, 1=480x270, 2=Environment glow
```

**成本/风险：**

- 改动面 **M**；回归面：所有发光物、UI 遮挡、场景切换。
- 风险：A 路径是全屏 post，会连同 HUD/文字一起发光（要只作用于世界层，需 B/C 或把 UI 放进独立 `SubViewport`）；B 路径要维护副本与本体同步、z 序、池化单位释放时注销；Web 上 SubViewport 成本需验证。

**指标：**

- 480×270 RT（约 0.5MB RGBA）；2 次 blur + 1 次合成；B 路径 GPU ≤0.6ms @720p / ≤1.3ms @1080p；A 路径 0.8–1.5ms。
- 发光像素不超过屏幕 15%；CanvasItem +3–5；B 路径无 HDR 缓冲。
- 视觉验收：金蛋/Boss 有柔和外溢，不出现全屏灰雾。

**降级：** Low 关闭；Medium 用 A 或 320×180 的 B；High 才考虑 A + `hdr_2d`。

---

### R3 VFX 对象池 + 特效导演（P0，最高优先）

**目标：** 把“每事件 instantiate/queue_free”改成“池化 + 全局预算 + 优先级”，消除高峰期对象/内存抖动，并为所有新特效提供统一入口。

**做法：**

- 新增 `scenes/vfx/VfxPool.gd`（`RefCounted` 或 `Node`），按场景池化：
  - `SplashWave` 32、`HammerHit` 16、`EggShellBurst` 12、`MergeBeam` 4、`HitSpark` 32、`FloatingText` 64（已有）。
- 新增 `scenes/vfx/VfxDirector.gd`（`Node`，挂在 `World` 下、不要放进 `World/Vfx`，否则 `_bulk_clear_world()` 会把它当普通 VFX `queue_free()`）：
  - `spawn(id, params, priority)`；
  - 全局并发上限 120，单帧生成上限 24；
  - 超出时丢弃最低优先级（ambient < hit < hatch < boss）；
  - 统计 `active/spawned/dropped/per_id`。
- 所有 `BattleScene.spawn_*` 改为委托 `VfxDirector`；实体不再直接 `instantiate`。
- 池化节点 `on_pool_acquire/on_pool_release`：重置 `_elapsed`、kill Tween、重置材质参数、`visible/process`、`queue_redraw`。
- VFX 场景移除 `queue_free()` 分支，改为 `director.release(self)`。

**接口：**

```gdscript
class_name VfxDirector extends Node
func spawn(id: StringName, params: Dictionary = {}, priority: int = 0) -> Node
func release(node: Node) -> void
func set_budget(max_active: int, max_spawn_per_frame: int) -> void
func stats() -> Dictionary
```

**成本/风险：**

- 改动面 **M**；回归面：砸蛋、破壳、溅射、合成、Boss、结算清场。
- 风险：池化状态未重置导致“残影/重复播放”；`queue_free` 改为池化后，局末清理逻辑要同步（`_bulk_clear_world` 当前会 free 所有非池化 VFX）。

**指标：**

- 稳态 600 帧对象增量 **≤10**（当前全特效 +98）；静态内存增量 **≤0.1MB/600 帧**（当前 +1.15MB）。
- 100 事件/s 下 CPU ≤0.4ms；VFX 并发 ≤120；丢弃率 <1%（正常局）。
- `World/Vfx.get_child_count()` 不再作为活跃数，改用 `stats().active`。

**降级：** 低端档把 `max_active` 降到 60、单帧生成降到 12。

---

### R4 粒子池（P0/P1）

**目标：** 用真正的粒子替代“每个特效一个 `_draw` 数组”，把蛋壳/羽毛/火星/尘土做成可调、可限流的层。

**做法：**

- 4 个 `CPUParticles2D` 池（蛋壳、战斗火星、环境羽毛、落地尘土），一次性 `emitting=false`，用时 `restart()`。
- 每个系统 `amount ≤256`，`one_shot=true`，`lifetime 0.4–0.9s`，`explosiveness 0.9`。
- 纹理用 1 张 64×64 图集（4 帧），材质加法混合；不逐粒子吃 2D 灯。
- 总 live 上限 1000；由 `VfxDirector` 统一计数。

**指标：**

- CPU +0.2–0.4ms（600 live）；GPU +0.3–0.6ms @720p。
- 粒子数 ≤1000；单系统 ≤256；单次爆发 ≤16。
- 对象增量 0（池化）；CanvasItem +3。

**风险：** CPUParticles 在低端 CPU 上成本随粒子数线性；Web 上 `GPUParticles2D` 兼容性需验证。**降级：** Low 档用 200 live 的 `_draw` 粒子或关闭。

---

### R5 相机打击感系统（P0，零帧成本）

**目标：** 把“随机世界抖动 + 全局顿帧”升级为“有方向、有衰减、有冷却”的打击感。

**做法：**

- 新增 `scenes/battle/CameraShake.gd`（挂在 `Camera2D`）：
  - `add_trauma(amount)`，`trauma = clamp(trauma + amount, 0, 1)`；
  - 每帧 `trauma = max(0, trauma - decay * delta)`；
  - `offset = noise(t) * max_offset * trauma²`，`rotation = noise2(t) * max_roll * trauma²`；
  - 支持方向冲击：`add_impulse(dir, strength)`。
- 顿帧改为 `HitStop`：
  - 保留 `Engine.time_scale`，但 `duration ≤80ms`、`cooldown 350ms`、`scale 0.05–0.15`；
  - UI Tween 统一 `set_ignore_time_scale(true)`；
  - 或改为暂停 `World` 节点（`process_mode=DISABLED`）40–60ms，HUD 继续。
- 相机推近：Boss 登场 `zoom 1.08→1.25→1.08`（Tween 0.6s），与震屏叠加。

**指标：**

- 帧成本 0；震屏事件 ≤10/s；最大位移 ≤18px、旋转 ≤0.015rad；顿帧 ≤80ms/冷却 350ms。
- 点击判定与画面偏差 ≤1px（相机 offset 参与 `get_global_transform_with_canvas()`，HUD 已用该变换，天然一致）。

**风险：** 相机 offset 会让背景/前景视差层露边（当前留了 1.02/1.05 余量，最大 18px 可能不够）；需要把余量提到 1.04/1.08 或 clamp。

---

### R6 动画曲线与事件轨（P1，需美术配合）

**目标：** 让动作有“起势—命中—收势”，并让音效/粒子/震屏跟帧同步。

**做法：**

- 单位动作从 1–3 帧扩到 **4–6 帧**（idle 2、attack 3、hurt 1、lay 2），打包成 **图集**（1 张纹理/角色类）。
- 用 `AnimationPlayer`（Boss/英雄）或轻量 `UnitPose`（小怪，避免 240 个 AnimationPlayer）：
  - 命中帧发新增的 `EventBus.unit_hit_frame(unit, frame)` 信号；
  - 挤压拉伸曲线：`scale = 1 + 0.18 * ease_out_back(t)`；
  - 击退：8px，0.12s；
- 技能事件轨驱动：`VfxDirector.spawn`、`AudioManager.play_sfx`、`CameraShake.add_trauma`。
- 科技树节点/UI 用 `Tween` 曲线替代线性。

**指标：**

- 每动作 ≥4 帧、12–15fps；图集后每类 1 纹理；draw call 估算 −30%。
- 40 单位动画 CPU ≤0.02ms（纯数学）；Boss AnimationPlayer ≤0.05ms。
- 命中帧与音效偏差 ≤1 帧（16.7ms）。

**风险：** 美术工作量是主要成本；`AnimatedSprite2D` 逐帧切图会换纹理，图集后需用 `AtlasTexture`/`SpriteFrames` 正确配置；池化重置动画状态。

---

### R7 2D 光照升级（P1，改架构）

**目标：** 从“贴纸”升级为“有体积的角色”，但不在 200 单位下开阴影。

**做法：**

- 角色/蛋/Boss 增加法线贴图（`CanvasTexture.normal_texture`）；先做 Boss、金蛋、英雄三类。
- 光照分层：
  - `light_mask` 位规划：环境 1、角色 2、VFX 4、前景 0；
  - 环境 2 盏、角色 4 盏、Boss 1 盏聚光；
- 阴影：只给 Boss 单盏灯开 `shadow_enabled`，atlas 1024；小怪/英雄不开。
- 预设仍由 `ArtLighting` 管理，新增 `light_layer` 参数。

**指标：**

- 4–6 盏灯 + 法线：GPU +1.0–2.0ms @720p；阴影单灯 +2–4ms（仅 Boss 战可接受）。
- 每 item ≤16 盏（引擎上限）；阴影 atlas ≤1024；不新增全屏 pass。

**风险：** 法线图需要美术重出；2D 法线在平铺/旋转下容易“假”；阴影在 200 单位下会爆，必须按 Boss 战开关。

**降级：** Low 档关闭法线/阴影，只保留现有 4 灯。

---

### R8 材质合批（P0，纯收益）

**目标：** 把 240 个独立闪白材质降到 1 个共享材质，恢复批次。

**做法：**

- `HeroUnit`/`EnemyUnit` 的 `_flash_material` 改为 `ArtLibrary.FLASH_MATERIAL`（`static` 共享）。
- 受击时 `set_instance_shader_parameter("flash_amount", 1.0)`（Godot 4.8 `CanvasItem.set_instance_shader_parameter` 已确认存在，`scene/main/canvas_item.h:405`）。
- 动画帧改为图集（与 R6 一起），减少纹理切换。
- 自绘信息层（血条/阴影）尽量合并为 1 次 `_draw`（已是 1 个 CanvasItem），但减少圆弧段数（28→16）。

**指标：**

- 材质数 240 → **1/类**；估算 batch 数 400–600 → **<100**（估算）；draw submission CPU −0.2–0.5ms（估算）。
- 视觉零变化；`flash_amount` 每单位独立。

**风险：** 实例参数在 Compatibility 的兼容性需实机验证；共享材质后不要再用 `set_shader_parameter` 写全局值。

---

### R9 HUD/底图脏标记（P1，低风险）

**目标：** 去掉“每帧重绘”的隐性成本，给后续加 UI 特效留余量。

**做法：**

- `BattleHUD`：计时/波次/击杀/羽毛改为“值变化才写”；颜色只在阈值变化时 `add_theme_color_override`。
- `CourtyardBackdrop`：把虚线框/四角/标签/箭头烘焙成 1 张 1920×1080 纹理（或 2–3 张分层），只在 `configure()` 时重绘；`_process` 只更新箭头/脉冲的少量节点。
- `Hen`：`_draw` 只在 `satiety/rage/charge` 变化或 0.1s 节流时 `queue_redraw`，羽毛旋转改 `Sprite2D` 旋转。

**指标：**

- 空载固定 CPU 0.26 → **≤0.15ms**；每帧 4 次文本/主题写入 → **仅变化时写入（约 ≤6 次/s）**；p99 不变。
- 底图动态层 CanvasItem 从 1 个自绘（100+ 命令）变为 2–3 个静态纹理。

**风险：** 低；注意伪本地化/翻译文本变化时要重建纹理。

---

### R10 音频系统扩容（P0/P1）

见第 5 节。核心指标：**8 总线、48 voice、每 key ≤3、丢事件 <1%、峰值 ≤−1dBFS、BGM ≤6MB、音频 CPU <2ms**。

---

### R11 质量档与度量门禁（P0/P1）

**目标：** 让“史诗特效”与“低端机 60FPS”共存，并防止回归。

**做法：**

- 新增 `resources/quality/quality_low|med|high.tres`（`QualityProfile` Resource）：
  - `post_grade`、`glow`、`particles`、`lights`、`shadows`、`vfx_budget`、`text_pool`、`audio_voices`、`max_units`、`render_scale`。
- `GameSettings` 增加 `quality_tier`，启动时按 `RenderingServer.get_video_adapter_name()`/平台自动选档，允许玩家覆盖。
- 新增 `tools/quality_gate.gd`：目标机跑 26 敌/200 敌两档，输出 `avg/p95/p99`、CanvasItem 数、材质数、对象/内存增量；p99 >16.0ms 失败。
- 压测脚本统一 `OS.low_processor_usage_mode_sleep_usec = 0`。

**指标：**

- Low：720p + 0 后处理 + 300 粒子 + 24 voice，p99 ≤16.0ms。
- Medium：720p + 调色 + 选择性辉光 + 600 粒子 + 48 voice。
- High：1080p + Glow/法线 + 1000 粒子 + 48 voice，p99 ≤16.0ms（目标机）。
- CI 记录 GPU 时间（外部 profiler）与 draw submission。

---

## 8. 技术可行性与优先级结论

### 8.1 现在就能做（不动架构，收益/成本最高）

| 效果 | 方案 | 成本 | 风险 | 量化指标 |
| --- | --- | --- | --- | --- |
| 全局调色/暗角/颗粒 | R1 单 pass | S–M | 低 | +0.3–0.5ms @720p |
| Boss 冲击形变/色散 | R1 `impact()` | S | 低 | +0.4–0.7ms |
| 选择性辉光 | R2 A: Environment Glow / B: 480×270 发光层 | M | 中 | 0.3–1.5ms；0.5MB（B） |
| 特效池 + 导演 | R3 | M | 中 | 对象 Δ≤10；内存 ≤0.1MB/600 帧 |
| 粒子层 | R4 600 live | S–M | 中 | CPU +0.2–0.4ms；≤1000 live |
| 震屏/顿帧/推近 | R5 | S | 低 | 0ms；≤10 次/s |
| 共享材质/图集 | R8 | M | 低 | 240→1 材质；batch −70% |
| 音频总线/48 voice | R10 P0 | M | 低 | 48 voice；丢 <1% |
| 分层 BGM | R10 P1 | M | 中 | 4 stem；≤6MB；duck −8dB |
| HUD/底图脏标记 | R9 | S | 低 | 0.26→0.15ms |

**这些做完的观感：** 金蛋/ Boss 有辉光，Boss 登场有推近 + 震屏 + 冲击波 + 调色偏移，破壳有粒子 + 顿帧 + 音效升级，战斗有分层 BGM 与 48 voice 音效池。**这是“可发布独立游戏”的质感，不是“3A 电影”。**

### 8.2 需要改架构（P1，收益大但要规划）

| 效果 | 为什么需要改架构 | 成本 | 风险 | 指标 |
| --- | --- | --- | --- | --- |
| 2D 法线光照 | 需要美术产法线图 + 分层 light_mask + 光照预算 | L | 中–高 | +1–2ms @720p；≤8 灯 |
| 实时 2D 阴影 | 需要 shadow atlas + 每灯 pass + 只在 Boss 战开 | L | 高 | 单灯 +2–4ms；atlas 1024 |
| 全屏 HDR Bloom | 需要 `hdr_2d` + Glow 4 级或自定义多级 | M–L | 中 | +0.8–1.5ms @720p；带宽 2× |
| 动画曲线/事件轨 | 需要图集 + AnimationPlayer/UnitPose + 事件总线 | L | 中 | 4–6 帧/动作；命中同步 ≤1 帧 |
| 数据驱动 VFX | 需要 `VfxDef.tres` + 导演 + 池 + 质量档 | L | 中 | 新增特效不改代码；预算可配 |
| 世界/UI 分层后处理 | 需要 CanvasGroup/SubViewport + UI 层隔离 | M | 中 | UI 模糊 +0.3–0.5ms；仅模态 |
| GPU/批次度量进 CI | 需要目标机 + RenderDoc/引擎补丁 | M | 中 | p99 门禁；draw submission 可见 |

### 8.3 建议放弃（或明确降级）

| 项 | 原因 |
| --- | --- |
| DOF / 运动模糊 / SSAO / SSIL / 体积光 | Compatibility 无实现（GLES3 只有 API 存根），不要在这条渲染器上投入 |
| 200 单位实时 2D 阴影 | 阴影 atlas + 每灯额外 pass，成本与收益不成比例 |
| 4K + 全特效 + 低端机 60FPS | 填充量 4×，只能靠大幅降档 |
| 每单位独立 `ShaderMaterial` | 直接破坏合批，必须改共享材质 + 实例参数 |
| 常驻全屏 9-tap 前景模糊 | 用预模糊贴图/静态前景替代，省 0.25–0.4ms @720p |
| 程序化 BGM | GDScript 逐样本合成成本高、质量低；BGM 用 OGG |
| 200 单位 + 80 英雄 + 全特效 | 当前 17.57ms 已超预算；先修英雄查询 |

### 8.4 优先级排序（按“收益/成本/风险”）

1. **R3 VFX 池 + 导演**（消除抖动，所有新特效的前置）
2. **R5 相机打击感**（0 帧成本，观感提升最大）
3. **R8 共享材质**（纯收益，降低 draw submission 风险）
4. **R1 屏幕调色**（1 pass，立刻有“成品感”）
5. **R10 音频 P0**（48 voice + 总线，解决爆音/单薄）
6. **R2 选择性辉光**（金蛋/Boss 的“亮点”）
7. **R4 粒子池**（蛋壳/羽毛/火星）
8. **R10 音频 P1**（分层 BGM + duck）
9. **R9 HUD/底图脏标记**（低风险，为 UI 特效留余量）
10. **R7 法线光照 / R6 动画**（需要美术与架构，放第二阶段）
11. **R11 质量档 + 度量门禁**（贯穿始终，最后固化为 CI）

### 8.5 一句话给制作人

**“史诗感”不需要换渲染器，需要三件事：屏幕调色 + 选择性辉光给“光”，相机/顿帧/粒子给“力”，分层 BGM + 48 voice 给“声”。** 这三件事现在就能做，合计 CPU <0.5ms、GPU 1.3–2.8ms @720p。法线光照、全屏 bloom、2D 阴影是第二步；DOF/运动模糊这条渲染器不支持，不要立项。

---

## 9. 附录

### 9.1 复现命令

```bash
# 1) 200 单位基准（去 headless 睡眠地板需在脚本 _ready 设 OS.low_processor_usage_mode_sleep_usec = 0）
GODOT_BIN=/path/to/godot tools/run_stress_bench.sh

# 2) 归因跑
BENCH_ATTR=1 GODOT_BIN=/path/to/godot tools/run_stress_bench.sh

# 3) 单跑真实局规模
godot --headless --path . res://tools/StressBench.tscn -- \
  --units=26 --heroes=20 --churn=8 --lay=2 --hammer=6 --frames=600 --warmup=120

# 4) 200+80 英雄（验证超预算）
godot --headless --path . res://tools/StressBench.tscn -- \
  --units=200 --heroes=80 --churn=30 --lay=3 --hammer=12
```

> 本次分析使用的临时脚本与日志在 `/tmp/mhh`、`/tmp/gsrc`，未写入仓库。

### 9.2 本次实测原始数据（摘要）

| 运行 | avg | p50 | p95 | p99 | max |
| --- | --- | --- | --- | --- | --- |
| empty（去地板） | 0.26 | 0.26 | 0.27 | 0.28 | 0.34 |
| 200 敌 | 5.26 | 5.16 | 5.92 | 6.79 | 11.05 |
| 200+40 站桩 | 12.57 | 12.38 | 13.35 | 21.03 | 22.85 |
| 200+40 churn | 11.01 | 10.76 | 13.38 | 17.79 | 20.39 |
| 200+80 churn | 17.57 | 17.24 | 19.95 | 22.92 | 33.45 |
| 26+20 真实局 | 1.00 | 0.96 | 1.23 | 1.60 | 3.74 |
| 26+40 真实局 | 1.54 | 1.51 | 1.78 | 2.14 | 3.54 |
| VFX base | 11.73 | — | 13.03 | 16.26 | 19.33 |
| VFX all（splash20/shell6/hammer20/text60/beam2/spark10） | 12.11 | — | 13.18 | 16.30 | 19.07 |

### 9.3 关键源码依据

| 结论 | 依据 |
| --- | --- |
| headless 6.9ms 地板 | `servers/display/display_server_headless.h:142`；`main/main.cpp:2256`；`core/os/os.cpp:706` |
| Glow 仅 4 级 | `drivers/gles3/storage/render_scene_buffers_gles3.h:86-89`；`.cpp:594` |
| 每 item 最多 16 灯 | `drivers/gles3/rasterizer_canvas_gles3.h:90`；`canvas.glsl:764` |
| CanvasGroup 走 backbuffer 拷贝 | `drivers/gles3/rasterizer_canvas_gles3.cpp:464-516` |
| 2D 法线可用 | `drivers/gles3/shaders/canvas.glsl:646` |
| 2D 阴影可用 | `servers/rendering/renderer_canvas_cull.cpp:2266` |
| 无 SSAO/DOF/运动模糊实现 | `drivers/gles3/` 无对应 pass；仅 API 存根 |
| GLES3 无绘制统计 | `servers/rendering/rendering_server_default.cpp:312` 仅 RD 实现 |
| 实例化 shader 参数可用 | `scene/main/canvas_item.h:405` |
| AudioStreamSynchronized 32 流 | `modules/interactive_music/audio_stream_synchronized.h:45` |
| AudioStreamInteractive 63 clip | `modules/interactive_music/audio_stream_interactive.h:84` |
| 压缩器支持 sidechain | `servers/audio/effects/audio_effect_compressor.h:60` |

### 9.4 已知局限

- 本环境无 GPU，所有 GPU 帧时间均为“按填充量 + 相对代价”的估算，需在 Windows 集显与 Web 目标机复核。
- 未测 draw submission；800–900 个 CanvasItem + 240 个材质在弱 CPU 上可能产生额外 2–5ms 驱动开销。
- 未测 Web 导出（GPUParticles/SubViewport/CanvasGroup 在 WebGL2 的表现需单独验证）。
- 音效替换为 WAV 后，实际混音 CPU/内存需在目标机复测；本文按 44.1k 单声道 + OGG BGM 估算。

---

**文档状态：** 分析完成，未修改任何代码。建议下一批先做 R3/R5/R8/R1 四项，再用 R11 的门禁复测 200 单位 p99。
