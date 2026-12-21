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
const LAYOUT_Y_SCALE := 0.69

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


func setup(node_data: TechNodeData) -> void:
	data = node_data
	size = Vector2(212, 108)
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
	_stripe.size = Vector2(6, size.y - 20)
	_stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stripe)

	# 科技图标 + 三态边框（96×96 原图，卡内缩到 44）
	_icon = ArtLibrary.texture_rect(ArtLibrary.tech_texture(data.node_id), Vector2(44, 44))
	_icon.position = Vector2(12, 16)
	add_child(_icon)

	_frame = ArtLibrary.texture_rect(ArtLibrary.frame_texture("locked"), Vector2(50, 50))
	_frame.position = Vector2(9, 13)
	add_child(_frame)

	_title = UiKit.label(tr(data.title), 18, UiKit.CREAM)
	_title.position = Vector2(64, 8)
	_title.size = Vector2(size.x - 74, 44)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.resize_font_to_fit = true
	_title.minimum_font_size = 11
	_title.maximum_font_size = 18
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)

	_level = UiKit.label("Lv 0/1", 14, UiKit.MUTED)
	_level.position = Vector2(64, 54)
	_level.size = Vector2(size.x - 74, 20)
	_level.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_level)

	_cost = UiKit.label("", 14, UiKit.GOLD)
	_cost.position = Vector2(12, 66)
	_cost.size = Vector2(size.x - 22, 20)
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
	var bg := Color(0.14, 0.105, 0.075)
	var border := Color(0.36, 0.28, 0.19)
	var title_color := Color(0.62, 0.54, 0.43)

	match _state:
		"maxed":
			bg = Color(0.26, 0.2, 0.11)
			border = Color(0.96, 0.84, 0.45)
			title_color = Color(1.0, 0.95, 0.78)
		"owned":
			bg = Color(0.2, 0.15, 0.095)
			border = accent.lightened(0.2)
			title_color = UiKit.CREAM
		"available":
			bg = Color(0.23, 0.17, 0.1)
			border = accent
			title_color = Color(1.0, 0.96, 0.88)
		_:
			bg = Color(0.12, 0.09, 0.065)
			border = Color(0.3, 0.24, 0.17)
			title_color = Color(0.63, 0.55, 0.45)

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
	scale = Vector2.ONE


func _process(delta: float) -> void:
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


