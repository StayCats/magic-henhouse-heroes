extends Node
# 4 种掉落物库存 + 合成饲料库存 + 配方校验

const RECIPE_DIR := "res://resources/recipes"
const RECIPE_IDS: Array[String] = [
	"gold_corn", "armor_feed", "fire_feed", "double_yolk", "giant_egg", "rage_pill",
]

const MATERIAL_ORDER: Array[String] = ["grain", "ember", "spark", "iron"]

const MATERIAL_INFO := {
	"grain": {
		"name": "黄金谷粒", "short": "谷", "satiety": 10.0,
		"color": Color(0.945, 0.784, 0.353),
		"desc": "最基础口粮，+10 饱腹度，产普通兵蛋",
		"egg_mod": {},
	},
	"ember": {
		"name": "赤焰晶", "short": "焰", "satiety": 8.0,
		"color": Color(0.937, 0.376, 0.243),
		"desc": "+8 饱腹度，下颗蛋附带火焰灼烧（范围火法）",
		"egg_mod": {"unit_kind": "mage", "splash": true},
	},
	"spark": {
		"name": "雷光尘", "short": "雷", "satiety": 8.0,
		"color": Color(0.545, 0.784, 0.973),
		"desc": "+8 饱腹度，下颗蛋附带攻速提升",
		"egg_mod": {"atk_speed_bonus": 0.35},
	},
	"iron": {
		"name": "秘银屑", "short": "铁", "satiety": 8.0,
		"color": Color(0.729, 0.784, 0.863),
		"desc": "+8 饱腹度，下颗蛋血量翻倍（重装前排）",
		"egg_mod": {"unit_kind": "knight", "hp_mult": 2.0},
	},
}

var materials: Dictionary = {"grain": 0, "ember": 0, "spark": 0, "iron": 0}
var craft_slots: Array[String] = []
var feeds: Array[Dictionary] = []
var recipes: Array[RecipeData] = []

var auto_craft_enabled: bool = false
var auto_recipe_id: String = "gold_corn"
# 合成额外产出的累积进度（高效合成锅：每 3 次合成多出 1 份）
var _craft_progress: float = 0.0
var last_craft_output: int = 1


func _ready() -> void:
	for recipe_id in RECIPE_IDS:
		var path := "%s/%s.tres" % [RECIPE_DIR, recipe_id]
		var data := load(path) as RecipeData
		if data == null:
			push_error("配方加载失败: %s" % path)
			continue
		recipes.append(data)


func start_run() -> void:
	for material_id in MATERIAL_ORDER:
		materials[material_id] = 0
	craft_slots.clear()
	feeds.clear()
	auto_craft_enabled = false
	_craft_progress = 0.0
	# 开局给 6 份谷粒，保证第一次「喂鸡→下蛋→砸蛋」立刻可玩
	materials["grain"] = 10
	EventBus.inventory_changed.emit()


# --- 材料 ---

func material_name(material_id: String) -> String:
	return tr(String(MATERIAL_INFO.get(material_id, {}).get("name", material_id)))


func material_short(material_id: String) -> String:
	return tr(String(MATERIAL_INFO.get(material_id, {}).get("short", "")))


func material_desc(material_id: String) -> String:
	return tr(String(MATERIAL_INFO.get(material_id, {}).get("desc", "")))


func material_color(material_id: String) -> Color:
	return MATERIAL_INFO.get(material_id, {}).get("color", Color.WHITE)


func get_material(material_id: String) -> int:
	return int(materials.get(material_id, 0))


func add_material(material_id: String, amount: int = 1) -> void:
	if amount <= 0 or not materials.has(material_id):
		return
	materials[material_id] = get_material(material_id) + amount
	EventBus.loot_collected.emit(material_id, amount)
	EventBus.inventory_changed.emit()


func total_materials() -> int:
	var total := 0
	for material_id in MATERIAL_ORDER:
		total += get_material(material_id)
	return total


func consume_material(material_id: String, amount: int = 1) -> bool:
	if get_material(material_id) < amount:
		return false
	materials[material_id] = get_material(material_id) - amount
	EventBus.inventory_changed.emit()
	return true


# --- 合成槽 ---

func fill_slot(material_id: String) -> bool:
	if craft_slots.size() >= 2:
		return false
	if get_material(material_id) <= 0:
		return false
	materials[material_id] = get_material(material_id) - 1
	craft_slots.append(material_id)
	EventBus.inventory_changed.emit()
	return true


func clear_slots() -> void:
	for material_id in craft_slots:
		materials[material_id] = get_material(material_id) + 1
	craft_slots.clear()
	EventBus.inventory_changed.emit()


func remove_slot(index: int) -> void:
	if index < 0 or index >= craft_slots.size():
		return
	var material_id: String = craft_slots[index]
	craft_slots.remove_at(index)
	materials[material_id] = get_material(material_id) + 1
	EventBus.inventory_changed.emit()


func matched_recipe() -> RecipeData:
	if craft_slots.size() != 2:
		return null
	var a: String = craft_slots[0]
	var b: String = craft_slots[1]
	for recipe in recipes:
		if (recipe.input_a == a and recipe.input_b == b) or (recipe.input_a == b and recipe.input_b == a):
			return recipe
	return null


func craft() -> bool:
	var recipe := matched_recipe()
	if recipe == null:
		AudioManager.play_error()
		return false
	craft_slots.clear()

	# 高效合成锅：把 merge_output_bonus 累积成额外产出，平均每 3 次多出 1 份
	var bonus := MetaProgress.get_stat("merge_output_bonus")
	_craft_progress += bonus
	var extra := int(floor(_craft_progress))
	_craft_progress -= float(extra)
	var output := 1 + extra
	last_craft_output = output

	_add_feed(recipe, output)
	AudioManager.play_craft()
	if extra > 0:
		EventBus.toast_requested.emit(tr("高效合成锅：本次多产出 %d 份%s") % [extra, tr(recipe.display_name)])
	EventBus.inventory_changed.emit()
	for feed in get_feeds():
		if String(feed["recipe_id"]) == recipe.recipe_id:
			EventBus.feed_crafted.emit(feed)
			break
	return true


func _add_feed(recipe: RecipeData, amount: int = 1) -> void:
	for feed in feeds:
		if feed["recipe_id"] == recipe.recipe_id:
			feed["count"] = int(feed["count"]) + amount
			return
	var entry := {
		"recipe_id": recipe.recipe_id,
		"name": tr(recipe.display_name),
		"desc": tr(recipe.description),
		"color": recipe.color,
		"effect": recipe.effect,
		"count": amount,
	}
	feeds.append(entry)


func take_feed(index: int) -> Dictionary:
	if index < 0 or index >= feeds.size():
		return {}
	var feed: Dictionary = feeds[index]
	feed["count"] = int(feed["count"]) - 1
	if int(feed["count"]) <= 0:
		feeds.remove_at(index)
	EventBus.inventory_changed.emit()
	return feed


func get_feeds() -> Array[Dictionary]:
	return feeds


# --- 自动合成（科技 C5） ---

func try_auto_craft() -> void:
	if not auto_craft_enabled or not MetaProgress.has_stat("auto_craft_unlocked"):
		return
	if craft_slots.size() == 0:
		var recipe := get_recipe(auto_recipe_id)
		if recipe == null:
			return
		if get_material(recipe.input_a) + get_material(recipe.input_b) < 2:
			return
		fill_slot(recipe.input_a)
		fill_slot(recipe.input_b)
	if craft_slots.size() == 2:
		craft()


func get_recipe(recipe_id: String) -> RecipeData:
	for recipe in recipes:
		if recipe.recipe_id == recipe_id:
			return recipe
	return null
