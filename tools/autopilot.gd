extends Node
# 开发用自动演示 / 回归驱动（仅带 --autoplay 启动时挂载）
# 作用：无头模式下自动打完「喂鸡 → 砸蛋 → 战斗 → 掉落 → 结算 → 科技树购买」若干局，
# 并在结束时打印验证报告，方便 CI / 命令行确认整条闭环没有断。

const MAX_RUNS := 4
const TICK := 0.12

var _mode: String = "battle"
var _timer: float = 0.0
var _capture: bool = false
var _cap_battle: bool = false
var _cap_tech: bool = false
var _cap_settlement: bool = false
var _cap_boss: bool = false
var _cap_boss_warning: bool = false
var _switched: bool = false
var _purchase_guard: int = 0
static var _report: Dictionary = {
	"eggs_laid": 0, "eggs_hatched": 0, "heroes": 0, "kills": 0,
	"loot": 0, "feeds": 0, "tech_bought": 0, "runs": 0, "errors": 0,
	"boss_spawned": 0, "boss_defeated": 0,
}
static var _reported: bool = false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	Engine.time_scale = 4.0
	_mode = "battle" if get_parent() != null and get_parent().name == "BattleScene" else "tech"
	_capture = args.has("--capture")
	EventBus.egg_laid.connect(_on_egg_laid)
	EventBus.egg_hatched.connect(_on_egg_hatched)
	EventBus.hero_spawned.connect(_on_hero_spawned)
	EventBus.loot_collected.connect(_on_loot_collected)
	EventBus.feed_crafted.connect(_on_feed_crafted)
	EventBus.tech_purchased.connect(_on_tech_purchased)
	EventBus.boss_spawned.connect(_on_boss_spawned)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	EventBus.battle_ended.connect(_on_battle_ended)
	print("[autopilot] 启动，模式=%s，时间倍率=%.1f" % [_mode, Engine.time_scale])
	if not args.has("--autoplay"):
		push_warning("AutoPilot 已挂载但未带 --autoplay 参数")


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = TICK
	if _mode == "battle":
		_drive_battle()
	else:
		_drive_tech_tree()


func _drive_battle() -> void:
	var battle: Variant = get_parent()
	if battle == null:
		return
	if not battle.battle_active:
		if not _switched:
			_switched = true
			_report["runs"] += 1
			_report["kills"] += battle.kills
			print("[autopilot] 第 %d 局结束：%s，用时 %.1fs，击杀 %d，鸡舍耐久 %d / %d，获得金羽毛 %d" % [
				MetaProgress.total_runs, String(battle.summary.get("reason", "")),
				float(battle.summary.get("time_used", 0.0)), battle.kills,
				int(battle.summary.get("nest_hp", 0)), int(battle.summary.get("nest_hp_max", 0)),
				int(battle.summary.get("feathers", 0)),
			])
			if _capture:
				_save_shot("settlement")
			if int(battle.summary.get("boss_hp_total", 0)) > 0 or bool(battle.summary.get("boss_defeated", false)):
				print("[autopilot] Boss 结算：击破=%s，剩余 HP %.0f / %.0f" % [
					str(bool(battle.summary.get("boss_defeated", false))),
					float(battle.summary.get("boss_hp_left", 0.0)),
					float(battle.summary.get("boss_hp_total", 0.0)),
				])
			get_tree().create_timer(1.0, true, false, true).timeout.connect(
				func() -> void: battle.go_to_tech_tree())
		return

	# 1) 先把合成槽补满（材料预留 2 份给合成，避免被直喂吃光）
	if InventoryManager.craft_slots.is_empty():
		var recipe_id := "gold_corn"
		if InventoryManager.get_material("ember") > 0 and InventoryManager.get_material("iron") > 0:
			recipe_id = "rage_pill"
		elif InventoryManager.get_material("ember") > 0 and InventoryManager.get_material("spark") > 0:
			recipe_id = "double_yolk"
		elif InventoryManager.get_material("grain") > 0 and InventoryManager.get_material("iron") > 0:
			recipe_id = "armor_feed"
		var recipe: RecipeData = InventoryManager.get_recipe(recipe_id)
		if recipe != null:
			InventoryManager.fill_slot(recipe.input_a)
			InventoryManager.fill_slot(recipe.input_b)
			if InventoryManager.craft_slots.size() == 2:
				InventoryManager.craft()

	# 2) 喂最饿的母鸡：全场材料至少留 2 份给下一轮合成
	var hungry: Node2D = null
	for hen in battle.get_hens():
		if is_instance_valid(hen) and hen.is_hungry():
			hungry = hen
			break
	if hungry != null and InventoryManager.total_materials() > 2:
		for material_id in ["grain", "ember", "spark", "iron"]:
			if InventoryManager.get_material(material_id) > 0:
				if battle.drop_material_on_hen(material_id, hungry.global_position):
					break

	# 3) 有饲料就直接投喂（优先喂最饿的鸡）
	if not InventoryManager.get_feeds().is_empty() and hungry != null:
		battle.drop_feed_on_hen(0, hungry.global_position)

	# 截图（仅 --capture 调试用）
	if _capture and not _cap_battle and battle.elapsed > 12.0:
		_cap_battle = true
		_save_shot("battle")
	if _capture and not _cap_boss_warning and battle.boss_warning_active():
		_cap_boss_warning = true
		_save_shot("boss_warning")
	if _capture and not _cap_boss and battle.has_boss():
		_cap_boss = true
		_save_shot("boss")

	# 4) 砸所有蛋
	for egg in battle.eggs:
		if is_instance_valid(egg) and not egg.is_queued_for_deletion():
			battle.try_hammer(egg.global_position)


func _drive_tech_tree() -> void:
	var scene: Variant = get_parent()
	if scene == null:
		return
	var affordable: Array = scene.affordable_node_ids()
	if _capture and _purchase_guard >= 4 and not _cap_tech:
		_cap_tech = true
		_save_shot("tech_tree")
	if not affordable.is_empty() and _purchase_guard < 200:
		_purchase_guard += 1
		var pick := ""
		# v1.3 §3.4：harvest 10 → dmg_1 15 → element 20 → splash 40 → dmg_2 60
		var wanted_list: Array[String] = ["harvest_drop", "hammer_dmg_1", "element_drops",
			"hammer_splash", "hammer_dmg_2"]
		# 一锤链未完成前不买填充节点，避免 nest_speed / alchemy 抢走第 4 局的 100 点
		if MetaProgress.get_level("hammer_dmg_2") > 0:
			wanted_list.append_array(["alchemy_pot", "auto_magnet", "nest_speed", "hero_training"])
		for wanted in wanted_list:
			if not affordable.has(wanted) or MetaProgress.is_maxed(wanted):
				continue
			# 链式断言：element 必须有 harvest；A③ 必须「震荡波已买 且 余额 ≥60」
			if wanted == "element_drops" and MetaProgress.get_level("harvest_drop") <= 0:
				continue
			if wanted == "hammer_splash" and MetaProgress.get_level("hammer_dmg_1") <= 0:
				continue
			if wanted == "hammer_dmg_2":
				if MetaProgress.get_level("hammer_splash") <= 0:
					continue
				if MetaProgress.gold_feathers < 60:
					continue
			# harvest_drop 只买首层：把钱留给一锤组合与元素解锁
			if wanted == "harvest_drop" and MetaProgress.get_level("harvest_drop") >= 1:
				continue
			pick = wanted
			break
		if pick.is_empty():
			# 一锤链未完成且买不起链条：攒钱进下一局；链完成后才允许买填充节点
			if MetaProgress.get_level("hammer_dmg_2") <= 0:
				_next_run(scene)
				return
			pick = affordable[0]
		scene.try_purchase(pick)
		return
	_next_run(scene)


func _next_run(scene: Variant) -> void:
	# 没有能买的了：进入下一局；跑满 MAX_RUNS 后输出报告并退出
	if MetaProgress.total_runs >= MAX_RUNS:
		if not _reported:
			_reported = true
			_print_report()
		get_tree().quit()
		return
	_purchase_guard = 0
	print("[autopilot] 前往下一局（已累计 %d 局，金羽毛 %d）" % [MetaProgress.total_runs, MetaProgress.gold_feathers])
	scene.start_next_run()


func _on_battle_ended(_summary: Dictionary) -> void:
	pass


# 用绑定方法连接信号：节点释放后会自动断开，避免跨局统计被重复累加
func _on_egg_laid(_egg: Node) -> void:
	_report["eggs_laid"] += 1


func _on_egg_hatched(_spec: Dictionary) -> void:
	_report["eggs_hatched"] += 1


func _on_hero_spawned(_hero: Node) -> void:
	_report["heroes"] += 1


func _on_loot_collected(_id: String, _amount: int) -> void:
	_report["loot"] += 1


func _on_feed_crafted(_feed: Dictionary) -> void:
	_report["feeds"] += 1


func _on_tech_purchased(_id: String, _level: int) -> void:
	_report["tech_bought"] += 1


func _on_boss_spawned(_enemy: Node) -> void:
	_report["boss_spawned"] += 1


func _on_boss_defeated() -> void:
	_report["boss_defeated"] += 1


func _save_shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	var path := OS.get_temp_dir().path_join("magic_henhouse_%s.png" % shot_name)
	image.save_png(path)
	print("[autopilot] 截图已保存: %s (%dx%d)" % [path, image.get_width(), image.get_height()])


func _print_report() -> void:
	print("==================== 自动验证报告 ====================")
	print("累计局数: %d" % MetaProgress.total_runs)
	print("本驱动观测: 下蛋 %d / 破壳 %d / 英雄 %d / 击杀 %d / 掉落物 %d / 合成饲料 %d / 科技购买 %d / Boss 出现 %d / Boss 击破 %d" % [
		_report["eggs_laid"], _report["eggs_hatched"], _report["heroes"], _report["kills"],
		_report["loot"], _report["feeds"], _report["tech_bought"],
		_report["boss_spawned"], _report["boss_defeated"],
	])
	print("金羽毛余额: %d" % MetaProgress.gold_feathers)
	print("已点亮节点:")
	for node_id in MetaProgress.node_order:
		var level := MetaProgress.get_level(node_id)
		if level > 0:
			print("  - %s Lv%d" % [node_id, level])
	print("砸蛋伤害=%.0f 单局时长=%.0f 母鸡数=%.0f 击杀羽毛倍率=%.2f 合成=默认解锁 磁铁Lv=%d 自动锤=%.1f" % [
		MetaProgress.get_stat("hammer_damage"), MetaProgress.get_battle_duration(),
		MetaProgress.get_stat("extra_nests") + 1.0,
		MetaProgress.get_feather_multiplier(),
		int(MetaProgress.get_stat("magnet_level")),
		MetaProgress.get_stat("auto_hammer_interval"),
	])
	print("==================== 报告结束 ====================")
