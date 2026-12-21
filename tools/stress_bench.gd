extends Node
# Day 11 性能压测：200 单位同屏，一键复现「帧时间 / FPS / 分配」
#
# 用法（headless 测 CPU 侧帧预算）：
#   godot --headless --path . res://tools/StressBench.tscn -- --label=after
# 用法（带渲染，测端到端帧率；需要可用的 DISPLAY）：
#   godot --path . res://tools/StressBench.tscn -- --label=after-render
#
# 可调参数（都走 --key=value）：
#   --units=200      同屏敌人数量
#   --heroes=40      同屏英雄数量
#   --frames=600     采样帧数（预热后）
#   --warmup=120     预热帧数（不采样）
#   --label=run      输出文件后缀
#   --out=res://perf/day11  输出目录
#   --churn=30       每秒击杀数（驱动敌人 / 掉落物 / 跳字的对象churn）
#   --lay=3          每秒下蛋数
#   --hammer=12      每秒砸蛋次数
#
# 只调用两个版本都存在的公开接口（_spawn_enemy / lay_egg / try_hammer …），
# 因此同一份脚本可以直接在优化前后两个提交上跑，拿到可对比的数字。

const BATTLE_SCENE := "res://scenes/battle/BattleScene.tscn"
const DEFAULT_OUT_DIR := "res://perf/day11"
const RNG_SEED := 20261221

var units: int = 200
var hero_target: int = 40
var record_frames: int = 600
var warmup_frames: int = 120
var churn_per_sec: float = 30.0
var lay_per_sec: float = 3.0
var hammer_per_sec: float = 12.0
var label: String = "run"
var out_dir: String = DEFAULT_OUT_DIR
# 归因用开关：关掉 HUD 的每帧刷新，测量它对帧时间的贡献
var profile_nohud: bool = false

var _battle: Node
var _started: bool = false
var _frame_index: int = -1
var _last_usec: int = 0
var _finished: bool = false
var _recording: bool = false
var _sanity: Dictionary = {}

var _frame_ms: Array[float] = []
var _object_counts: Array[int] = []

var _mem_start: float = 0.0
var _mem_end: float = 0.0
var _obj_start: int = 0
var _obj_end: int = 0
var _obj_peak: int = 0
var _orphan_start: int = 0
var _orphan_end: int = 0
var _pool_created_start: int = 0

var _kill_acc: float = 0.0
var _lay_acc: float = 0.0
var _hammer_acc: float = 0.0
var _hero_kind_cycle: int = 0


func _ready() -> void:
	_parse_args()
	seed(RNG_SEED)
	Engine.max_fps = 0
	Engine.time_scale = 1.0
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	MetaProgress.reset_progress()

	var scene: PackedScene = load(BATTLE_SCENE)
	_battle = scene.instantiate()
	add_child(_battle)
	await get_tree().process_frame
	if profile_nohud:
		var hud: Node = _battle.get_node_or_null("UI/BattleHUD")
		if hud != null:
			hud.set_process(false)

	# 优化后的版本有对象池：先按目标规模预热，确保稳态测量不含一次性实例化
	if _battle.has_method("prewarm_pools"):
		_battle.prewarm_pools(16, hero_target + 24, units + 16, 96)
	if _battle.has_method("pool_stats"):
		_pool_created_start = _pool_created_total()

	# 关掉会提前结束本局的机制，让压测窗口稳定在 200 单位同屏
	_battle.time_left = 1.0e9
	_battle.total_time = 1.0e9
	_battle.nest_hp = 999
	_battle.nest_hp_max = 999
	_battle._boss_spawned = true

	# 先跑一小段功能自检（索敌 / 溅射 / 砸蛋点选），确认改动没有把战斗链路弄坏
	await _run_sanity()

	_spawn_units()
	_started = true
	_last_usec = Time.get_ticks_usec()
	print("[bench] 目标：%d 敌人 / %d 英雄 / %d 帧采样（预热 %d 帧）/ 显示后端 %s" % [
		units, hero_target, record_frames, warmup_frames, DisplayServer.get_name(),
	])
	print("[bench] 功能自检：%s" % JSON.stringify(_sanity))


# 功能自检：1 名火法 + 4 只挤在一起的敌人（覆盖索敌 + 溅射伤害），
# 再单独验证「点击 → 物理点选 → 破壳」这条砸蛋链路。
# 两个版本共用同一段脚本，方便对比改动前后的战斗行为是否一致。
func _run_sanity() -> void:
	for i in 4:
		_battle._spawn_enemy("normal")
		var enemy: Variant = _battle.enemies[_battle.enemies.size() - 1]
		enemy.position = Vector2(1180.0 + float(i % 2) * 30.0, 500.0 + float(i / 2) * 30.0)
		enemy.max_hp = 500.0
		enemy.hp = 500.0
	await get_tree().process_frame
	var hp_before: Array[float] = []
	for i in 4:
		hp_before.append(float(_battle.enemies[i].hp))

	_battle._spawn_heroes_from_egg({"unit_kind": "mage", "star": 1, "quality": 0}, Vector2(1050, 515))
	var hero: Variant = _battle.heroes[0]
	var hero_hp_before := float(hero.hp)
	for i in 120:
		await get_tree().process_frame

	var total_damage := 0.0
	var damaged_targets := 0
	for i in 4:
		var enemy: Variant = _battle.enemies[i]
		var lost: float = hp_before[i] - float(enemy.hp)
		total_damage += lost
		if lost > 0.0:
			damaged_targets += 1
	_sanity["splash_damage"] = snappedf(total_damage, 0.1)
	_sanity["damaged_targets"] = damaged_targets
	_sanity["hero_damage_taken"] = snappedf(hero_hp_before - float(hero.hp) if is_instance_valid(hero) else hero_hp_before, 0.1)

	# 清掉自检单位
	for i in 4:
		if _battle.enemies.size() > 0:
			_battle.damage_enemy(_battle.enemies[0], 1.0e9, false)
	if is_instance_valid(hero):
		_battle.damage_hero(hero, 1.0e9)
	await get_tree().process_frame

	# 砸蛋点选：白蛋 3 下破壳，验证 hammer 的物理点选链路
	var hens: Array = _battle.hens
	if not hens.is_empty() and _battle.eggs.is_empty():
		_battle.lay_egg(hens[0], {"quality": 0, "max_hits": 3, "star": 1, "unit_kind": "knight"})
		await get_tree().process_frame
		var egg: Variant = _battle.eggs[0]
		# 等蛋滚到槽位、物理变换同步后再砸
		for i in 30:
			await get_tree().process_frame
		var hits := 0
		for i in 3:
			if _battle.try_hammer(egg.global_position):
				hits += 1
			await get_tree().process_frame
		_sanity["hammer_hits"] = hits
		_sanity["egg_hatched"] = (not is_instance_valid(egg)) or bool(egg._hatched)
	# 清掉自检产生的英雄 / 蛋 / 掉落物
	for hero_ref in _battle.heroes.duplicate():
		_battle.damage_hero(hero_ref, 1.0e9)
	for egg_ref in _battle.eggs.duplicate():
		if is_instance_valid(egg_ref):
			_battle.try_hammer(egg_ref.global_position)
	for i in 3:
		await get_tree().process_frame


func _parse_args() -> void:
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--") or not arg.contains("="):
			continue
		var key := arg.substr(2, arg.find("=") - 2)
		var value := arg.substr(arg.find("=") + 1)
		match key:
			"units":
				units = int(value)
			"heroes":
				hero_target = int(value)
			"frames":
				record_frames = int(value)
			"warmup":
				warmup_frames = int(value)
			"label":
				label = value
			"out":
				out_dir = value
			"churn":
				churn_per_sec = float(value)
			"lay":
				lay_per_sec = float(value)
			"hammer":
				hammer_per_sec = float(value)
			"nohud":
				profile_nohud = value == "1"


func _process(delta: float) -> void:
	if not _started or _finished or _battle == null:
		return
	_frame_index += 1
	var now := Time.get_ticks_usec()
	if _frame_index > 0 and _recording:
		_frame_ms.append(float(now - _last_usec) / 1000.0)
		var objs := int(Performance.get_monitor(Performance.OBJECT_COUNT))
		_object_counts.append(objs)
		_obj_peak = maxi(_obj_peak, objs)
	_last_usec = now

	if not _recording and _frame_index >= warmup_frames:
		_recording = true
		_mem_start = Performance.get_monitor(Performance.MEMORY_STATIC)
		_obj_start = int(Performance.get_monitor(Performance.OBJECT_COUNT))
		_orphan_start = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	_drive(delta)

	if _recording and _frame_ms.size() >= record_frames:
		_finish()


# --- 压测负载：数量维持 + 击杀 / 下蛋 / 砸蛋 churn ---

func _drive(delta: float) -> void:
	_keep_enemy_count()
	_keep_hero_count()
	_kill_acc += delta * churn_per_sec
	while _kill_acc >= 1.0:
		_kill_acc -= 1.0
		_kill_one_enemy()
	_lay_acc += delta * lay_per_sec
	while _lay_acc >= 1.0:
		_lay_acc -= 1.0
		_lay_one_egg()
	_hammer_acc += delta * hammer_per_sec
	while _hammer_acc >= 1.0:
		_hammer_acc -= 1.0
		_hammer_one_egg()


func _spawn_units() -> void:
	for i in units:
		_spawn_enemy()
	for i in hero_target:
		_spawn_hero()


func _keep_enemy_count() -> void:
	var enemies: Array = _battle.enemies
	while enemies.size() < units:
		_spawn_enemy()


func _spawn_enemy() -> void:
	_battle._spawn_enemy("normal")
	var enemies: Array = _battle.enemies
	if enemies.is_empty():
		return
	# 压测单位不参与正常击杀结算：血量拉满，只由 bench 主动回收
	var enemy: Variant = enemies[enemies.size() - 1]
	enemy.max_hp = 1.0e12
	enemy.hp = 1.0e12


func _keep_hero_count() -> void:
	var heroes: Array = _battle.heroes
	while heroes.size() < hero_target:
		_spawn_hero()


func _spawn_hero() -> void:
	var kinds := ["knight", "mage", "archer"]
	var kind: String = kinds[_hero_kind_cycle % kinds.size()]
	_hero_kind_cycle += 1
	var pos := Vector2(randf_range(1000.0, 1560.0), randf_range(300.0, 800.0))
	_battle._spawn_heroes_from_egg({"unit_kind": kind, "star": 1, "quality": 0}, pos)


func _kill_one_enemy() -> void:
	var enemies: Array = _battle.enemies
	if enemies.is_empty():
		return
	var enemy: Variant = enemies[0]
	# 只回收普通怪，Boss 不在压测口径里
	if enemy == null or not is_instance_valid(enemy) or String(enemy.tier) == "boss":
		enemies.remove_at(0)
		return
	_battle.damage_enemy(enemy, 1.0e12, false)


func _lay_one_egg() -> void:
	var hens: Array = _battle.hens
	var eggs: Array = _battle.eggs
	if hens.is_empty() or eggs.size() >= 12:
		return
	var hen: Variant = hens[randi() % hens.size()]
	if hen == null or not is_instance_valid(hen):
		return
	_battle.lay_egg(hen, hen._build_spec(false))


func _hammer_one_egg() -> void:
	var eggs: Array = _battle.eggs
	if eggs.is_empty():
		return
	var egg: Variant = eggs[randi() % eggs.size()]
	if egg == null or not is_instance_valid(egg):
		return
	_battle.try_hammer(egg.global_position)


func _pool_created_total() -> int:
	var stats: Dictionary = _battle.pool_stats()
	var total := 0
	for key in stats.keys():
		total += int(stats[key][0])
	return total


# --- 采样汇总 ---

func _finish() -> void:
	_finished = true
	_mem_end = Performance.get_monitor(Performance.MEMORY_STATIC)
	_obj_end = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	_orphan_end = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var sorted_ms := _frame_ms.duplicate()
	sorted_ms.sort()
	var avg := _average(_frame_ms)
	var over_60 := 0
	var over_30 := 0
	for v in _frame_ms:
		if v > 16.667:
			over_60 += 1
		if v > 33.333:
			over_30 += 1

	var report := {
		"label": label,
		"engine": Engine.get_version_info().get("string", ""),
		"display": DisplayServer.get_name(),
		"units": units,
		"heroes": hero_target,
		"frames": _frame_ms.size(),
		"warmup": warmup_frames,
		"frame_ms": {
			"avg": snappedf(avg, 0.001),
			"p50": snappedf(_percentile(sorted_ms, 0.50), 0.001),
			"p95": snappedf(_percentile(sorted_ms, 0.95), 0.001),
			"p99": snappedf(_percentile(sorted_ms, 0.99), 0.001),
			"max": snappedf(sorted_ms[sorted_ms.size() - 1], 0.001),
			"min": snappedf(sorted_ms[0], 0.001),
		},
		"cpu_fps": snappedf(1000.0 / maxf(avg, 0.001), 0.1),
		"frame_budget_pct": snappedf(avg / 16.667 * 100.0, 0.1),
		"jank": {
			"over_16_7ms": over_60,
			"over_33_3ms": over_30,
		},
		"objects": {
			"start": _obj_start,
			"end": _obj_end,
			"delta": _obj_end - _obj_start,
			"peak": _obj_peak,
			"orphan_start": _orphan_start,
			"orphan_end": _orphan_end,
		},
		"memory_static_mb": {
			"start": snappedf(_mem_start / 1048576.0, 0.01),
			"end": snappedf(_mem_end / 1048576.0, 0.01),
			"delta": snappedf((_mem_end - _mem_start) / 1048576.0, 0.01),
			"per_frame_kb": snappedf((_mem_end - _mem_start) / 1024.0 / maxf(1.0, float(_frame_ms.size())), 0.01),
		},
		"battle": {
			"kills": int(_battle.kills),
			"spawned": int(_battle.spawned),
			"enemies_alive": _battle.enemies.size(),
			"heroes_alive": _battle.heroes.size(),
			"eggs": _battle.eggs.size(),
			"loot_nodes": _battle._pool_loot.active_count(),
			"vfx_nodes": _battle.get_node("World/Vfx").get_child_count(),
		},
		"sanity": _sanity,
	}

	if _battle.has_method("pool_stats"):
		var stats: Dictionary = _battle.pool_stats()
		report["pool"] = {
			"created_total": _pool_created_total(),
			"created_during_window": _pool_created_total() - _pool_created_start,
			"detail": stats,
		}
	if _battle.juice != null and _battle.juice.has_method("perf_stats"):
		report["juice"] = _battle.juice.perf_stats()

	_save(report)
	_print_summary(report)
	get_tree().quit(0)


func _average(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	var total := 0.0
	for v in values:
		total += v
	return total / float(values.size())


func _percentile(sorted_values: Array[float], p: float) -> float:
	if sorted_values.is_empty():
		return 0.0
	var idx := clampi(int(round(float(sorted_values.size() - 1) * p)), 0, sorted_values.size() - 1)
	return sorted_values[idx]


func _save(report: Dictionary) -> void:
	var absolute_dir := ProjectSettings.globalize_path(out_dir)
	DirAccess.make_dir_recursive_absolute(absolute_dir)
	var json_path := absolute_dir.path_join("bench_%s.json" % label)
	var file := FileAccess.open(json_path, FileAccess.WRITE)
	if file == null:
		push_warning("[bench] 无法写入 %s" % json_path)
		return
	file.store_string(JSON.stringify(report, "  "))
	file.close()

	var csv_path := absolute_dir.path_join("bench_%s_frames.csv" % label)
	var csv := FileAccess.open(csv_path, FileAccess.WRITE)
	if csv != null:
		csv.store_line("frame,frame_ms,objects")
		for i in _frame_ms.size():
			csv.store_line("%d,%.3f,%d" % [i, _frame_ms[i], _object_counts[i]])
		csv.close()
	print("[bench] 已写入 %s" % json_path)


func _print_summary(report: Dictionary) -> void:
	var f: Dictionary = report["frame_ms"]
	print("---------------------------------------------")
	print("[bench] %d 敌人 / %d 英雄 / %d 帧（%s）" % [units, hero_target, report["frames"], label])
	print("[bench] 帧时间 ms：avg %.2f | p50 %.2f | p95 %.2f | p99 %.2f | max %.2f" % [
		f["avg"], f["p50"], f["p95"], f["p99"], f["max"],
	])
	print("[bench] CPU 帧率上限（1000/avg）：%.1f FPS" % report["cpu_fps"])
	print("[bench] 60 FPS 预算占用 %.1f%% | 超 16.7ms %d 帧 / 超 33.3ms %d 帧" % [
		report["frame_budget_pct"], report["jank"]["over_16_7ms"], report["jank"]["over_33_3ms"],
	])
	var o: Dictionary = report["objects"]
	print("[bench] 对象数 %d → %d（Δ%+d，峰值 %d）| 孤儿节点 %d → %d" % [
		o["start"], o["end"], o["delta"], o["peak"], o["orphan_start"], o["orphan_end"],
	])
	var m: Dictionary = report["memory_static_mb"]
	print("[bench] 静态内存 %.2f → %.2f MB（Δ%+.2f，%.2f KB/帧）" % [
		m["start"], m["end"], m["delta"], m["per_frame_kb"],
	])
	if report.has("pool"):
		var p: Dictionary = report["pool"]
		print("[bench] 对象池创建 %d 个（采样窗口内新增 %d）" % [
			p["created_total"], p["created_during_window"],
		])
	if report.has("juice"):
		var j: Dictionary = report["juice"]
		print("[bench] 特效耗时 ms：p95 %.3f | p99 %.3f | max %.3f（帧内累计，采样 %d 帧）" % [
			j["frame_ms"]["p95"], j["frame_ms"]["p99"], j["frame_ms"]["max"], j["samples"],
		])
	print("---------------------------------------------")
