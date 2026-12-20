# 《魔法鸡舍骑士团》矢量占位资产包 v1

分支：`art/vector-placeholders`（基于 `origin/main`，未改动 `main`，未修改任何玩法数值）

- SVG 源文件：`art_src/`（含 `.gdignore`，Godot 不会导入源目录）
- PNG 运行时贴图：`assets/art/`
- UI 令牌：`assets/ui/theme_tokens.json`
- 可选 Theme：`assets/ui/art_theme.tres`（不覆盖现有 `main_theme.tres`）
- 音效清单：`assets/audio/sfx_manifest.json`
- 生成脚本：`tools/art/`（`build.py` + `gen_*.py` + `rasterize.js`）

---

## 1. 风格规范

| 项目 | 规范 |
| --- | --- |
| 造型 | Q 版圆润，所有转角圆化，避免尖锐直角与细碎高光 |
| 描边 | 深棕 `#33200F`；128/256 画布 4px，96 画布 3.5px，64 画布 3px |
| 底衬 | 暖金径向发光（`#FFD98A` 系），不依赖 SVG filter，Godot 内表现一致 |
| 主色 | 奶油 `#F6EEDC`、金 `#F6C45B`、金亮 `#FFE49C`、深金 `#C88A2C` |
| 点缀 | 赤焰 `#EF5E3C`、雷光 `#8AC6F6`、秘银 `#BDC9DC`、草绿 `#83C46C`、紫 `#A97BE0` |
| 环境 | 夜空 `#0B0913`、草地 `#1B2621`、泥地 `#2B241B`、木 `#7A5130` |
| 高光 | 纯白 20~35% 不透明度，仅出现在左上受光面 |
| 阴影 | 黑色 18~26% 接地椭圆，不描边 |
| 可读性 | 主体占画布 70~80%，64px 缩略时仍保留一个主剪影 + 一个识别色 |

科技四分支色调与 `TechNodeButton.BRANCH_COLORS` 对齐：A 砸蛋橙、B 鸡舍金、C 炼金蓝、D 军团绿。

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

> 规格写的是 18 个科技图标；仓库当前实际有 19 个可购买节点 + 1 个根节点（共 20 个），本包按真实数据全部覆盖，无缺口。

蛋的 4 种形态与品质映射：`quality 0 → white`、`1 → gold`、`2 → rainbow`；`giant` 为巨蛋专用的大体型版本（代码中 `quality==2 && giant`）。

---

## 3. 替换映射（`_draw` → 贴图）

| 源占位绘制 | 位置 | 替换资产 | 建议接入 |
| --- | --- | --- | --- |
| 庭院天空 / 地面 / 栅栏 | `scenes/battle/CourtyardBackdrop.gd` `_draw_sky` `_draw_ground` `_draw_fence` | `courtyard_bg_1920x1080.png` | 在 `Backdrop` 下加 `Sprite2D`，`centered=false`、`position=Vector2.ZERO`、`z_index=-10`；保留 `_draw_nests` / `_draw_hatch_zone` / `_draw_labels`（扩建状态、虚线框、中文标签仍需动态绘制） |
| 母鸡 | `scenes/entities/Hen.gd` `_draw` | `hen_<skin>_<a\|b>.png` | 子 `Sprite2D`，居中，`offset=(14,-18)`；A/B 帧 0.45s 交替；`skin` 由 `data.hen_id` 决定 |
| 蛋体 | `scenes/entities/Egg.gd` `_draw` | `egg_<white\|gold\|rainbow\|giant>.png` | 子 `Sprite2D`，`scale=(1.15,1.15)`，`offset=Vector2.ZERO`；`giant` 用 1.5 倍 |
| 裂纹 | `scenes/entities/Egg.gd` `_draw_cracks` | `egg_crack_<1\|2\|3>.png` | 与蛋体同 transform 的叠加 `Sprite2D`；按 `current_hits/max_hits` 映射 1~3 级 |
| 英雄 | `scenes/entities/HeroUnit.gd` `_draw` | `hero_<kind>.png` | 子 `Sprite2D`，`offset=(6,-10)`；星级沿用现有 `size_scale` 缩放 + 头顶圆点 |
| 敌人 | `scenes/entities/EnemyUnit.gd` `_draw` | `enemy_<kind>.png` | 子 `Sprite2D`，`offset=(2,-8)`；`elite` 用 `modulate` 偏红 + 1.22 倍缩放 |
| Boss | `scenes/entities/EnemyUnit.gd` `_draw`（tier=boss） | `boss_bone_lord.png` | 子 `Sprite2D`，居中；与普通敌人共用节点，`tier=="boss"` 时切换纹理 |
| 掉落物 | `scenes/entities/LootOrb.gd` `_draw` | `drop_<material>.png` | 子 `Sprite2D`，居中，保留现有 20px 光晕（或删掉，图内已带底衬） |
| 材料槽 / 饲料卡 | `scenes/battle/BattleHUD.gd` 第 160 行 `letter`、第 483 行 `card` | `drop_*.png` / `feed_*.png` | 用 `TextureRect`（`expand_mode=IGNORE_SIZE`、`stretch_mode=KEEP_ASPECT_CENTERED`）替换“谷/焰/雷/铁”文字块 |
| 科技节点图标 | `scenes/tech_tree/TechNodeButton.gd` 卡片左侧 | `tech/tech_<node_id>.png` + `ui/frame_<state>.png` | 96×96 `TextureRect` 放在标题左侧（需要把标题 x 从 16 调到 92，属 UI 布局改动）；边框叠在图标上，或把 frame 设为 9-slice 卡片底 |
| 锤击特效 | `scenes/vfx/HammerHit.gd` | `ui/ui_icon_hammer.png` | 可选：把 `_draw` 的木锤换成旋转贴图 |
| UI 面板 / 按钮 | `assets/ui/main_theme.tres` | `ui/ui_panel_dark.png`、`ui/ui_button_*.png` | 用 `assets/ui/art_theme.tres`（可整包替换，也可只拷贝 `StyleBoxTexture`） |
| 音效 | `autoload/AudioManager.gd` | `assets/audio/sfx_manifest.json` | key 保持不变，替换 `_build_cache()` 内的合成音频为 `preload` 的 wav |

> 所有 PNG 均带透明通道；母鸡 / 英雄 / 敌人朝右或朝左已按现有逻辑固定，不需要代码里翻转。

---

## 4. Godot 导入注意事项

1. `art_src/` 内含 `.gdignore`：SVG 源文件不会进入导入队列，避免与 PNG 命名冲突；如需在编辑器内查看，临时删除该文件即可。
2. 导入参数（选中 PNG → Import）：

| 类别 | Filter | Mipmaps | Compress | Fix Alpha Border |
| --- | --- | --- | --- | --- |
| 庭院底图 | Linear | 关 | Lossless | 开 |
| 角色 / 蛋 / 掉落 / 饲料 | Linear | 关 | Lossless | 开 |
| 科技图标（会缩到 48px） | Linear | **开** | Lossless | 开 |
| UI 九宫格 | Linear | 关 | Lossless | 开 |

3. 项目使用 `canvas_items` 拉伸（1920×1080 → 1280×720），以上贴图按 1:1 放置即可，不要额外设置 `scale`。
4. 九宫格边距：面板 26px、按钮 20px（上下 16px）、科技边框 32px；Theme 已写好，直接复用 `art_theme.tres` 里的 `StyleBoxTexture` 即可。
5. 若启用 `art_theme.tres`，把 `project.godot` 的 `gui/theme/custom` 指向它即可整包换皮；`main_theme.tres` 保持不动，便于回滚。
6. 中文显示：Theme 的 `default_font` 仍使用 `NotoSansSC-Regular.otf`，PNG 内没有烘焙任何文字，`Label` / `draw_string` 的中文不受影响；文字描边统一 `outline_size=4`、颜色 `#0F0A14`。

---

## 5. UI Theme 令牌

见 `assets/ui/theme_tokens.json`：

- 圆角：面板 24 / 按钮 15 / 节点 26 / 卡片 12
- 字号：display 42、title 26、body 20、caption 15
- 描边：`#33200F`，128 用 4px、96 用 3.5px、64 用 3px
- 强调色、面板色、禁用色与现有 `UiKit.gd` 常量保持一致，方便代码与贴图混用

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

1. 母鸡只有呼吸 / 眨眼 2 帧，缺下蛋、啄食、受击动作。
2. 英雄 / 敌人各 1 帧，缺攻击、受击、死亡帧；3 星英雄共用同一张图（靠缩放与描边区分）。
3. Boss 仅骨冠鸡王 1 种；`elite` 是普通敌人的变色放大版。
4. 裂纹按 3 级抽象，白蛋 3 下 / 巨蛋 8 下共用同一套三阶段。
5. 庭院底图的闪烁星星、月亮辉光、刷怪脉冲、鸡窝、栅栏、虚线框仍由脚本绘制（有意保留状态表现）。
6. 音效仍为程序合成，只有命名与听感清单，未提供 wav。
7. 科技节点图标接入需要调整卡片内文字起始 x（当前 16px 处会与图标重叠）。

---

## 8. 重新生成

```bash
# 一次性安装栅格化依赖（仓库外，避免污染工程）
mkdir -p /tmp/svgtool && cd /tmp/svgtool
npm init -y && npm i @resvg/resvg-js

cd <repo>
ART_NODE_PATH=/tmp/svgtool/node_modules python3 tools/art/build.py
# 仅生成 SVG：
python3 tools/art/build.py --svg-only
```

脚本按 `gen_creatures.py` / `gen_items.py` / `gen_tech.py` / `gen_ui.py` / `gen_backdrop.py` 分模块，改色板只需改 `tools/art/style.py`，改数值不需要碰游戏代码。
