extends Control
# 战斗 HUD：顶部计时/鸡舍血量，底部材料槽 + 2 格合成槽 + 饲料拖拽投喂 + 结算面板
# 占位 UI 全部代码绘制，接入 Theme 后即可整体换皮

var battle: Variant

var _bars: Dictionary = {}
var _time_label: Label
var _wave_label: Label
var _nest_fill: ColorRect
var _nest_label: Label
var _feather_label: Label
var _kill_label: Label
var _mute_button: Button
var _speed_button: Button
var _retreat_button: Button

var _material_chips: Dictionary = {}
var _slot_panels: Array[Panel] = []
var _slot_labels: Array[Label] = []
var _slot_icons: Array[TextureRect] = []
var _craft_result: Label
var _craft_button: Button
var _clear_button: Button
var _auto_button: Button

var _feed_row: Control
var _feed_cards: Array[Panel] = []
var _recipe_panel: Panel
var _auto_recipe_label: Label

var _drag_payload: Dictionary = {}
var _drag_origin: Vector2 = Vector2.ZERO
var _drag_distance: float = 0.0
var _ghost: Panel
var _ghost_label: Label
var _ghost_icon: TextureRect
var _ghost_active: bool = false

var _toast: Label
var _toast_time: float = 0.0
var _settlement: Control
var _count_label: Label
var _record_label: Label
var _count_target: int = 0
var _count_shown: float = 0.0
var _counting: bool = false

var _boss_warning_panel: Panel
var _boss_warning_fill: ColorRect
var _boss_warning_label: Label
var _boss_panel: Panel
var _boss_fill: ColorRect
var _boss_label: Label
var _boss_banner: Label
var _boss_banner_time: float = 0.0

const TOP_BAR := Rect2(24, 14, 1872, 80)
const BOTTOM_BAR := Rect2(24, 892, 1872, 172)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_top_bar()
	_build_boss_ui()
	_build_bottom_bar()
	_build_hint()
	_build_recipe_panel()
	_build_toast()
	_build_settlement()
	_build_ghost()

	EventBus.inventory_changed.connect(_refresh_inventory)
	EventBus.currency_changed.connect(func(_amount: int) -> void: _refresh_currency())
	EventBus.toast_requested.connect(show_toast)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	GameSettings.changed.connect(_refresh_settings_buttons)
	_refresh_settings_buttons()
	_refresh_inventory()
	_refresh_currency()


func bind(battle_ref: Variant) -> void:
	battle = battle_ref


# --- 顶部栏 ---

func _build_top_bar() -> void:
	var bar := UiKit.panel(Color(0.28, 0.18, 0.10, 0.985), Color(0.90, 0.70, 0.42), 14)
	bar.position = TOP_BAR.position
	bar.size = TOP_BAR.size
	add_child(bar)

	var nest_title := UiKit.label(tr("鸡舍"), 20, UiKit.CREAM)
	nest_title.position = Vector2(20, 21)
	bar.add_child(nest_title)

	var hp_bg := Panel.new()
	hp_bg.add_theme_stylebox_override("panel", UiKit.style(Color(0.05, 0.04, 0.07), Color(0.3, 0.25, 0.3), 8))
	hp_bg.position = Vector2(84, 24)
	hp_bg.size = Vector2(300, 32)
	bar.add_child(hp_bg)

	_nest_fill = ColorRect.new()
	_nest_fill.color = Color(0.45, 0.78, 0.45)
	_nest_fill.position = Vector2(3, 3)
	_nest_fill.size = Vector2(294, 26)
	_nest_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bg.add_child(_nest_fill)

	_nest_label = UiKit.label(tr("3 / 3 耐久"), 18, UiKit.CREAM)
	_nest_label.position = Vector2(84, 27)
	_nest_label.size = Vector2(300, 26)
	_nest_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar.add_child(_nest_label)

	# 参考图的中央木牌：把倒计时从整条木梁里独立出来
	var timer_plate := UiKit.panel(Color(0.20, 0.13, 0.075, 0.98), Color(0.86, 0.66, 0.38), 10)
	timer_plate.position = Vector2(690, 6)
	timer_plate.size = Vector2(500, 58)
	bar.add_child(timer_plate)

	_time_label = UiKit.label("60", 42, UiKit.GOLD)
	_time_label.position = Vector2(726, 2)
	_time_label.size = Vector2(420, 54)
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar.add_child(_time_label)

	var clock_icon := ArtLibrary.texture_rect(ArtLibrary.icon("clock"), Vector2(26, 26))
	clock_icon.position = Vector2(704, 12)
	bar.add_child(clock_icon)

	_wave_label = UiKit.label(tr("第 1 波"), 18, UiKit.MUTED)
	_wave_label.position = Vector2(726, 54)
	_wave_label.size = Vector2(420, 24)
	_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar.add_child(_wave_label)

	_feather_label = UiKit.label(tr("金羽毛 +0"), 22, UiKit.GOLD)
	_feather_label.position = Vector2(1150, 22)
	_feather_label.size = Vector2(230, 32)
	bar.add_child(_feather_label)

	var feather_icon := ArtLibrary.texture_rect(ArtLibrary.icon("feather"), Vector2(26, 26))
	feather_icon.position = Vector2(1118, 24)
	bar.add_child(feather_icon)

	_kill_label = UiKit.label(tr("击杀 0"), 20, UiKit.CREAM)
	_kill_label.position = Vector2(1318, 24)
	_kill_label.size = Vector2(92, 30)
	bar.add_child(_kill_label)

	_speed_button = UiKit.button(tr("倍速 %s") % GameSettings.speed_text(), 17)
	_speed_button.position = Vector2(1412, 18)
	_speed_button.size = Vector2(116, 44)
	_speed_button.pressed.connect(_on_speed_pressed)
	bar.add_child(_speed_button)

	_mute_button = UiKit.button(_mute_text(), 17)
	_mute_button.position = Vector2(1536, 18)
	_mute_button.size = Vector2(164, 44)
	_mute_button.icon = ArtLibrary.icon("sound_off" if GameSettings.muted else "sound_on")
	_mute_button.add_theme_constant_override("icon_max_width", 22)
	_mute_button.pressed.connect(_on_mute_pressed)
	bar.add_child(_mute_button)

	_retreat_button = UiKit.button(tr("撤退结算"), 18)
	_retreat_button.position = Vector2(1712, 18)
	_retreat_button.size = Vector2(140, 44)
	_retreat_button.add_theme_color_override("font_color", Color(1.0, 0.78, 0.6))
	_retreat_button.pressed.connect(_on_retreat_pressed)
	bar.add_child(_retreat_button)
	_bars["top"] = bar


# --- 第 5 波 Boss 预警 / 血条 / 击破横幅 ---

func _build_boss_ui() -> void:
	# 来袭预警条
	_boss_warning_panel = UiKit.panel(Color(0.16, 0.06, 0.07, 0.95), Color(0.95, 0.35, 0.2), 12)
	_boss_warning_panel.position = Vector2(560, 104)
	_boss_warning_panel.size = Vector2(800, 58)
	_boss_warning_panel.visible = false
	_boss_warning_panel.z_index = 80
	add_child(_boss_warning_panel)

	var warn_bg := Panel.new()
	warn_bg.add_theme_stylebox_override("panel", UiKit.style(Color(0.08, 0.03, 0.04), Color(0.3, 0.1, 0.1), 8))
	warn_bg.position = Vector2(8, 32)
	warn_bg.size = Vector2(784, 18)
	_boss_warning_panel.add_child(warn_bg)

	_boss_warning_fill = ColorRect.new()
	_boss_warning_fill.color = Color(1.0, 0.38, 0.18)
	_boss_warning_fill.position = Vector2(2, 2)
	_boss_warning_fill.size = Vector2(0, 14)
	_boss_warning_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	warn_bg.add_child(_boss_warning_fill)

	_boss_warning_label = UiKit.label(tr("第 5 波 · 巨型哥布林王即将来袭"), 20, Color(1.0, 0.86, 0.6))
	_boss_warning_label.position = Vector2(0, 4)
	_boss_warning_label.size = Vector2(800, 26)
	_boss_warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_warning_panel.add_child(_boss_warning_label)

	# Boss 专属血条
	_boss_panel = UiKit.panel(Color(0.11, 0.06, 0.08, 0.95), Color(0.85, 0.3, 0.25), 12)
	_boss_panel.position = Vector2(560, 104)
	_boss_panel.size = Vector2(800, 64)
	_boss_panel.visible = false
	_boss_panel.z_index = 80
	add_child(_boss_panel)

	_boss_label = UiKit.label(tr("哥布林王 · 第 5 波首领"), 20, Color(1.0, 0.8, 0.55))
	_boss_label.position = Vector2(0, 4)
	_boss_label.size = Vector2(800, 26)
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_panel.add_child(_boss_label)

	var hp_bg := Panel.new()
	hp_bg.add_theme_stylebox_override("panel", UiKit.style(Color(0.07, 0.03, 0.04), Color(0.3, 0.1, 0.1), 8))
	hp_bg.position = Vector2(8, 36)
	hp_bg.size = Vector2(784, 20)
	_boss_panel.add_child(hp_bg)

	_boss_fill = ColorRect.new()
	_boss_fill.color = Color(0.92, 0.26, 0.22)
	_boss_fill.position = Vector2(2, 2)
	_boss_fill.size = Vector2(780, 16)
	_boss_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bg.add_child(_boss_fill)

	# 击破过关横幅
	_boss_banner = UiKit.label(tr("第 5 波 BOSS 击破！"), 46, Color(1.0, 0.88, 0.45))
	_boss_banner.position = Vector2(360, 300)
	_boss_banner.size = Vector2(1200, 90)
	_boss_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_boss_banner.pivot_offset = Vector2(600, 45)
	_boss_banner.z_index = 160
	_boss_banner.visible = false
	add_child(_boss_banner)


func _update_boss_ui() -> void:
	if battle == null:
		return
	var warning: bool = battle.boss_warning_active()
	_boss_warning_panel.visible = warning
	if warning:
		_boss_warning_fill.size.x = 780.0 * battle.get_boss_warning_progress()
		_boss_warning_label.text = tr("第 5 波 · 巨型哥布林王即将来袭  %.1f") % battle.get_boss_warning_time_left()
	var alive: bool = battle.has_boss()
	_boss_panel.visible = alive
	if alive:
		_boss_fill.size.x = 780.0 * battle.get_boss_hp_ratio()


func _on_boss_defeated() -> void:
	_boss_banner_time = 2.6
	_boss_banner.visible = true
	_boss_banner.modulate.a = 1.0
	_boss_banner.scale = Vector2(0.6, 0.6)
	var tween := create_tween()
	tween.tween_property(_boss_banner, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- 底部合成 / 投喂栏 ---

func _build_bottom_bar() -> void:
	var bar := UiKit.panel(Color(0.28, 0.18, 0.10, 0.99), Color(0.90, 0.70, 0.42), 14)
	bar.position = BOTTOM_BAR.position
	bar.size = BOTTOM_BAR.size
	add_child(bar)
	_bars["bottom"] = bar

	var mat_title := UiKit.label(tr("材料槽"), 18, UiKit.MUTED)
	mat_title.position = Vector2(16, 8)
	bar.add_child(mat_title)

	for i in InventoryManager.MATERIAL_ORDER.size():
		var material_id: String = InventoryManager.MATERIAL_ORDER[i]
		var info: Dictionary = InventoryManager.MATERIAL_INFO[material_id]
		var color: Color = info["color"]
		var chip := UiKit.panel(Color(0.2, 0.15, 0.1), color.darkened(0.35), 12)
		chip.position = Vector2(16 + i * 120, 40)
		chip.size = Vector2(108, 116)
		chip.tooltip_text = "%s\n%s" % [InventoryManager.material_name(material_id), InventoryManager.material_desc(material_id)]
		bar.add_child(chip)

		var icon := ArtLibrary.texture_rect(ArtLibrary.drop_texture(material_id), Vector2(56, 56))
		icon.position = Vector2(8, 6)
		chip.add_child(icon)

		var count := UiKit.label("0", 24, UiKit.CREAM)
		count.position = Vector2(62, 16)
		count.size = Vector2(40, 34)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		chip.add_child(count)

		var name_label := UiKit.label(InventoryManager.material_name(material_id), 14, UiKit.MUTED)
		name_label.position = Vector2(8, 84)
		name_label.size = Vector2(94, 20)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chip.add_child(name_label)

		_material_chips[material_id] = {"panel": chip, "count": count, "color": color}

	# 合成槽
	var slot_title := UiKit.label(tr("合成槽（2 合 1）"), 18, UiKit.MUTED)
	slot_title.position = Vector2(528, 8)
	bar.add_child(slot_title)

	for i in 2:
		var slot := UiKit.panel(Color(0.2, 0.15, 0.1), Color(0.55, 0.45, 0.32), 12)
		slot.position = Vector2(528 + i * 100, 44)
		slot.size = Vector2(86, 86)
		bar.add_child(slot)
		var slot_icon := ArtLibrary.texture_rect(null, Vector2(64, 64))
		slot_icon.position = Vector2(11, 11)
		slot.add_child(slot_icon)
		var inner := UiKit.label(tr("空"), 30, Color(0.4, 0.37, 0.4))
		inner.position = Vector2(0, 0)
		inner.size = Vector2(86, 86)
		inner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		inner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slot.add_child(inner)
		_slot_panels.append(slot)
		_slot_labels.append(inner)
		_slot_icons.append(slot_icon)

	_craft_result = UiKit.label(tr("放入 2 份材料"), 16, UiKit.MUTED)
	_craft_result.position = Vector2(724, 46)
	_craft_result.size = Vector2(190, 40)
	_craft_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bar.add_child(_craft_result)

	_craft_button = UiKit.button(tr("合成"), 20)
	_craft_button.position = Vector2(724, 92)
	_craft_button.size = Vector2(96, 40)
	_craft_button.pressed.connect(_on_craft_pressed)
	bar.add_child(_craft_button)

	_clear_button = UiKit.button(tr("清空"), 16)
	_clear_button.position = Vector2(828, 92)
	_clear_button.size = Vector2(80, 40)
	_clear_button.pressed.connect(func() -> void:
		InventoryManager.clear_slots()
		AudioManager.play_click()
	)
	bar.add_child(_clear_button)

	# 饲料区
	var feed_title := UiKit.label(tr("魔法饲料（拖到左侧母鸡身上投喂）"), 18, UiKit.MUTED)
	feed_title.position = Vector2(940, 8)
	feed_title.size = Vector2(600, 26)
	bar.add_child(feed_title)

	_auto_recipe_label = UiKit.label("", 14, UiKit.GOLD)
	_auto_recipe_label.position = Vector2(940, 136)
	_auto_recipe_label.size = Vector2(500, 22)
	bar.add_child(_auto_recipe_label)

	_feed_row = Control.new()
	_feed_row.position = Vector2(940, 42)
	_feed_row.size = Vector2(800, 92)
	_feed_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(_feed_row)

	var recipe_button := UiKit.button(tr("配方表"), 16)
	recipe_button.position = Vector2(1746, 6)
	recipe_button.size = Vector2(106, 34)
	recipe_button.pressed.connect(_toggle_recipe_panel)
	bar.add_child(recipe_button)

	_auto_button = UiKit.button(tr("自动合成：关"), 14)
	_auto_button.position = Vector2(1580, 6)
	_auto_button.size = Vector2(156, 34)
	_auto_button.visible = false
	_auto_button.pressed.connect(_on_auto_craft_pressed)
	bar.add_child(_auto_button)


func _build_hint() -> void:
	# 亮底上一行浅色小字会发糊：加半透明深棕底条，字用暖白
	var strip := UiKit.panel(Color(0.17, 0.12, 0.08, 0.7), Color(0.45, 0.33, 0.18, 0.6), 10)
	strip.position = Vector2(28, 846)
	strip.size = Vector2(1580, 38)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strip)

	var hint := UiKit.label(tr("① 点击孵化区的蛋砸开　② 把材料 / 饲料拖到左侧母鸡身上投喂　③ 底部合成槽 2 合 1 合成魔法饲料"), 18, Color(1.0, 0.96, 0.87, 0.96))
	hint.position = Vector2(14, 7)
	hint.size = Vector2(1552, 26)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(hint)


# --- 配方表 ---

func _build_recipe_panel() -> void:
	_recipe_panel = UiKit.panel(Color(0.16, 0.12, 0.08, 0.98), Color(0.78, 0.6, 0.36), 16)
	_recipe_panel.position = Vector2(600, 150)
	_recipe_panel.size = Vector2(760, 620)
	_recipe_panel.visible = false
	_recipe_panel.z_index = 60
	add_child(_recipe_panel)

	var title := UiKit.label(tr("魔法饲料配方表（2 合 1）"), 26, UiKit.GOLD)
	title.position = Vector2(24, 16)
	_recipe_panel.add_child(title)

	var close := UiKit.button(tr("关闭"), 16)
	close.position = Vector2(640, 14)
	close.size = Vector2(96, 38)
	close.pressed.connect(_toggle_recipe_panel)
	_recipe_panel.add_child(close)

	var y := 66.0
	for recipe in InventoryManager.recipes:
		var row := UiKit.panel(Color(0.23, 0.17, 0.11), recipe.color.darkened(0.4), 10)
		row.position = Vector2(20, y)
		row.size = Vector2(720, 82)
		_recipe_panel.add_child(row)

		var feed_icon := ArtLibrary.texture_rect(ArtLibrary.feed_texture(recipe.recipe_id), Vector2(48, 48))
		feed_icon.position = Vector2(16, 17)
		row.add_child(feed_icon)

		var name_label := UiKit.label(tr(recipe.display_name), 20, recipe.color)
		name_label.position = Vector2(72, 8)
		name_label.size = Vector2(200, 28)
		row.add_child(name_label)

		var input_text := "%s + %s" % [
			InventoryManager.material_name(recipe.input_a),
			InventoryManager.material_name(recipe.input_b),
		]
		var input_label := UiKit.label(input_text, 15, UiKit.MUTED)
		input_label.position = Vector2(72, 40)
		input_label.size = Vector2(240, 24)
		row.add_child(input_label)

		var desc_label := UiKit.label(tr(recipe.description), 15, UiKit.CREAM)
		desc_label.position = Vector2(280, 14)
		desc_label.size = Vector2(424, 56)
		desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(desc_label)

		var recipe_id := recipe.recipe_id
		var pick := UiKit.button(tr("锁定自动合成"), 13)
		pick.position = Vector2(612, 50)
		pick.size = Vector2(100, 26)
		pick.pressed.connect(func() -> void: _on_pick_auto_recipe(recipe_id))
		row.add_child(pick)
		row.set_meta("recipe_id", recipe_id)
		y += 90.0


func _toggle_recipe_panel() -> void:
	_recipe_panel.visible = not _recipe_panel.visible
	AudioManager.play_click()


func _on_pick_auto_recipe(recipe_id: String) -> void:
	if not MetaProgress.has_stat("auto_craft_unlocked"):
		show_toast(tr("需要科技「一键自动合成」"))
		AudioManager.play_error()
		return
	InventoryManager.auto_recipe_id = recipe_id
	InventoryManager.auto_craft_enabled = true
	show_toast(tr("已锁定自动合成配方：%s") % tr(InventoryManager.get_recipe(recipe_id).display_name))
	AudioManager.play_click()
	_refresh_inventory()


# --- 拖拽投喂 ---

func _build_ghost() -> void:
	_ghost = UiKit.panel(Color(0.24, 0.18, 0.12, 0.95), UiKit.GOLD, 12)
	_ghost.size = Vector2(120, 120)
	_ghost.z_index = 150
	_ghost.visible = false
	_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost_label = UiKit.label("", 34, UiKit.GOLD)
	_ghost_label.size = Vector2(120, 120)
	_ghost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ghost_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ghost.add_child(_ghost_label)
	_ghost_icon = ArtLibrary.texture_rect(null, Vector2(84, 84))
	_ghost_icon.position = Vector2(18, 18)
	_ghost.add_child(_ghost_icon)
	add_child(_ghost)


func _payload_texture(payload: Dictionary) -> Texture2D:
	if String(payload.get("type", "")) == "material":
		return ArtLibrary.drop_texture(String(payload.get("id", "grain")))
	if String(payload.get("type", "")) == "feed":
		var feeds := InventoryManager.get_feeds()
		var index := int(payload.get("index", -1))
		if index >= 0 and index < feeds.size():
			return ArtLibrary.feed_texture(String(feeds[index]["recipe_id"]))
	return null


func _input(event: InputEvent) -> void:
	if _settlement != null and _settlement.visible:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var payload := _payload_at(event.position)
			if not payload.is_empty():
				_drag_payload = payload
				_drag_origin = event.position
				_drag_distance = 0.0
				_ghost_label.text = String(payload.get("glyph", "?"))
				_ghost_label.add_theme_color_override("font_color", payload.get("color", UiKit.GOLD))
				_ghost_icon.texture = _payload_texture(payload)
				_ghost_label.visible = _ghost_icon.texture == null
				_ghost.position = event.position - Vector2(60, 60)
				_ghost.visible = true
				_ghost_active = true
		elif _ghost_active:
			_finish_drag(event.position)
	elif event is InputEventMouseMotion and _ghost_active:
		_drag_distance += event.relative.length()
		_ghost.position = event.position - Vector2(60, 60)


func _payload_at(pos: Vector2) -> Dictionary:
	for material_id in _material_chips.keys():
		var chip: Panel = _material_chips[material_id]["panel"]
		if chip.get_global_rect().has_point(pos) and InventoryManager.get_material(material_id) > 0:
			var info: Dictionary = InventoryManager.MATERIAL_INFO[material_id]
			return {
				"type": "material", "id": material_id, "glyph": InventoryManager.material_short(material_id),
				"color": info["color"],
			}
	for i in _feed_cards.size():
		var card: Panel = _feed_cards[i]
		if is_instance_valid(card) and card.get_global_rect().has_point(pos):
			var feed_index := int(card.get_meta("feed_index", -1))
			var feeds := InventoryManager.get_feeds()
			if feed_index >= 0 and feed_index < feeds.size():
				var feed: Dictionary = feeds[feed_index]
				return {
					"type": "feed", "index": feed_index, "glyph": tr("饲"),
					"color": feed["color"], "name": feed["name"],
				}
	return {}


func _finish_drag(pos: Vector2) -> void:
	_ghost_active = false
	_ghost.visible = false
	var payload := _drag_payload
	_drag_payload = {}
	if payload.is_empty():
		return

	var is_click := _drag_distance < 10.0
	if is_click:
		if payload["type"] == "material":
			if not InventoryManager.fill_slot(String(payload["id"])):
				AudioManager.play_error()
			else:
				AudioManager.play_click()
		else:
			_feed_hungriest(int(payload["index"]))
		return

	# 拖到母鸡身上投喂：HUD 在 CanvasLayer，需要把屏幕坐标换算成世界坐标（相机缩放）
	if battle == null:
		return
	var world_pos: Vector2 = battle.get_global_transform_with_canvas().affine_inverse() * pos
	if payload["type"] == "material":
		if not battle.drop_material_on_hen(String(payload["id"]), world_pos):
			AudioManager.play_error()
	else:
		if not battle.drop_feed_on_hen(int(payload["index"]), world_pos):
			AudioManager.play_error()


func _feed_hungriest(feed_index: int) -> void:
	if battle == null:
		return
	for hen in battle.get_hens():
		if is_instance_valid(hen) and hen.is_hungry():
			if battle.drop_feed_on_hen(feed_index, hen.global_position):
				return
	battle.drop_feed_on_hen(feed_index, Vector2(-999, -999))


# --- 刷新 ---

func _refresh_inventory() -> void:
	for material_id in _material_chips.keys():
		var entry: Dictionary = _material_chips[material_id]
		var count: Label = entry["count"]
		count.text = str(InventoryManager.get_material(material_id))

	for i in _slot_panels.size():
		var label := _slot_labels[i]
		if i < InventoryManager.craft_slots.size():
			var material_id: String = InventoryManager.craft_slots[i]
			var info: Dictionary = InventoryManager.MATERIAL_INFO[material_id]
			label.text = ""
			_slot_icons[i].texture = ArtLibrary.drop_texture(material_id)
			_slot_panels[i].add_theme_stylebox_override("panel",
				UiKit.style(Color(0.26, 0.2, 0.13), info["color"].darkened(0.2), 12))
		else:
			label.text = tr("空")
			label.add_theme_color_override("font_color", Color(0.4, 0.37, 0.4))
			_slot_icons[i].texture = null
			_slot_panels[i].add_theme_stylebox_override("panel",
				UiKit.style(Color(0.2, 0.15, 0.1), Color(0.55, 0.45, 0.32), 12))

	var recipe := InventoryManager.matched_recipe()
	_craft_button.disabled = recipe == null
	if recipe != null:
		if MetaProgress.get_stat("merge_output_bonus") > 0.0:
			_craft_result.text = tr("→ %s\n每 3 次多产 1 份") % tr(recipe.display_name)
		else:
			_craft_result.text = tr("→ %s") % tr(recipe.display_name)
		_craft_result.add_theme_color_override("font_color", recipe.color)
	elif InventoryManager.craft_slots.size() < 2:
		_craft_result.text = tr("放入 2 份材料\n（点击材料自动填入）")
		_craft_result.add_theme_color_override("font_color", UiKit.MUTED)
	else:
		_craft_result.text = tr("没有匹配的配方")
		_craft_result.add_theme_color_override("font_color", Color(0.9, 0.5, 0.4))

	_refresh_feeds()


func _refresh_feeds() -> void:
	for card in _feed_cards:
		if is_instance_valid(card):
			card.queue_free()
	_feed_cards.clear()

	var feeds := InventoryManager.get_feeds()
	for i in feeds.size():
		var feed: Dictionary = feeds[i]
		var card := UiKit.panel(Color(0.24, 0.18, 0.12), feed["color"].darkened(0.25), 10)
		card.size = Vector2(124, 92)
		card.tooltip_text = "%s\n%s" % [feed["name"], feed["desc"]]
		card.set_meta("feed_index", i)
		card.position = Vector2(i * 132, 0)
		card.size = Vector2(124, 92)
		card.custom_minimum_size = Vector2(124, 92)
		_feed_row.add_child(card)
		_feed_cards.append(card)

		var feed_icon := ArtLibrary.texture_rect(ArtLibrary.feed_texture(String(feed["recipe_id"])), Vector2(52, 52))
		feed_icon.position = Vector2(6, 6)
		card.add_child(feed_icon)

		var title := UiKit.label(String(feed["name"]), 13, feed["color"])
		title.position = Vector2(60, 6)
		title.size = Vector2(58, 46)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(title)

		var count := UiKit.label("x%d" % int(feed["count"]), 17, UiKit.CREAM)
		count.position = Vector2(60, 56)
		count.size = Vector2(58, 24)
		card.add_child(count)

	var auto_unlocked := MetaProgress.has_stat("auto_craft_unlocked")
	_auto_button.visible = auto_unlocked
	if auto_unlocked:
		_auto_button.text = tr("自动合成：开") if InventoryManager.auto_craft_enabled else tr("自动合成：关")
		_auto_button.add_theme_color_override("font_color",
			UiKit.GREEN if InventoryManager.auto_craft_enabled else UiKit.MUTED)
		var recipe := InventoryManager.get_recipe(InventoryManager.auto_recipe_id)
		_auto_recipe_label.text = tr("锁定配方：%s") % (tr(recipe.display_name) if recipe != null else tr("无"))
	else:
		_auto_recipe_label.text = ""


func _refresh_currency() -> void:
	if battle == null:
		return
	_feather_label.text = tr("金羽毛 +%d") % int(round(battle.run_feathers))


func _process(delta: float) -> void:
	if _counting:
		_count_shown = minf(float(_count_target), _count_shown + maxf(1.0, float(_count_target) / 0.9) * delta)
		_count_label.text = tr("本局合计 %d 金羽毛") % int(round(_count_shown))
		if _count_shown >= float(_count_target):
			_counting = false
			_count_label.text = tr("本局合计 %d 金羽毛") % _count_target
			_count_label.scale = Vector2(1.08, 1.08)
			var pop := create_tween()
			pop.tween_property(_count_label, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if battle == null:
		return
	if battle.battle_active:
		_time_label.text = "%d" % int(ceil(battle.time_left))
		_time_label.add_theme_color_override("font_color",
			UiKit.RED if battle.time_left <= 10.0 else UiKit.GOLD)
		_wave_label.text = tr("第 %d 波 · 剩余 %d 秒") % [battle.wave, int(ceil(battle.time_left))]
		if battle.has_boss():
			_wave_label.text = tr("第 %d 波 · BOSS 战") % battle.wave
		_kill_label.text = tr("击杀 %d") % battle.kills
		var ratio: float = clampf(float(battle.nest_hp) / maxf(1.0, float(battle.nest_hp_max)), 0.0, 1.0)
		_nest_fill.size.x = 294.0 * ratio
		_nest_fill.color = Color(0.45, 0.78, 0.45) if ratio > 0.34 else Color(0.9, 0.4, 0.3)
		_nest_label.text = tr("%d / %d 耐久") % [battle.nest_hp, battle.nest_hp_max]
		_feather_label.text = tr("金羽毛 +%d") % int(round(battle.run_feathers))

	if _toast_time > 0.0:
		_toast_time -= delta
		_toast.modulate.a = clampf(_toast_time / 0.5, 0.0, 1.0)

	_update_boss_ui()
	if _boss_banner_time > 0.0:
		_boss_banner_time -= delta
		_boss_banner.modulate.a = clampf(_boss_banner_time / 0.5, 0.0, 1.0)
		if _boss_banner_time <= 0.0:
			_boss_banner.visible = false


# --- 反馈 ---

func _build_toast() -> void:
	_toast = UiKit.label("", 22, Color(1, 0.95, 0.82))
	_toast.position = Vector2(460, 178)
	_toast.size = Vector2(1000, 40)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.modulate.a = 0.0
	_toast.z_index = 130
	add_child(_toast)


func show_toast(message: String) -> void:
	if _toast == null:
		return
	_toast.text = message
	_toast.modulate.a = 1.0
	_toast_time = 2.2


# --- 结算 ---

func _build_settlement() -> void:
	_settlement = Control.new()
	_settlement.mouse_filter = Control.MOUSE_FILTER_STOP
	_settlement.size = Vector2(1920, 1080)
	_settlement.z_index = 200
	_settlement.visible = false
	add_child(_settlement)

	var dim := ColorRect.new()
	dim.color = Color(0.035, 0.022, 0.012, 0.72)
	dim.size = Vector2(1920, 1080)
	_settlement.add_child(dim)

	var card := UiKit.panel(Color(0.18, 0.13, 0.085, 0.99), UiKit.GOLD, 18)
	card.position = Vector2(520, 220)
	card.size = Vector2(880, 620)
	_settlement.add_child(card)

	var title := UiKit.label(tr("本局结算"), 40, UiKit.GOLD)
	title.position = Vector2(0, 26)
	title.size = Vector2(880, 52)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(title)

	var reason := UiKit.label("", 20, UiKit.MUTED)
	reason.name = "Reason"
	reason.position = Vector2(0, 82)
	reason.size = Vector2(880, 30)
	reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(reason)

	var stats := UiKit.label("", 22, UiKit.CREAM)
	stats.name = "Stats"
	stats.position = Vector2(80, 132)
	stats.size = Vector2(720, 280)
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	card.add_child(stats)

	# 本局合计：数字 count-up，配新纪录徽标
	_count_label = UiKit.label(tr("本局合计 0 金羽毛"), 34, UiKit.GOLD)
	_count_label.name = "CountUp"
	_count_label.position = Vector2(0, 416)
	_count_label.size = Vector2(880, 52)
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_count_label.pivot_offset = Vector2(440, 26)
	card.add_child(_count_label)

	_record_label = UiKit.label("", 22, Color(1.0, 0.92, 0.55))
	_record_label.name = "Record"
	_record_label.position = Vector2(0, 468)
	_record_label.size = Vector2(880, 30)
	_record_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(_record_label)

	var hint := UiKit.label(tr("花光金羽毛点亮科技树，下一局会立刻更爽。"), 18, UiKit.MUTED)
	hint.position = Vector2(0, 502)
	hint.size = Vector2(880, 28)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(hint)

	var tech_button := UiKit.button(tr("前往科技树 →"), 24)
	tech_button.position = Vector2(210, 542)
	tech_button.size = Vector2(260, 58)
	tech_button.pressed.connect(func() -> void: battle.go_to_tech_tree())
	card.add_child(tech_button)

	var again_button := UiKit.button(tr("再来一局"), 20)
	again_button.position = Vector2(500, 542)
	again_button.size = Vector2(180, 58)
	again_button.pressed.connect(func() -> void: battle.restart_battle())
	card.add_child(again_button)


func show_settlement(summary: Dictionary) -> void:
	if _settlement == null:
		return
	_settlement.visible = true
	# 结算瞬间把顶部耐久同步到最终值（战斗结束后 _process 不再刷新）
	if battle != null:
		_nest_label.text = tr("%d / %d 耐久") % [battle.nest_hp, battle.nest_hp_max]
		_nest_fill.size.x = 294.0 * clampf(float(battle.nest_hp) / maxf(1.0, float(battle.nest_hp_max)), 0.0, 1.0)
		_nest_fill.color = Color(0.45, 0.78, 0.45) if battle.nest_hp > 1 else Color(0.9, 0.4, 0.3)
		_feather_label.text = tr("金羽毛 +%d") % int(round(battle.run_feathers))
	var reason: Label = _settlement.find_child("Reason", true, false)
	var stats: Label = _settlement.find_child("Stats", true, false)
	var reason_text := tr("时间到 · 本局结束")
	if String(summary.get("reason", "")) == "nest_broken":
		reason_text = tr("鸡舍被攻破！守不住啦")
	elif String(summary.get("reason", "")) == "retreat":
		reason_text = tr("主动撤退，见好就收")
	if battle != null and battle.boss_defeated:
		reason_text = tr("哥布林王已被击破！ · ") + reason_text
	if reason != null:
		reason.text = reason_text
	if stats != null:
		var materials: Dictionary = summary.get("materials", {})
		var material_parts: Array[String] = []
		for material_id in InventoryManager.MATERIAL_ORDER:
			var amount := int(materials.get(material_id, 0))
			if amount > 0:
				material_parts.append("%s x%d" % [InventoryManager.material_name(material_id), amount])
		var material_text := tr("无") if material_parts.is_empty() else tr("、").join(material_parts)
		# v1.2 §2.4：清波 / 全清 / Boss 参与必须单列，否则玩家感知为 0
		var bonus_parts: Array[String] = []
		var wave_bonus := int(summary.get("wave_bonus", 0))
		if wave_bonus > 0:
			bonus_parts.append(tr("清波 ×%d +%d") % [int(summary.get("wave_clears", 0)), wave_bonus])
		var all_clear_bonus := int(summary.get("all_clear_bonus", 0))
		if all_clear_bonus > 0:
			bonus_parts.append(tr("5 波全清 +%d") % all_clear_bonus)
		var boss_participation := int(summary.get("boss_participation", 0))
		if boss_participation > 0:
			bonus_parts.append(tr("Boss 参与 +%d") % boss_participation)
		var bonus_text := "" if bonus_parts.is_empty() else tr("\n守波奖励：%s") % tr("、").join(bonus_parts)
		stats.text = tr("击杀怪物 %d 只　·　本局掉落 %d 金羽毛\n剩余材料转化 %d 金羽毛%s\n\n剩余材料：%s\n\n累计 %d 金羽毛 · 共 %d 局") % [
			int(summary.get("kills", 0)),
			int(summary.get("run_feathers", 0)),
			int(summary.get("leftover", 0)),
			bonus_text,
			material_text,
			MetaProgress.gold_feathers,
			MetaProgress.total_runs,
		]

	# 合计数字 count-up + 新纪录（best_feathers 之前只存档不展示）
	_count_target = int(summary.get("feathers", 0))
	_count_shown = 0.0
	_counting = _count_target > 0
	_count_label.text = tr("本局合计 0 金羽毛")
	_count_label.scale = Vector2.ONE
	var best := int(summary.get("best_feathers", MetaProgress.best_feathers))
	if bool(summary.get("new_record", false)):
		_record_label.text = tr("新纪录！历史最佳 %d 金羽毛") % best
		_record_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
	else:
		_record_label.text = tr("历史最佳 %d 金羽毛") % best
		_record_label.add_theme_color_override("font_color", Color(0.82, 0.78, 0.7))
	if not _counting:
		_count_label.text = tr("本局合计 %d 金羽毛") % _count_target


# --- 按钮回调 ---

func _on_craft_pressed() -> void:
	if InventoryManager.craft():
		_refresh_inventory()


func _on_auto_craft_pressed() -> void:
	InventoryManager.auto_craft_enabled = not InventoryManager.auto_craft_enabled
	AudioManager.play_click()
	_refresh_inventory()


func _mute_text() -> String:
	return tr("音效：关") if GameSettings.muted else tr("音效：开")


func _refresh_settings_buttons() -> void:
	if _mute_button != null:
		_mute_button.text = _mute_text()
		_mute_button.icon = ArtLibrary.icon("sound_off" if GameSettings.muted else "sound_on")
	if _speed_button != null:
		_speed_button.text = tr("倍速 %s") % GameSettings.speed_text()
		_speed_button.add_theme_color_override("font_color",
			UiKit.GREEN if GameSettings.speed_index > 0 else UiKit.MUTED)


func _on_mute_pressed() -> void:
	GameSettings.toggle_mute()


func _on_speed_pressed() -> void:
	AudioManager.play_click()
	GameSettings.cycle_speed()


func _on_retreat_pressed() -> void:
	AudioManager.play_click()
	if battle != null:
		battle.end_battle("retreat")


# --- 给战斗场景用的接口 ---

func get_loot_target(material_id: String) -> Vector2:
	if not _material_chips.has(material_id):
		return Vector2(200, 950)
	var chip: Panel = _material_chips[material_id]["panel"]
	return chip.global_position + chip.size * 0.5
