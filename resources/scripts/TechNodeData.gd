class_name TechNodeData
extends Resource
# 科技树数据驱动：节点全部由 .tres 描述，策划改数值 / 位置无需碰代码

@export var node_id: String = ""
@export var title: String = ""
@export var description: String = ""
@export var icon: Texture2D
@export var max_level: int = 3
@export var base_cost: int = 15
@export var cost_multiplier: float = 1.8
@export var prerequisite_ids: Array[String] = []
@export var stat_key: String = ""
@export var value_per_level: float = 0.0
@export var grid_pos: Vector2 = Vector2.ZERO
# 所属分支（a_hammer / b_henhouse / c_alchemy / d_legion / root），仅用于 UI 配色
@export var branch: String = ""
