extends SceneTree
# 一次性数据生成工具：把 20 个科技节点 / 6 个配方 / 3 种母鸡 / 3 种英雄写成 .tres
# 运行：godot --headless --path . --script res://tools/gen_resources.gd

func _initialize() -> void:
	for dir in ["res://resources/tech_nodes", "res://resources/recipes", "res://resources/hens", "res://resources/units"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	_gen_tech_nodes()
	_gen_recipes()
	_gen_hens()
	_gen_units()
	print("[gen] 资源生成完成")
	quit()


func _save(res: Resource, path: String) -> void:
	var err := ResourceSaver.save(res, path)
	if err != OK:
		push_error("保存失败 %s (%d)" % [path, err])
	else:
		print("[gen] %s" % path)


func _tech(node_id: String, title: String, desc: String, branch: String, pos: Vector2,
		stat_key: String, value: float, max_level: int, cost: int, prereq: Array[String],
		mult: float = 1.0, level_values: Array[float] = []) -> void:
	var data := TechNodeData.new()
	data.node_id = node_id
	data.title = title
	data.description = desc
	data.branch = branch
	data.grid_pos = pos
	data.stat_key = stat_key
	data.value_per_level = value
	data.level_values = level_values
	data.max_level = max_level
	data.base_cost = cost
	data.cost_multiplier = mult
	data.prerequisite_ids = prereq
	_save(data, "res://resources/tech_nodes/%s.tres" % node_id)


func _gen_tech_nodes() -> void:
	# 中央根节点
	_tech("root_hen", "启程：第一只土鸡",
		"喂谷粒 → 下蛋 → 砸 3 下破壳 → 英雄冲锋。整棵科技树从这里生长。",
		"root", Vector2(0, 0), "", 0.0, 1, 0, [])

	# A 砸蛋大师（左）
	_tech("hammer_dmg_1", "铁锤加固", "每次砸蛋伤害 +1（1 → 2）",
		"a_hammer", Vector2(-300, 0), "hammer_damage", 1.0, 1, 45, ["root_hen"])
	_tech("hammer_splash", "震荡波", "砸蛋时震裂 100px 内的其他蛋，各造成 1 点伤害",
		"a_hammer", Vector2(-560, 0), "hammer_splash_radius", 100.0, 1, 80, ["hammer_dmg_1"])
	_tech("hammer_dmg_2", "重击秒破", "砸蛋伤害 +1（2 → 3，普通白蛋一锤秒破）",
		"a_hammer", Vector2(-820, 0), "hammer_damage", 1.0, 1, 120, ["hammer_splash"])
	_tech("lucky_last_hit", "幸运最后一击", "破壳时 20% 概率让破壳英雄额外提升 1 星",
		"a_hammer", Vector2(-1080, 0), "lucky_gold_chance", 0.2, 1, 100, ["hammer_dmg_2"])
	_tech("auto_hammer", "自动敲蛋小木锤", "每 1.5 秒自动敲击一颗蛋 1 下，解放双手",
		"a_hammer", Vector2(-1340, 0), "auto_hammer_interval", 1.5, 1, 150, ["lucky_last_hit"])

	# B 魔法鸡舍（上）
	_tech("nest_speed", "营养鸡窝", "母鸡下蛋速度 +30%",
		"b_henhouse", Vector2(0, -300), "lay_speed_mult", 0.3, 3, 20, ["root_hen"], 1.8)
	_tech("extra_nest", "扩建 2 号鸡窝", "解锁第二只母鸡（普通土鸡）",
		"b_henhouse", Vector2(0, -560), "extra_nests", 1.0, 1, 45, ["nest_speed"])
	_tech("fire_hen", "进化：烈焰火鸡", "解锁烈焰火鸡：下蛋更快，火系蛋池",
		"b_henhouse", Vector2(0, -820), "fire_hen_unlocked", 1.0, 1, 90, ["extra_nest"])
	_tech("gold_hen", "进化：黄金王冠鸡", "解锁黄金王冠鸡：金蛋率大幅提升",
		"b_henhouse", Vector2(0, -1080), "gold_hen_unlocked", 1.0, 1, 150, ["fire_hen"])
	_tech("rage_lay", "狂暴下蛋机制", "吃满 50 饲料触发 6 秒机关枪吐蛋",
		"b_henhouse", Vector2(0, -1340), "rage_enabled", 1.0, 1, 200, ["gold_hen"])

	# C 炼金投喂（下）
	_tech("harvest_drop", "丰收掉落", "基础谷粒掉率 +50%",
		"c_alchemy", Vector2(0, 300), "grain_drop_mult", 0.5, 3, 25, ["root_hen"], 1.8)
	_tech("element_drops", "解锁元素掉落", "怪物开始掉落赤焰晶 / 雷光尘 / 秘银屑",
		"c_alchemy", Vector2(0, 560), "element_drops_unlocked", 1.0, 1, 50, ["harvest_drop"])
	_tech("alchemy_pot", "高效合成锅", "每 3 次合成多出 1 份饲料（3 次产出 4 份）",
		"c_alchemy", Vector2(0, 820), "merge_output_bonus", 0.34, 1, 35, ["element_drops"])
	_tech("auto_magnet", "自动磁铁", "Lv1：拾取飞行 0.4 秒 → 0.15 秒，空掉落位 50% 补成谷粒；Lv2：瞬时拾取，空掉落位 100% 补成谷粒",
		"c_alchemy", Vector2(0, 1080), "magnet_level", 1.0, 2, 60, ["alchemy_pot"], 1.8)
	_tech("auto_craft", "一键自动合成", "锁定常用配方自动合成，不累手",
		"c_alchemy", Vector2(0, 1340), "auto_craft_unlocked", 1.0, 1, 160, ["auto_magnet"])

	# D 骑士军团（右）
	_tech("hero_training", "英雄训练", "全英雄攻击 / 血量 +25%",
		"d_legion", Vector2(300, 0), "hero_power_mult", 0.25, 3, 25, ["root_hen"], 1.8)
	_tech("merge_3", "原地 3 合 1 升星", "3 个同类型同星英雄自动融合升星，变大变强",
		"d_legion", Vector2(560, 0), "merge_unlocked", 1.0, 1, 70, ["hero_training"])
	_tech("hourglass", "续航沙漏", "单局时间 60 秒 → 90 秒",
		"d_legion", Vector2(820, 0), "battle_time_bonus", 30.0, 1, 120, ["merge_3"])
	_tech("gold_plunder", "黄金掠夺", "击杀金羽毛 ×1.25 / ×1.55 / ×1.90（只作用于击杀收益，不含材料折算）",
		"d_legion", Vector2(1080, 0), "", 0.0, 3, 180, ["hourglass"], 1.6, [1.25, 1.55, 1.9])


func _recipe(recipe_id: String, name: String, desc: String, a: String, b: String,
		effect: String, color: Color) -> void:
	var data := RecipeData.new()
	data.recipe_id = recipe_id
	data.display_name = name
	data.description = desc
	data.input_a = a
	data.input_b = b
	data.effect = effect
	data.color = color
	_save(data, "res://resources/recipes/%s.tres" % recipe_id)


func _gen_recipes() -> void:
	_recipe("gold_corn", "饱满金玉米", "直接 +30 饱腹度，下颗蛋品质提升 1 档（白→金）",
		"grain", "grain", "gold_corn", Color(0.98, 0.82, 0.3))
	_recipe("armor_feed", "重甲铁饲料", "下颗蛋必出高血量前排骑士，破壳自带护盾",
		"grain", "iron", "armor_knight", Color(0.63, 0.7, 0.8))
	_recipe("fire_feed", "爆辣火饲料", "下颗蛋必出范围溅射火法，适合应对怪海波次",
		"grain", "ember", "fire_mage", Color(0.95, 0.44, 0.2))
	_recipe("double_yolk", "双黄变异豆", "下颗蛋必为双黄蛋：一次孵出 2 个英雄，自带攻速加成",
		"ember", "spark", "double_yolk", Color(0.86, 0.82, 0.3))
	_recipe("giant_egg", "巨无霸蛋粮", "母鸡憋 2 秒下出超级巨蛋：需多砸 2 下，直接出 2 星大英雄",
		"iron", "iron", "giant_egg", Color(0.66, 0.53, 0.86))
	_recipe("rage_pill", "狂暴辣椒丸", "立刻给该鸡充能 50% 狂暴槽（Egg Fever），触发连环下蛋",
		"ember", "iron", "rage_charge", Color(0.9, 0.24, 0.2))


func _hen(hen_id: String, name: String, body: Color, accent: Color, satiety: float,
		interval: float, gold_chance: float, kind: String, requires: String, desc: String) -> void:
	var data := HenData.new()
	data.hen_id = hen_id
	data.display_name = name
	data.body_color = body
	data.accent_color = accent
	data.lay_satiety = satiety
	data.max_satiety = 50.0
	data.base_lay_interval = interval
	data.gold_egg_chance = gold_chance
	data.default_unit_kind = kind
	data.requires_tech = requires
	data.description = desc
	_save(data, "res://resources/hens/%s.tres" % hen_id)


func _gen_hens() -> void:
	_hen("normal_hen", "普通土鸡", Color(0.96, 0.93, 0.85), Color(0.88, 0.32, 0.25),
		20.0, 1.6, 0.04, "random", "", "最普通的土鸡，吃 2 口谷粒就能下一颗白蛋")
	_hen("fire_hen", "烈焰火鸡", Color(0.95, 0.58, 0.3), Color(0.9, 0.24, 0.15),
		18.0, 1.2, 0.08, "mage", "fire_hen_unlocked", "火系蛋池：更容易下出带火焰溅射的蛋")
	_hen("gold_hen", "黄金王冠鸡", Color(0.98, 0.82, 0.34), Color(0.86, 0.6, 0.16),
		22.0, 1.4, 0.3, "random", "gold_hen_unlocked", "金蛋率大幅提升，稳定产出高星英雄")


func _unit(unit_id: String, name: String, kind: String, hp: float, atk: float,
		interval: float, attack_range: float, speed: float, splash: float,
		body: Color, accent: Color) -> void:
	var data := UnitData.new()
	data.unit_id = unit_id
	data.display_name = name
	data.kind = kind
	data.max_hp = hp
	data.attack = atk
	data.attack_interval = interval
	data.attack_range = attack_range
	data.move_speed = speed
	data.splash_radius = splash
	data.body_color = body
	data.accent_color = accent
	_save(data, "res://resources/units/%s.tres" % unit_id)


func _gen_units() -> void:
	_unit("knight", "小鸡骑士", "knight", 72.0, 9.0, 0.9, 76.0, 128.0, 0.0,
		Color(0.78, 0.83, 0.9), Color(0.35, 0.49, 0.75))
	_unit("archer", "小鸡弓手", "archer", 46.0, 11.0, 0.7, 300.0, 118.0, 0.0,
		Color(0.72, 0.88, 0.68), Color(0.3, 0.55, 0.35))
	_unit("mage", "小鸡火法", "mage", 40.0, 13.0, 1.05, 240.0, 112.0, 92.0,
		Color(0.98, 0.75, 0.55), Color(0.85, 0.33, 0.18))
