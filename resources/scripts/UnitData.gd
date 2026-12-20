class_name UnitData
extends Resource
# 英雄单位配置：骑士（前排）/ 弓手（远程）/ 火法（溅射）

@export var unit_id: String = ""
@export var display_name: String = ""
@export var kind: String = ""            # knight / archer / mage
@export var max_hp: float = 62.0
@export var attack: float = 9.0
@export var attack_interval: float = 0.85
@export var attack_range: float = 72.0
@export var move_speed: float = 132.0
@export var splash_radius: float = 0.0
@export var body_color: Color = Color(0.784, 0.827, 0.902)
@export var accent_color: Color = Color(0.376, 0.514, 0.769)
