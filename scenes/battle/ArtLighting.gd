extends Node2D
# 美术侧辉光与光照（docs/art/v2_ART_PACK.md 1.1 / P1）
# - 1 盏平行光（太阳）+ 3 盏点光，共 4 盏；场景贴图 light_mask=0，只有角色吃光
# - 三层加法光斑：远景天光 / 中景鸡舍暖光 / 近景孵化区金光
# - 黄昏、月夜只切换参数预设，不替换任何资产文件

const PRESETS := {
	"daylight": {
		"key_color": Color(1.0, 0.95, 0.81),
		"key_energy": 0.10,
		"fill_color": Color(0.81, 0.9, 1.0),
		"fill_energy": 0.06,
		"rim_color": Color(1.0, 0.85, 0.54),
		"rim_energy": 0.06,
		"ambient": Color(1.0, 1.0, 1.0),
		"bg_tint": Color(1.0, 1.0, 1.0),
		# 新底图已经带柔和阳光，加法光斑只留极淡一层，避免角色/墙面过曝
		"glow_alpha": 0.10,
	},
	"dusk": {
		"key_color": Color(1.0, 0.69, 0.4),
		"key_energy": 0.30,
		"fill_color": Color(0.49, 0.53, 0.78),
		"fill_energy": 0.16,
		"rim_color": Color(1.0, 0.6, 0.35),
		"rim_energy": 0.18,
		"ambient": Color(1.0, 0.9, 0.82),
		"bg_tint": Color(1.0, 0.86, 0.76),
		"glow_alpha": 0.78,
	},
	"night": {
		"key_color": Color(0.62, 0.71, 0.91),
		"key_energy": 0.20,
		"fill_color": Color(0.36, 0.44, 0.66),
		"fill_energy": 0.16,
		"rim_color": Color(1.0, 0.83, 0.5),
		"rim_energy": 0.22,
		"ambient": Color(0.74, 0.8, 1.0),
		"bg_tint": Color(0.58, 0.64, 0.86),
		"glow_alpha": 0.9,
	},
}

var active_preset: String = "daylight"
var backdrop: CanvasItem

var _key_light: DirectionalLight2D
var _point_lights: Array[PointLight2D] = []
var _glows: Array[Sprite2D] = []
var _glow_base: Array[Vector2] = []
# 光斑基准色：每次应用预设都从基准重算，避免 alpha 被反复相乘
var _glow_base_color: Array[Color] = []
# 三层光斑的视差深度：远景更迟钝，近景更跟随
const GLOW_DEPTH: Array[float] = [0.28, 0.55, 0.82]
# Boss 段 dusk 平滑过渡
var _transition_from: Dictionary = {}
var _transition_to: String = ""
var _transition_t: float = 0.0
var _transition_duration: float = 0.0


func _ready() -> void:
	_build_glows()
	_build_lights()
	var requested := _requested_preset()
	apply_preset(requested)


func _requested_preset() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--art-preset="):
			var name := arg.substr("--art-preset=".length())
			if PRESETS.has(name):
				return name
	return "daylight"


func _radial_texture(size: int) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	gradient.add_point(0.55, Color(1, 1, 1, 0.45))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = size
	tex.height = size
	return tex


func _additive_material() -> CanvasItemMaterial:
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return mat


# 三层加法光斑：远天光 → 鸡舍暖光 → 孵化区金光
func _build_glows() -> void:
	var tex := _radial_texture(256)
	var configs := [
		{"name": "GlowFar", "pos": Vector2(1580, 210), "scale": 6.4, "color": Color(1.0, 0.95, 0.8, 0.07)},
		{"name": "GlowMid", "pos": Vector2(280, 540), "scale": 3.1, "color": Color(1.0, 0.84, 0.52, 0.14)},
		{"name": "GlowNear", "pos": Vector2(650, 520), "scale": 1.9, "color": Color(1.0, 0.9, 0.62, 0.16)},
	]
	for i in configs.size():
		var cfg: Dictionary = configs[i]
		var glow := Sprite2D.new()
		glow.name = String(cfg["name"])
		glow.texture = tex
		glow.material = _additive_material()
		glow.position = cfg["pos"]
		glow.scale = Vector2.ONE * float(cfg["scale"])
		glow.modulate = cfg["color"]
		glow.z_index = -8 + i
		glow.light_mask = 0
		add_child(glow)
		_glows.append(glow)
		_glow_base.append(cfg["pos"] as Vector2)
		_glow_base_color.append(cfg["color"] as Color)


# 灯光预算：1 平行光 + 3 点光，light_mask=1，仅角色（light_mask=1）受影响
func _build_lights() -> void:
	_key_light = DirectionalLight2D.new()
	_key_light.name = "SunKey"
	_key_light.color = Color(1.0, 0.95, 0.81)
	_key_light.energy = 0.3
	# 主光方向：右上 → 左下
	_key_light.rotation = Vector2(-0.45, -0.75).angle()
	_key_light.height = 1000.0
	_key_light.max_distance = 4000.0
	_key_light.shadow_enabled = false
	_key_light.light_mask = 1
	add_child(_key_light)

	var point_tex := _radial_texture(256)
	var points := [
		{"name": "HenhouseWarm", "pos": Vector2(280, 540), "scale": 3.4, "energy": 0.55},
		{"name": "HatchWarm", "pos": Vector2(650, 520), "scale": 2.4, "energy": 0.5},
		{"name": "SpawnFill", "pos": Vector2(1720, 540), "scale": 3.8, "energy": 0.35},
	]
	for cfg in points:
		var light := PointLight2D.new()
		light.name = String(cfg["name"])
		light.texture = point_tex
		light.position = cfg["pos"]
		light.texture_scale = float(cfg["scale"])
		light.energy = float(cfg["energy"])
		light.height = 600.0
		light.shadow_enabled = false
		light.light_mask = 1
		add_child(light)
		_point_lights.append(light)


func apply_preset(preset_name: String) -> bool:
	if not PRESETS.has(preset_name):
		return false
	active_preset = preset_name
	_transition_duration = 0.0
	var preset: Dictionary = PRESETS[preset_name]
	_apply_values(preset["key_color"], float(preset["key_energy"]), preset["fill_color"],
		float(preset["fill_energy"]), preset["rim_color"], float(preset["rim_energy"]),
		float(preset["glow_alpha"]), preset["bg_tint"])
	return true


# Boss 段切换用：在 duration 秒内把灯光 / 光斑 / 底图 tint 插值到目标预设
func transition_to(preset_name: String, duration: float = 0.8) -> void:
	if not PRESETS.has(preset_name):
		return
	if duration <= 0.01:
		apply_preset(preset_name)
		return
	_transition_from = _snapshot()
	_transition_to = preset_name
	_transition_t = 0.0
	_transition_duration = duration
	active_preset = preset_name


func _snapshot() -> Dictionary:
	var rim_color := Color.WHITE
	var rim_energy := 0.0
	if not _point_lights.is_empty():
		rim_color = _point_lights[0].color
		rim_energy = _point_lights[0].energy / 2.4
	var fill_color := Color.WHITE
	var fill_energy := 0.0
	if _point_lights.size() > 2:
		fill_color = _point_lights[2].color
		fill_energy = _point_lights[2].energy / 2.0
	var glow_alpha := 1.0
	if not _glows.is_empty() and not _glow_base_color.is_empty():
		glow_alpha = _glows[0].modulate.a / maxf(0.001, _glow_base_color[0].a)
	return {
		"key_color": _key_light.color if _key_light != null else Color.WHITE,
		"key_energy": _key_light.energy if _key_light != null else 0.0,
		"fill_color": fill_color, "fill_energy": fill_energy,
		"rim_color": rim_color, "rim_energy": rim_energy,
		"glow_alpha": glow_alpha,
		"bg_tint": backdrop.modulate if backdrop != null else Color.WHITE,
	}


func _apply_values(key_color: Color, key_energy: float, fill_color: Color, fill_energy: float,
		rim_color: Color, rim_energy: float, glow_alpha: float, bg_tint: Color) -> void:
	if _key_light != null:
		_key_light.color = key_color
		_key_light.energy = key_energy
	for i in _point_lights.size():
		var light := _point_lights[i]
		if i == 2:
			light.color = fill_color
			light.energy = fill_energy * 2.0
		else:
			light.color = rim_color
			light.energy = rim_energy * 2.4
	for i in _glows.size():
		var base_color: Color = _glow_base_color[i]
		_glows[i].modulate = Color(base_color.r, base_color.g, base_color.b,
			minf(1.0, base_color.a * glow_alpha))
	if backdrop != null:
		backdrop.modulate = bg_tint


func _process(delta: float) -> void:
	if _transition_duration <= 0.0:
		return
	_transition_t = minf(1.0, _transition_t + delta / _transition_duration)
	var target: Dictionary = PRESETS[_transition_to]
	var from: Dictionary = _transition_from
	var t := smoothstep(0.0, 1.0, _transition_t)
	_apply_values(
		(from["key_color"] as Color).lerp(target["key_color"] as Color, t),
		lerpf(float(from["key_energy"]), float(target["key_energy"]), t),
		(from["fill_color"] as Color).lerp(target["fill_color"] as Color, t),
		lerpf(float(from["fill_energy"]), float(target["fill_energy"]), t),
		(from["rim_color"] as Color).lerp(target["rim_color"] as Color, t),
		lerpf(float(from["rim_energy"]), float(target["rim_energy"]), t),
		lerpf(float(from["glow_alpha"]), float(target["glow_alpha"]), t),
		(from["bg_tint"] as Color).lerp(target["bg_tint"] as Color, t))
	if _transition_t >= 1.0:
		_transition_duration = 0.0
		apply_preset(_transition_to)


# 由 BattleScene 在子节点就绪后注入底图，只补 tint，不重复应用整套预设
func set_backdrop(node: CanvasItem) -> void:
	backdrop = node
	if backdrop != null and PRESETS.has(active_preset):
		backdrop.modulate = PRESETS[active_preset]["bg_tint"]


# 相机微视差：三层光斑按深度分摊位移与震屏
func apply_camera_shift(shift: Vector2) -> void:
	for i in _glows.size():
		_glows[i].position = _glow_base[i] + shift * GLOW_DEPTH[i]


func light_count() -> int:
	return 1 + _point_lights.size()


func glow_count() -> int:
	return _glows.size()
