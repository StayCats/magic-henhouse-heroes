extends Node
# 可视化审计用的固定机位截图工具（仅开发期使用，不进玩法闭环）
# 用法：
#   godot --path . res://tools/VisualCapture.tscn -- --shots=/abs/out
# 输出：battle_start / battle / boss_warning / boss / settlement / tech 六张定帧 + 3 帧连续动画
# 所有状态由固定随机种子与固定站位构造，便于 before / after 逐像素对齐。

const BATTLE_SCENE: PackedScene = preload("res://scenes/battle/BattleScene.tscn")
const TECH_SCENE: PackedScene = preload("res://scenes/tech_tree/TechTreeScene.tscn")

const CAPTURE_SIZE := Vector2i(1920, 1080)
# 表阵站位：左鸡舍 / 中孵化 / 右战场，与参考图构图一致
const HERO_SPOTS := [Vector2(1008, 372), Vector2(1088, 540), Vector2(1012, 706)]
const ENEMY_SPOTS := [Vector2(1612, 356), Vector2(1684, 452), Vector2(1602, 548),
	Vector2(1696, 644), Vector2(1618, 744), Vector2(1736, 540)]

var _shots_dir: String = ""
var _capture: bool = true


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots_dir = arg.get_slice("=", 1)
		elif arg == "--no-shots":
			_capture = false
	if _shots_dir == "":
		_shots_dir = "user://shots"
	DirAccess.make_dir_recursive_absolute(_shots_dir)
	seed(20261222)
	Engine.time_scale = 1.0

	await _run_battle_start()
	_prepare_full_progress()
	await _run_battle_tableau()
	await _run_walk_showcase()
	await _run_boss_warning()
	await _run_boss_tableau()
	await _run_settlement()
	await _run_tech_tree()

	print("[capture] 完成，输出目录：%s" % _shots_dir)
	get_tree().quit(0)


func _prepare_full_progress() -> void:
	MetaProgress.reset_progress()
	# 3 窝满编 + 火鸡 / 金鸡，保证截图里三种母鸡都出现
	MetaProgress.node_levels["extra_nest"] = 2
	MetaProgress.node_levels["fire_hen"] = 1
	MetaProgress.node_levels["gold_hen"] = 1
	MetaProgress.node_levels["hammer_dmg_1"] = 1
	MetaProgress.node_levels["hero_training"] = 1
	MetaProgress.node_levels["auto_hammer"] = 1
	MetaProgress.gold_feathers = 46


func _spawn_battle() -> Node:
	var scene: Node = BATTLE_SCENE.instantiate()
	add_child(scene)
	return scene


func _stage_units(battle: Node) -> void:
	# 英雄：骑士 / 弓手 / 法师各一，星级不同，展示材质层次与体型
	var kinds := ["knight", "archer", "mage"]
	for i in kinds.size():
		battle._spawn_heroes_from_egg({"unit_kind": kinds[i], "star": 1 + i}, HERO_SPOTS[i])
		var hero: Variant = battle.heroes[battle.heroes.size() - 1]
		if is_instance_valid(hero):
			# 定桩：截图期间不接战，避免受击闪白污染测量
			hero.move_speed = 0.0
	# 敌人：普通 / 精英，站位固定；攻击归零 + 血量拉满，避免闪白脏画面
	for i in ENEMY_SPOTS.size():
		var tier := "elite" if i == 5 else "normal"
		battle._spawn_enemy(tier)
		var enemy: Variant = battle.enemies[battle.enemies.size() - 1]
		if is_instance_valid(enemy):
			enemy.position = ENEMY_SPOTS[i]
			enemy.attack = 0.0
			enemy.attack_interval = 9999.0
			enemy.max_hp = 99999.0
			enemy.hp = 99999.0
	# 蛋：白 / 金 / 彩虹 / 巨蛋，落在孵化区四个槽位
	var specs := [
		{"quality": 0, "max_hits": 3, "star": 1, "unit_kind": "knight"},
		{"quality": 1, "max_hits": 5, "star": 2, "unit_kind": "archer"},
		{"quality": 2, "max_hits": 8, "star": 3, "unit_kind": "mage"},
		{"quality": 2, "max_hits": 8, "star": 2, "unit_kind": "knight", "giant": true},
	]
	var slots := [3, 4, 7, 9]
	for i in specs.size():
		battle._place_egg(specs[i], slots[i], battle._slot_position(slots[i]))
	# 停止继续刷怪，保持表阵稳定
	battle._spawn_timer = 9999.0
	battle.time_left = 42.0


func _run_battle_start() -> void:
	# 开局态：只有 1 只土鸡，另外 2 个鸡窝盖着未扩建木板
	MetaProgress.reset_progress()
	var battle := _spawn_battle()
	await _frames(40)
	await _shot("battle_start")
	_remove(battle)


func _run_battle_tableau() -> void:
	var battle := _spawn_battle()
	await _frames(2)
	_stage_units(battle)
	await _frames(45)
	_dump_state(battle)
	await _shot("battle")
	# 连续四帧用于「静止帧占比」测量
	for i in 4:
		await _frames(12)
		await _shot("battle_anim_%d" % i)
	_remove(battle)


func _run_walk_showcase() -> void:
	# 行走循环展示：清空敌人，三个英雄一起向右推进
	var battle := _spawn_battle()
	await _frames(2)
	battle._spawn_timer = 9999.0
	var kinds := ["knight", "archer", "mage"]
	for i in kinds.size():
		battle._spawn_heroes_from_egg({"unit_kind": kinds[i], "star": 1},
			Vector2(760 + i * 70, 392 + i * 166))
	for enemy in battle.enemies.duplicate():
		battle.release_enemy(enemy)
	await _frames(26)
	await _shot("battle_walk")
	_remove(battle)


func _run_boss_warning() -> void:
	var battle := _spawn_battle()
	await _frames(2)
	_stage_units(battle)
	battle._spawn_timer = 9999.0
	# 直接把镜头切到第 5 波预警态，避免等待 40 秒
	battle.wave = 5
	battle._begin_boss_warning()
	await _frames(18)
	await _shot("boss_warning")
	_remove(battle)


func _run_boss_tableau() -> void:
	var battle := _spawn_battle()
	await _frames(2)
	_stage_units(battle)
	battle.wave = 5
	battle._spawn_boss()
	await _frames(40)
	_dump_state(battle)
	await _shot("boss")
	_remove(battle)


func _run_settlement() -> void:
	var battle := _spawn_battle()
	await _frames(2)
	_stage_units(battle)
	await _frames(20)
	if battle.battle_active:
		battle.end_battle("retreat")
	await _frames(30)
	await _shot("settlement")
	_remove(battle)


func _run_tech_tree() -> void:
	# 点亮几个节点，展示未解锁 / 可买 / 满级三种边框
	MetaProgress.node_levels["nest_speed"] = 2
	MetaProgress.node_levels["gold_hen"] = 1
	MetaProgress.node_levels["hammer_dmg_1"] = 1
	MetaProgress.gold_feathers = 46
	var scene: Node = TECH_SCENE.instantiate()
	add_child(scene)
	await _frames(30)
	await _shot("tech")
	_remove(scene)


func _dump_state(battle: Node) -> void:
	if not OS.get_cmdline_user_args().has("--debug"):
		return
	for hero in battle.heroes:
		if is_instance_valid(hero):
			print("[dbg] HERO %s hp=%.1f flash=%.2f anim=%s pos=%s screen_h=%.1f%%" % [
				hero.data.kind, hero.hp, hero._flash, hero._sprite.animation, hero.global_position,
				_screen_height(hero._sprite)])
	for enemy in battle.enemies:
		if is_instance_valid(enemy):
			print("[dbg] ENEMY %s hp=%.1f anim=%s pos=%s" % [
				enemy.kind, enemy.hp, enemy._sprite.animation, enemy.global_position])
			if enemy.tier == "boss":
				var sprite: AnimatedSprite2D = enemy._sprite
				var xf: Transform2D = sprite.get_global_transform_with_canvas()
				var tex: Texture2D = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
				var size := Vector2(tex.get_size())
				var rect := Rect2(sprite.offset - size * 0.5, size)
				var top_left: Vector2 = xf * rect.position
				var bottom_right: Vector2 = xf * rect.end
				print("[dbg] BOSS rect screen=%.0f..%.0f (h=%.0f, screen %.1f%%) pos=%s sprite_pos=%s scale=%s offset=%s" % [
					top_left.y, bottom_right.y, bottom_right.y - top_left.y,
					(bottom_right.y - top_left.y) / 10.8, enemy.global_position,
					sprite.position, sprite.scale, sprite.offset])
				print("[dbg] BOSS screen_h=%.1f%%" % _screen_height(sprite))
	for hen in battle.hens:
		if is_instance_valid(hen):
			print("[dbg] HEN %s anim=%s flash=%.2f pos=%s" % [
				hen.data.display_name, hen._anim.animation, hen.flash, hen.global_position])


func _screen_height(sprite: AnimatedSprite2D) -> float:
	# 贴图内容占画布比例（128 画布角色 110/128，256 画布母鸡/Boss 220/256）
	var tex: Texture2D = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	var canvas_h := float(tex.get_size().y)
	var content_ratio := 110.0 / 128.0 if canvas_h <= 128.0 else 220.0 / 256.0
	var zoom := 1.08
	return canvas_h * sprite.scale.y * content_ratio * zoom / 1080.0 * 100.0


func _remove(node: Node) -> void:
	if is_instance_valid(node):
		node.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	if image.get_size() != CAPTURE_SIZE:
		image.resize(CAPTURE_SIZE.x, CAPTURE_SIZE.y, Image.INTERPOLATE_BILINEAR)
	var path := _shots_dir.path_join("%s.png" % name)
	if _capture:
		image.save_png(path)
		print("[capture] %s" % path)
