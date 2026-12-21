# Epic Pass 视觉交付（K4 角色与动画 / K5 UI 材质化与版面）

分支：`art/epic-pass`（基于 `main` 的 `214ac34`）
范围：只改视觉、动效与 UI 版面；**未改动任何玩法数值与战斗逻辑**。

---

## 1. 验收结果（before / after）

测量工具：[measure_visual.py](tools/measure_visual.py)

```bash
# 1) 采集固定机位截图（Godot 4.8，需真实渲染，不能 --headless）
godot --path . res://tools/VisualCapture.tscn -- --shots=/tmp/audit/after
# 2) A/B 测量
python3 docs/art/visual-audit/tools/measure_visual.py \
    --before /tmp/audit/before --after /tmp/audit/after \
    --json docs/art/visual-audit/metrics.json
```

| 版本 | 过曝像素（目标 ≤0.4%） | p95 亮度（目标 0.80–0.86） | 静止帧占比（目标 ≤40%） | 结论 |
| --- | --- | --- | --- | --- |
| before（main 214ac34） | 0.713% ❌ | 0.8641 ❌ | 0.000% ✅ | 不达标 |
| after（art/epic-pass） | **0.000%** ✅ | **0.8443** ✅ | **0.000%** ✅ | 通过 |

- 口径见脚本头部注释：过曝 = sRGB 相对亮度 ≥0.98 的不透明像素占比；p95 = 全画面亮度 95 分位；
  静止帧 = 同场景连续采样帧中，相邻帧变化像素 <1% 的帧对占比。
- 主画面口径为战斗族截图（`battle / battle_start / battle_walk / boss / boss_warning`）。
  结算遮罩与科技树羊皮纸属于 UI 专属画面，亮度基线不同，单独列示（`after` UI：过曝 0%，p95 0.856），
  不参与主画面判定。
- 截图：[A/B 对比图](screens/ab_compare.png)、`screens/before_*.png`、`screens/after_*.png`。
- SmokeTest：163 项全过（`godot --headless --path . res://tools/SmokeTest.tscn`）。

### 亮度是怎么压下来的（不是整体变暗）

1. **底图高光滚降**：`tools/art/tone_grade.py` 对庭院底图 / 科技树羊皮纸 / key art 做 knee=0.78→ceiling=0.95 的 shoulder，
   中间调保留，只压最高一段；参数记录在 `assets/art/.tone_grade.json`，可 `--force` 重跑。
2. **加法光斑降档**：`scenes/battle/ArtLighting.gd` 的日景 `glow_alpha` 0.22→0.10，三层 Glow 透明度同步下调。
3. **世界层色调滚降**：`assets/shaders/screen_grade.gdshader`（CanvasLayer `Grade`，layer=1，UI 在 layer=2），
   exposure 0.99 / knee 0.84 / ceiling 0.95，HUD 不参与，文字依然锐利。
4. **角色五阶材质**不再整体提亮：只做分层与边缘光，见第 2 节。

---

## 2. K4 角色与动画

### 2.1 屏高占比与接地锚点

| 单位 | 目标 | 实测 | 实现 |
| --- | --- | --- | --- |
| 英雄（1/2/3 星） | 17–19% | **18.5% / 18.7% / 18.9%** | `HeroUnit.BASE_SCALE=1.68` + `STAR_SCALE_STEP=0.02` |
| Boss 哥布林王 | 42–46% | **43.6%** | `EnemyUnit.BOSS_SCALE=2.02` + `BOSS_VISUAL_DROP=150` |
| 普通 / 精英敌人 | 与英雄同量级 | 15.4% / 17.9% | `NORMAL_SCALE=1.48` / `ELITE_SCALE=1.72` |
| 母鸡 | 与英雄同量级 | 18.4% | `Hen.SPRITE_SCALE=0.84` |

- 屏高公式：`贴图高 × sprite.scale × 内容占比(110/128 或 220/256) × 相机 zoom 1.08 ÷ 1080`。
  运行时由截图工具的 `--debug` 打印（`[dbg] HERO ... screen_h=18.5%`）。
- **脚底锚点**：`AnimatedSprite2D.offset` 与贴图同处纹理坐标系，因此 `offset.y = -基线`
  （英雄/普通敌人 119 → -55，Boss/母鸡 240 → -112）时，任何缩放比下脚底都落在节点 y 上。
  早期写法 `-基线×scale` 会让放大后的角色悬空，本次一并修正。
- 母鸡额外要求脚底落在草垫中心：`offset.y = 草垫落点(48) / 实际缩放 − 112`，阴影固定在 `y=+48`。
- 英雄不再乘纵深系数（纵深只影响阴影），保证三条战线的英雄屏高都稳定在 17–19%。
- Boss 放大后整体下沉 150px（`_visual_drop()`，同时作用于阴影与死亡特效），
  身体 178–726px 全在画面内，头顶不再被 HUD 切掉。

### 2.2 补帧清单（45 帧）

生成器：`tools/art/gen_motion.py` + `tools/art/motion_manifest.json`（沿用原切图管线的 idle/happy_0/alert_0 作为源帧，
按动作参数派生，同画布、同基线，直接替换 SpriteFrames 帧）。

| 组 | 动作 | 帧数 | 文件 |
| --- | --- | --- | --- |
| 英雄 knight / archer / mage | `walk` 3 帧 | 9 | `assets/art/anim/heroes/hero_<kind>_walk_0..2.png` |
| 英雄 knight / archer / mage | `death` 2 帧 | 6 | `assets/art/anim/heroes/hero_<kind>_death_0..1.png` |
| 母鸡 normal / fire / gold | `happy` 追加 2 帧 | 6 | `assets/art/anim/hens/hen_<id>_happy_1..2.png` |
| 母鸡 normal / fire / gold | `alert` 追加 1 帧 | 3 | `assets/art/anim/hens/hen_<id>_alert_1.png` |
| 母鸡 normal / fire / gold | `death` 1 帧 | 3 | `assets/art/anim/hens/hen_<id>_death_0.png` |
| 敌人 skeleton / goblin / runner | `walk` 3 帧 | 9 | `assets/art/anim/enemies/enemy_<id>_walk_0..2.png` |
| 敌人 skeleton / goblin / runner | `death` 2 帧 | 6 | `assets/art/anim/enemies/enemy_<id>_death_0..1.png` |
| Boss goblin_king | `death` 3 帧 | 3 | `assets/art/anim/enemies/boss_goblin_king_death_0..2.png` |

重跑：`python3 tools/art/gen_motion.py`（`--report` 只看清单）。

### 2.3 五阶材质（暗部 / 基础色 / 亮部 / 高光 / 边缘光）

`assets/shaders/character_toon.gdshader`，由 `ArtLibrary.make_character_material()` 统一创建，
英雄 / 敌人 / Boss / 母鸡的 `AnimatedSprite2D` 全部换用，原来的 `flash_amount` 受击闪白接口保持不变。

| 层 | 参数 | 作用 |
| --- | --- | --- |
| 暗部 | `shadow_tint (0.52,0.47,0.68)` × `shadow_strength 0.42` | 冷紫暗面，与暖色庭院分离 |
| 基础色 | 贴图原色 | 保留原画细节 |
| 亮部 | `light_tint (1.06,0.99,0.86)` × `0.30` | 暖阳受光面 |
| 高光 | `highlight_tint (1.0,0.95,0.78)` × `0.18`，阈值 0.90 | 只给最亮一小撮像素 |
| 边缘光 | `rim_color (0.98,0.88,0.64)` × `0.30`，`light_dir (0.55,-0.83)` | 沿主光方向 1.3px 内侧描边，`step(0.62, alpha)` 避免白边膨胀 |

分层用 `smoothstep` 过渡，不会出现硬色带；`texture(TEXTURE, UV) * COLOR` 保证 modulate（精英偏红）仍然生效。

### 2.4 动画接线（全部为视觉层）

| 位置 | 改动 |
| --- | --- |
| `resources/scripts/ArtLibrary.gd` | `HERO/ENEMY/HEN_ANIM_FRAMES` 增加 walk / death / happy / alert；`LOOPING_ANIMS` 增加 walk；速度表加 `walk 8 / death 6 / happy 7 / alert 8`；新增 `make_character_material()`、`death_frames()` |
| `scenes/entities/HeroUnit.gd` | 移动时播 `walk`、静止回 `idle`（`_update_locomotion_anim`）；`_die()` 触发一次性死亡特效 |
| `scenes/entities/EnemyUnit.gd` | 所有档位移动时播 `walk`（原来只有 Boss）；死亡特效；Boss 血条交给 HUD |
| `scenes/entities/Hen.gd` | 下蛋 / 投喂后 `happy`；敌人推进到 x<1080 时 `alert`，远离恢复 idle；死亡帧备用于窝被破时 |
| `scenes/battle/BattleScene.gd` | `spawn_death_anim()`：死亡帧作为独立 VFX 播放并淡出，**实体回收时序完全不变**（不改战斗逻辑） |

---

## 3. K5 UI 材质化

生成器：`tools/art/gen_ui_kit.py`（程序化原创，无外部素材）。

| 贴图 | 尺寸 | 9-slice 边距 | 用途 |
| --- | --- | --- | --- |
| `assets/art/ui/ui_panel_wood.png` | 192×192 | 28 | 顶栏 / 底栏 / 科技树页头页脚，四角铆钉 |
| `assets/art/ui/ui_panel_parchment.png` | 192×192 | 28 | 饲料配方面板 |
| `assets/art/ui/ui_button_normal/hover/pressed/disabled.png` | 96×48 | 20/16 | 全局按钮三态（悬停提亮 + 金边，按下内凹压暗） |
| `assets/art/ui/ui_plaque_timer.png` | 240×96 | 30 | 中央倒计时木牌（吊环 + 凹槽） |
| `assets/art/ui/ui_card_settlement.png` | 240×240 | 38 | 结算木卡（木框 + 羊皮纸内衬 + 铆钉） |
| `assets/art/ui/ui_rivet.png` | 32×32 | — | 单颗铆钉装饰 |

- `UiKit.gd` 新增 `textured_style / textured_panel / wood_panel / parchment_panel / plaque_panel / card_panel`。
- 按钮三态走 `assets/ui/main_theme.tres` 原有槽位，替换贴图即生效，无需改调用方。
- 结算卡文字改为深棕墨色（`Color(0.20–0.36, 0.13–0.24, 0.06–0.12)`），保证羊皮纸上可读。

### 3.1 三处版面缺陷

| 缺陷 | 修法 |
| --- | --- |
| 波次预警条压 HUD | 预警条从 y=104 下移到 **y=150**（顶栏 94 结束，留 56px 呼吸），并在 `BattleScene._begin_boss_warning()` 移除重复 toast，避免同一句文案以裸文字压在场景上；Boss 血条同步下移 |
| 科技树边缘节点被裁切 | `LAYOUT_Y_SCALE` 0.69→**0.46**（`TechTreeScene` 与 `TechNodeButton` 同步），默认视图改为 `_fit_all()` 全树入画；新增 `SAFE_RECT (150,150,1620,730)` 与 `_clamp_canvas()`，拖动/缩放后整棵树被约束在页头页脚之间；节点统计行移进页头第二行 |
| 未扩建木板盖住鸡窝 | 去掉 200×158 的整块遮罩，改为鸡窝前一块 **160×44 的木告示牌**（两根支柱 + 木纹 + 四角铆钉 + 「未扩建」），只压窝沿不盖草窝；窝内仅留 20% 压暗 |

顺带修正（同属版面）：母鸡名牌与饱腹条从头顶移到**窝沿下方**（`y=+84 / +60`），
不再被顶栏裁切、也不会和上一窝的鸡混在一起；左下「鸡舍」标签从 world x=84（贴屏幕左边缘）移到 x=150。

---

## 4. Godot 导入注意事项

- 所有新帧 / UI 贴图都是 PNG RGBA，导入参数沿用项目默认：`compress/mode=0`（无损）、`mipmaps/generate=false`、
  `process/fix_alpha_border=true`、`process/premult_alpha=false`。不要开 mipmap，否则 9-slice 边缘会发灰。
- 9-slice 贴图的边距写死在 `UiKit.gd`，换图时必须同步改 `texture_margin_*`，否则铆钉会被拉伸。
- `character_toon.gdshader` 依赖 `textureSize(TEXTURE,0)`，换 128/256 画布贴图不需要改参数；
  若美术后续出 512 画布，边缘光宽度会自动按比例缩放。
- `screen_grade.gdshader` 用 `hint_screen_texture`，当前项目是 `gl_compatibility` 渲染器，已验证可用；
  它位于 CanvasLayer `Grade`（layer=1），**HUD 必须在 layer=2 之上**，否则文字会被一起滚降。
- 母鸡 / 英雄的死亡帧由 `BattleScene.spawn_death_anim()` 动态建节点，没有新增场景资源，
  打包时注意 `ArtLibrary` 的 `preload` 已覆盖所有帧（否则会被资源裁剪）。
- 调整角色缩放时同步检查 `_sprite_offset()` / `offset` 公式，不要再用 `-基线×scale`。

---

## 5. 剩余缺口

1. `walk` 三帧是「倾斜 + 挤压 + 扬尘」的派生循环，没有真正的腿部交替；后续拿到 4 向行走原画后可直接替换同名文件。
2. 母鸡 `death` 帧已出但未接线（母鸡没有死亡生命周期），等窝被破的倒地逻辑确定后再用。
3. Boss 目前只有死亡补帧，缺攻击 / 冲锋 / 咆哮的逐帧（现有 roar/cast 为单帧）。
4. 角色只有一张侧向贴图，背面 / 转身仍靠镜像，后续需要 2 向或 4 向。
5. 科技树底部图例在 1080p 下仍贴屏幕底边，需要下一轮重排页脚。
6. 音效仍是占位：无 wav / BGM，只有 `AudioManager` 的程序化音。
