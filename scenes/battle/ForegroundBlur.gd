extends Node2D
# 预模糊前景层：复用庭院底图底部一条，经 foreground_blur 着色器模糊 + 渐隐
# 视差深度最高（×1.6），只做景深氛围，不参与遮挡判定

const BLUR_SHADER: Shader = preload("res://assets/shaders/foreground_blur.gdshader")

var _sprite: Sprite2D
var _material: ShaderMaterial


func _ready() -> void:
	_material = ShaderMaterial.new()
	_material.shader = BLUR_SHADER

	_sprite = Sprite2D.new()
	_sprite.texture = ArtLibrary.COURTYARD
	_sprite.centered = true
	_sprite.position = Vector2(960, 540)
	# 留出 1.6 倍视差位移余量
	_sprite.scale = Vector2(1.05, 1.05)
	_sprite.material = _material
	# 前景不吃 2D 光照，避免被点光二次提亮
	_sprite.light_mask = 0
	add_child(_sprite)


func apply_camera_shift(shift: Vector2) -> void:
	if _sprite != null:
		_sprite.position = Vector2(960, 540) + shift * 1.6


func set_strength(value: float) -> void:
	if _material != null:
		_material.set_shader_parameter("strength", clampf(value, 0.0, 1.0))
