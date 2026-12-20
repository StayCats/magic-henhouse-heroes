class_name CombatQuery
extends RefCounted
# 高频范围检测的零分配封装：PhysicsDirectSpaceState2D.intersect_shape_into
#
# 替换旧的「遍历 Array + 逐个 distance_to」写法：
# - 4.8 的 _into 版本把命中写进可复用的 PhysicsIntersectShapeResult2D，
#   不再每次查询都新建 Array/Dictionary；查询形状与参数对象也全程复用。
# - 每个调用方持有自己的实例（英雄 / 敌人 / 战斗主控），互不干扰，也不需要加锁。
#
# 注意：物理空间里的变换是按物理步同步的，查询坐标最多落后进程帧 1 个物理步
# （满速敌人 104px/s ≈ 1.7px）。所以所有调用点都用 QUERY_MARGIN 放大查询半径，
# 再用实时坐标做一次精确距离判定，结果与旧的线性遍历保持一致。

# 碰撞层：蛋沿用 Egg.tscn 既有的 layer 8；英雄 / 敌人在各自的 _ready 里设定
const LAYER_EGG := 1 << 3
const LAYER_HERO := 1 << 4
const LAYER_ENEMY := 1 << 5

# 查询半径余量：覆盖 1 个物理步的位移，避免边缘目标因坐标滞后被漏掉
const QUERY_MARGIN := 6.0

var _shape: CircleShape2D = CircleShape2D.new()
var _shape_params := PhysicsShapeQueryParameters2D.new()
var _shape_result := PhysicsIntersectShapeResult2D.new()


func _init(max_hits: int = 128) -> void:
	_shape.radius = 1.0
	_shape_params.shape = _shape
	_shape_params.collide_with_areas = true
	_shape_params.collide_with_bodies = false
	_shape_params.margin = 0.0
	_shape_result.max_intersections = maxi(1, max_hits)


# 查询用的物理空间：节点不在树里（自检 / 池化中）时返回 null，调用方直接跳过检测
static func space_of(node: Node2D) -> PhysicsDirectSpaceState2D:
	if node == null or not node.is_inside_tree():
		return null
	return node.get_world_2d().direct_space_state


# 圆形范围查询：返回命中条数，结果通过 collider(index) 读取（复用同一份结果对象）
func query_circle(space: PhysicsDirectSpaceState2D, center: Vector2, radius: float, mask: int) -> int:
	if space == null:
		return 0
	_shape.radius = radius
	_shape_params.transform = Transform2D(0.0, center)
	_shape_params.collision_mask = mask
	space.intersect_shape_into(_shape_params, _shape_result)
	return _shape_result.get_intersection_count()


func collider(index: int) -> Node2D:
	return _shape_result.get_collider(index) as Node2D
