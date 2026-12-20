extends Node2D
# 冲击波 / 破壳 / 合星光环：一圈扩散的环形特效（占位版）

var max_radius: float = 100.0
var color: Color = Color(1.0, 0.8, 0.4, 0.9)
var duration: float = 0.36
var ring_width: float = 6.0
var filled: bool = false

var _elapsed: float = 0.0


func setup(radius: float, tint: Color, life: float = 0.36, is_filled: bool = false) -> void:
	max_radius = radius
	color = tint
	duration = life
	filled = is_filled
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := clampf(_elapsed / maxf(0.01, duration), 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - t, 3.0)
	var radius := max_radius * eased
	var alpha := (1.0 - t) * color.a
	if filled:
		draw_circle(Vector2.ZERO, radius, Color(color.r, color.g, color.b, alpha * 0.35))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(color.r, color.g, color.b, alpha), ring_width * (1.0 - t * 0.6), true)
	draw_arc(Vector2.ZERO, radius * 0.72, 0.0, TAU, 40, Color(1, 1, 1, alpha * 0.35), 2.0, true)
