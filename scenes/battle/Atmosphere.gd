extends Node2D
# K2 大气叠层：光带 / 光池 / 薄雾 / 浮尘 / 地面反射
# 全部走 canvas_item 绘制与加法混合，GL 与 Web 后端一致；不参与任何碰撞与判定

const GLOW_DEPTH := {"shaft": 0.22, "pool": 0.55, "mist": 0.38, "reflect": 0.62, "dust": 0.75}

var _shafts: Array[Sprite2D] = []
var _shaft_base: Array[Vector3] = []
var _shaft_pos: Array[Vector2] = []
var _pools: Array[Sprite2D] = []
var _pool_base: Array[Vector2] = []
var _mist: Array[Sprite2D] = []
var _mist_base: Array[Vector2] = []
var _reflects: Array[Sprite2D] = []
var _reflect_base: Array[Vector2] = []
var _dust: Array[Dictionary] = []
var _time: float = 0.0
var _shift: Vector2 = Vector2.ZERO
var _mood: String = "daylight"
var _mood_target: String = "daylight"
var _mood_mix: float = 1.0
var _mood_from: Dictionary = {}

const MOODS := {
	"daylight": {
		"shaft": Color(1.0, 0.95, 0.78, 0.075), "pool": Color(1.0, 0.86, 0.52, 0.10),
		"mist": Color(1.0, 0.97, 0.9, 0.045), "reflect": Color(1.0, 0.86, 0.58, 0.075),
		"dust": Color(1.0, 0.96, 0.82, 0.55),
	},
	"dusk": {
		"shaft": Color(1.0, 0.72, 0.45, 0.10), "pool": Color(1.0, 0.62, 0.34, 0.13),
		"mist": Color(0.86, 0.78, 0.9, 0.06), "reflect": Color(1.0, 0.64, 0.38, 0.10),
		"dust": Color(1.0, 0.8, 0.62, 0.6),
	},
}

var _current: Dictionary = MOODS["daylight"]
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 20261222
	material = _additive_material()
	_build_reflections()
	_build_pools()
	_build_mist()
	_build_shafts()
	_init_dust()
	_current = MOODS["daylight"].duplicate()


func _radial_texture(size: int = 128) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	gradient.add_point(0.55, Color(1, 1, 1, 0.42))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = size
	tex.height = size
	return tex


func _linear_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 0.9))
	gradient.set_color(1, Color(1, 1, 1, 0.0))
	gradient.add_point(0.45, Color(1, 1, 1, 0.34))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_LINEAR
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	tex.width = 96
	tex.height = 512
	return tex


func _additive_material() -> CanvasItemMaterial:
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return mat


# 地面反射：铺在光池下方，横向拉长、纵向压扁，亮度随地面纵深变化
func _build_reflections() -> void:
	var tex := _radial_texture(128)
	var spots := [
		Vector2(310, 610), Vector2(660, 640), Vector2(1180, 700), Vector2(1660, 760),
	]
	for i in spots.size():
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.material = _additive_material()
		sprite.position = spots[i]
		var depth := ArtLibrary.depth_scale(spots[i].y)
		sprite.scale = Vector2(2.5, 0.62) * depth
		sprite.modulate = Color(1.0, 0.86, 0.58, 0.075)
		sprite.z_index = -2
		add_child(sprite)
		_reflects.append(sprite)
		_reflect_base.append(spots[i])


func _build_pools() -> void:
	var tex := _radial_texture(192)
	var spots := [
		Vector2(300, 560), Vector2(650, 610), Vector2(1160, 650), Vector2(1640, 730),
	]
	for i in spots.size():
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.material = _additive_material()
		sprite.position = spots[i]
		var depth := ArtLibrary.depth_scale(spots[i].y)
		sprite.scale = Vector2(2.1, 0.72) * depth
		sprite.modulate = Color(1.0, 0.86, 0.52, 0.10)
		sprite.z_index = 0
		add_child(sprite)
		_pools.append(sprite)
		_pool_base.append(spots[i])


# 薄雾：贴地横向长条，缓慢漂移；用普通混合避免把地面抬亮
func _build_mist() -> void:
	var tex := _radial_texture(128)
	var spots := [
		Vector2(420, 700), Vector2(980, 750), Vector2(1480, 790),
	]
	for i in spots.size():
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.position = spots[i]
		sprite.scale = Vector2(4.6 + float(i) * 0.6, 0.58)
		sprite.modulate = Color(1.0, 0.97, 0.9, 0.045)
		sprite.z_index = 1
		add_child(sprite)
		_mist.append(sprite)
		_mist_base.append(spots[i])


# 光带：从右上方太阳方向斜切的体积光，缓慢呼吸
func _build_shafts() -> void:
	var tex := _linear_texture()
	var configs := [
		{"pos": Vector2(1510, 190), "rot": -0.62, "scale": Vector2(2.2, 2.5), "alpha": 1.0},
		{"pos": Vector2(1680, 210), "rot": -0.48, "scale": Vector2(1.5, 3.1), "alpha": 0.8},
		{"pos": Vector2(1320, 240), "rot": -0.78, "scale": Vector2(1.2, 2.2), "alpha": 0.65},
		{"pos": Vector2(1840, 280), "rot": -0.36, "scale": Vector2(1.0, 2.8), "alpha": 0.55},
	]
	for cfg in configs:
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.material = _additive_material()
		sprite.position = cfg["pos"]
		sprite.rotation = float(cfg["rot"])
		sprite.scale = cfg["scale"]
		sprite.modulate = Color(1.0, 0.95, 0.78, 0.075 * float(cfg["alpha"]))
		sprite.z_index = -1
		add_child(sprite)
		_shafts.append(sprite)
		_shaft_base.append(Vector3(float(cfg["rot"]), float(cfg["alpha"]), float(cfg["scale"].y)))
		_shaft_pos.append(cfg["pos"] as Vector2)


func _init_dust() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261222
	for i in 42:
		_dust.append({
			"pos": Vector2(rng.randf_range(60.0, 1860.0), rng.randf_range(220.0, 840.0)),
			"speed": rng.randf_range(6.0, 20.0),
			"phase": rng.randf_range(0.0, TAU),
			"size": rng.randf_range(1.2, 3.2),
			"depth": rng.randf_range(0.35, 1.0),
			"wobble": rng.randf_range(8.0, 30.0),
		})


func _process(delta: float) -> void:
	_time += delta
	# 薄雾横向漂移 + 光带呼吸
	for i in _mist.size():
		var drift := sin(_time * 0.12 + float(i) * 1.7) * 46.0
		_mist[i].position = _mist_base[i] + Vector2(drift, 0) + _shift * GLOW_DEPTH["mist"]
		_mist[i].modulate.a = _current["mist"].a * (0.75 + 0.25 * sin(_time * 0.35 + float(i)))
	for i in _shafts.size():
		var base: Vector3 = _shaft_base[i]
		_shafts[i].rotation = base.x + sin(_time * 0.18 + float(i) * 1.3) * 0.02
		_shafts[i].modulate.a = _current["shaft"].a * base.y * (0.82 + 0.18 * sin(_time * 0.42 + float(i)))
		_shafts[i].position = _shaft_pos[i] + _shift * GLOW_DEPTH["shaft"]
	for i in _pools.size():
		_pools[i].position = _pool_base[i] + _shift * GLOW_DEPTH["pool"]
		_pools[i].modulate = _current["pool"]
		_pools[i].modulate.a = _current["pool"].a * (0.88 + 0.12 * sin(_time * 0.55 + float(i) * 0.9))
	for i in _reflects.size():
		_reflects[i].position = _reflect_base[i] + _shift * GLOW_DEPTH["reflect"]
		_reflects[i].modulate = _current["reflect"]
		_reflects[i].modulate.a = _current["reflect"].a * (0.7 + 0.3 * absf(sin(_time * 0.8 + float(i) * 1.4)))
	for mote in _dust:
		var pos: Vector2 = mote["pos"]
		pos.y -= float(mote["speed"]) * delta
		pos.x += sin(_time * 0.6 + float(mote["phase"])) * float(mote["wobble"]) * delta
		if pos.y < 200.0:
			pos.y = 850.0
			pos.x = _rng.randf_range(60.0, 1860.0)
		mote["pos"] = pos
	queue_redraw()
	# 情绪切换用 1.2 秒插值，避免 Boss 段硬切
	if _mood_mix < 1.0:
		_mood_mix = minf(1.0, _mood_mix + delta / 1.2)
		var target: Dictionary = MOODS.get(_mood_target, MOODS["daylight"])
		for key in target.keys():
			var from: Color = _mood_from.get(key, target[key])
			_current[key] = from.lerp(target[key], _mood_mix)


func _draw() -> void:
	var dust_color: Color = _current.get("dust", Color(1, 0.96, 0.82, 0.55))
	for mote in _dust:
		var pos: Vector2 = mote["pos"]
		pos += _shift * GLOW_DEPTH["dust"] * float(mote["depth"])
		var alpha: float = dust_color.a * (0.35 + 0.65 * absf(sin(_time * 1.2 + float(mote["phase"]))))
		alpha *= float(mote["depth"])
		draw_circle(pos, float(mote["size"]), Color(dust_color.r, dust_color.g, dust_color.b, alpha * 0.45))
		draw_circle(pos, float(mote["size"]) * 0.45, Color(1, 1, 1, alpha * 0.35))


func set_mood(mood: String) -> void:
	if not MOODS.has(mood):
		return
	_mood_from = _current.duplicate()
	_mood_target = mood
	_mood = mood
	_mood_mix = 0.0


func transition_to(mood: String, _duration: float = 1.2) -> void:
	set_mood(mood)


func apply_camera_shift(shift: Vector2) -> void:
	_shift = shift


func layer_count() -> int:
	return _shafts.size() + _pools.size() + _mist.size() + _reflects.size() + (1 if not _dust.is_empty() else 0)


func mood() -> String:
	return _mood
