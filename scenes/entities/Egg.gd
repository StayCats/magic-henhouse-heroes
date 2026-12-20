extends Area2D
# 多段敲击破壳 + 溅射核心逻辑
# 白蛋 3 下 / 金蛋 5 下 / 巨蛋·彩虹蛋 8 下

var max_hits: int = 3
var current_hits: int = 0
var quality: int = 0 # 0:白 1:金 2:彩虹/巨蛋
var spec: Dictionary = {}
var hit_radius: float = 64.0
var slot_index: int = -1

var _time: float = 0.0
var _wobble: float = 0.0
var _spawn_scale: float = 0.2
var _hatched: bool = false
var _rolling: bool = false


func setup(egg_spec: Dictionary, slot: int) -> void:
	spec = egg_spec.duplicate(true)
	quality = int(spec.get("quality", 0))
	max_hits = int(spec.get("max_hits", 3))
	current_hits = 0
	slot_index = slot
	var giant := bool(spec.get("giant", false))
	hit_radius = 64.0 * (1.4 if giant else 1.0)
	queue_redraw()


func roll_to(target: Vector2, duration: float = 0.42) -> void:
	_rolling = true
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position", target, duration)
	tween.tween_callback(func() -> void: _rolling = false)


func _process(delta: float) -> void:
	_time += delta
	_wobble = maxf(0.0, _wobble - delta * 3.4)
	_spawn_scale = minf(1.0, _spawn_scale + delta * 6.0)
	queue_redraw()


func take_hammer_hit(damage: int, is_splash: bool = false) -> void:
	if _hatched:
		return
	current_hits += damage
	_wobble = 1.0
	AudioManager.play_crack_sfx(current_hits)

	# 锤击溅射：仅玩家主动砸击时向周围蛋扩散冲击波
	if not is_splash:
		var radius := MetaProgress.get_stat("hammer_splash_radius")
		if radius > 0.0:
			EventBus.hammer_splash_triggered.emit(self, global_position, radius)
		EventBus.screen_shake_requested.emit(2.0)

	if current_hits >= max_hits:
		_hatch()
	else:
		queue_redraw()


func _hatch() -> void:
	if _hatched:
		return
	_hatched = true
	spec["position"] = global_position
	spec["quality"] = quality
	spec["max_hits"] = max_hits
	EventBus.egg_hatched.emit(spec)
	AudioManager.play_hatch()
	EventBus.screen_shake_requested.emit(5.0 if quality == 0 else 9.0)
	queue_free()


func contains_point(world_pos: Vector2) -> bool:
	return global_position.distance_to(world_pos) <= hit_radius


func _egg_color() -> Color:
	match quality:
		1:
			return Color(0.976, 0.808, 0.353)
		2:
			return Color(0.792, 0.647, 0.965)
		_:
			return Color(0.973, 0.949, 0.878)


func _draw() -> void:
	var giant := bool(spec.get("giant", false))
	var base_r := 50.0 if not giant else 70.0
	var radius := base_r * _spawn_scale
	var shake := sin(_time * 60.0) * _wobble * 3.0
	var rot := sin(_time * 34.0) * _wobble * 0.06
	var bob := sin(_time * 2.6 + float(slot_index)) * 2.0

	# 影子
	draw_set_transform(Vector2(2, base_r + 8), 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, base_r * 0.95, Color(0.0, 0.0, 0.0, 0.22))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var center := Vector2(shake, bob)
	draw_set_transform(center, rot, Vector2(1.0, 1.18))
	var body := _egg_color()
	draw_circle(Vector2.ZERO, radius, body)
	draw_circle(Vector2(-radius * 0.22, -radius * 0.26), radius * 0.5, body.lightened(0.16))
	# 高光
	draw_circle(Vector2(-radius * 0.34, -radius * 0.42), radius * 0.15, Color(1, 1, 1, 0.55))
	if quality == 1:
		draw_arc(Vector2.ZERO, radius * 0.86, 0.0, TAU, 32, Color(1.0, 0.93, 0.62, 0.9), 3.0)
	if quality == 2:
		draw_arc(Vector2.ZERO, radius * 0.9, 0.0, TAU, 32, Color(1.0, 0.86, 1.0, 0.9), 4.0)
		draw_arc(Vector2.ZERO, radius * 0.72, 0.0, TAU, 32, Color(0.72, 0.52, 1.0, 0.55), 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	_draw_cracks(center, radius, rot)

	# 剩余敲击次数：小圆点
	var stage := clampi(int(ceil(float(max_hits - current_hits))), 0, 8)
	var pips_total := mini(max_hits, 8)
	var start_x := -float(mini(pips_total, 8) - 1) * 7.0
	for i in pips_total:
		var filled := i < stage
		draw_circle(Vector2(start_x + float(i) * 14.0, base_r + 22.0), 4.0,
			Color(1.0, 0.85, 0.4, 0.95) if filled else Color(1, 1, 1, 0.18))

	if bool(spec.get("double_yolk", false)):
		draw_string(UiKit.FONT, Vector2(-30, -base_r - 24), "双黄", HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
			Color(1.0, 0.93, 0.55))
	if giant:
		draw_string(UiKit.FONT, Vector2(-38, -base_r - 22), "巨无霸", HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
			Color(0.9, 0.8, 1.0))


func _draw_cracks(center: Vector2, radius: float, rot: float) -> void:
	if current_hits <= 0:
		return
	var ratio := clampf(float(current_hits) / float(max_hits), 0.0, 1.0)
	var crack_color := Color(0.24, 0.18, 0.20, 0.9)
	if current_hits * 2 >= max_hits:
		crack_color = Color(1.0, 0.82, 0.36, 0.95)
	var patterns := [
		[Vector2(-0.1, -0.9), Vector2(0.15, -0.35), Vector2(-0.18, 0.1)],
		[Vector2(0.55, -0.75), Vector2(0.28, -0.28), Vector2(0.62, 0.12), Vector2(0.34, 0.55)],
		[Vector2(-0.72, -0.35), Vector2(-0.42, 0.02), Vector2(-0.62, 0.45)],
	]
	var stages := clampi(int(ceil(ratio * 3.0)), 1, 3)
	draw_set_transform(center, rot, Vector2(1.0, 1.18))
	for s in stages:
		var pattern: Array = patterns[s]
		var points := PackedVector2Array()
		for p in pattern:
			points.append(Vector2(p.x, p.y) * radius)
		draw_polyline(points, crack_color, 3.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
