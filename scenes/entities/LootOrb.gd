extends Node2D
# 掉落物：怪物死亡后弹出，短暂停留后飞入底部材料槽
# 「自动磁铁」科技按等级提高拾取速度：Lv1 飞行 0.15 秒，Lv2 瞬时拾取

var material_id: String = "grain"
var target_position: Vector2 = Vector2.ZERO
var pickup_level: int = 0
var delay: float = 0.3
var flight_time: float = 0.4

var _elapsed: float = 0.0
var _fly_t: float = 0.0
var _start: Vector2 = Vector2.ZERO
var _flying: bool = false
var _hop: float = 0.0
var _spin: float = 0.0
var _collected: bool = false


func setup(id: String, target: Vector2, magnet_level: int = 0) -> void:
	material_id = id
	target_position = target
	pickup_level = magnet_level
	match pickup_level:
		0:
			delay = randf_range(0.22, 0.42)
			flight_time = 0.4
		1:
			delay = 0.04
			flight_time = 0.15
		_:
			delay = 0.0
			flight_time = 0.0
	_start = position
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	_spin += delta * 6.0
	if _elapsed < delay:
		_hop = sin(clampf(_elapsed / maxf(delay, 0.001), 0.0, 1.0) * PI) * 22.0
		queue_redraw()
		return
	if not _flying:
		_flying = true
		_hop = 0.0
		_start = position
	if flight_time <= 0.0:
		position = target_position
		queue_redraw()
		_collect()
		return
	_fly_t += delta
	var t := clampf(_fly_t / flight_time, 0.0, 1.0)
	position = _start.lerp(target_position, t * t)
	queue_redraw()
	if t >= 1.0:
		_collect()


func _collect() -> void:
	if _collected:
		return
	_collected = true
	InventoryManager.add_material(material_id, 1)
	AudioManager.play_coin()
	queue_free()


func _draw() -> void:
	if _collected:
		return
	var info: Dictionary = InventoryManager.MATERIAL_INFO.get(material_id, {})
	var color: Color = info.get("color", Color.WHITE)
	var short: String = String(info.get("short", "?"))
	var center := Vector2(0, -_hop)

	# 光晕
	draw_circle(center, 20.0, Color(color.r, color.g, color.b, 0.18))
	draw_circle(center, 13.0, color)
	draw_circle(center + Vector2(-3, -4), 5.0, color.lightened(0.35))
	draw_arc(center, 15.0, 0.0, TAU, 20, Color(1, 1, 1, 0.45), 1.5)
	draw_string(UiKit.FONT, center + Vector2(-6, 6), short, HORIZONTAL_ALIGNMENT_LEFT, -1, 14,
		Color(0.12, 0.09, 0.13))
