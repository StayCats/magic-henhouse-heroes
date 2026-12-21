extends Node2D
# 池化特效单元：JuiceKit 的 15 组特效共用同一种绘制载体
# 只负责单次播放与生命周期，回收由 JuiceKit 统一管理，避免战斗中出现实例化抖动

var effect_id: String = ""
var kind: String = "ring"
var duration: float = 0.4
var elapsed: float = 0.0
var color: Color = Color(1.0, 1.0, 1.0, 0.9)
var color2: Color = Color(1.0, 1.0, 1.0, 0.35)
var radius: float = 100.0
var ring_width: float = 5.0
var count: int = 10
var gravity: float = 720.0
var filled: bool = false
var direction: Vector2 = Vector2.RIGHT
var spread: float = TAU
var manager = null
var finished: bool = false

var _parts: Array[Dictionary] = []
var _sprite: Sprite2D
var _trail_alpha: float = 1.0
# 视觉专用随机源：绝不消耗游戏全局 RNG，避免特效数量改变战斗结果
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = int(get_instance_id())
	_sprite = Sprite2D.new()
	_sprite.centered = true
	_sprite.visible = false
	add_child(_sprite)


func setup(cfg: Dictionary, opts: Dictionary) -> void:
	kind = String(cfg.get("kind", "ring"))
	duration = maxf(0.02, float(opts.get("duration", cfg.get("life", 0.4))))
	elapsed = 0.0
	finished = false
	color = opts.get("color", cfg.get("color", Color(1.0, 1.0, 1.0, 0.9)))
	color2 = opts.get("color2", cfg.get("color2", color))
	radius = float(opts.get("radius", cfg.get("radius", 100.0)))
	ring_width = float(cfg.get("ring_width", 5.0))
	count = int(opts.get("count", cfg.get("count", 10)))
	gravity = float(cfg.get("gravity", 720.0))
	filled = bool(opts.get("filled", cfg.get("filled", false)))
	direction = Vector2(opts.get("dir", cfg.get("dir", Vector2.RIGHT)))
	spread = float(cfg.get("spread", TAU))
	_trail_alpha = float(opts.get("alpha", cfg.get("alpha", 1.0)))

	# 加法混合只给光效；碎片与拖影保持普通混合，避免整屏被提亮
	if kind in ["ring", "spark", "burst", "flash", "beam"]:
		if material == null:
			var mat := CanvasItemMaterial.new()
			mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			material = mat
	else:
		material = null

	_parts.clear()
	match kind:
		"burst", "shards":
			var speed_scale := clampf(radius / 140.0, 0.5, 2.2)
			for i in count:
				var angle := TAU * float(i) / float(maxi(1, count)) + rng.randf_range(-0.28, 0.28)
				var speed := rng.randf_range(150.0, 330.0) * speed_scale
				_parts.append({
					"pos": Vector2(rng.randf_range(-12.0, 12.0), rng.randf_range(-12.0, 12.0)),
					"vel": Vector2(cos(angle), sin(angle) * 0.82 - 0.34) * speed,
					"rot": rng.randf_range(0.0, TAU),
					"spin": rng.randf_range(-9.0, 9.0),
					"size": rng.randf_range(4.0, 11.0) * (1.6 if radius > 180.0 else 1.0),
					"tint": color.lerp(color2, rng.randf_range(0.0, 0.75)),
				})
		"spark":
			var base_angle := direction.angle()
			for i in count:
				var angle := base_angle + rng.randf_range(-spread * 0.5, spread * 0.5)
				_parts.append({
					"pos": Vector2.ZERO,
					"vel": Vector2(cos(angle), sin(angle)) * rng.randf_range(190.0, 420.0),
					"size": rng.randf_range(1.6, 3.4),
					"tint": color.lerp(color2, rng.randf_range(0.0, 0.6)),
				})

	if kind == "trail":
		_sprite.texture = opts.get("texture", null)
		_sprite.flip_h = bool(opts.get("flip_h", false))
		_sprite.flip_v = bool(opts.get("flip_v", false))
		_sprite.offset = opts.get("offset", Vector2.ZERO)
		_sprite.rotation = float(opts.get("rotation", 0.0))
		_sprite.scale = opts.get("scale", Vector2.ONE)
		_sprite.modulate = Color(color.r, color.g, color.b, _trail_alpha)
		_sprite.visible = _sprite.texture != null
	elif _sprite != null:
		_sprite.visible = false

	visible = true
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	var started := Time.get_ticks_usec()
	elapsed += delta
	if elapsed >= duration:
		finished = true
		visible = false
		set_process(false)
		if _sprite != null:
			_sprite.visible = false
		if manager != null and is_instance_valid(manager):
			manager.request_recycle(self)
			manager.add_fx_usec(Time.get_ticks_usec() - started)
		return

	if kind == "burst" or kind == "shards" or kind == "spark":
		for part in _parts:
			part["vel"] += Vector2(0.0, gravity * delta)
			part["pos"] += part["vel"] * delta
			if part.has("rot"):
				part["rot"] = float(part["rot"]) + float(part.get("spin", 0.0)) * delta
	if kind == "trail" and _sprite != null:
		var t := clampf(elapsed / duration, 0.0, 1.0)
		_sprite.modulate.a = (1.0 - t) * _trail_alpha
	queue_redraw()
	if manager != null and is_instance_valid(manager):
		manager.add_fx_usec(Time.get_ticks_usec() - started)


func _draw() -> void:
	if kind == "trail":
		return
	var t := clampf(elapsed / duration, 0.0, 1.0)
	var alpha := 1.0 - t
	match kind:
		"ring":
			_draw_ring(t, alpha)
		"burst":
			_draw_burst(t, alpha)
		"spark":
			_draw_spark(t, alpha)
		"shards":
			_draw_shards(t, alpha)
		"beam":
			_draw_beam(t, alpha)
		"flash":
			_draw_flash(t, alpha)


func _draw_ring(t: float, alpha: float) -> void:
	var eased := 1.0 - pow(1.0 - t, 3.0)
	var r := radius * eased
	if filled:
		draw_circle(Vector2.ZERO, r, Color(color.r, color.g, color.b, alpha * 0.30))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48,
		Color(color.r, color.g, color.b, alpha * color.a), ring_width * (1.0 - t * 0.55), true)
	draw_arc(Vector2.ZERO, r * 0.7, 0.0, TAU, 40,
		Color(1, 1, 1, alpha * 0.30), 2.0, true)
	if filled:
		for i in 10:
			var angle := TAU * float(i) / 10.0 + 0.18
			var dir := Vector2(cos(angle), sin(angle))
			draw_line(dir * r * 0.58, dir * r * 0.96,
				Color(color.r, color.g, color.b, alpha * 0.42), 2.0)


func _draw_burst(t: float, alpha: float) -> void:
	var eased := 1.0 - pow(1.0 - t, 2.2)
	draw_arc(Vector2.ZERO, radius * eased, 0.0, TAU, 44,
		Color(color.r, color.g, color.b, alpha * 0.55), 3.0, true)
	for part in _parts:
		var pos: Vector2 = part["pos"]
		var tint: Color = part["tint"]
		var size: float = float(part["size"]) * (1.0 - t * 0.45)
		var vel: Vector2 = part["vel"]
		draw_line(pos, pos - vel * 0.035, Color(tint.r, tint.g, tint.b, alpha * 0.75), size)
		draw_circle(pos, size * 0.55, Color(tint.r, tint.g, tint.b, alpha))


func _draw_spark(t: float, alpha: float) -> void:
	for part in _parts:
		var pos: Vector2 = part["pos"]
		var vel: Vector2 = part["vel"]
		var tint: Color = part["tint"]
		draw_line(pos, pos - vel * 0.045, Color(tint.r, tint.g, tint.b, alpha), float(part["size"]))
		draw_circle(pos, float(part["size"]) * 0.8, Color(1, 1, 1, alpha * 0.55))


func _draw_shards(t: float, alpha: float) -> void:
	for part in _parts:
		var pos: Vector2 = part["pos"]
		var rot: float = part["rot"]
		var size: float = float(part["size"])
		var tint: Color = part["tint"]
		tint.a *= alpha
		draw_colored_polygon(PackedVector2Array([
			pos + Vector2(cos(rot), sin(rot)) * size,
			pos + Vector2(cos(rot + 2.4), sin(rot + 2.4)) * size * 0.8,
			pos + Vector2(cos(rot + 4.1), sin(rot + 4.1)) * size * 0.9,
		]), tint)


func _draw_beam(t: float, alpha: float) -> void:
	var width := radius * 0.11 * (1.0 - t * 0.35)
	var height := radius
	var top := -height
	var bottom := height * 0.18
	var a := alpha * color.a
	draw_polygon(PackedVector2Array([
		Vector2(-width, top), Vector2(width, top), Vector2(width * 0.55, bottom), Vector2(-width * 0.55, bottom),
	]), PackedColorArray([
		Color(color.r, color.g, color.b, a * 0.05), Color(color.r, color.g, color.b, a * 0.05),
		Color(color.r, color.g, color.b, a * 0.42), Color(color.r, color.g, color.b, a * 0.42),
	]))
	draw_line(Vector2(0, top), Vector2(0, bottom), Color(1, 1, 1, a * 0.55), 3.0)


func _draw_flash(t: float, alpha: float) -> void:
	# 局部白闪：只在半径内叠加，不会洗白整屏
	var eased := 1.0 - pow(1.0 - t, 2.0)
	for i in 4:
		var r := radius * (0.16 + 0.19 * float(i)) * (0.75 + 0.25 * eased)
		var a := alpha * (0.20 - 0.035 * float(i)) * color.a
		draw_circle(Vector2.ZERO, r, Color(1, 1, 1, a))
