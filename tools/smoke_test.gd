extends Node
# 无头逻辑自检（不依赖 UI）：配方 / 投喂 / 蛋规格 / 科技购买 / 存档
# 运行：godot --headless --path . res://tools/SmokeTest.tscn

const HenScene: PackedScene = preload("res://scenes/entities/Hen.tscn")
const LootScene: PackedScene = preload("res://scenes/entities/LootOrb.tscn")
const BattleSceneScript: GDScript = preload("res://scenes/battle/BattleScene.gd")
const HEN_NORMAL: Resource = preload("res://resources/hens/normal_hen.tres")

var _failures: int = 0
var _checks: int = 0
var _backup_path: String = ""


func _ready() -> void:
	_backup_save()
	MetaProgress.reset_progress()

	_test_recipes()
	_test_crafting()
	_test_hen_feeding()
	_test_feed_effects()
	_test_egg_specs()
	_test_feathers_and_nest()
	_test_loot_magnet()
	await _test_nest_breach()
	_test_tech_tree()
	_test_save_roundtrip()

	MetaProgress.reset_progress()
	_restore_save()

	print("---------------------------------------------")
	print("[smoke] 检查项 %d，失败 %d" % [_checks, _failures])
	print("[smoke] 结果：%s" % ("PASS" if _failures == 0 else "FAIL"))
	get_tree().quit(0 if _failures == 0 else 1)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		print("[smoke] OK   %s" % message)
	else:
		_failures += 1
		print("[smoke] FAIL %s" % message)


func _backup_save() -> void:
	if FileAccess.file_exists(MetaProgress.SAVE_PATH):
		_backup_path = MetaProgress.SAVE_PATH + ".smoke_backup"
		DirAccess.copy_absolute(ProjectSettings.globalize_path(MetaProgress.SAVE_PATH),
			ProjectSettings.globalize_path(_backup_path))


func _restore_save() -> void:
	if _backup_path != "":
		DirAccess.copy_absolute(ProjectSettings.globalize_path(_backup_path),
			ProjectSettings.globalize_path(MetaProgress.SAVE_PATH))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_backup_path))


func _test_recipes() -> void:
	_check(InventoryManager.recipes.size() == 6, "配方数量为 6")
	InventoryManager.start_run()
	InventoryManager.materials["grain"] = 4
	InventoryManager.materials["ember"] = 2
	InventoryManager.materials["iron"] = 2

	InventoryManager.fill_slot("grain")
	InventoryManager.fill_slot("grain")
	var recipe: RecipeData = InventoryManager.matched_recipe()
	_check(recipe != null and recipe.recipe_id == "gold_corn", "谷粒 + 谷粒 → 饱满金玉米")
	_check(InventoryManager.get_material("grain") == 2, "填入合成槽会先扣除材料")

	InventoryManager.clear_slots()
	_check(InventoryManager.get_material("grain") == 4, "清空合成槽会退还材料")

	InventoryManager.fill_slot("ember")
	InventoryManager.fill_slot("iron")
	_check(InventoryManager.matched_recipe() != null
		and InventoryManager.matched_recipe().recipe_id == "rage_pill", "赤焰晶 + 秘银屑 → 狂暴辣椒丸")
	InventoryManager.clear_slots()

	InventoryManager.fill_slot("grain")
	InventoryManager.fill_slot("ember")
	_check(InventoryManager.matched_recipe() != null
		and InventoryManager.matched_recipe().recipe_id == "fire_feed", "谷粒 + 赤焰晶 → 爆辣火饲料")
	InventoryManager.clear_slots()

	InventoryManager.fill_slot("grain")
	InventoryManager.fill_slot("spark")
	_check(InventoryManager.matched_recipe() == null, "谷粒 + 雷光尘 没有配方（负例）")
	InventoryManager.clear_slots()


func _test_crafting() -> void:
	MetaProgress.reset_progress()
	InventoryManager.start_run()
	InventoryManager.materials["grain"] = 4

	# 定稿：6 个配方默认解锁，不再需要「魔法合成锅」
	InventoryManager.fill_slot("grain")
	InventoryManager.fill_slot("grain")
	_check(InventoryManager.craft(), "配方默认解锁，2 合 1 直接合成")
	_check(InventoryManager.get_feeds().size() == 1, "饲料卡片进入库存")
	var feed: Dictionary = InventoryManager.get_feeds()[0]
	_check(String(feed.get("effect", "")) == "gold_corn", "合成产物效果为 gold_corn")
	_check(int(feed.get("count", 0)) == 1, "未点高效锅时每次产出 1 份")

	# C③ 高效合成锅：每 3 次合成多出 1 份
	MetaProgress.node_levels["alchemy_pot"] = 1
	InventoryManager.start_run()
	InventoryManager.materials["grain"] = 8
	var crafted := 0
	for i in 3:
		InventoryManager.fill_slot("grain")
		InventoryManager.fill_slot("grain")
		InventoryManager.craft()
		crafted = int(InventoryManager.get_feeds()[0]["count"])
	_check(crafted == 4, "高效合成锅：3 次合成共 4 份（实际 %d）" % crafted)
	MetaProgress.node_levels["alchemy_pot"] = 0

	InventoryManager.start_run()
	var before := InventoryManager.get_material("grain")
	InventoryManager.add_material("grain", 1)
	_check(InventoryManager.get_material("grain") == before + 1, "add_material 增加材料数量")


func _test_feathers_and_nest() -> void:
	MetaProgress.reset_progress()
	_check(BattleSceneScript.FEATHER_BY_TIER == {"normal": 1, "elite": 3, "boss": 8},
		"击杀羽毛基础值 1 / 3 / 8（普通 / 精英 / Boss）")
	_check(BattleSceneScript.NEST_MAX_DURABILITY == 3, "鸡舍耐久上限为 3 点")
	_check(is_equal_approx(MetaProgress.get_feather_multiplier(), 1.0), "默认击杀羽毛倍率 ×1.0")
	MetaProgress.node_levels["gold_plunder"] = 1
	_check(is_equal_approx(MetaProgress.get_feather_multiplier(), 1.25), "黄金掠夺 Lv1 → ×1.25")
	MetaProgress.node_levels["gold_plunder"] = 2
	_check(is_equal_approx(MetaProgress.get_feather_multiplier(), 1.55), "黄金掠夺 Lv2 → ×1.55")
	MetaProgress.node_levels["gold_plunder"] = 3
	_check(is_equal_approx(MetaProgress.get_feather_multiplier(), 1.90), "黄金掠夺 Lv3 → ×1.90")
	MetaProgress.node_levels["gold_plunder"] = 0


func _test_loot_magnet() -> void:
	MetaProgress.reset_progress()
	MetaProgress.node_levels["auto_magnet"] = 1
	_check(int(MetaProgress.get_stat("magnet_level")) == 1, "自动磁铁 Lv1 属性生效")
	var orb: Node2D = LootScene.instantiate()
	orb.setup("grain", Vector2(100, 100), 1)
	_check(is_equal_approx(orb.flight_time, 0.15), "磁铁 Lv1：拾取飞行 0.15 秒")
	orb.setup("grain", Vector2(100, 100), 2)
	_check(is_equal_approx(orb.flight_time, 0.0), "磁铁 Lv2：瞬时拾取")
	orb.free()
	MetaProgress.node_levels["auto_magnet"] = 0


func _test_nest_breach() -> void:
	# 直接挂一场真实战斗场景，验证「3 点耐久 + 撞鸡舍自毁 + 归零当帧结算」
	var battle: Node = load("res://scenes/battle/BattleScene.tscn").instantiate()
	add_child(battle)
	await get_tree().process_frame
	_check(battle.nest_hp == 3 and battle.nest_hp_max == 3, "开战时鸡舍耐久 3 / 3")
	battle.elapsed = 45.0
	_check(String(battle._pick_tier(true)) == "boss", "40 秒后必定刷出 Boss（单次）")
	battle.elapsed = 0.0

	var intruder := Node2D.new()
	intruder.position = Vector2(600, 540)
	add_child(intruder)
	battle.on_enemy_breached(intruder)
	_check(battle.nest_hp == 2, "敌人冲进鸡舍扣 1 点耐久")
	battle.on_enemy_breached(intruder)
	_check(battle.nest_hp == 1, "第二次冲入扣到 1 点")
	battle.on_enemy_breached(intruder)
	_check(not battle.battle_active, "耐久归零当帧提前结算")
	_check(String(battle.summary.get("reason", "")) == "鸡舍被攻破", "结算原因为鸡舍被攻破")
	_check(int(battle.summary.get("feathers", -1))
		== int(battle.summary.get("run_feathers", 0)) + int(battle.summary.get("leftover", 0)),
		"被攻破时收益全额结算（击杀 + 材料折算）")
	intruder.queue_free()
	battle.queue_free()
	await get_tree().process_frame


func _test_hen_feeding() -> void:
	MetaProgress.node_levels["rage_lay"] = 0
	var hen: Node = HenScene.instantiate()
	hen.setup(HEN_NORMAL, null, 0)
	_check(hen.satiety < hen.data.lay_satiety, "母鸡初始未吃饱")

	InventoryManager.start_run()
	hen.satiety = 0.0
	hen.feed_material("grain")
	_check(is_equal_approx(hen.satiety, 10.0), "喂谷粒 +10 饱腹度")
	_check(InventoryManager.get_material("grain") == 9, "喂食消耗 1 份谷粒")

	hen.satiety = 0.0
	for i in 5:
		hen.feed_material("grain")
	_check(hen.satiety >= hen.data.max_satiety - 0.01 or hen.rage_timer > 0.0, "连喂谷粒可填满饱腹度")
	_check(hen.rage_timer == 0.0, "未解锁狂暴科技时不会狂暴")

	MetaProgress.node_levels["rage_lay"] = 1
	hen.satiety = 40.0
	hen.feed_material("grain")
	_check(hen.rage_timer > 5.0, "解锁狂暴后吃满 50 饲料触发 6 秒狂暴")
	MetaProgress.node_levels["rage_lay"] = 0

	InventoryManager.start_run()
	InventoryManager.materials["ember"] = 2
	hen.satiety = 0.0
	hen.feed_material("ember")
	_check(hen.mods.size() >= 1, "喂赤焰晶会给下一颗蛋附加火系词条")
	hen.free()


func _test_feed_effects() -> void:
	var hen: Node = HenScene.instantiate()
	hen.setup(HEN_NORMAL, null, 0)
	hen.satiety = 0.0

	hen.feed_special({"effect": "gold_corn", "name": "饱满金玉米"})
	_check(hen.satiety >= 30.0, "饱满金玉米 +30 饱腹度")

	hen.feed_special({"effect": "armor_knight", "name": "重甲铁饲料"})
	var armor_mod: Dictionary = hen.mods[hen.mods.size() - 1]
	_check(bool(armor_mod.get("shield", false)) and String(armor_mod.get("unit_kind", "")) == "knight",
		"重甲铁饲料写入护盾骑士词条")

	hen.feed_special({"effect": "fire_mage", "name": "爆辣火饲料"})
	var fire_mod: Dictionary = hen.mods[hen.mods.size() - 1]
	_check(bool(fire_mod.get("splash", false)) and String(fire_mod.get("unit_kind", "")) == "mage",
		"爆辣火饲料写入溅射火法词条")

	hen.feed_special({"effect": "double_yolk", "name": "双黄变异豆"})
	var yolk_mod: Dictionary = hen.mods[hen.mods.size() - 1]
	_check(bool(yolk_mod.get("double_yolk", false)), "双黄变异豆标记双黄蛋")

	hen.feed_special({"effect": "giant_egg", "name": "巨无霸蛋粮"})
	_check(is_equal_approx(hen.charge_timer, 2.0), "巨无霸蛋粮让母鸡蓄力 2 秒")

	hen.feed_special({"effect": "rage_charge", "name": "狂暴辣椒丸"})
	_check(hen.rage_timer >= 3.0, "狂暴辣椒丸立刻充能 50% 狂暴槽")

	# 测试不同词条产出的蛋规格
	var spec_white: Dictionary = hen._build_spec(false)
	_check(int(spec_white["max_hits"]) >= 3, "白蛋至少需要砸 3 下")
	var spec_giant: Dictionary = hen._build_spec(true)
	_check(int(spec_giant["max_hits"]) == 8, "巨无霸蛋需要砸 8 下")
	_check(int(spec_giant["star"]) == 2, "巨无霸蛋直接出 2 星大英雄")
	hen.free()


func _test_egg_specs() -> void:
	var hen: Node = HenScene.instantiate()
	hen.setup(HEN_NORMAL, null, 0)
	var spec: Dictionary = hen._build_spec(false)
	var quality: int = int(spec["quality"])
	var expected: int = [3, 5, 8][clampi(quality, 0, 2)]
	_check(int(spec["max_hits"]) == expected, "蛋的耐久与品质匹配（品质 %d → %d 下）" % [quality, expected])
	_check(int(spec["star"]) >= 1 and int(spec["star"]) <= 3, "英雄星级在 1~3 之间")
	hen.free()


func _test_tech_tree() -> void:
	MetaProgress.reset_progress()
	_check(MetaProgress.get_level("root_hen") == 1, "根节点默认点亮")
	_check(MetaProgress.is_unlocked("hammer_dmg_1"), "根节点后排节点可购买")
	_check(not MetaProgress.is_unlocked("hammer_splash"), "前置未点亮时后续节点锁定")

	var cost := MetaProgress.cost_for("hammer_dmg_1")
	MetaProgress.add_feathers(cost)
	_check(MetaProgress.purchase("hammer_dmg_1"), "金羽毛足够时购买成功")
	_check(MetaProgress.get_level("hammer_dmg_1") == 1, "节点等级 +1")
	_check(is_equal_approx(MetaProgress.get_stat("hammer_damage"), 2.0), "砸蛋伤害属性 1 → 2")
	_check(MetaProgress.is_unlocked("hammer_splash"), "点亮前置后解锁震荡波")

	_check(not MetaProgress.purchase("hammer_dmg_1"), "已满级节点不能重复购买")
	_check(not MetaProgress.purchase("hammer_splash"), "金羽毛不足时购买失败")

	MetaProgress.add_feathers(9999)
	var cost_first := MetaProgress.cost_for("nest_speed")
	MetaProgress.purchase("nest_speed")
	var cost_second := MetaProgress.cost_for("nest_speed")
	_check(cost_second > cost_first, "多级节点价格随等级上涨")
	_check(MetaProgress.get_stat("lay_speed_mult") > 0.0, "下蛋速度加成生效")

	_check(MetaProgress.purchase("hero_training"), "购买英雄训练")
	_check(MetaProgress.purchase("merge_3"), "购买三合一升星")
	_check(MetaProgress.purchase("hourglass"), "购买续航沙漏")
	_check(is_equal_approx(MetaProgress.get_battle_duration(), 90.0), "续航沙漏让单局 60 → 90 秒")

	# 定稿差异：节点数量 / A③ 价格 / C③ C④ D④ 数据
	_check(MetaProgress.node_order.size() == 20, "科技树 = 19 个可购买节点 + root（共 20）")
	_check(MetaProgress.cost_for("hammer_dmg_2") == 60, "A③ 重击秒破价格 60")
	_check(MetaProgress.get_node_data("alchemy_pot").stat_key == "merge_output_bonus",
		"C③ 高效合成锅提供 merge_output_bonus")
	_check(MetaProgress.get_node_data("auto_magnet").max_level == 2, "C④ 自动磁铁最高 2 级")
	_check(MetaProgress.get_node_data("auto_craft").prerequisite_ids.has("auto_magnet"),
		"C⑤ 一键自动合成前置为 C④ 自动磁铁")

	MetaProgress.reset_progress()
	_check(MetaProgress.gold_feathers == 0 and MetaProgress.get_level("hammer_dmg_1") == 0, "重置存档清空进度")


func _test_save_roundtrip() -> void:
	MetaProgress.reset_progress()
	MetaProgress.add_feathers(123)
	MetaProgress.node_levels["nest_speed"] = 2
	MetaProgress.settle_run(10, 5)
	MetaProgress.save_game()

	var feathers := MetaProgress.gold_feathers
	var runs := MetaProgress.total_runs
	MetaProgress.gold_feathers = 0
	MetaProgress.total_runs = 0
	MetaProgress.node_levels["nest_speed"] = 0
	MetaProgress.load_game()
	_check(MetaProgress.gold_feathers == feathers, "存档读回：金羽毛一致")
	_check(MetaProgress.total_runs == runs, "存档读回：局数一致")
	_check(MetaProgress.get_level("nest_speed") == 2, "存档读回：节点等级一致")
