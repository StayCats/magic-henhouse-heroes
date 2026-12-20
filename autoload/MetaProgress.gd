extends Node
# 科技树进度、全局属性加成与本地存档
# 说明：导出版本中 res:// 目录不可靠地列举 .tres（会被打包成 .remap），
# 因此科技节点与配方均使用显式 ID 清单加载。

const SAVE_PATH := "user://magic_henhouse_save.json"
const TECH_NODE_DIR := "res://resources/tech_nodes"

const TECH_NODE_IDS: Array[String] = [
	"root_hen",
	"hammer_dmg_1", "hammer_splash", "hammer_dmg_2", "lucky_last_hit", "auto_hammer",
	"nest_speed", "extra_nest", "fire_hen", "gold_hen", "rage_lay",
	"harvest_drop", "element_drops", "alchemy_pot", "auto_magnet", "auto_craft",
	"hero_training", "merge_3", "hourglass", "gold_plunder",
]

# 所有属性的基础值（未点科技时的数值）
const BASE_STATS := {
	"hammer_damage": 1.0,
	"hammer_splash_radius": 0.0,
	"lucky_gold_chance": 0.0,
	"auto_hammer_interval": 0.0,
	"lay_speed_mult": 0.0,
	"extra_nests": 0.0,
	"fire_hen_unlocked": 0.0,
	"gold_hen_unlocked": 0.0,
	"rage_enabled": 0.0,
	"grain_drop_mult": 0.0,
	"element_drops_unlocked": 0.0,
	# C③ 高效合成锅：合成额外产出（0.34 ≈ 每 3 次合成多出 1 份）
	"merge_output_bonus": 0.0,
	# C④ 自动磁铁：1 = 快速拾取 + 空掉落位 50% 补谷粒，2 = 瞬时拾取 + 100% 补谷粒
	"magnet_level": 0.0,
	"auto_craft_unlocked": 0.0,
	"hero_power_mult": 0.0,
	"merge_unlocked": 0.0,
	"battle_time_bonus": 0.0,
}

# D④ 黄金掠夺：击杀金羽毛倍率（只乘击杀收益，不乘材料折算）
# 逐级数值写在 gold_plunder.tres 的 level_values 里，避免 stat_key 指向不存在的属性
var gold_feathers: int = 0
var total_runs: int = 0
var best_feathers: int = 0
var total_kills: int = 0

var node_levels: Dictionary = {}
var nodes: Dictionary = {}
var node_order: Array[String] = []


func _ready() -> void:
	_load_tech_nodes()
	if OS.get_cmdline_user_args().has("--reset-save"):
		reset_progress()
	else:
		load_game()


func _load_tech_nodes() -> void:
	for node_id in TECH_NODE_IDS:
		var path := "%s/%s.tres" % [TECH_NODE_DIR, node_id]
		var data := load(path) as TechNodeData
		if data == null:
			push_error("科技节点加载失败: %s" % path)
			continue
		if data.node_id != node_id:
			push_warning("科技节点 ID 不一致: %s != %s" % [data.node_id, node_id])
		nodes[node_id] = data
		node_order.append(node_id)
		if not node_levels.has(node_id):
			node_levels[node_id] = 0
	# 根节点自动点亮，作为整棵树的起点
	if nodes.has("root_hen"):
		node_levels["root_hen"] = 1


# --- 查询 ---

func get_node_data(node_id: String) -> TechNodeData:
	return nodes.get(node_id)


func get_level(node_id: String) -> int:
	return int(node_levels.get(node_id, 0))


func is_maxed(node_id: String) -> bool:
	var data: TechNodeData = nodes.get(node_id)
	if data == null:
		return false
	return get_level(node_id) >= data.max_level


func is_unlocked(node_id: String) -> bool:
	var data: TechNodeData = nodes.get(node_id)
	if data == null:
		return false
	if data.prerequisite_ids.is_empty():
		return true
	for pre_id in data.prerequisite_ids:
		if get_level(pre_id) <= 0:
			return false
	return true


func cost_for(node_id: String) -> int:
	var data: TechNodeData = nodes.get(node_id)
	if data == null:
		return 0
	if data.base_cost <= 0:
		return 0
	var level := get_level(node_id)
	return int(round(float(data.base_cost) * pow(data.cost_multiplier, float(level))))


func can_purchase(node_id: String) -> bool:
	return is_unlocked(node_id) and not is_maxed(node_id) and gold_feathers >= cost_for(node_id)


# 全局属性：基础值 + 所有节点等级贡献
func get_stat(key: String) -> float:
	var total: float = float(BASE_STATS.get(key, 0.0))
	for node_id in node_order:
		var data: TechNodeData = nodes[node_id]
		if data != null and data.stat_key == key:
			total += data.value_per_level * float(get_level(node_id))
	return total


func has_stat(key: String) -> bool:
	return get_stat(key) > 0.0


# 单局时长：60 秒，点出「续航沙漏」后 90 秒
func get_battle_duration() -> float:
	return 60.0 + get_stat("battle_time_bonus")


# 击杀羽毛倍率：黄金掠夺 Lv0/1/2/3 → 1.00 / 1.25 / 1.55 / 1.90
# level_values 只存「点亮后」的累计倍率，Lv0 固定 1.0
func get_feather_multiplier() -> float:
	var level := get_level("gold_plunder")
	if level <= 0:
		return 1.0
	var data: TechNodeData = nodes.get("gold_plunder")
	if data == null or data.level_values.is_empty():
		return 1.0
	return data.level_values[clampi(level - 1, 0, data.level_values.size() - 1)]


# --- 购买 / 货币 ---

func add_feathers(amount: int) -> void:
	gold_feathers = max(0, gold_feathers + amount)
	EventBus.currency_changed.emit(gold_feathers)


func purchase(node_id: String) -> bool:
	var data: TechNodeData = nodes.get(node_id)
	if data == null:
		return false
	if not is_unlocked(node_id) or is_maxed(node_id):
		return false
	var cost := cost_for(node_id)
	if gold_feathers < cost:
		return false
	gold_feathers -= cost
	node_levels[node_id] = get_level(node_id) + 1
	EventBus.tech_purchased.emit(node_id, get_level(node_id))
	EventBus.currency_changed.emit(gold_feathers)
	save_game()
	return true


func settle_run(feathers_earned: int, kills: int) -> void:
	gold_feathers += feathers_earned
	total_runs += 1
	total_kills += kills
	best_feathers = max(best_feathers, feathers_earned)
	EventBus.currency_changed.emit(gold_feathers)
	save_game()


# --- 存档 ---

func save_game() -> void:
	var payload := {
		"version": 1,
		"gold_feathers": gold_feathers,
		"total_runs": total_runs,
		"best_feathers": best_feathers,
		"total_kills": total_kills,
		"node_levels": node_levels,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("存档写入失败: %s" % SAVE_PATH)
		return
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var text := file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("存档解析失败，已忽略")
		return
	gold_feathers = int(parsed.get("gold_feathers", 0))
	total_runs = int(parsed.get("total_runs", 0))
	best_feathers = int(parsed.get("best_feathers", 0))
	total_kills = int(parsed.get("total_kills", 0))
	var saved_levels = parsed.get("node_levels", {})
	if typeof(saved_levels) == TYPE_DICTIONARY:
		for node_id in saved_levels.keys():
			if nodes.has(node_id):
				node_levels[node_id] = int(saved_levels[node_id])
	if nodes.has("root_hen"):
		node_levels["root_hen"] = 1


func reset_progress() -> void:
	gold_feathers = 0
	total_runs = 0
	best_feathers = 0
	total_kills = 0
	for node_id in node_order:
		node_levels[node_id] = 0
	if nodes.has("root_hen"):
		node_levels["root_hen"] = 1
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	EventBus.meta_progress_reset.emit()
	save_game()
