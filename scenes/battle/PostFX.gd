extends CanvasLayer
# K1 后处理辉光链挂载点：全屏 ColorRect + canvas_item shader
# layer = 1：在默认世界画布之上、UI（layer = 2）之下，HUD 不会被辉光二次提亮

const SHADER: Shader = preload("res://assets/shaders/epic_postfx.gdshader")

var _rect: ColorRect
var _material: ShaderMaterial
var _enabled: bool = true

const DAYLIGHT := {
	"bright_threshold": 0.78, "glow_strength": 0.20, "blur_radius": 5.0,
	"vignette_strength": 0.22, "grain_strength": 0.010,
	"highlight_knee": 0.72, "highlight_shoulder": 1.9, "warmth": 0.055,
}
const DUSK := {
	"bright_threshold": 0.72, "glow_strength": 0.30, "blur_radius": 6.0,
	"vignette_strength": 0.30, "grain_strength": 0.014,
	"highlight_knee": 0.70, "highlight_shoulder": 2.1, "warmth": 0.10,
}


func _ready() -> void:
	layer = 1
	# headless 没有渲染后端：不创建任何 ShaderMaterial / 全屏节点，避免退出时 RID 泄漏
	if DisplayServer.get_name() == "headless":
		_enabled = false
		visible = false
		return
	_rect = ColorRect.new()
	_rect.name = "BloomRect"
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.color = Color.WHITE
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_rect.material = _material
	add_child(_rect)
	apply_mood("daylight")


func _exit_tree() -> void:
	# 释放 ShaderMaterial 对 shader 的引用，减少退出时的 RID 泄漏告警
	if _rect != null:
		_rect.material = null
	if _material != null:
		_material.shader = null
		_material = null


func apply_mood(mood: String) -> void:
	var preset: Dictionary = DUSK if mood == "dusk" else DAYLIGHT
	for key in preset.keys():
		set_param(key, preset[key])


func transition_to(mood: String, _duration: float = 1.0) -> void:
	apply_mood(mood)


func set_param(name: String, value: float) -> void:
	if _material != null:
		_material.set_shader_parameter(name, value)


func get_param(name: String) -> Variant:
	if _material == null:
		return DAYLIGHT.get(name)
	return _material.get_shader_parameter(name)


func set_enabled(value: bool) -> void:
	_enabled = value
	visible = value


func is_enabled() -> bool:
	return _enabled


func shader_ready() -> bool:
	return SHADER != null and not SHADER.code.is_empty()
