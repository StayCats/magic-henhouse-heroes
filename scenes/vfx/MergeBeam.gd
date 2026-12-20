extends Node2D
# 合星光柱：三合一升星时从英雄脚下升起的一道金色光柱（占位图形）

var duration: float = 0.78
var color: Color = Color(1.0, 0.86, 0.4, 0.95)
var height: float = 420.0

var _elapsed: float = 0.0


func setup(beam_color: Color, beam_height: float = 420.0) -> void:
	color = beam_color
	height = beam_height
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := clampf(_elapsed / maxf(0.01, duration), 0.0, 1.0)
	var grow := sin(clampf(t * 1.8, 0.0, 1.0) * PI * 0.5)
	var alpha := (1.0 - pow(t, 2.4)) * color.a
	var width := 28.0 * (1.0 - t * 0.55)
	var beam_height := height * grow

	# 外层光锥
	draw_colored_polygon(PackedVector2Array([
		Vector2(-width, 0),
		Vector2(width, 0),
		Vector2(width * 0.32, -beam_height),
		Vector2(-width * 0.32, -beam_height),
	]), Color(color.r, color.g, color.b, alpha * 0.42))
	# 内层高光
	draw_rect(Rect2(-width * 0.22, -beam_height, width * 0.44, beam_height),
		Color(1, 1, 1, alpha * 0.34), true)
	# 底部光环
	draw_arc(Vector2.ZERO, 54.0 + 76.0 * t, 0.0, TAU, 40,
		Color(color.r, color.g, color.b, alpha), 5.0, true)
	draw_arc(Vector2.ZERO, 34.0 + 40.0 * t, 0.0, TAU, 32,
		Color(1, 1, 1, alpha * 0.35), 2.0, true)
