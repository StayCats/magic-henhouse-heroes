extends Node
# 本地化自检（Day 12）：一条命令同时做「翻译覆盖」与「伪本地化爆框」两件事
# 运行：godot --headless --path . res://tools/LocaleCheck.tscn
# 1) 扫描代码里的 tr() 调用与 .tres 展示文案，确认 en.po 全覆盖
# 2) 用 Godot 4.8 的 TranslationServer.pseudolocalize() 生成 1.4 倍膨胀文本，
#    实例化战斗 / 科技树，逐个 Label / Button 量宽度与高度，找出爆框

const BATTLE_SCENE := "res://scenes/battle/BattleScene.tscn"
const TECH_TREE_SCENE := "res://scenes/tech_tree/TechTreeScene.tscn"
const TRANSLATION_PATH := "res://locale/en.po"
const SCAN_DIRS: Array[String] = [
	"res://scenes", "res://autoload", "res://resources/scripts", "res://tools",
]
# 允许 2px 的排版误差（字体 hinting / 圆形误差）
const TOLERANCE := 2.0

var _problems: Array[String] = []


func _ready() -> void:
	await get_tree().process_frame
	_check_coverage()
	await _check_pseudo_layout()

	print("---------------------------------------------")
	if _problems.is_empty():
		print("[locale] 结果：PASS（翻译全覆盖，伪本地化无爆框）")
	else:
		for problem in _problems:
			print("[locale] FAIL %s" % problem)
		print("[locale] 结果：FAIL（%d 项）" % _problems.size())
	get_tree().quit(0 if _problems.is_empty() else 1)


# --- 1) 翻译覆盖 ---

func _check_coverage() -> void:
	var translation := load(TRANSLATION_PATH) as Translation
	if translation == null:
		_problems.append("翻译资源无法加载：%s" % TRANSLATION_PATH)
		return
	var table := {}
	for msgid in translation.get_message_list():
		table[String(msgid)] = String(translation.get_message(msgid))

	var missing: Array[String] = []
	var ids := _collect_code_msgids()
	for msgid in ids:
		if not table.has(msgid):
			missing.append(msgid)
	var data_ids := _collect_data_msgids()
	for msgid in data_ids:
		if not table.has(msgid) and not ids.has(msgid):
			missing.append(msgid)

	print("[locale] 代码 msgid %d 条，数据文案 %d 条，语言包 %d 条" % [ids.size(), data_ids.size(), table.size()])
	if not missing.is_empty():
		for msgid in missing:
			_problems.append("缺少翻译：%s" % msgid.replace("\n", "\\n"))


func _collect_code_msgids() -> Array[String]:
	var pattern := RegEx.new()
	pattern.compile("tr\\(\"([^\"]*)\"\\)")
	var ids: Array[String] = []
	for dir in SCAN_DIRS:
		for path in _gd_files(dir):
			var text := FileAccess.get_file_as_string(path)
			for m in pattern.search_all(text):
				var msgid := m.get_string(1).replace("\\n", "\n").replace("\\t", "\t").replace('\\"', '"')
				if not ids.has(msgid):
					ids.append(msgid)
	return ids


func _collect_data_msgids() -> Array[String]:
	var ids: Array[String] = []
	for node_id in MetaProgress.node_order:
		var data: TechNodeData = MetaProgress.get_node_data(node_id)
		if data == null:
			continue
		ids.append(data.title)
		ids.append(data.description)
	for recipe in InventoryManager.recipes:
		ids.append(recipe.display_name)
		ids.append(recipe.description)
	for material_id in InventoryManager.MATERIAL_ORDER:
		# 取原始数据（此时可能已经被翻译过，直接读字典更稳）
		var info: Dictionary = InventoryManager.MATERIAL_INFO[material_id]
		ids.append(String(info["name"]))
		ids.append(String(info["desc"]))
		ids.append(String(info["short"]))
	for hen_path in ["normal_hen", "fire_hen", "gold_hen"]:
		var hen: HenData = load("res://resources/hens/%s.tres" % hen_path)
		if hen != null:
			ids.append(hen.display_name)
			ids.append(hen.description)
	return ids


func _gd_files(dir: String) -> Array[String]:
	var result: Array[String] = []
	var handle := DirAccess.open(dir)
	if handle == null:
		return result
	for file in handle.get_files():
		if file.ends_with(".gd"):
			result.append(dir.path_join(file))
	for sub in handle.get_directories():
		result.append_array(_gd_files(dir.path_join(sub)))
	return result


# --- 2) 伪本地化爆框 ---

func _check_pseudo_layout() -> void:
	if not PseudoLocale.install_pseudo_translation():
		_problems.append("伪本地化语言包生成失败")
		return
	TranslationServer.set_locale(PseudoLocale.PSEUDO_LOCALE)

	for scene_path in [BATTLE_SCENE, TECH_TREE_SCENE]:
		var scene: Node = load(scene_path).instantiate()
		add_child(scene)
		await get_tree().process_frame
		await get_tree().process_frame
		# 结算面板平时隐藏：直接填一份空 summary 把长文案渲染出来一起量
		var hud: Variant = scene.get_node_or_null("UI/BattleHUD")
		if hud != null:
			hud.show_settlement({})
			hud._recipe_panel.visible = true
		await get_tree().process_frame
		_measure_tree(scene, scene_path)
		scene.queue_free()
		await get_tree().process_frame


func _measure_tree(root: Node, scene_path: String) -> void:
	var measured := 0
	for label in root.find_children("*", "Label", true, false):
		measured += _measure_label(label, scene_path)
	for button in root.find_children("*", "Button", true, false):
		measured += _measure_button(button, scene_path)
	print("[locale] %s：量了 %d 个文本控件" % [scene_path.get_file(), measured])


func _measure_label(label: Label, scene_path: String) -> int:
	var text := label.text
	if text.strip_edges().is_empty() or label.size.x <= 0.0 or label.size.y <= 0.0:
		return 0
	# resize_font_to_fit 的控件会自动缩字号，不会爆框
	if label.resize_font_to_fit or label.clip_text:
		return 0
	return _report_overflow(label, label.get_theme_font("font"), label.get_theme_font_size("font_size"),
		text, label.size, label.autowrap_mode != TextServer.AUTOWRAP_OFF,
		"%s :: %s" % [scene_path.get_file(), label.get_path()])


func _measure_button(button: Button, scene_path: String) -> int:
	var text := button.text
	if text.strip_edges().is_empty() or button.size.x <= 0.0:
		return 0
	var font := button.get_theme_font("font")
	var font_size := button.get_theme_font_size("font_size")
	var style := button.get_theme_stylebox("normal")
	var padding := 8.0
	if style != null:
		padding = style.get_margin(SIDE_LEFT) + style.get_margin(SIDE_RIGHT)
	var icon_width := 0.0
	if button.icon != null:
		var texture_width := float(button.icon.get_width())
		var icon_max := float(button.get_theme_constant("icon_max_width"))
		if icon_max > 0.0:
			texture_width = minf(texture_width, icon_max)
		icon_width = texture_width + float(button.get_theme_constant("h_separation"))
	var available := Vector2(maxf(1.0, button.size.x - padding - icon_width), button.size.y)
	return _report_overflow(button, font, font_size, text, available, false,
		"%s :: %s" % [scene_path.get_file(), button.get_path()])


func _report_overflow(control: Control, font: Font, font_size: int, text: String,
		available: Vector2, wrapped: bool, where: String) -> int:
	if font == null or font_size <= 0:
		return 0
	if wrapped:
		var needed := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, available.x, font_size)
		if needed.y > available.y + TOLERANCE:
			_problems.append("爆框(高) %s：需要 %.0f / 可用 %.0f　%s" % [
				where, needed.y, available.y, text.replace("\n", " ⏎ ")])
		return 1
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if width > available.x + TOLERANCE:
		_problems.append("爆框(宽) %s：需要 %.0f / 可用 %.0f　%s" % [
			where, width, available.x, text.replace("\n", " ⏎ ")])
	return 1
