# 美术修复：落地、曝光与参考图对齐

分支：`art/grounding-fix`（已跟随 `origin/main` 快进到 `39a5f8f`，未修改玩法数值与战斗逻辑）

对比图都在 `docs/art/grounding_fix/`，`*_before.png` 为 `bf70a11` 实机截图，`*_after.png` 为修复后实机截图。

## 0. 第二轮：按 39a5f8f 的 10 张新参考图校正

`1fc7d8f` 把 `design/` 重组成编号参考图并加 `.gdignore`。当前实际存在：

| 文件 | 场景 |
| --- | --- |
| `1. 开局白手起家：1 只普通土鸡 + 手动 3 锤砸蛋.jpeg` | 战斗 / 开局 |
| `2. 首局结算与首次点亮科技树（同场景半透明叠加）.jpeg` | 结算 + 科技树 |
| `3. 扩建 2 号鸡窝（烈焰火鸡）+ 铁锤溅射震荡波初体验.jpeg` | 战斗 / 扩建 / 火鸡 |
| `4.解锁炼金合成锅-4 掉落物-2-合-1-定向喂鸡出双黄-巨蛋.jpeg` | 战斗 / 炼金合成 |
| `5. 满编 3 窝魔法鸡 + 悬浮自动敲蛋小木锤 + 自动磁铁吸掉落.jpeg` | 战斗 / 满编自动化 |
| `6. 狂暴辣椒丸投喂：鸡舍 100% 充能触发 Egg Fever 瞬间.jpeg` | 战斗 / 狂暴 |
| `7. 中后期爽感爆发：狂暴吐蛋 + 金锤一锤爆窝 + 3 合 1 传说骑士.jpeg` | 战斗 / 中后期 |
| `8. Boss 来袭前兆：右侧城门剧烈震裂冒火 + 全军列阵预警.jpeg` | Boss 预警 |
| `9. 第 5 波终极高潮：巨型哥布林王轰碎右侧大门烈焰冲锋.jpeg` | Boss 战 |
| `10. 击败 Boss 凯旋：破门余烟未散 + 王冠爆金羽毛喷泉与过关烟花.jpeg` | Boss 胜利 / 结算 |
| `Gemini_Generated_Image_c33b1e7f0f45a4d0.jpeg` | 主画风锚点 |
| `magichenhouse_godot_prototype_spec.md` | 原型规格（非参考图） |

新增/删除：

- 新增：3–10 共 8 张新场景参考图；`design/.gdignore`；`1`/`2` 由旧文件名重命名而来（内容未变）。
- 删除：`design/*.jpeg.import` 三个 Godot 导入缓存；旧路径 `开局白手起家.jpeg`、`首局结算与首次点亮科技树.jpeg` 因重命名不再存在。
- 没有删除任何参考图像素内容；本轮没有重新生成或恢复被删除的参考图。

第二轮改动与对比：

| 改动 | 做法 | 对比图 |
| --- | --- | --- |
| 角色占比 | 母鸡 `0.72→0.86`、offset `-38→-50`；英雄 `1.14→1.24`；敌人 `1.10 / 1.34 / 1.55`；接地阴影放大 | `final_compare_battle.png` |
| 构图 | 战斗场景加 `Camera2D`，`zoom=1.08`，鸡舍/鸡群/城门更近；HUD 拖拽坐标转为世界坐标 | `final_compare_battle.png` |
| 色调/曝光 | 底图亮度 `0.93→1.0`、饱和度 `1.12`、暖色混合 `6%`、对比 `1.06`；鸡窝箱降饱和 + 柔化 + 落地阴影 | `final_compare_battle.png` |
| UI | 顶/底栏改暖木色与金边，新增中央倒计时木牌；结算卡暖木 | `final_compare_settlement.png` |
| 科技树 | 木框羊皮纸保留；节点改为图标居中的徽章卡（164×138，根节点 220×196）；图标 64、根节点 112；默认聚焦根节点 `zoom=0.84`，可拖动/缩放 | `final_compare_tech.png` |

最终对比：`final_compare_battle.png`、`final_compare_tech.png`、`final_compare_settlement.png`。战斗/结算/科技树的单张实机图分别是 `final_battle.png`、`final_settlement.png`、`final_tech.png`。

## 1. 第一轮实机对比

| 画面 | 对比图 | 说明 |
| --- | --- | --- |
| 战斗 | `compare_battle.png` | 参考图 `design/1. 开局白手起家：1 只普通土鸡 + 手动 3 锤砸蛋.jpeg` / 修复前 / 修复后 |
| 主画风 | `compare_style_anchor.png` | 主参考图 `design/Gemini_Generated_Image_c33b1e7f0f45a4d0.jpeg` / 修复前 / 修复后 |
| 结算 | `compare_settlement.png` | 木框羊皮纸 UI 参考 / 修复前 / 修复后（参考图没有独立结算页，借科技树 UI 作材质对照） |
| 科技树 | `compare_tech.png` | 参考图 `design/2. 首局结算与首次点亮科技树（同场景半透明叠加）.jpeg` / 修复前 / 修复后 |

## 2. 逐项差异与修复

### 2.1 角色悬浮

| 修复前 | 修复后 | 对应图 |
| --- | --- | --- |
| 英雄/敌人脚底在节点 y 下方 53px，整排像悬空；Boss 更靠下 | 精灵 offset 改为脚底正好落在节点 y：普通 `-56`，Boss `-113` | `compare_battle.png` |
| 所有单位没有接地阴影，白底亮光一照就“飘” | 母鸡/英雄/敌人/Boss 在 `_draw()` 里增加椭圆接地阴影，画在精灵下层 | `battle_after.png` |
| 敌人随机 y（310~800），高纵深敌人站在旧底图的右侧矮墙上 | 底图改为右侧连续开放地面；敌人固定 6 条纵深线 `340/425/510/595/680/765`（±10 抖动） | `compare_battle.png` |
| 所有单位同一缩放，缺乏纵深 | `ArtLibrary.depth_scale(y)`：远端 0.90、近端 1.08，脚底 y 越大略大 | `battle_after.png` |
| 母鸡 0.8 缩放，脚底略高于草垫 | 母鸡改为 0.72，脚底约 +54，正好落在鸡窝草垫中心 | `battle_after.png` |
| “未扩建”木板与烘焙鸡窝错位 | 木板改为 `200×158`，直接盖住整个草窝箱 | `battle_after.png` |

### 2.2 过曝

| 修复前 | 修复后 | 对应图 |
| --- | --- | --- |
| 旧底图左侧有一大片白色阳光，石墙/旗帜细节丢失 | 新底图改为柔和漫射夕阳，无强光斑；输出时亮度 `0.93`、对比 `1.05` | `compare_battle.png` |
| 日间加法光斑 `glow_alpha=0.48`，点光 `rim=0.10→0.24`、`key=0.18` | 日间 `glow_alpha=0.22`，`key=0.10`、`fill=0.06`、`rim=0.06` | `compare_style_anchor.png` |
| 白色母鸡经常被点光打成纯白 | 降低点光后，羽毛阴影和描边都能看清 | `battle_after.png` |
| 结算遮罩偏紫黑，背景几乎全黑 | 遮罩改为暖棕 `Color(0.035,0.022,0.012,0.72)`，卡片提亮 | `compare_settlement.png` |

### 2.3 风格与构图

| 修复前 | 修复后 | 对应图 |
| --- | --- | --- |
| 旧底图右侧是矮墙/台阶，高纵深单位站到墙上 | 新底图只有远景城墙，右侧和下方是连续庭院地面 | `compare_battle.png` |
| 鸡舍被裁切，鸡窝浮在 coop 前 | 鸡舍保留在左侧，三个草窝箱按槽位烘焙在 coop 正面 | `battle_after.png` |
| 科技树近黑底、紫色节点、十字布局只显示一小段 | 改成木框羊皮纸底 + 暖木节点 + 放射状 19 节点布局，`_fit_all()` 一屏显示 | `compare_tech.png` |
| 科技树节点文字小、空区大 | 节点纵向压扁 0.69，整树居中，保留缩放/平移 | `tech_after.png` |
| 结算卡偏黑 | 卡片改暖棕木色，金色描边 | `compare_settlement.png` |

### 2.4 角色占比

- 母鸡：`0.8 → 0.72`，再乘纵深缩放（0.90~1.08），接近参考图里“母鸡略大于英雄、但不压满画面”的比例。
- 英雄/敌人：新增纵深缩放，远端略小、近端略大；不再出现同一尺寸贴在同一条线。
- Boss 仍为 256 画布，保持 2 倍体型。

## 3. 改动位置

| 文件 | 改动 |
| --- | --- |
| `scenes/entities/Hen.gd` | 0.86 缩放、offset `-50`、纵深缩放、脚底阴影、下蛋/啄食动画保持 |
| `scenes/entities/HeroUnit.gd` | 脚底 offset `-56`、基础缩放 `1.24`、纵深缩放、接地阴影、血条/星级/护盾位置随脚底上移 |
| `scenes/entities/EnemyUnit.gd` | 普通 `-56` / Boss `-113`、普通 1.10 / 精英 1.34 / Boss 1.55、纵深缩放、接地阴影、血条随脚底上移 |
| `scenes/battle/BattleScene.tscn` | 新增 `Camera2D`（`zoom=1.08`），拉近鸡舍/鸡群/城门 |
| `scenes/battle/BattleScene.gd` | 敌人固定 6 条纵深线 `ENEMY_LANES` |
| `scenes/battle/CourtyardBackdrop.gd` | “未扩建”木板改为覆盖整个草窝箱 |
| `scenes/battle/ArtLighting.gd` | 日间光斑/点光能量下调 |
| `scenes/battle/BattleHUD.gd` | 暖木顶/底栏、中央倒计时木牌、结算暖棕；拖拽屏幕坐标转世界坐标 |
| `scenes/tech_tree/TechTreeScene.gd` | 羊皮纸底图、暖木配色、徽章节点布局、默认聚焦根节点 `zoom=0.84`、可拖动/缩放 |
| `scenes/tech_tree/TechNodeButton.gd` | 图标居中徽章卡（164×138，根节点 220×196）、暖木三态配色 |
| `resources/tech_nodes/*.tres` | 19 个节点改为放射状 `grid_pos` |
| `tools/art/finalize_static.py` | 新增 v3 底图与羊皮纸输出、亮度/对比/饱和度/暖色混合、按任务裁切与水印修补 |
| `tools/art/compose_courtyard.py` | 按槽位合成三个鸡窝，并加柔化、降饱和与落地阴影 |
| `assets/art/courtyard/courtyard_bg_1920x1080.png` | 新开放庭院底图 |
| `assets/art/ui/tech_parchment_1920x1080.png` | 科技树羊皮纸底图 |
| `art_src/generated/background/courtyard_v3.jpg` | 新底图原始大图 |
| `art_src/generated/ui/tech_parchment.jpg` | 羊皮纸原始大图 |
| `design/` | 跟随 `39a5f8f` 使用编号参考图，未恢复已删除的 `.import` 缓存 |

## 4. 验收

- Godot 4.8 `--headless --path . --import`：通过。
- 实机启动：战斗、结算、科技树三页均正常显示，无脚本错误。
- `res://tools/SmokeTest.tscn`：**163 项检查，0 失败，PASS**。
- 未改数值平衡、战斗逻辑、鸡窝槽位与蛋/英雄生成规则。

## 5. 仍存在的缺口

1. `design/` 没有独立结算页参考，结算只对齐了木框/羊皮纸 UI 质感。
2. 科技树节点仍是 19 个小卡片，参考图只展示 7 个主节点；若要做成参考图那种大图标树，需要重新设计节点层级与图标尺寸。
3. 蛋、裂纹、掉落、饲料、科技图标仍是旧矢量包，尚未按新参考图重绘。
4. 角色没有法线贴图，2D 光只做整体提亮。
5. key art 未接入主菜单/商店；UI 主题还没有全面改成羊皮纸。
6. 无 wav/BGM。
