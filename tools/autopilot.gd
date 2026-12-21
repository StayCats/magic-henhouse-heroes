extends Node
# 开发用自动演示 / 回归驱动（仅带 --autoplay 启动时挂载）
# 作用：无头模式下自动打完「喂鸡 → 砸蛋 → 战斗 → 掉落 → 结算 → 科技树购买」若干局，
# 并在结束时打印验证报告，方便 CI / 命令行确认整条闭环没有断。

const MAX_RUNS := 4
const TICK := 0.12
# v1.4 §2：人类玩家模型——每次投喂动作间隔 0.75s（v1.3 每 0.12s 投喂一次，等效吞吐远高于真人）
const FEED_INTERVAL := 0.75
# v1.6：一次投喂动作喂「一把」（最多 5 份），对应真人抓一把材料拖到鸡身上
# 目的：把投喂吞吐从 80 份/60s 提到 300 份/60s，让母鸡按 1.6s 冷却满负荷下蛋，
# 而不是「等到饱腹 <20 才补一份」导致下蛋率掉到 0.63/s（v1.5 实测）
const FEED_BATCH := 5

var _mode: String = "battle"
var _timer: float = 0.0
var _feed_cd: float = 0.0
var _max_runs: int = MAX_RUNS
var _run_eggs: int = 0
var _run_buffed: int = 0
var _run_gold: int = 0
var _run_feeds: int = 0
var _run_loot: int = 0
var _start_hammer: int = 1
var _capture: bool = false
var _cap_battle: bool = false
var _cap_tech: bool = false
var _cap_settlement: bool = false
var _cap_boss: bool = false
var _cap_boss_warning: bool = false
var _switched: bool = false
var _purchase_guard: int = 0
# 科技树实例购买后写入、下一局战斗实例打印后清空（跨场景传递）
static var _run_spent: int = 0
static var _run_purchases: Array = []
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
	for arg in args:
		if arg.begins_with("--runs="):
			_max_runs = maxi(1, int(arg.get_slice("=", 1)))
	if _mode == "battle":
		_run_eggs = 0
		_run_loot = 0
		_start_hammer = int(MetaProgress.get_stat("hammer_damage"))
	EventBus.egg_laid.connect(_on_egg_laid)
	EventBus.egg_hatched.connect(_on_egg_hatched)
	EventBus.hero_spawned.connect(_on_hero_spawned)
	EventBus.loot_collected.connect(_on_loot_collected)
	EventBus.feed_crafted.connect(_on_feed_crafted)
	EventBus.tech_purchased.connect(_on_tech_purchased)
	EventBus.boss_spawned.connect(_on_boss_spawned)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	EventBus.battle_ended.connect(_on_battle_ended)
	print("[autopilot] 启动，模式=%s，时间倍率=%.1f，目标局数=%d" % [_mode, Engine.time_scale, _max_runs])
	if not args.has("--autoplay"):
		push_warning("AutoPilot 已挂载但未带 --autoplay 参数")


func _process(delta: float) -> void:
	_feed_cd = maxf(0.0, _feed_cd - delta)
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
			_print_run_csv(battle)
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

	# 2) 喂最饿的母鸡：全场材料至少留 2 份给下一轮合成；v1.4 起投喂动作间隔 0.75s
	var hungry: Node2D = null
	for hen in battle.get_hens():
		if is_instance_valid(hen) and hen.is_hungry():
			hungry = hen
			break
	var fed := 0
	if hungry != null and _feed_cd <= 0.0:
		if InventoryManager.total_materials() > 2:
			for material_id in ["grain", "ember", "spark", "iron"]:
				if InventoryManager.get_material(material_id) <= 0:
					continue
				while fed < FEED_BATCH and InventoryManager.get_material(material_id) > 0 and hungry.is_hungry():
					if not battle.drop_material_on_hen(material_id, hungry.global_position):
						break
					fed += 1
				if fed > 0:
					break
		# 3) 有饲料就直接投喂（优先喂最饿的鸡）
		if fed == 0 and not InventoryManager.get_feeds().is_empty():
			if battle.drop_feed_on_hen(0, hungry.global_position):
				fed = 1
	if fed > 0:
		_feed_cd = FEED_INTERVAL
		_run_feeds += fed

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
				if MetaProgress.gold_feathers < MetaProgress.cost_for("hammer_dmg_2"):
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
		# 记录本局科技花费与购买明细（跨场景传给下一局战斗实例打印）
		var cost := MetaProgress.cost_for(pick)
		var title := String(MetaProgress.get_node_data(pick).title)
		if scene.try_purchase(pick):
			_run_spent += cost
			_run_purchases.append("%s Lv%d (%d)" % [title, MetaProgress.get_level(pick), cost])
			print("[tech] run=%d %s Lv%d cost=%d" % [
				MetaProgress.total_runs, pick, MetaProgress.get_level(pick), cost,
			])
		return
	_next_run(scene)


func _next_run(scene: Variant) -> void:
	# 没有能买的了：进入下一局；跑满目标局数后输出报告并退出
	if MetaProgress.total_runs >= _max_runs:
		if not _reported:
			_reported = true
			_print_report()
		get_tree().quit()
		return
	_purchase_guard = 0
	print("[autopilot] 前往下一局（已累计 %d 局，金羽毛 %d）" % [MetaProgress.total_runs, MetaProgress.gold_feathers])
	scene.start_next_run()


# v1.4：逐局 CSV 指标（字段与 v1.3 报告对齐，便于直接复用分析脚本）
func _print_run_csv(battle: Variant) -> void:
	var s: Dictionary = battle.summary
	var spawned := int(s.get("spawned", 0))
	var killed := int(s.get("kills", 0))
	var breached_n := int(s.get("breached", 0))
	var timed_out := int(s.get("timed_out", 0))
	var conservation_gap := spawned - killed - breached_n - timed_out
	var boss_pct := 0.0
	if bool(s.get("boss_defeated", false)):
		boss_pct = 100.0
	elif float(s.get("boss_hp_total", 0.0)) > 0.0:
		boss_pct = clampf(100.0 - float(s.get("boss_hp_left_pct", 0.0)), 0.0, 100.0)
	if int(_report["runs"]) == 1:
		print("[csv-header] 局次,时长s,结束原因,击杀,越界,局末存活,小怪存活,Boss存活,刷出,守恒差,金羽毛,击杀羽毛,材料折算,清波,全清,Boss参与,材料总计,科技花费,购买明细,耐久,Boss承伤%,Boss击破秒,下蛋,锤伤等级,附魔蛋,金蛋,投喂数")
	print("[csv] %d,%.2f,%s,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%s,%d/%d,%.1f,%.1f,%d,%d,%d,%d,%d" % [
		int(s.get("run_index", 0)), float(s.get("time_used", 0.0)), String(s.get("reason", "")),
		killed, breached_n, timed_out, int(s.get("timed_out_minion", 0)), int(s.get("boss_alive", 0)),
		spawned, conservation_gap, int(s.get("feathers", 0)), int(s.get("run_feathers", 0)),
		int(s.get("leftover", 0)), int(s.get("wave_clears", 0)),
		1 if bool(s.get("all_clear", false)) else 0,
		int(s.get("boss_participation", 0)), _run_loot, _run_spent,
		"; ".join(PackedStringArray(_run_purchases)),
		int(s.get("nest_hp", 0)), int(s.get("nest_hp_max", 0)), boss_pct,
		float(s.get("boss_kill_time", -1.0)), _run_eggs, _start_hammer,
		_run_buffed, _run_gold, _run_feeds,
	])
	_run_spent = 0
	_run_purchases.clear()
	_run_buffed = 0
	_run_gold = 0
	_run_feeds = 0


func _on_battle_ended(_summary: Dictionary) -> void:
	pass


# 用绑定方法连接信号：节点释放后会自动断开，避免跨局统计被重复累加
func _on_egg_laid(egg: Node) -> void:
	_report["eggs_laid"] += 1
	_run_eggs += 1
	# v1.6：附魔蛋（带 egg_mod 的蛋：盾/溅射/双黄/加血/攻速）与金蛋分开计数，
	# 用来验证「投喂次数 → 附魔蛋数量」这条链路是否回到 v1.3 水平
	var spec: Dictionary = {}
	if egg != null and "spec" in egg:
		spec = egg.spec
	if int(spec.get("quality", 0)) > 0:
		_run_gold += 1
	if bool(spec.get("shield", false)) or bool(spec.get("splash", false)) \
			or bool(spec.get("double_yolk", false)) or float(spec.get("hp_mult", 1.0)) > 1.0 \
			or float(spec.get("atk_speed_bonus", 0.0)) > 0.0:
		_run_buffed += 1


func _on_egg_hatched(_spec: Dictionary) -> void:
	_report["eggs_hatched"] += 1


func _on_hero_spawned(_hero: Node) -> void:
	_report["heroes"] += 1


func _on_loot_collected(_id: String, amount: int) -> void:
	_report["loot"] += 1
	_run_loot += amount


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
