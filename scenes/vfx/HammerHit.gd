extends Node2D
# 砸蛋锤击：一把木锤快速砸下 + 火星，制造「咔」的手感

var duration: float = 0.22
var swing_from: float = -1.25
var swing_to: float = 0.35
var _elapsed: float = 0.0


func setup(flip: bool = false) -> void:
	scale.x = -1.0 if flip else 1.0
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := clampf(_elapsed / maxf(0.01, duration), 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - t, 2.0)
	var angle := lerpf(swing_from, swing_to, eased)
	var alpha := 1.0 - maxf(0.0, (t - 0.55) / 0.45)
	draw_set_transform(Vector2(-8, -22), angle, Vector2(1, 1))
	draw_line(Vector2(0, 0), Vector2(0, 46), Color(0.62, 0.42, 0.24, alpha), 7.0)
	draw_rect(Rect2(-16, -16, 32, 26), Color(0.78, 0.62, 0.42, alpha), true)
	draw_rect(Rect2(-16, -16, 32, 8), Color(0.94, 0.82, 0.55, alpha), true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 击中火星
	var spark_t := clampf((t - 0.35) / 0.65, 0.0, 1.0)
	if spark_t > 0.0:
		for i in 6:
			var a := TAU * float(i) / 6.0 + 0.4
			var len := 34.0 * spark_t
			draw_line(Vector2(14, 26) + Vector2(cos(a), sin(a)) * 8.0,
				Vector2(14, 26) + Vector2(cos(a), sin(a)) * (8.0 + len),
				Color(1.0, 0.86, 0.45, 1.0 - spark_t), 3.0)
