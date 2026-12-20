class_name HenData
extends Resource
# 母鸡配置：普通土鸡 / 烈焰火鸡 / 黄金王冠鸡

@export var hen_id: String = ""
@export var display_name: String = ""
@export var body_color: Color = Color(1, 1, 1)
@export var accent_color: Color = Color(0.8, 0.3, 0.3)
@export var lay_satiety: float = 20.0          # 下一次下蛋需要的饱腹度
@export var max_satiety: float = 60.0      # v1.4：满腹 50 → 60，容纳金玉米 +30 的一次投喂
@export var base_lay_interval: float = 1.6     # 两次下蛋之间的冷却
@export var gold_egg_chance: float = 0.04      # 基础金蛋率
@export var default_unit_kind: String = "knight"
@export var requires_tech: String = ""         # 解锁该鸡种需要的属性键
@export var description: String = ""
