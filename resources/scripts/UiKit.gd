class_name UiKit
extends RefCounted
# 占位 UI 工具：统一色板、面板样式与文本创建（无需美术资源）

const FONT: Font = preload("res://assets/ui/fonts/NotoSansSC-Regular.otf")

# K5 材质化 UI：木纹 / 羊皮纸 / 倒计时木牌 / 结算木卡（9-slice）
const TEX_PANEL_WOOD: Texture2D = preload("res://assets/art/ui/ui_panel_wood.png")
const TEX_PANEL_PARCHMENT: Texture2D = preload("res://assets/art/ui/ui_panel_parchment.png")
const TEX_PLAQUE: Texture2D = preload("res://assets/art/ui/ui_plaque_timer.png")
const TEX_CARD: Texture2D = preload("res://assets/art/ui/ui_card_settlement.png")

const CREAM := Color(0.961, 0.933, 0.859)
const GOLD := Color(0.969, 0.784, 0.361)
const GOLD_DIM := Color(0.706, 0.565, 0.271)
const DARK := Color(0.110, 0.086, 0.137)
const PANEL_BG := Color(0.110, 0.086, 0.137, 0.94)
const PANEL_BORDER := Color(0.373, 0.298, 0.353)
const MUTED := Color(0.620, 0.588, 0.557)
const RED := Color(0.937, 0.376, 0.243)
const GREEN := Color(0.510, 0.792, 0.475)
const BLUE := Color(0.545, 0.784, 0.973)


static func style(bg: Color, border: Color = PANEL_BORDER, radius: int = 12, border_width: int = 2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.corner_radius_top_left = radius
	box.corner_radius_top_right = radius
	box.corner_radius_bottom_left = radius
	box.corner_radius_bottom_right = radius
	if border.a > 0.0 and border_width > 0:
		box.border_color = border
		box.border_width_left = border_width
		box.border_width_top = border_width
		box.border_width_right = border_width
		box.border_width_bottom = border_width
	box.content_margin_left = 10.0
	box.content_margin_right = 10.0
	box.content_margin_top = 8.0
	box.content_margin_bottom = 8.0
	return box


static func panel(bg: Color = PANEL_BG, border: Color = PANEL_BORDER, radius: int = 12) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", style(bg, border, radius))
	return p


# 9-slice 贴图底板：margin 为贴图边距，content 为内容内缩
static func textured_style(texture: Texture2D, margin: float, content: float = 0.0,
		modulate: Color = Color.WHITE) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = texture
	box.texture_margin_left = margin
	box.texture_margin_top = margin
	box.texture_margin_right = margin
	box.texture_margin_bottom = margin
	box.content_margin_left = content
	box.content_margin_top = content
	box.content_margin_right = content
	box.content_margin_bottom = content
	box.modulate_color = modulate
	return box


static func textured_panel(texture: Texture2D, margin: float, content: float = 0.0,
		modulate: Color = Color.WHITE) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", textured_style(texture, margin, content, modulate))
	return p


static func wood_panel(modulate: Color = Color.WHITE) -> Panel:
	return textured_panel(TEX_PANEL_WOOD, 28.0, 10.0, modulate)


static func parchment_panel() -> Panel:
	return textured_panel(TEX_PANEL_PARCHMENT, 28.0, 12.0)


# 倒计时木牌：吊环 + 凹槽，内容内缩更多，数字不会贴边
static func plaque_panel() -> Panel:
	return textured_panel(TEX_PLAQUE, 30.0, 6.0)


# 结算木卡：木框 + 羊皮纸内衬，内容内缩到纸面内
static func card_panel() -> Panel:
	return textured_panel(TEX_CARD, 38.0, 34.0)


static func label(text: String, font_size: int = 20, color: Color = CREAM) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.08, 1.0))
	l.add_theme_constant_override("outline_size", 4)
	return l


static func button(text: String, font_size: int = 20) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", font_size)
	b.focus_mode = Control.FOCUS_NONE
	return b


static func set_style(control: Control, box: StyleBoxFlat, type_name: String = "panel") -> void:
	control.add_theme_stylebox_override(type_name, box)


# 血条 / 进度条绘制辅助（Node2D 的自绘实体共用）
static func draw_bar(ci: CanvasItem, rect: Rect2, ratio: float, fill: Color, back: Color = Color(0.08, 0.06, 0.1, 0.78)) -> void:
	ci.draw_rect(rect, back, true)
	var clamped := clampf(ratio, 0.0, 1.0)
	if clamped > 0.0:
		ci.draw_rect(Rect2(rect.position + Vector2(2, 2), Vector2((rect.size.x - 4.0) * clamped, rect.size.y - 4.0)), fill, true)
