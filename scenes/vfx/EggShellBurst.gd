extends Node2D
# 蛋壳碎片粒子：破壳瞬间向四周弹射带重力与旋转的三角壳体（占位图形）

var duration: float = 0.72
var _elapsed: float = 0.0
var _shards: Array[Dictionary] = []


func setup(shell_color: Color, giant: bool = false) -> void:
	_shards.clear()
	var count := 16 if giant else 11
	var speed_scale := 1.3 if giant else 1.0
	for i in count:
		var angle := TAU * float(i) / float(count) + randf_range(-0.22, 0.22)
		var speed := randf_range(150.0, 290.0) * speed_scale
		_shards.append({
			"pos": Vector2(randf_range(-16, 16), randf_range(-16, 16)) * speed_scale,
			"vel": Vector2(cos(angle), sin(angle) * 0.82 - 0.45) * speed,
			"rot": randf_range(0.0, TAU),
			"spin": randf_range(-10.0, 10.0),
			"size": randf_range(6.0, 13.0) * (1.4 if giant else 1.0),
			"color": shell_color.lerp(Color(1, 1, 1, 1), randf_range(0.0, 0.35)),
		})
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= duration:
		queue_free()
		return
	for shard in _shards:
		shard["vel"] += Vector2(0, 760.0) * delta
		shard["pos"] += shard["vel"] * delta
		shard["rot"] += shard["spin"] * delta
	queue_redraw()


func _draw() -> void:
	var t := clampf(_elapsed / maxf(0.01, duration), 0.0, 1.0)
	var alpha := 1.0 - pow(t, 1.8)
	for shard in _shards:
		var pos: Vector2 = shard["pos"]
		var rot: float = shard["rot"]
		var size: float = shard["size"]
		var color: Color = shard["color"]
		color.a *= alpha
		draw_colored_polygon(PackedVector2Array([
			pos + Vector2(cos(rot), sin(rot)) * size,
			pos + Vector2(cos(rot + 2.4), sin(rot + 2.4)) * size * 0.8,
			pos + Vector2(cos(rot + 4.1), sin(rot + 4.1)) * size * 0.9,
		]), color)
