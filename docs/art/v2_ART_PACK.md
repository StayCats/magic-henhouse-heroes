# 《魔法鸡舍骑士团》矢量占位资产包

分支：`art/gen-sprites`（基于当时可用的 `origin/main`；未改动 `main`，未修改任何玩法数值）

**v2 参考图对齐 pass**：以 `design/Gemini_Generated_Image_c33b1e7f0f45a4d0.jpeg`、`design/开局白手起家.jpeg`、`design/首局结算与首次点亮科技树.jpeg` 为视觉目标，把角色 / Boss / 庭院底图 / key art 改为「细线手绘、半写实 Q 版、石砌城堡庭院、自然土色 + 暖阳光」，并用多帧大图切出 SpriteFrames 动画。旧矢量包继续保留作为回退，v2 资产见第 10 节。

**v1.1 高调白天 pass**：以参考图的高调白天为基准重做庭院底图与 UI 暖色；整体明亮，暗部只保留「压边暗角 + 局部投影」；黄昏 / 月夜改为三套参数预设，可随时切回。角色、蛋、掉落与科技图标的尺寸与命名保持不变。

- SVG 源文件：`art_src/`（含 `.gdignore`，Godot 不导入源目录）
- PNG 运行时贴图：`assets/art/`
- UI 令牌：`assets/ui/theme_tokens.json`（v2，含三套预设与灯光预算）
- 可选 Theme：`assets/ui/art_theme.tres`（不覆盖现有 `main_theme.tres`）
- 音效清单：`assets/audio/sfx_manifest.json`
- 生成脚本：`tools/art/`（`build.py` + `gen_*.py` + `presets.py` + `rasterize.js`）

---

## 1. 风格规范（白天基准）

| 项目 | 规范 |
| --- | --- |
| 造型 | Q 版圆润，转角圆化；白天也不加锐利高光 |
| 描边 | 深棕 `#33200F`；旧矢量包 128/256 画布 4px；v2 生成包按参考图减到 2.5~3px |
| 明暗 | 主光来自右上（太阳），投影短而软；不再整体压暗 |
| 底衬 | 角色保留弱暖金底衬（alpha 0.32~0.45），白天只做“阳光包裹”不做霓虹 |
| 天空 | `#5FBEE8 → #9FD9F0 → #D6EEF7 → #FFEBC6`（顶部到地平线） |
| 草地 | `#87C468 → #5A9542`；亮块 `#B6E08C`，暗块 `#4E8038` |
| 泥地 | `#D6B37C → #B88F5C`；木台 `#C08A50 → #8F6234` |
| 主色 | 奶油 `#F6EEDC`、金 `#F6C45B`、金亮 `#FFE49C`、深金 `#C88A2C` |
| 点缀 | 赤焰 `#EF5E3C`、雷光 `#8AC6F6`、秘银 `#BDC9DC`、草绿 `#83C46C`、紫 `#A97BE0` |
| 暗角 | 四角径向 `#3A2A14`，边缘 40%，中心完全透明；不压满全屏 |
| 局部暗部 | 木台压条、泥地边缘、栅栏落影、道具与角色接地投影 |

科技四分支色调与 `TechNodeButton.BRANCH_COLORS` 对齐：A 砸蛋橙、B 鸡舍金、C 炼金蓝、D 军团绿。科技图标仍以 `0.10` 亮度的深色节点卡为背景，因此图标内的暖金底衬保留。

### 1.1 光照与素材预算（P1）

- **灯光预算**：1 盏平行光 + 3 盏点光，共 4 盏。
  - 平行光 = 太阳主光，方向右上到左下（`keyDirection = [-0.45, -0.75]`，色 `#FFF2CF`）；
  - 点光 1 = 鸡舍暖光（`#FFD98A`），点光 2 = 孵化区暖光，点光 3 = 刷怪侧冷补光（`#CFE6FF`）。
- **法线**：只给角色（母鸡 / 英雄 / 敌人 / Boss）写法线，场景（草地、木台、泥地）用烘焙明暗，不加法线。
- **当前占位包**：全部明暗已烘焙进 PNG，零实时灯光即可正确显示；P1 接入时只需给角色贴图补法线，场景贴图不必改。
- **P0 兜底**：生图链路未通前，角色贴图按「参考图切片 + 重绘」产出；本包的 256/128 矢量造型即为重绘基线，命名与锚点已按接入规格固定。

### 1.2 三套参数预设

| 预设 | 天空 | 草地 | 暗角 | 用途 |
| --- | --- | --- | --- | --- |
| `daylight`（默认） | 亮蓝 → 暖白地平线 | `#87C468 → #5A9542` | 40% | 高调白天基准 |
| `dusk` | 紫 → 橙粉 | `#7C8C55 → #4E5C3A` | 42% | 黄昏氛围 |
| `night` | 深紫夜空 + 星星 | `#22302A → #121A17` | 72% | 原月夜版本 |

预设只改生成参数，**输出文件名与尺寸不变**：

```bash
python3 tools/art/build.py --preset dusk
python3 tools/art/build.py --preset night
python3 tools/art/build.py                  # 回到 daylight
```

`assets/ui/theme_tokens.json` 的 `presets` 字段同时保存了三套 UI 配色，切换时 Theme 与底图一一对应。

---

## 2. 资产清单（67 个 SVG + 67 个 PNG）

| 分类 | 数量 | 尺寸 | 命名 |
| --- | --- | --- | --- |
| 庭院底图 | 1 | 1920×1080 | `courtyard/courtyard_bg_1920x1080` |
| 母鸡（3 种 × 2 帧） | 6 | 256×256 | `hens/hen_<normal\|fire\|gold>_<a\|b>` |
| 蛋 | 4 | 128×128 | `eggs/egg_<white\|gold\|rainbow\|giant>` |
| 裂纹叠加（3 级） | 3 | 128×128 | `eggs/egg_crack_<1\|2\|3>` |
| 英雄 | 3 | 128×128 | `heroes/hero_<knight\|archer\|mage>` |
| 敌人 | 3 | 128×128 | `enemies/enemy_<skeleton\|goblin\|runner>` |
| Boss | 1 | 256×256 | `enemies/boss_bone_lord` |
| 掉落物 | 4 | 96×96 | `drops/drop_<grain\|ember\|spark\|iron>` |
| 饲料 | 6 | 96×96 | `feeds/feed_<gold_corn\|armor_feed\|fire_feed\|double_yolk\|giant_egg\|rage_pill>` |
| 科技节点图标 | 20 | 96×96 | `tech/tech_<node_id>`（与 `resources/tech_nodes/*.tres` 一一对应） |
| 节点三态边框 | 3 | 128×128 | `ui/frame_<locked\|available\|maxed>` |
| 面板 / 按钮 | 5 | 96×96 / 96×48 | `ui/ui_panel_dark`、`ui/ui_button_<normal\|hover\|pressed\|disabled>` |
| HUD 图标 | 8 | 64 / 48 | `ui/ui_icon_<feather\|clock\|nest\|hammer\|egg\|lock\|sound_on\|sound_off>` |

> 规格写的是 18 个科技图标；仓库当前实际有 19 个可购买节点 + 1 个根节点（共 20 个），本包按真实数据全覆盖。

蛋的形态映射：`quality 0 → white`、`1 → gold`、`2 → rainbow`；`giant` 为巨蛋专用体型（代码中 `quality==2 && giant`）。

---

## 3. 替换映射（`_draw` → 贴图）

> 白天版本没有改路径与尺寸，原有替换位置全部有效。下表偏移量均按 1920×1080 世界坐标、`Sprite2D.centered = true` 计算，接入后可再微调 1~2px。

| 源占位绘制 | 位置 | 替换资产 | 建议接入 |
| --- | --- | --- | --- |
| 庭院天空 / 地面 / 栅栏 | `scenes/battle/CourtyardBackdrop.gd` `_draw_sky` `_draw_ground` `_draw_fence` | `courtyard_bg_1920x1080.png` | `Backdrop` 下加 `Sprite2D`，`centered=false`、`position=Vector2.ZERO`、`z_index=-10`；保留 `_draw_nests` / `_draw_hatch_zone` / `_draw_labels`（扩建状态、虚线框、中文标签仍需动态绘制） |
| 母鸡 | `scenes/entities/Hen.gd` `_draw` | `hen_<skin>_<a\|b>.png` | 子 `Sprite2D` 居中，`offset=(14,-18)`；A/B 帧 0.45s 交替；`skin` 由 `data.hen_id` 决定。白天不需要额外调亮，投影已烘焙 |
| 蛋体 | `scenes/entities/Egg.gd` `_draw` | `egg_<white\|gold\|rainbow\|giant>.png` | 子 `Sprite2D`，`scale=(1.15,1.15)`，`offset=Vector2.ZERO`；`giant` 1.5 倍 |
| 裂纹 | `scenes/entities/Egg.gd` `_draw_cracks` | `egg_crack_<1\|2\|3>.png` | 与蛋体同 transform 的叠加 `Sprite2D`；按 `current_hits/max_hits` 映射 1~3 级 |
| 英雄 | `scenes/entities/HeroUnit.gd` `_draw` | `hero_<kind>.png` | 子 `Sprite2D`，`offset=(6,-10)`；星级沿用现有 `size_scale` 缩放 + 头顶圆点 |
| 敌人 | `scenes/entities/EnemyUnit.gd` `_draw` | `enemy_<kind>.png` | 子 `Sprite2D`，`offset=(2,-8)`；`elite` 用 `modulate` 偏红 + 1.22 倍缩放 |
| Boss | `scenes/entities/EnemyUnit.gd` `_draw`（tier=boss） | `boss_bone_lord.png` | 子 `Sprite2D` 居中；`tier=="boss"` 时切换纹理 |
| 掉落物 | `scenes/entities/LootOrb.gd` `_draw` | `drop_<material>.png` | 子 `Sprite2D` 居中，保留现有 20px 光晕 |
| 材料槽 / 饲料卡 | `scenes/battle/BattleHUD.gd` 第 160 行 `letter`、第 483 行 `card` | `drop_*.png` / `feed_*.png` | `TextureRect`（`expand_mode=IGNORE_SIZE`、`stretch_mode=KEEP_ASPECT_CENTERED`）替换“谷/焰/雷/铁”文字块 |
| 科技节点图标 | `scenes/tech_tree/TechNodeButton.gd` 卡片左侧 | `tech/tech_<node_id>.png` + `ui/frame_<state>.png` | 96×96 `TextureRect` 放标题左侧（标题 x 16 → 92）；边框叠在图标上，或作为 9-slice 卡片底 |
| 锤击特效 | `scenes/vfx/HammerHit.gd` | `ui/ui_icon_hammer.png` | 可选：把 `_draw` 木锤换成旋转贴图 |
| UI 面板 / 按钮 | `assets/ui/main_theme.tres` | `ui/ui_panel_dark.png`、`ui/ui_button_*.png` | 用 `assets/ui/art_theme.tres`，或只拷贝其中的 `StyleBoxTexture` |
| 音效 | `autoload/AudioManager.gd` | `assets/audio/sfx_manifest.json` | key 不变，替换 `_build_cache()` 的合成音频为 `preload` 的 wav |

白天底图对比度更高，`elite / boss` 的 `modulate` 染色建议从 1.0 起步、避免二次压暗；角色投影已加宽加深（0.30~0.36），不需要代码再补阴影。

---

## 4. Godot 导入注意事项

1. `art_src/` 内含 `.gdignore`：SVG 源文件不进入导入队列；需要在编辑器查看时临时删除该文件。
2. 导入参数：

| 类别 | Filter | Mipmaps | Compress | Fix Alpha Border |
| --- | --- | --- | --- | --- |
| 庭院底图（不透明） | Linear | 关 | Lossless | 开 |
| 角色 / 蛋 / 掉落 / 饲料 | Linear | 关 | Lossless | 开 |
| 科技图标（会缩到 48px） | Linear | **开** | Lossless | 开 |
| UI 九宫格 | Linear | 关 | Lossless | 开 |

3. 底图已确认完全不透明（最小 alpha = 255），可直接当背景；`z_index=-10` 放在 `Backdrop` 下，避免与脚本绘制的鸡窝/栅栏抢层。
4. 项目使用 `canvas_items` 拉伸（1920×1080 → 1280×720），贴图按 1:1 放置，不要额外 `scale`。
5. 九宫格边距：面板 26px、按钮 20px（上下 16px）、科技边框 32px；`art_theme.tres` 已写好，可直接复用。
6. 中文显示：`default_font` 仍为 `NotoSansSC-Regular.otf`，PNG 内没有烘焙任何文字；文字描边统一 `outline_size=4`、颜色 `#0F0A14`。白天底图偏亮，建议 HUD 面板继续保持 0.92~0.96 的不透明度。
7. 白天版本不要开启 `premult_alpha`；若后续给角色补法线贴图，命名建议 `<name>_normal.png`，并在导入时把法线贴图的 `Compress` 设为 Lossless、关闭 sRGB。

---

## 5. UI Theme 令牌

`assets/ui/theme_tokens.json`（v2）关键字段：

- `activePreset`：`daylight`
- `palette`：ink / cream / gold / ember / spark / iron / `panel` / `panelBorder` / `button` / `buttonHover` / `text`
- `lighting`：`budget`（1 平行光 + 3 点光）、`keyDirection`、`keyColor`、`fillColor`、`rimColor`、`ambient`、`applyNormalsTo`
- `presets`：`daylight / dusk / night` 的 sky、grass、vignetteAlpha 与完整 UI 色板
- `radii`：面板 24 / 按钮 15 / 节点 26 / 卡片 12
- `typography`：display 42、title 26、body 20、caption 15；描边 4px

日间 UI 采用「暖木 + 奶油字」：面板 `#3A2A1C`、边框 `#C79A5B`、按钮 `#5A4026`、悬停 `#7C5A34`。这样现有 `UiKit.CREAM` 文字与代码里若干浅色按钮文字覆盖仍可读；若要改成浅色羊皮纸面板（深色文字），需要同步调整 `UiKit.gd` 的 `CREAM/MUTED` 与 HUD 中几处 `font_color` 覆盖，属于代码改动，未包含在本包内。

---

## 6. 核心音效清单

完整字段（时长、分层建议、音量、随机音高、目标路径）见 `assets/audio/sfx_manifest.json`。

| key | 触发 | 时长 | 听感 |
| --- | --- | --- | --- |
| `crack_1` | 砸蛋第 1 段 | 180ms | 木质「咔」+ 低频撞击 |
| `crack_2` | 砸蛋第 2 段 | 200ms | 同源升调 + 碎壳 |
| `crack_3` | 砸蛋第 3 段 | 320ms | 明亮碎壳 + 金色余韵 |
| `hatch` | 破壳 / 英雄登场 | 420ms | 上行琶音 + 羽毛扑扇 |
| `coin` | 掉落入袋 | 160ms | 短促金币叮声 |
| `craft` | 合成饲料 | 380ms | 气泡 + 上行三音 |
| `tech` | 科技点亮 | 520ms | 水晶共鸣 + 闪光 |
| `error` | 操作失败 / 耐久告警 | 220ms | 下行钝音 |
| `feed` | 投喂 | 260ms | 咯咯声 + 咀嚼 |
| `lay` | 下蛋 | 220ms | 短「咕」+ 蛋壳轻碰 |
| `click` | 按钮点击 | 90ms | 干脆 UI 点击 |
| `hit` | 近战命中 | 110ms | 钝击 + 碎裂 |
| `merge` | 升星 / 狂暴 | 480ms | 上行和声 + 火焰呼啸 |

BGM 建议（未产出音频）：战斗 60s / 104BPM 轻快民谣拨弦；科技树 45s / 84BPM 温暖合成器 + 竖琴。

---

## 7. 剩余缺口

1. 角色只有烘焙明暗，**尚未产出法线贴图**；P1 四盏灯接入时需要给母鸡 / 英雄 / 敌人 / Boss 补 `_normal`。
2. 母鸡只有 2 帧呼吸 / 眨眼；英雄、敌人各 1 帧，缺攻击、受击、死亡帧。
3. Boss 仅骨冠鸡王 1 种；`elite` 仍是普通敌人变色放大。
4. 裂纹按 3 级抽象，白蛋 3 下与巨蛋 8 下共用同一套三阶段。
5. 黄昏 / 月夜目前是生成预设（同名覆盖），没有额外的主题目录；需要同时保留两套底图时应改为双文件名方案。
6. 浅色羊皮纸 UI 需要同步改 `UiKit.gd` 与 HUD 文字色，本包未动代码。
7. 音效仍为程序合成，只有命名与听感清单，未提供 wav。
8. 科技节点图标接入需要调整卡片内文字起始 x（当前 16px 会与图标重叠）。

---

## 8. 重新生成

```bash
# 一次性安装栅格化依赖（仓库外，避免污染工程）
mkdir -p /tmp/svgtool && cd /tmp/svgtool
npm init -y && npm i @resvg/resvg-js

cd <repo>
ART_NODE_PATH=/tmp/svgtool/node_modules python3 tools/art/build.py
ART_NODE_PATH=/tmp/svgtool/node_modules python3 tools/art/build.py --preset dusk
# 仅生成 SVG：
python3 tools/art/build.py --svg-only
```

改色板：`tools/art/presets.py`（三套光照 / UI 预设）；改造型：`tools/art/gen_*.py`；所有尺寸与文件名固定，不需要碰游戏代码。

## 9. 变更记录

- **v2 生成动画包**：见第 10 节；新增 62 帧 SpriteFrames 动画、哥布林王 Boss、庭院底图与 key art，接入 `AnimatedSprite2D`。
- **v1.1**：庭院底图改为高调白天（明亮天空 / 草地 / 木台，压边暗角 + 局部投影）；UI 面板与按钮改为日间暖木配色；角色与蛋的底衬减弱、接地投影加深；新增 `presets.py` 与 `theme_tokens.json` v2（三预设 + 灯光预算）；资产数量、尺寸、命名不变。
- **v1.0**：首版 67 个 SVG + 67 个 PNG，暗色庭院 + 暖色蛋/金羽，替换映射与导入说明。

---

## 10. v2 生成式动画包（参考图对齐）

### 10.1 视觉目标与基线

- 参考图（仓库内，未引入外部素材）：
  - `design/Gemini_Generated_Image_c33b1e7f0f45a4d0.jpeg`（主风格锚点）
  - `design/开局白手起家.jpeg`（开局界面 / 鸡舍布局）
  - `design/首局结算与首次点亮科技树.jpeg`（结算与科技树 UI）
- 分支：`art/gen-sprites`。任务书要求基于 `balance/p0-v1.3`，但该分支未出现在 `git branch -r`，因此以同步到的 `origin/main`（`ac494d0`）为基线；平衡与战斗数值零改动。
- 风格：细线手绘、半写实 Q 版，石砌城堡庭院，自然土色（暖石、干草金、苔绿、砖红、深棕），暖夕阳，不用霓虹发光。

### 10.2 产物与命名

| 分类 | 数量 | 帧尺寸 | 路径 / 命名 |
| --- | --- | --- | --- |
| 母鸡 idle / lay / peck / hurt | 3 种 × 8 帧 = 24 | 256×256 | `assets/art/anim/hens/hen_<normal\|fire\|gold>_<idle\|lay\|peck\|hurt>_<0..n>.png` |
| 英雄 idle / attack / hurt | 3 种 × 4 帧 = 12 | 128×128 | `assets/art/anim/heroes/hero_<knight\|archer\|mage>_<action>_<0..n>.png` |
| 敌人 idle / attack / hurt | 3 种 × 4 帧 = 12 | 128×128 | `assets/art/anim/enemies/enemy_<skeleton\|goblin\|runner>_<action>_<0..n>.png` |
| Boss 哥布林王 | 8 | 256×256 | `assets/art/anim/enemies/boss_goblin_king_<idle\|walk\|attack\|hurt\|roar\|cast>_<0..n>.png` |
| 庭院底图 | 1 | 1920×1080 | `assets/art/courtyard/courtyard_bg_1920x1080.png` |
| 鸡窝木箱 | 1 | 256×256 源 | `assets/art/courtyard/nest_box.png` |
| key art | 1 | 1920×1080 | `assets/art/keyart/keyart_1920x1080.png` |

- 帧号从 0 开始；`<action>` 与 SpriteFrames 动画名一致。
- 母鸡画布 256、脚底基线 `y=241`；英雄 / 敌人 / Boss 脚底基线 `y=120 / 241`，与旧占位图完全一致，无需改场景坐标。
- 背景三处鸡窝按 `BattleScene` 槽位 `(254,322) / (254,542) / (254,762)` 烘焙，与 `CourtyardBackdrop.NEST_POSITIONS` 对齐。

### 10.3 生成与切图流程（可复用）

```bash
# 依赖：python3 + pillow + numpy
python3 tools/art/slice_sheet.py          # 按 manifest 切所有精灵大图
python3 tools/art/finalize_static.py      # 裁水印 + 输出 1920×1080 底图 / key art
python3 tools/art/compose_courtyard.py    # 合成三个鸡窝（必须在 finalize 之后）
```

- 原始大图：`art_src/generated/sheets/*.jpg`（品红 #FF00FF 底，4/5 列等分网格）。
- 切图配置：`art_src/generated/sheets/manifest.json`，记录网格、目标尺寸、基线、输出名；补帧只需改 manifest 后重跑。
- 预览：`art_src/generated/previews/preview_<sheet_id>.png`。
- 切图规则：按颜色距离抠品红 → 压制品红溢色与投影 → 只保留主剪影附近连通块（去掉水印 / 杂点）→ 按高度 / 宽度上限等比缩放 → 水平居中、脚底落在基线。
- 生成大图的右下角平台水印由 `finalize_static.py` 裁掉；key art 顶部的浅水印用中值滤波修补。

### 10.4 Godot 接入

- `ArtLibrary.HEN_ANIM_FRAMES / HERO_ANIM_FRAMES / ENEMY_ANIM_FRAMES / BOSS_ANIM_FRAMES` 集中登记帧；`hen_frames() / hero_frames() / enemy_frames()` 在运行时构建并缓存 `SpriteFrames`。
- `Hen`、`HeroUnit`、`EnemyUnit` 的贴图节点改为 `AnimatedSprite2D`，保留原 `offset` 与缩放；攻击 / 受击 / 下蛋 / 啄食动画设为不循环，`animation_finished` 后自动回 `idle`。
- `Boss`（`tier == "boss"`）统一使用哥布林王动画；`elite` 仍是普通敌人 1.22 倍变红。
- 导入设置：PNG 保持默认 `Compress Lossless`、`Filter Linear`、`Mipmaps Off`；这些是高清手绘帧，不要开 Nearest，也不要合图集后改偏移，否则锚点会漂移。

### 10.5 替换位置

| 场景 / 脚本 | 改动 |
| --- | --- |
| `scenes/entities/Hen.gd` | `_sprite_a/_sprite_b` → `_anim: AnimatedSprite2D`；投喂播 `peck`，下蛋播 `lay` |
| `scenes/entities/HeroUnit.gd` | `_sprite: AnimatedSprite2D`；攻击播 `attack`，受伤播 `hurt` |
| `scenes/entities/EnemyUnit.gd` | `_sprite: AnimatedSprite2D`；攻击播 `attack`，受伤播 `hurt`，Boss 移动播 `walk` |
| `resources/scripts/ArtLibrary.gd` | 新增动画帧表与 SpriteFrames 构建 / 缓存；移除旧单帧常量 |
| `scenes/battle/ArtLighting.gd` | 新底图自带阳光，日间加法光斑与点光能量下调，避免角色过曝 |
| `scenes/battle/CourtyardBackdrop.gd` | 未改；鸡窝槽位不变 |
| `tools/smoke_test.gd` | 新增 SpriteFrames / 动画播完回 idle / Boss 帧组断言 |

### 10.6 剩余缺口

1. 英雄 / 敌人 / Boss 只有 1 帧 idle，普通敌人没有 walk；死亡帧尚未产出。
2. 母鸡 `hurt`、`happy`、`alert` 帧已切出但暂未接入玩法。
3. 新角色帧没有法线贴图；现有 2D 灯光只做整体提亮。
4. 蛋、裂纹、掉落、饲料、科技图标仍是旧矢量包，尚未按参考图重绘。
5. key art 只作为交付物，未接入主菜单 / 商店素材位。
6. UI 仍是深木色主题，参考图的羊皮纸 / 木框 UI 尚未落地。
7. 无 wav / BGM；音效仍为程序合成。
