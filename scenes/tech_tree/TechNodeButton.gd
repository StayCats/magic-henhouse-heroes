extends Control
# 单个科技节点按钮：图标（占位色块）+ 自适应字号标题 + 等级 0/3 + 连线锚点
# 4.8 特性：Label.resize_font_to_fit + minimum/maximum_font_size 防止长文案与多语言爆框

signal node_clicked(node_id: String)

const BRANCH_COLORS := {
	"root": Color(0.97, 0.91, 0.7),
	"a_hammer": Color(0.96, 0.55, 0.35),
	"b_henhouse": Color(0.98, 0.8, 0.36),
	"c_alchemy": Color(0.46, 0.8, 0.95),
	"d_legion": Color(0.6, 0.85, 0.55),
}
# 与 TechTreeScene.LAYOUT_Y_SCALE 保持一致
const LAYOUT_Y_SCALE := 0.46

var data: TechNodeData
var _panel: Panel
var _title: Label
var _level: Label
var _cost: Label
var _stripe: ColorRect
var _icon: TextureRect
var _frame: TextureRect
var _state: String = "locked"
var _pulse: float = 0.0
var _hover: bool = false
var _is_root: bool = false
var _pop_active: bool = false


func setup(node_data: TechNodeData) -> void:
	data = node_data
	_is_root = data.branch == "root"
	# 参考图是“圆形徽章”节点：图标居中、标题/等级/价格竖排；根节点更大
	size = Vector2(220, 196) if _is_root else Vector2(164, 138)
	custom_minimum_size = size
	position = Vector2(node_data.grid_pos.x, node_data.grid_pos.y * LAYOUT_Y_SCALE) - size * 0.5
	tooltip_text = "%s\n%s" % [tr(node_data.title), tr(node_data.description)]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_meta("node_id", data.node_id if data != null else "")

	_panel = Panel.new()
	_panel.size = size
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)

	var accent: Color = BRANCH_COLORS.get(data.branch, UiKit.GOLD)
	_stripe = ColorRect.new()
	_stripe.color = accent
	_stripe.position = Vector2(0, 10)
	_stripe.size = Vector2(5, size.y - 20)
	_stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stripe)

	var icon_size := 112.0 if _is_root else 64.0
	var frame_size := 122.0 if _is_root else 72.0
	var title_y := int(icon_size) + 14
	var title_font := 22 if _is_root else 16
	var meta_font := 14 if _is_root else 12

	# 科技图标 + 三态边框，居中作为节点主视觉
	_icon = ArtLibrary.texture_rect(ArtLibrary.tech_texture(data.node_id), Vector2(icon_size, icon_size))
	_icon.position = Vector2((size.x - icon_size) * 0.5, 8)
	add_child(_icon)

	_frame = ArtLibrary.texture_rect(ArtLibrary.frame_texture("locked"), Vector2(frame_size, frame_size))
	_frame.position = Vector2((size.x - frame_size) * 0.5, 3)
	add_child(_frame)

	_title = UiKit.label(tr(data.title), title_font, UiKit.CREAM)
	_title.position = Vector2(6, title_y)
	_title.size = Vector2(size.x - 12, 32)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.resize_font_to_fit = true
	_title.minimum_font_size = 10
	_title.maximum_font_size = title_font
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)

	_level = UiKit.label("Lv 0/1", meta_font, UiKit.MUTED)
	_level.position = Vector2(6, title_y + 34)
	_level.size = Vector2(size.x - 12, 16)
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_level)

	_cost = UiKit.label("", meta_font, UiKit.GOLD)
	_cost.position = Vector2(6, title_y + 51)
	_cost.size = Vector2(size.x - 12, 16)
	_cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cost)

	refresh()


func set_hover(value: bool) -> void:
	_hover = value


func refresh() -> void:
	if _panel == null or data == null:
		return
	var level := MetaProgress.get_level(data.node_id)
	var maxed := level >= data.max_level
	var unlocked := MetaProgress.is_unlocked(data.node_id) or level > 0
	var affordable := MetaProgress.can_purchase(data.node_id)

	_state = "locked"
	if maxed:
		_state = "maxed"
	elif level > 0:
		_state = "owned"
	elif unlocked:
		_state = "available"

	var accent: Color = BRANCH_COLORS.get(data.branch, UiKit.GOLD)
	var bg := Color(0.18, 0.13, 0.085)
	var border := Color(0.40, 0.30, 0.20)
	var title_color := Color(0.68, 0.58, 0.46)

	match _state:
		"maxed":
			bg = Color(0.34, 0.25, 0.13)
			border = Color(0.96, 0.84, 0.45)
			title_color = Color(1.0, 0.95, 0.78)
		"owned":
			bg = Color(0.27, 0.20, 0.12)
			border = accent.lightened(0.2)
			title_color = UiKit.CREAM
		"available":
			bg = Color(0.30, 0.22, 0.13)
			border = accent
			title_color = Color(1.0, 0.96, 0.88)
		_:
			bg = Color(0.15, 0.115, 0.08)
			border = Color(0.34, 0.26, 0.18)
			title_color = Color(0.66, 0.57, 0.46)

	_panel.add_theme_stylebox_override("panel", UiKit.style(bg, border, 12, 3 if _state != "locked" else 2))
	_stripe.color = accent if _state != "locked" else Color(0.3, 0.28, 0.32)
	_title.add_theme_color_override("font_color", title_color)
	_level.text = "Lv %d/%d" % [level, data.max_level]
	_level.add_theme_color_override("font_color",
		UiKit.MUTED if _state == "locked" else accent.lightened(0.3))

	if data.base_cost <= 0:
		_cost.text = tr("起始节点")
	elif maxed:
		_cost.text = tr("已满级")
	elif not unlocked:
		_cost.text = tr("需点亮前置节点")
	elif affordable:
		_cost.text = tr("%d 金羽毛 · 可点亮") % MetaProgress.cost_for(data.node_id)
	else:
		_cost.text = tr("%d 金羽毛 · 不足") % MetaProgress.cost_for(data.node_id)
	_cost.add_theme_color_override("font_color",
		UiKit.GOLD if affordable else Color(0.62, 0.59, 0.62))

	# 三态边框 + 图标亮度：未解锁压暗，已点亮/可点亮正常，满级描金
	var frame_state := "locked"
	if _state == "maxed":
		frame_state = "maxed"
	elif _state == "available" or _state == "owned":
		frame_state = "available"
	_frame.texture = ArtLibrary.frame_texture(frame_state)
	_frame.modulate = Color(1, 1, 1, 0.7 if _state == "locked" else 1.0)
	_icon.modulate = Color(1, 1, 1, 0.6) if _state == "locked" else Color.WHITE

	modulate.a = 1.0
	pivot_offset = size * 0.5
	# 点亮 pop 动画进行中时，refresh() 不能把 scale 抢回 1，否则动画会被吃掉
	if not _pop_active:
		scale = Vector2.ONE


# 点亮 pop：先放大再回落，配合短暂金色高光；由 TechTreeScene 在购买成功后调用
func play_pop() -> void:
	_pop_active = true
	pivot_offset = size * 0.5
	scale = Vector2(0.84, 0.84)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.14, 1.14), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "self_modulate", Color(1.4, 1.25, 0.9, 1.0), 0.14)
	tween.tween_property(self, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "self_modulate", Color.WHITE, 0.20)
	tween.finished.connect(func() -> void: _pop_active = false)


func _process(delta: float) -> void:
	if _pop_active:
		return
	if _state != "available" and not _hover:
		return
	if _state == "available":
		_pulse += delta
		var breathe := 0.86 + 0.14 * (0.5 + 0.5 * sin(_pulse * 3.0))
		self_modulate = Color(1, 1, 1, breathe)
	if _hover:
		scale = scale.lerp(Vector2(1.04, 1.04), clampf(delta * 12.0, 0.0, 1.0))
	else:
		scale = scale.lerp(Vector2.ONE, clampf(delta * 12.0, 0.0, 1.0))


