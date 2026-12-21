# magic-henhouse-heroes

《魔法鸡舍骑士团》(Magic Henhouse Heroes) — Godot 4.8 + GDScript 的 2D 短局增量游戏原型工程。

## 当前状态

核心闭环已完整可玩：母鸡下蛋 → 点击砸蛋 3 下破壳 → 英雄自动冲锋 → 怪物波次与掉落 → 两两合成饲料拖拽投喂 → 60 秒（点出沙漏后 90 秒）结算 → 金羽毛进节点科技树 → 开下一局。

Day 12 打磨（分支 `polish/day12`）：

- **Bug**：蛋槽 12 格满时不再复用已占用槽位（新蛋先排队，砸开空槽后补位）；`gold_plunder` 改用合法的 `level_values` 配置，不再引用不存在的 `feather_multiplier` 属性。
- **本地化**：`locale/en.po`（gettext）+ 全量 `tr()`，中文字符串作 msgid，英文作 msgstr；未匹配语言时回落中文。
- **设置**：静音开关 + 战斗倍速 1x / 2x / 3x（只作用于战斗，结算与科技树固定 1x）。

## 运行

用 Godot 4.8 编辑器打开本目录，或：

```bash
godot --path . --headless --quit    # 仅校验导入与脚本解析
godot --path .                      # 正常启动（主场景 BattleScene.tscn）
```

## 目录结构

```
project.godot              工程配置（1920x1080，canvas_items 拉伸，gl_compatibility）
autoload/                  EventBus / MetaProgress / InventoryManager / AudioManager
                           GameSettings（静音 + 倍速）/ PseudoLocale（伪本地化开关）
locale/                    翻译资源（en.po，gettext，msgid = 中文原文）
resources/scripts/         TechNodeData / HenData / UnitData / RecipeData / UiKit
resources/tech_nodes/      20 个科技节点 .tres
resources/recipes/         6 个合成配方 .tres
resources/hens/            3 种母鸡 .tres
resources/units/           3 种英雄 .tres
scenes/battle/             BattleScene / BattleHUD / 庭院背景
scenes/entities/           Hen / Egg / HeroUnit / EnemyUnit / LootOrb
scenes/tech_tree/          TechTreeScene / TechNodeButton
scenes/vfx/                溅射波 / 锤击 / 漂浮伤害数字
assets/ui/                 中文字体与主题（main_theme.tres）
tools/                     开发工具：smoke_test / locale_check / autopilot / gen_resources / stress_bench
docs/                      文档索引（README.md）与按主题分层的记录
docs/balance/              平衡定稿报告 / 最终验收表 / 版本演进 / v1.7 逐局明细
docs/art/                  矢量占位资产包说明 / 美术提示词工单（v1.0）
docs/perf/                 Day 11 压测报告（原始采样在 perf/day11/）
```

## 玩法闭环

母鸡下蛋 → 点击砸蛋（白蛋 3 下 / 金蛋 5 下 / 巨蛋 8 下，分阶段裂纹 + 升调连击音）→ 英雄破壳自动冲锋 → 怪物波次（普通 / 精英 / Boss）→ 掉落物飞回材料槽 → 材料两两合成饲料并拖拽投喂 → 60 秒（点出沙漏后 90 秒）结算 → 金羽毛进节点科技树 → 开下一局。

- **局内**：3 点鸡舍耐久，怪物冲进鸡舍扣 1 点并自毁，归零当帧结算且收益全额；击杀羽毛 1 / 3 / 8（普通 / 精英 / Boss）。
- **投喂**：4 种材料（黄金谷粒 / 赤焰晶 / 雷光尘 / 秘银屑）单个投喂给母鸡附加词条；6 个配方默认解锁，2 合 1 合成魔法饲料。
- **科技**：19 个可购买节点 + 1 个根节点，四分支 A 砸蛋 / B 鸡舍 / C 炼金 / D 军团，节点数据全部在 `resources/tech_nodes/*.tres`，改数值不用碰代码。
- **存档**：`user://magic_henhouse_save.json`，记录金羽毛、累计局数、击杀与各节点等级。

## 设置：静音 / 倍速

顶部栏右侧两个开关，状态存在 `user://settings.cfg`（`autoload/GameSettings.gd`）：

- **静音**：同时关闭程序化音效池与 Master 总线（后续接入 wav / BGM 也一并生效）。
- **倍速**：1x → 2x → 3x 循环，写 `Engine.time_scale`；`end_battle()` 与离开战斗场景时强制回到 1x，因此结算面板和科技树流程不受倍速影响。

## 本地化

- 所有玩家可见文本都走 `tr()`，msgid 直接用中文原文，`locale/en.po` 提供英文，缺失条目自动回落中文。
- 数据驱动文案（科技节点标题 / 描述、配方、母鸡名）在显示处 `tr()`，数值仍留在 `.tres`。
- 新增文案：先在代码里写 `tr("中文")`，再补 `locale/en.po` 里对应的 `msgid` / `msgstr`。

**伪本地化检查**（Godot 4.8 自带 `TranslationServer.pseudolocalize()`，文本按 1.4 倍膨胀 + 重音字符）：

```bash
# A. 自动检查：翻译覆盖率 + 逐控件量宽高，报出所有爆框
godot --headless --path . res://tools/LocaleCheck.tscn

# B. 肉眼确认：用伪本地化文本启动游戏，直接看界面有没有挤爆
godot --path . -- --pseudo
```

`LocaleCheck` 会实例化战斗场景（含结算面板）与科技树，逐个 `Label` / `Button` 比对伪本地化文本所需宽高，任何一项超出即返回非零退出码。

## 验证

```bash
# 逻辑自检（不依赖 UI）：配方、投喂、蛋规格、耐久攻破、羽毛倍率、磁铁时序、科技购买、存档往返、
# 蛋槽排队、stat_key 合法性、静音 / 倍速、翻译覆盖
godot --headless --path . res://tools/SmokeTest.tscn

# 自动打 4 局回归（喂鸡 → 砸蛋 → 战斗 → 合成 → 结算 → 科技树）
godot --headless --path . -- --reset-save --autoplay

# 本地化 / 伪本地化爆框检查
godot --headless --path . res://tools/LocaleCheck.tscn

# 只校验导入与脚本解析
godot --headless --path . --quit-after 3

# 200 单位同屏压测（帧时间 / FPS / 对象与内存分配，结果写到 perf/day11/）
GODOT_BIN=godot tools/run_stress_bench.sh
```

最近一次结果（Day 12，`polish/day12`）：SmokeTest 158 项全过；LocaleCheck PASS（翻译全覆盖、伪本地化无爆框）；autoplay 连续 4 局均打满 60 秒、无脚本报错。

## 占位美术说明

母鸡 / 蛋 / 英雄 / 敌人 / 庭院 / UI 图标均为 `_draw` 或 ColorRect / 矢量占位图形，音效由脚本实时合成（正弦波），可直接替换成贴图与音频资源。

## 已知缺口

- 法线贴图、Boss 哥布林王替换、攻击 / 受击 / 下蛋 / 啄食帧动画、wav 音效与 BGM、key art。
- 技术债：`Egg` 直接读 `MetaProgress`；无独立 `HammerSystem`；存档写入无 temp+rename；`ArtLibrary` 硬 preload；科技图标未配 mipmaps。
