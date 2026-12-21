# magic-henhouse-heroes

《魔法鸡舍骑士团》(Magic Henhouse Heroes) — Godot 4.8 + GDScript 的 2D 短局增量游戏原型工程。

## 当前状态

骨架可启动：`main.tscn` 会显示引擎版本、运行帧数与一个 Ping 按钮，用于确认工程配置、主场景与脚本均正常加载。
核心循环（母鸡下蛋 → 手动砸蛋 3 下破壳 → 英雄冲锋 → 怪物掉落材料 → 两两合成饲料拖拽投喂 → 60~90 秒结算 → 科技树消费成长）尚未实现，按周次逐步补齐。

## 运行

用 Godot 4.8 编辑器打开本目录，或在命令行执行：

```bash
godot --path . --headless --quit   # 仅校验导入与脚本解析
godot --path .                     # 正常启动
```

## 目录

```
project.godot   工程配置（480x800 竖屏，gl_compatibility 渲染后端）
main.tscn       当前主场景（启动自检）
main.gd         启动自检脚本
```

---

# 原型现状（第一周核心闭环已实现）

> 上方「当前状态 / 运行 / 目录」为建仓时的骨架说明，保留原文备查。
> 下面的内容描述当前已经落地的完整可玩原型；`main.tscn`、`main.gd` 已由正式场景替换。

## 已实现的闭环

母鸡下蛋 → 点击砸蛋（白蛋 3 下 / 金蛋 5 下 / 巨蛋 8 下，分阶段裂纹 + 升调连击音）→ 英雄破壳自动冲锋 → 怪物波次（普通 / 精英 / Boss）→ 掉落物飞回材料槽 → 材料两两合成饲料并拖拽投喂 → 60 秒（点出沙漏后 90 秒）结算 → 金羽毛进节点科技树 → 开下一局。

- **局内**：3 点鸡舍耐久，怪物冲进鸡舍扣 1 点并自毁，归零当帧结算且收益全额；击杀羽毛 1 / 3 / 8（普通 / 精英 / Boss）。
- **投喂**：4 种材料（黄金谷粒 / 赤焰晶 / 雷光尘 / 秘银屑）单个投喂给母鸡附加词条；6 个配方默认解锁，2 合 1 合成魔法饲料。
- **科技**：19 个可购买节点 + 1 个根节点，四分支 A 砸蛋 / B 鸡舍 / C 炼金 / D 军团，节点数据全部在 `resources/tech_nodes/*.tres`，改数值不用碰代码。
- **存档**：`user://magic_henhouse_save.json`，记录金羽毛、累计局数、击杀与各节点等级。

## 目录结构

```
project.godot              工程配置（1920x1080，canvas_items 拉伸，gl_compatibility）
autoload/                  EventBus / MetaProgress / InventoryManager / AudioManager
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
tools/                     开发工具：smoke_test / autopilot / gen_resources / stress_bench
```

## 验证

```bash
# 逻辑自检（不依赖 UI）：配方、投喂、蛋规格、耐久攻破、羽毛倍率、磁铁时序、科技购买、存档往返
godot --headless --path . res://tools/SmokeTest.tscn

# 自动打 4 局回归（喂鸡 → 砸蛋 → 战斗 → 合成 → 结算 → 科技树）
godot --headless --path . -- --reset-save --autoplay

# 只校验导入与脚本解析
godot --headless --path . --quit-after 3

# 200 单位同屏压测（帧时间 / FPS / 对象与内存分配，结果写到 perf/day11/）
GODOT_BIN=godot tools/run_stress_bench.sh
```

最近一次结果：SmokeTest 71 项全过；autoplay 连续 4 局均打满 60 秒，无脚本报错。

## 占位美术说明

母鸡 / 蛋 / 英雄 / 敌人 / 庭院 / UI 图标均为 `_draw` 或 ColorRect 占位图形，音效由脚本实时合成（正弦波），可直接替换成贴图与音频资源。
