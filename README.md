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
