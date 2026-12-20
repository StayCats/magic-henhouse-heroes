extends Node2D
# 伤害跳字 / 收益飘字（数字用主题字体绘制，自动带描边）
# 支持对象池：由 BattleScene 预分配并复用，避免高频 create/free

var text: String = "0"
var color: Color = Color(1, 1, 1)
var font_size: int = 26
var duration: float = 0.75
var velocity: Vector2 = Vector2(0, -120)
var pool: Variant = null
var active: bool = false

var _elapsed: float = 0.0


func setup(content: String, tint: Color, size: int = 26, life: float = 0.75) -> void:
	text = content
	color = tint
	font_size = size
	duration = life
	velocity = Vector2(0, -120)
	_elapsed = 0.0
	active = true
	visible = true
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	if not active:
		return
	_elapsed += delta
	if _elapsed >= duration:
		active = false
		if pool != null:
			pool.release_floating_text(self)
		else:
			queue_free()
		return
	position += velocity * delta
	velocity.y += 320.0 * delta
	queue_redraw()


func _draw() -> void:
	var t := clampf(_elapsed / maxf(0.01, duration), 0.0, 1.0)
	var alpha := 1.0 - pow(t, 2.2)
	var font := UiKit.FONT
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	# 描边
	draw_string(font, Vector2(-width * 0.5 + 2, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size,
		Color(0.06, 0.04, 0.08, alpha * 0.9))
	draw_string(font, Vector2(-width * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size,
		Color(color.r, color.g, color.b, alpha))
