extends Control
# 可视化节点科技树：鼠标拖动平移 + 滚轮缩放 + 按 prerequisite_ids 自动连线
# 节点全部来自 resources/tech_nodes/*.tres，策划改数值/位置不需要碰代码

const NodeButtonScene: PackedScene = preload("res://scenes/tech_tree/TechNodeButton.tscn")
const AutopilotScript: GDScript = preload("res://tools/autopilot.gd")
const BATTLE_SCENE_PATH := "res://scenes/battle/BattleScene.tscn"

const PARCHMENT_BG: Texture2D = preload("res://assets/art/ui/tech_parchment_1920x1080.png")

const BRANCH_LABELS := {
	"a_hammer": "A 砸蛋大师",
	"b_henhouse": "B 魔法鸡舍",
	"c_alchemy": "C 炼金投喂",
	"d_legion": "D 骑士军团",
}

# 节点数据是放射状坐标；纵向压扁到 0.46，让 19 个节点在 16:9 内完整可读且不被裁切
const LAYOUT_Y_SCALE := 0.46
# 节点可摆放安全区：避开顶栏、统计行、详情面板与页脚
const SAFE_RECT := Rect2(150, 150, 1620, 730)
# 节点卡片半尺寸（含呼吸余量），用于计算内容包围盒
const NODE_HALF := Vector2(96, 86)

const BRANCH_COLORS := {
	"a_hammer": Color(0.96, 0.55, 0.35),
	"b_henhouse": Color(0.98, 0.8, 0.36),
	"c_alchemy": Color(0.46, 0.8, 0.95),
	"d_legion": Color(0.6, 0.85, 0.55),
}

var _canvas: Control
var _node_buttons: Dictionary = {}
var _lines: Dictionary = {}
var _zoom: float = 0.6
var _dragging: bool = false

var _feathers_label: Label
var _stats_label: Label
var _owned_label: Label
var _toast: Label
var _toast_time: float = 0.0
var _hover_id: String = ""
var _last_mouse: Vector2 = Vector2.ZERO
var _detail_title: Label
var _detail_desc: Label
var _detail_cost: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_canvas()
	_build_header()
	_build_footer()
	_build_detail_panel()
	_build_toast()
	_refresh()
	# 版面：美术线整树 fit；系统：程序线 BGM 与环境音分层
	_focus_root()
	show_toast(tr("拖动查看分支，滚轮缩放；右下角可适应全屏"))
	AudioManager.set_bgm_mode("calm")
	EventBus.currency_changed.connect(func(_amount: int) -> void: _refresh())
	EventBus.tech_purchased.connect(func(_id: String, _level: int) -> void: _refresh())

	if OS.get_cmdline_user_args().has("--autoplay"):
		add_child(AutopilotScript.new())


func _draw() -> void:
	# 参考图的木框羊皮纸底：节点卡片压深，保证在亮纸面上仍然清晰
	draw_texture_rect(PARCHMENT_BG, Rect2(0, 0, 1920, 1080), false)
	draw_rect(Rect2(120, 100, 1680, 880), Color(0.15, 0.1, 0.05, 0.06))


func _build_canvas() -> void:
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.size = Vector2(1, 1)
	add_child(_canvas)

	# 先画连线，保证在节点按钮下层
	for node_id in MetaProgress.node_order:
		var data: TechNodeData = MetaProgress.get_node_data(node_id)
		if data == null:
			continue
		for pre_id in data.prerequisite_ids:
			var pre_data: TechNodeData = MetaProgress.get_node_data(pre_id)
			if pre_data == null:
				continue
			var line := Line2D.new()
			line.add_point(_layout_pos(pre_data.grid_pos))
			line.add_point(_layout_pos(data.grid_pos))
			line.width = 4.0
			line.default_color = Color(0.72, 0.52, 0.22, 0.88)
			line.antialiased = true
			_canvas.add_child(line)
			if not _lines.has(node_id):
				_lines[node_id] = []
			_lines[node_id].append(line)

	for node_id in MetaProgress.node_order:
		var data: TechNodeData = MetaProgress.get_node_data(node_id)
		if data == null:
			continue
		var button: Variant = NodeButtonScene.instantiate()
		button.setup(data)
		button.node_clicked.connect(_on_node_clicked)
		_canvas.add_child(button)
		_node_buttons[node_id] = button


func _build_header() -> void:
	var bar := UiKit.wood_panel()
	bar.position = Vector2(24, 14)
	bar.size = Vector2(1872, 82)
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bar)

	var title := UiKit.label(tr("科技树"), 34, UiKit.GOLD)
	title.position = Vector2(24, 8)
	title.size = Vector2(220, 44)
	bar.add_child(title)

	var subtitle := UiKit.label(tr("金羽毛花光，下一局立刻更爽"), 17, UiKit.MUTED)
	subtitle.position = Vector2(24, 52)
	subtitle.size = Vector2(460, 24)
	bar.add_child(subtitle)

	_feathers_label = UiKit.label(tr("金羽毛 0"), 30, UiKit.GOLD)
	_feathers_label.position = Vector2(1030, 14)
	_feathers_label.size = Vector2(300, 42)
	bar.add_child(_feathers_label)

	_owned_label = UiKit.label(tr("已点亮 0/0"), 17, UiKit.MUTED)
	_owned_label.position = Vector2(1030, 54)
	_owned_label.size = Vector2(300, 22)
	bar.add_child(_owned_label)

	var reset := UiKit.button(tr("重置存档"), 15)
	reset.position = Vector2(1560, 18)
	reset.size = Vector2(130, 46)
	reset.pressed.connect(_on_reset_pressed)
	bar.add_child(reset)

	var next := UiKit.button(tr("开下一局 →"), 20)
	next.position = Vector2(1706, 16)
	next.size = Vector2(150, 50)
	next.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
	next.pressed.connect(start_next_run)
	bar.add_child(next)

	_stats_label = UiKit.label("", 17, Color(0.82, 0.78, 0.7))
	_stats_label.position = Vector2(520, 50)
	_stats_label.size = Vector2(1480, 26)
	bar.add_child(_stats_label)


func _build_footer() -> void:
	var bar := UiKit.wood_panel()
	bar.position = Vector2(24, 988)
	bar.size = Vector2(1872, 74)
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bar)

	var hint := UiKit.label(tr("拖动空白处平移 · 滚轮缩放 · 点击节点购买（前置节点点亮后才能解锁后续）"), 17, UiKit.MUTED)
	hint.position = Vector2(20, 12)
	hint.size = Vector2(760, 24)
	bar.add_child(hint)

	var legend_y := 44.0
	var legend_x := 20.0
	for branch in BRANCH_LABELS.keys():
		var dot := ColorRect.new()
		dot.color = BRANCH_COLORS[branch]
		dot.position = Vector2(legend_x, legend_y + 6)
		dot.size = Vector2(12, 12)
		bar.add_child(dot)
		var label := UiKit.label(tr(String(BRANCH_LABELS[branch])), 15, Color(0.8, 0.77, 0.7))
		label.position = Vector2(legend_x + 18, legend_y)
		label.size = Vector2(160, 22)
		bar.add_child(label)
		legend_x += 200.0

	var zoom_out := UiKit.button("-", 20)
	zoom_out.position = Vector2(1600, 18)
	zoom_out.size = Vector2(52, 38)
	zoom_out.pressed.connect(func() -> void: _apply_zoom(0.85, Vector2(960, 560)))
	bar.add_child(zoom_out)

	var fit := UiKit.button(tr("适应屏幕"), 15)
	fit.position = Vector2(1660, 18)
	fit.size = Vector2(110, 38)
	fit.pressed.connect(_fit_all)
	bar.add_child(fit)

	var zoom_in := UiKit.button("+", 20)
	zoom_in.position = Vector2(1780, 18)
	zoom_in.size = Vector2(52, 38)
	zoom_in.pressed.connect(func() -> void: _apply_zoom(1.18, Vector2(960, 560)))
	bar.add_child(zoom_in)


func _build_toast() -> void:
	_toast = UiKit.label("", 22, Color(1, 0.95, 0.82))
	_toast.position = Vector2(560, 946)
	_toast.size = Vector2(800, 30)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.modulate.a = 0.0
	add_child(_toast)


func _process(delta: float) -> void:
	if _toast_time > 0.0:
		_toast_time -= delta
		_toast.modulate.a = clampf(_toast_time / 0.5, 0.0, 1.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_apply_zoom(1.1, event.position)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_apply_zoom(0.9, event.position)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				# 手动命中测试：节点按钮自身不拦截鼠标，避免缩放后命中不稳定
				var node_id := _node_at(event.position)
				if node_id != "":
					try_purchase(node_id)
					accept_event()
				else:
					_dragging = true
			else:
				_dragging = false
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			_dragging = event.pressed
	elif event is InputEventMouseMotion:
		_last_mouse = event.position
		if _dragging:
			_canvas.position += event.relative
			_clamp_canvas()
		else:
			_update_hover(event.position)


func _layout_pos(p: Vector2) -> Vector2:
	return Vector2(p.x, p.y * LAYOUT_Y_SCALE)


func _node_at(screen_pos: Vector2) -> String:
	for node_id in _node_buttons.keys():
		var button: Variant = _node_buttons[node_id]
		if is_instance_valid(button) and button.get_global_rect().has_point(screen_pos):
			return String(node_id)
	return ""


func _update_hover(screen_pos: Vector2) -> void:
	var node_id := _node_at(screen_pos)
	if node_id == _hover_id:
		return
	_hover_id = node_id
	for id in _node_buttons.keys():
		var button: Variant = _node_buttons[id]
		if is_instance_valid(button):
			button.set_hover(String(id) == node_id)
	if node_id == "":
		_detail_title.text = tr("鼠标移动到节点上查看详情")
		_detail_desc.text = tr("点击节点花费金羽毛点亮；点亮前置节点后才会解锁后续节点。")
		_detail_cost.text = ""
		return
	var data: TechNodeData = MetaProgress.get_node_data(node_id)
	if data == null:
		return
	_detail_title.text = tr(data.title)
	_detail_desc.text = tr(data.description)
	var level := MetaProgress.get_level(node_id)
	if data.base_cost <= 0:
		_detail_cost.text = tr("起始节点")
	elif level >= data.max_level:
		_detail_cost.text = tr("已满级 Lv%d") % level
	else:
		_detail_cost.text = tr("Lv %d/%d · %d 金羽毛") % [level, data.max_level, MetaProgress.cost_for(node_id)]
	_detail_cost.add_theme_color_override("font_color",
		UiKit.GOLD if MetaProgress.can_purchase(node_id) else UiKit.MUTED)


func _build_detail_panel() -> void:
	var panel := UiKit.panel(Color(0.22, 0.15, 0.09, 0.97), Color(0.62, 0.45, 0.25), 12)
	panel.position = Vector2(24, 902)
	panel.size = Vector2(1180, 76)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)

	_detail_title = UiKit.label(tr("鼠标移动到节点上查看详情"), 20, UiKit.GOLD)
	_detail_title.position = Vector2(18, 8)
	_detail_title.size = Vector2(320, 28)
	panel.add_child(_detail_title)

	_detail_cost = UiKit.label("", 18, UiKit.GOLD)
	_detail_cost.position = Vector2(920, 8)
	_detail_cost.size = Vector2(240, 28)
	_detail_cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	panel.add_child(_detail_cost)

	_detail_desc = UiKit.label(tr("点击节点花费金羽毛点亮；点亮前置节点后才会解锁后续节点。"), 16, Color(0.82, 0.79, 0.72))
	_detail_desc.position = Vector2(18, 40)
	_detail_desc.size = Vector2(1140, 26)
	_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_detail_desc)


func _apply_zoom(factor: float, pivot: Vector2) -> void:
	var old_zoom := _zoom
	_zoom = clampf(_zoom * factor, 0.28, 1.5)
	if is_equal_approx(old_zoom, _zoom):
		return
	_canvas.position = pivot + (_canvas.position - pivot) * (_zoom / old_zoom)
	_canvas.scale = Vector2(_zoom, _zoom)
	_clamp_canvas()


# 所有节点的世界包围盒（不含缩放）
func _content_bounds() -> Rect2:
	var min_p := Vector2(INF, INF)
	var max_p := Vector2(-INF, -INF)
	for node_id in MetaProgress.node_order:
		var data: TechNodeData = MetaProgress.get_node_data(node_id)
		if data == null:
			continue
		var p := _layout_pos(data.grid_pos)
		var half := NODE_HALF * (1.28 if data.branch == "root" else 1.0)
		min_p = min_p.min(p - half)
		max_p = max_p.max(p + half)
	if min_p.x == INF:
		return Rect2(Vector2.ZERO, Vector2.ZERO)
	return Rect2(min_p, max_p - min_p)


# 平移 / 缩放后把整棵树约束在安全区内，避免边缘节点被页头页脚裁切
func _clamp_canvas() -> void:
	var bounds := _content_bounds()
	if bounds.size == Vector2.ZERO:
		return
	var min_p := _canvas.position + bounds.position * _zoom
	var max_p := _canvas.position + bounds.end * _zoom
	var pos := _canvas.position
	if max_p.x - min_p.x <= SAFE_RECT.size.x:
		pos.x += SAFE_RECT.position.x + (SAFE_RECT.size.x - (max_p.x - min_p.x)) * 0.5 - min_p.x
	else:
		pos.x += clampf(SAFE_RECT.position.x - min_p.x, SAFE_RECT.end.x - max_p.x, 0.0)
	if max_p.y - min_p.y <= SAFE_RECT.size.y:
		pos.y += SAFE_RECT.position.y + (SAFE_RECT.size.y - (max_p.y - min_p.y)) * 0.5 - min_p.y
	else:
		pos.y += clampf(SAFE_RECT.position.y - min_p.y, SAFE_RECT.end.y - max_p.y, 0.0)
	_canvas.position = pos


func _focus_root() -> void:
	_fit_all(false)


func _fit_all(announce: bool = true) -> void:
	var bounds := _content_bounds()
	var span := Vector2(maxf(1.0, bounds.size.x), maxf(1.0, bounds.size.y))
	var fit_zoom := minf(SAFE_RECT.size.x / span.x, SAFE_RECT.size.y / span.y)
	_zoom = clampf(fit_zoom, 0.28, 1.05)
	_canvas.scale = Vector2(_zoom, _zoom)
	_canvas.position = Vector2.ZERO
	_clamp_canvas()
	if announce:
		show_toast(tr("已适应屏幕，可滚轮放大查看节点"))


func _focus_start() -> void:
	# 开局把镜头对到「当前最便宜的可用节点」，让玩家立刻知道该花哪笔钱
	var focus: TechNodeData = null
	for node_id in MetaProgress.node_order:
		var data: TechNodeData = MetaProgress.get_node_data(node_id)
		if data == null:
			continue
		if MetaProgress.can_purchase(node_id):
			if focus == null or MetaProgress.cost_for(node_id) < MetaProgress.cost_for(focus.node_id):
				focus = data
	if focus == null:
		focus = MetaProgress.get_node_data("root_hen")
	_canvas.scale = Vector2(_zoom, _zoom)
	_canvas.position = Vector2(960, 540) - _layout_pos(focus.grid_pos) * _zoom


func _refresh() -> void:
	_feathers_label.text = tr("金羽毛 %d") % MetaProgress.gold_feathers
	var owned := 0
	var total := 0
	for node_id in MetaProgress.node_order:
		total += 1
		if MetaProgress.get_level(node_id) > 0:
			owned += 1
	_owned_label.text = tr("已点亮 %d / %d 个节点") % [owned, total]

	var hammer := int(MetaProgress.get_stat("hammer_damage"))
	var duration := int(MetaProgress.get_battle_duration())
	var hens := 1 + int(MetaProgress.get_stat("extra_nests"))
	var craft := tr("合成默认解锁")
	if MetaProgress.get_stat("merge_output_bonus") > 0.0:
		craft = tr("合成默认解锁 · 高效锅每 3 次 +1 份")
	var auto_hammer := MetaProgress.get_stat("auto_hammer_interval")
	var auto_text := tr("自动锤 无") if auto_hammer <= 0.0 else tr("自动锤 %.1fs") % auto_hammer
	_stats_label.text = tr("砸蛋伤害 %d · 单局 %d 秒 · 母鸡 %d 只 · %s · %s · 累计击杀 %d") % [
		hammer, duration, hens, craft, auto_text, MetaProgress.total_kills,
	]

	for node_id in _node_buttons.keys():
		var button = _node_buttons[node_id]
		if is_instance_valid(button):
			button.refresh()
	_update_lines()


func _update_lines() -> void:
	for node_id in _lines.keys():
		var data: TechNodeData = MetaProgress.get_node_data(node_id)
		if data == null:
			continue
		var accent: Color = BRANCH_COLORS.get(data.branch, UiKit.GOLD)
		var owned := MetaProgress.get_level(node_id) > 0
		var available := MetaProgress.is_unlocked(node_id) and not MetaProgress.is_maxed(node_id)
		var color := Color(0.4, 0.31, 0.19, 0.85)
		if owned:
			color = Color(accent.r, accent.g, accent.b, 0.85)
		elif available:
			color = Color(0.96, 0.8, 0.42, 0.55)
		for line in _lines[node_id]:
			if is_instance_valid(line):
				line.default_color = color
				line.width = 6.0 if owned else 4.0


func _on_node_clicked(node_id: String) -> void:
	try_purchase(node_id)


func try_purchase(node_id: String) -> bool:
	var data: TechNodeData = MetaProgress.get_node_data(node_id)
	if data == null:
		return false
	if MetaProgress.purchase(node_id):
		AudioManager.play_tech()
		show_toast(tr("已点亮：%s（Lv %d）") % [tr(data.title), MetaProgress.get_level(node_id)])
		_refresh()
		# pop 必须在 refresh 之后调用：refresh 会重置 scale，先播会被吃
		var button: Variant = _node_buttons.get(node_id)
		if button != null and is_instance_valid(button) and button.has_method("play_pop"):
			button.play_pop()
		_hover_id = ""
		_update_hover(_last_mouse)
		return true

	if MetaProgress.is_maxed(node_id):
		show_toast(tr("「%s」已经满级了") % tr(data.title))
	elif not MetaProgress.is_unlocked(node_id):
		show_toast(tr("「%s」需要先点亮前置节点") % tr(data.title))
	else:
		var missing := MetaProgress.cost_for(node_id) - MetaProgress.gold_feathers
		show_toast(tr("金羽毛不足，还差 %d") % missing)
	AudioManager.play_error()
	return false


func affordable_node_ids() -> Array[String]:
	var result: Array[String] = []
	for node_id in MetaProgress.node_order:
		if MetaProgress.can_purchase(node_id):
			result.append(node_id)
	result.sort_custom(func(a: String, b: String) -> bool:
		return MetaProgress.cost_for(a) < MetaProgress.cost_for(b)
	)
	return result


func start_next_run() -> void:
	AudioManager.play_click()
	get_tree().change_scene_to_file(BATTLE_SCENE_PATH)


func show_toast(message: String) -> void:
	if _toast == null:
		return
	_toast.text = message
	_toast.modulate.a = 1.0
	_toast_time = 2.4


func _on_reset_pressed() -> void:
	MetaProgress.reset_progress()
	_refresh()
	show_toast(tr("存档已重置：科技树与金羽毛清空"))
	AudioManager.play_error()
