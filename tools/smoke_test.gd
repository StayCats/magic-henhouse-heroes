extends Node
# 无头逻辑自检（不依赖 UI）：配方 / 投喂 / 蛋规格 / 科技购买 / 存档
# 运行：godot --headless --path . res://tools/SmokeTest.tscn

const HenScene: PackedScene = preload("res://scenes/entities/Hen.tscn")
const HeroScene: PackedScene = preload("res://scenes/entities/HeroUnit.tscn")
const LootScene: PackedScene = preload("res://scenes/entities/LootOrb.tscn")
const BattleSceneScript: GDScript = preload("res://scenes/battle/BattleScene.gd")
const JuiceKitScript: GDScript = preload("res://scenes/vfx/JuiceKit.gd")
const NodeButtonScene: PackedScene = preload("res://scenes/tech_tree/TechNodeButton.tscn")
const HEN_NORMAL: Resource = preload("res://resources/hens/normal_hen.tres")
const UNIT_KNIGHT: Resource = preload("res://resources/units/knight.tres")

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
	await _test_juice_vfx()
	await _test_art_pack()
	await _test_boss_wave()
	await _test_nest_breach()
	_test_tech_tree()
	_test_save_roundtrip()
	_test_tech_stat_keys()
	_test_settings()
	await _test_egg_slot_queue()
	await _test_epic_feel()
	_test_localization()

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


func _test_juice_vfx() -> void:
	var shader: Shader = load("res://assets/shaders/flash_white.gdshader")
	_check(shader != null, "受击闪白 Shader 可加载")
	_check(load("res://scenes/vfx/EggShellBurst.tscn") != null, "蛋壳裂纹粒子场景可加载")
	_check(load("res://scenes/vfx/MergeBeam.tscn") != null, "合星光柱场景可加载")

	var hero: Variant = HeroScene.instantiate()
	add_child(hero)
	await get_tree().process_frame
	_check(hero._sprite != null and hero._sprite.material is ShaderMaterial, "英雄子 Sprite 挂载受击闪白 ShaderMaterial")

	AudioManager.reset_combo()
	AudioManager.play_crack_sfx(1)
	AudioManager.play_crack_sfx(1)
	_check(AudioManager.combo_step == 2, "砸蛋连击会累积升调段数")
	AudioManager.reset_combo()

	var battle: Node = load("res://scenes/battle/BattleScene.tscn").instantiate()
	add_child(battle)
	await get_tree().process_frame
	_check(battle._text_pool.size() == BattleSceneScript.TEXT_POOL_SIZE, "伤害跳字对象池预分配")
	for i in 120:
		battle.spawn_floating_text(Vector2(400, 400), "99999", Color.WHITE, 24)
	_check(battle._text_pool.size() == BattleSceneScript.TEXT_POOL_SIZE, "跳字对象池不会无限增长")
	_check(battle._adaptive_font_size("99999", 24) > 24, "大数字伤害跳字自适应放大")
	_check(battle._adaptive_font_size("1", 24) <= 24, "小数字伤害跳字保持基础字号")
	_check(battle._adaptive_font_size("鸡舍被攻破", 24) <= 24, "长文本跳字自动缩小避免爆框")
	var vfx_before: int = battle.get_node("World/Vfx").get_child_count()
	battle.spawn_egg_shells(Vector2(500, 500), 1, true)
	battle.spawn_merge_beam(Vector2(500, 500), 2)
	_check(battle.get_node("World/Vfx").get_child_count() >= vfx_before + 2, "蛋壳碎片与合星光柱可以生成")

	var base_scale: float = Engine.time_scale
	battle.trigger_hitstop(0.05, 0.5)
	_check(Engine.time_scale < base_scale, "金蛋破壳微顿帧会降低时间倍率")
	battle._release_hitstop()
	_check(is_equal_approx(Engine.time_scale, base_scale), "顿帧结束后恢复时间倍率")
	battle._on_screen_shake(8.0)
	_check(battle._shake >= 8.0, "摄像机震动接收震屏强度")
	hero.queue_free()
	battle.queue_free()
	await get_tree().process_frame


# 美术资产包接入：贴图映射、角色 Sprite、微视差、辉光与灯光预算
func _test_art_pack() -> void:
	_check(ArtLibrary.COURTYARD != null and ArtLibrary.COURTYARD.get_width() == 1920,
		"高调白天庭院底图 1920×1080 可加载")
	_check(ArtLibrary.TECH_TEXTURES.size() == 20, "20 个科技节点图标全覆盖")
	_check(ArtLibrary.FEED_TEXTURES.size() == 6, "6 种饲料图标全覆盖")
	_check(ArtLibrary.DROP_TEXTURES.size() == 4, "4 种材料图标全覆盖")
	_check(ArtLibrary.HEN_ANIM_FRAMES.size() == 3, "3 种母鸡的动画帧齐全")
	_check(ArtLibrary.crack_texture(3) != null, "蛋壳 3 级裂纹贴图可加载")

	var hen: Variant = HenScene.instantiate()
	hen.setup(HEN_NORMAL, null, 0)
	add_child(hen)
	await get_tree().process_frame
	_check(hen._anim != null and hen._anim.sprite_frames.has_animation("idle")
		and hen._anim.sprite_frames.has_animation("lay"), "母鸡改用 AnimatedSprite2D 动画")
	_check(hen._anim.light_mask == 1, "母鸡接收 2D 光照")
	hen._play_action("lay")
	await get_tree().create_timer(0.45).timeout
	_check(hen._anim.animation == "idle", "下蛋动画播完自动回到 idle")
	hen.queue_free()

	var hero: Variant = HeroScene.instantiate()
	hero.setup(UNIT_KNIGHT, 2, {}, null)
	add_child(hero)
	await get_tree().process_frame
	_check(hero._sprite != null and hero._sprite.sprite_frames == ArtLibrary.hero_frames("knight"),
		"英雄按职业挂载 SpriteFrames")
	_check(hero._sprite.sprite_frames.has_animation("attack")
		and hero._sprite.sprite_frames.has_animation("hurt"), "英雄含攻击/受击动画")
	_check(hero._sprite.material != null, "英雄子 Sprite 挂载闪白材质（材质不向子节点传播）")
	hero._play_action("attack")
	await get_tree().create_timer(0.4).timeout
	_check(hero._sprite.animation == "idle", "攻击动画播完自动回到 idle")
	hero.queue_free()

	var egg: Variant = load("res://scenes/entities/Egg.tscn").instantiate()
	egg.setup({"quality": 2, "max_hits": 8, "giant": true}, 0)
	add_child(egg)
	await get_tree().process_frame
	_check(egg._body_sprite.texture == ArtLibrary.EGG_TEXTURES["giant"], "巨蛋使用专属体型贴图")
	_check(egg._body_sprite.z_index < egg.z_index, "蛋体贴图位于信息层之下，pips 不被巨蛋遮挡")
	_check(egg._crack_sprite.z_index > egg._body_sprite.z_index, "裂纹层高于蛋体、低于信息层")
	egg.take_hammer_hit(3)
	_check(egg._crack_sprite.texture != null, "砸击后叠加裂纹贴图")
	egg.queue_free()

	var boss: Variant = load("res://scenes/entities/EnemyUnit.tscn").instantiate()
	boss.setup("goblin", 1.0, 1.0, null, "boss")
	add_child(boss)
	await get_tree().process_frame
	_check(boss._sprite.sprite_frames == ArtLibrary.enemy_frames("goblin", "boss"),
		"Boss 切换为哥布林王动画帧")
	_check(boss._sprite.sprite_frames.has_animation("roar"), "Boss 含专属咆哮动画")
	boss._play_action("roar")
	await get_tree().create_timer(0.35).timeout
	_check(boss._sprite.animation == "idle", "咆哮动画播完自动回到 idle")
	_check(boss._sprite.material != null, "敌人子 Sprite 挂载闪白材质")
	boss.take_damage(1.0)
	var flash_value: Variant = boss._sprite.material.get_shader_parameter("flash_amount")
	_check(flash_value != null and float(flash_value) > 0.5, "受击闪白写入子 Sprite 材质")
	boss.queue_free()

	var lighting: Node2D = load("res://scenes/battle/ArtLighting.gd").new()
	add_child(lighting)
	await get_tree().process_frame
	_check(lighting.light_count() == 4, "灯光预算 = 1 平行光 + 3 点光")
	_check(lighting.glow_count() == 3, "加法光斑三层")
	var lit_count := 0
	for child in lighting.get_children():
		if child is Light2D and child.light_mask == 1:
			lit_count += 1
	_check(lit_count == 4, "四盏灯只照角色层（light_mask = 1）")
	_check(lighting.apply_preset("dusk") and lighting.active_preset == "dusk", "黄昏预设可切换")
	_check(lighting.apply_preset("night") and lighting.active_preset == "night", "月夜预设可切换")
	var glow_alpha_once: float = lighting._glows[0].modulate.a
	lighting.apply_preset("night")
	_check(is_equal_approx(lighting._glows[0].modulate.a, glow_alpha_once),
		"重复应用预设不会叠加辉光 alpha")
	_check(not lighting.apply_preset("noon"), "未知预设被拒绝")
	lighting.apply_preset("daylight")

	var battle: Node = load("res://scenes/battle/BattleScene.tscn").instantiate()
	add_child(battle)
	await get_tree().process_frame
	_check(battle.get_node_or_null("Lighting") != null and battle.get_node_or_null("Foreground") != null,
		"战斗场景挂载光照层与预模糊前景层")
	_check(battle._backdrop._bg != null and battle._backdrop._bg.light_mask == 0,
		"庭院底图不吃实时灯光")
	battle._update_camera(0.016)
	_check(battle._world.position.length() <= 11.5, "微视差位移不超过呼吸 3px + 鼠标 8px 上限")
	_check(battle._foreground._sprite.material is ShaderMaterial, "前景使用预模糊着色器")
	battle.queue_free()
	lighting.queue_free()
	await get_tree().process_frame


func _test_boss_wave() -> void:
	var battle: Node = load("res://scenes/battle/BattleScene.tscn").instantiate()
	add_child(battle)
	await get_tree().process_frame
	_check(not battle.has_boss(), "开局没有 Boss")
	_check(not battle.boss_warning_active(), "开局没有 Boss 预警")

	battle.elapsed = 50.0
	battle._begin_boss_warning()
	_check(battle.boss_warning_active(), "第 5 波前触发 Boss 预警条")
	_check(battle.get_boss_warning_progress() >= 0.0 and battle.get_boss_warning_progress() <= 1.0,
		"Boss 预警进度在 0 ~ 1 之间")
	battle._boss_warning_timer = 0.0
	battle._tick_boss_warning(0.016)
	_check(battle.has_boss(), "预警结束后刷出巨型哥布林王")
	_check(battle.boss.tier == "boss" and battle.boss.kind == "goblin", "Boss 为巨型哥布林王")
	_check(battle.boss.max_hp > 200.0, "Boss 血量显著高于普通怪")
	_check(battle.get_boss_hp_ratio() > 0.0 and battle.get_boss_hp_ratio() <= 1.0, "Boss 血条比例可读")
	_check(battle._pick_tier(true) != "boss", "Boss 只由第 5 波预警触发，不会重复刷")
	# v1.1 难度曲线与三分支计数
	var interval_mult: float = battle._spawn_interval_mult()
	_check(interval_mult >= 0.72 and interval_mult <= 1.0, "刷怪间隔系数落在 0.72 ~ 1.0")
	var hp_mult: float = battle._enemy_hp_mult()
	_check(hp_mult >= 1.0 and hp_mult <= 2.0, "敌人 HP 倍率上限 2.0")
	_check(battle._boss_run_mult() >= 1.0, "Boss 专属 run 系数独立于杂兵倍率")

	var boss_ref: Variant = battle.boss
	boss_ref.hp = 0.0
	boss_ref._die()
	_check(battle.boss_defeated and not battle.has_boss(), "击破 Boss 触发过关反馈")
	battle.queue_free()
	await get_tree().process_frame


func _test_nest_breach() -> void:
	# 直接挂一场真实战斗场景，验证「3 点耐久 + 撞鸡舍自毁 + 归零当帧结算」
	var battle: Node = load("res://scenes/battle/BattleScene.tscn").instantiate()
	add_child(battle)
	await get_tree().process_frame
	_check(battle.nest_hp == 3 and battle.nest_hp_max == 3, "开战时鸡舍耐久 3 / 3")

	var intruder := Node2D.new()
	intruder.position = Vector2(600, 540)
	add_child(intruder)
	battle.on_enemy_breached(intruder)
	_check(battle.nest_hp == 2, "敌人冲进鸡舍扣 1 点耐久")
	battle.on_enemy_breached(intruder)
	_check(battle.nest_hp == 1, "第二次冲入扣到 1 点")
	battle.on_enemy_breached(intruder)
	_check(not battle.battle_active, "耐久归零当帧提前结算")
	_check(String(battle.summary.get("reason", "")) == "nest_broken", "结算原因为鸡舍被攻破")
	# 收益 = 击杀 + 材料折算 + 清波 + 全清 + Boss 参与（v1.1 奖励结构）
	var expected: int = int(battle.summary.get("run_feathers", 0)) + int(battle.summary.get("leftover", 0)) \
		+ int(battle.summary.get("wave_bonus", 0)) + int(battle.summary.get("all_clear_bonus", 0)) \
		+ int(battle.summary.get("boss_participation", 0))
	_check(int(battle.summary.get("feathers", -1)) == expected,
		"被攻破时收益全额结算（击杀 + 折算 + 波次 / Boss 奖励）")
	_check(int(battle.summary.get("breached", -1)) == 3, "越界计数与结算分离记录")
	_check(int(battle.summary.get("timed_out", -1)) >= 0, "局末存活计数接入结算")
	_check(battle.summary.has("best_before") and battle.summary.has("new_record")
		and battle.summary.has("best_feathers"), "结算带出历史最佳与新纪录标记")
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
	for i in 7:
		hen.feed_material("grain")
	_check(hen.satiety >= hen.data.max_satiety - 0.01 or hen.rage_timer > 0.0, "连喂谷粒可填满饱腹度")
	_check(hen.rage_timer == 0.0, "未解锁狂暴科技时不会狂暴")

	MetaProgress.node_levels["rage_lay"] = 1
	hen.satiety = 50.0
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

	# 饱满金玉米：+26 饱腹，下颗蛋品质 +1
	hen.feed_special({"effect": "gold_corn", "name": "饱满金玉米"})
	_check(hen.satiety >= 26.0, "饱满金玉米 +26 饱腹度")
	_check(int(hen.mods[0].get("quality_bonus", 0)) == 1, "饱满金玉米写入 +1 品质词条")
	var corn_spec: Dictionary = hen._build_spec(false)
	_check(int(corn_spec.get("quality", 0)) >= 1, "饱满金玉米让下颗蛋品质提升 1 档")

	# 重甲铁饲料：护盾骑士
	hen.feed_special({"effect": "armor_knight", "name": "重甲铁饲料"})
	var armor_mod: Dictionary = hen.mods[hen.mods.size() - 1]
	_check(bool(armor_mod.get("shield", false)) and String(armor_mod.get("unit_kind", "")) == "knight",
		"重甲铁饲料写入护盾骑士词条")
	var armor_spec: Dictionary = hen._build_spec(false)
	var knight: Variant = HeroScene.instantiate()
	knight.setup(UNIT_KNIGHT, 1, armor_spec, null)
	add_child(knight)
	_check(knight.has_shield and knight.shield_hp > 0.0, "护盾骑士破壳自带可吸收伤害的护盾")
	var knight_hp: float = knight.hp
	knight.take_damage(10.0)
	_check(is_equal_approx(knight.hp, knight_hp), "护盾优先吸收伤害，血量不下降")
	knight.queue_free()

	# 爆辣火饲料：溅射火法
	hen.feed_special({"effect": "fire_mage", "name": "爆辣火饲料"})
	var fire_mod: Dictionary = hen.mods[hen.mods.size() - 1]
	_check(bool(fire_mod.get("splash", false)) and String(fire_mod.get("unit_kind", "")) == "mage",
		"爆辣火饲料写入溅射火法词条")
	var fire_spec: Dictionary = hen._build_spec(false)
	_check(String(fire_spec.get("unit_kind", "")) == "mage" and bool(fire_spec.get("splash", false)),
		"爆辣火饲料让下颗蛋必出范围溅射火法")

	# 双黄变异豆：双黄 + 攻速
	hen.feed_special({"effect": "double_yolk", "name": "双黄变异豆"})
	var yolk_mod: Dictionary = hen.mods[hen.mods.size() - 1]
	_check(bool(yolk_mod.get("double_yolk", false)), "双黄变异豆标记双黄蛋")
	_check(float(yolk_mod.get("atk_speed_bonus", 0.0)) > 0.0, "双黄蛋英雄自带攻速加成")
	var yolk_spec: Dictionary = hen._build_spec(false)
	_check(bool(yolk_spec.get("double_yolk", false))
		and float(yolk_spec.get("atk_speed_bonus", 0.0)) > 0.0,
		"双黄蛋规格带双黄与攻速词条")

	# 巨无霸蛋粮：蓄力 2 秒 → 8 下巨蛋 → 2 星
	hen.feed_special({"effect": "giant_egg", "name": "巨无霸蛋粮"})
	_check(is_equal_approx(hen.charge_timer, 2.0), "巨无霸蛋粮让母鸡蓄力 2 秒")
	var giant_spec: Dictionary = hen._build_spec(true)
	_check(int(giant_spec["max_hits"]) == 8, "巨无霸蛋需要砸 8 下")
	_check(int(giant_spec["star"]) == 2, "巨无霸蛋直接出 2 星大英雄")

	# 狂暴辣椒丸：50% 狂暴槽，充满触发 6 秒连环下蛋
	hen.charge_timer = 0.0
	hen.rage_timer = 0.0
	hen.rage_charge = 0.0
	hen.satiety = 0.0
	hen.feed_special({"effect": "rage_charge", "name": "狂暴辣椒丸"})
	_check(is_equal_approx(hen.rage_charge, 0.5) and hen.rage_timer == 0.0,
		"狂暴辣椒丸第一次充能 50% 狂暴槽")
	hen.feed_special({"effect": "rage_charge", "name": "狂暴辣椒丸"})
	_check(hen.rage_timer >= 5.99, "狂暴槽充满后触发 6 秒连环下蛋")
	_check(is_equal_approx(hen.rage_charge, 0.0), "触发狂暴后狂暴槽清空")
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
	_check(MetaProgress.cost_for("hammer_dmg_2") == 120, "A③ 重击秒破价格 120（v1.7 一锤链价 320）")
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


# Day 12：所有科技节点的 stat_key 必须真实存在于 BASE_STATS（或为空的非线性节点）
func _test_tech_stat_keys() -> void:
	var invalid: Array[String] = []
	for node_id in MetaProgress.node_order:
		var data: TechNodeData = MetaProgress.get_node_data(node_id)
		if data == null:
			invalid.append(node_id)
			continue
		if data.stat_key != "" and not MetaProgress.BASE_STATS.has(data.stat_key):
			invalid.append("%s:%s" % [node_id, data.stat_key])
	_check(invalid.is_empty(), "科技节点 stat_key 都是有效配置（异常：%s）" % str(invalid))

	var plunder: TechNodeData = MetaProgress.get_node_data("gold_plunder")
	_check(plunder != null and not plunder.level_values.is_empty(),
		"黄金掠夺用 level_values 表达非线性倍率")
	var expected: Array[float] = [1.25, 1.55, 1.9]
	var matches := plunder != null and plunder.level_values.size() == expected.size()
	if matches:
		for i in expected.size():
			matches = matches and is_equal_approx(plunder.level_values[i], expected[i])
	_check(matches, "黄金掠夺逐级倍率 1.25 / 1.55 / 1.90")


# Day 12：静音 + 倍速设置
func _test_settings() -> void:
	GameSettings.reset_to_defaults()
	_check(is_equal_approx(GameSettings.speed_multiplier(), 1.0), "默认倍速 1x")
	GameSettings.cycle_speed()
	_check(is_equal_approx(GameSettings.speed_multiplier(), 2.0), "倍速开关切到 2x")
	GameSettings.cycle_speed()
	_check(is_equal_approx(GameSettings.speed_multiplier(), 3.0), "倍速开关切到 3x")
	GameSettings.cycle_speed()
	_check(is_equal_approx(GameSettings.speed_multiplier(), 1.0), "倍速开关循环回 1x")

	var bus := AudioServer.get_bus_index("Master")
	GameSettings.set_muted(true)
	_check(AudioManager.muted and (bus < 0 or AudioServer.is_bus_mute(bus)),
		"静音开关同时静音音效池与 Master 总线")
	GameSettings.set_muted(false)
	_check(not AudioManager.muted and (bus < 0 or not AudioServer.is_bus_mute(bus)), "取消静音后恢复播放")

	# 倍速只在战斗内生效，结算必须回到 1x
	var battle: Node = load("res://scenes/battle/BattleScene.tscn").instantiate()
	add_child(battle)
	await get_tree().process_frame
	GameSettings.set_speed_index(2)
	_check(is_equal_approx(Engine.time_scale, 3.0), "战斗内倍速写入 Engine.time_scale")
	battle.end_battle("retreat")
	_check(is_equal_approx(Engine.time_scale, 1.0), "结算固定 1x，不受倍速影响")
	battle.queue_free()
	await get_tree().process_frame
	GameSettings.reset_to_defaults()


# Day 12：蛋槽 12 格满时不再叠蛋，先排队，空出槽位后补位
func _test_egg_slot_queue() -> void:
	var battle: Node = load("res://scenes/battle/BattleScene.tscn").instantiate()
	add_child(battle)
	await get_tree().process_frame
	var hen := Node2D.new()
	hen.position = Vector2(254, 322)
	add_child(hen)

	for i in BattleSceneScript.EGG_SLOTS.size():
		battle.lay_egg(hen, {"quality": 0, "max_hits": 3})
	_check(battle.eggs.size() == BattleSceneScript.EGG_SLOTS.size(), "12 个蛋槽都能落蛋")
	var used := {}
	for egg in battle.eggs:
		used[int(egg.slot_index)] = true
	_check(used.size() == battle.eggs.size(), "落蛋占用的槽位互不重复（不再叠蛋）")
	_check(battle._pending_eggs.is_empty(), "未满槽时没有排队蛋")

	var before: int = battle.eggs.size()
	battle.lay_egg(hen, {"quality": 0, "max_hits": 3})
	_check(battle.eggs.size() == before, "蛋槽满时不再生成新蛋")
	_check(battle._pending_eggs.size() == 1, "蛋槽满时新蛋进入等待队列")

	var victim: Variant = battle.eggs[0]
	victim.take_hammer_hit(victim.max_hits)
	await get_tree().process_frame
	_check(battle.eggs.size() == before, "空出槽位后排队蛋补位落下")
	_check(battle._pending_eggs.is_empty(), "补位后等待队列清空")

	hen.queue_free()
	battle.queue_free()
	await get_tree().process_frame


# P0/P1 爽感层：Juice Kit / y-sort / Camera2D / PostFX / Atmosphere / 音频 / 科技 pop
func _test_epic_feel() -> void:
	MetaProgress.reset_progress()
	var battle: Node = load("res://scenes/battle/BattleScene.tscn").instantiate()
	add_child(battle)
	await get_tree().process_frame

	_check(battle.juice != null, "Juice Kit 挂载到战斗场景")
	var juice_stats: Dictionary = battle.juice.stats()
	_check(int(juice_stats.get("groups", 0)) == 15, "Juice Kit 参数表 = 15 组特效")
	_check(battle.get_node_or_null("World/Actors") != null
		and battle.get_node("World/Actors").y_sort_enabled, "角色层开启 y-sort")
	_check(battle.get_node_or_null("Atmosphere") != null
		and battle.get_node("Atmosphere").layer_count() >= 10, "大气叠层含光带 / 光池 / 薄雾 / 反射 / 浮尘")
	_check(battle.get_node_or_null("PostFX") != null and battle._postfx.shader_ready(),
		"K1 后处理着色器可加载")
	_check(float(battle._postfx.get_param("highlight_shoulder")) > 0.0,
		"后处理高光肩部参数已下发（压制过曝）")

	# 破壳 / Boss 击破爆发 ≥ 12 帧（60 FPS → 0.2 秒）
	var hatch_fx: Variant = battle.juice.play("egg_hatch", Vector2(600, 480))
	var boss_fx: Variant = battle.juice.play("boss_death", Vector2(600, 480))
	_check(hatch_fx != null and hatch_fx.duration >= 0.2, "破壳爆发持续时间 ≥12 帧")
	_check(boss_fx != null and boss_fx.duration >= 0.2, "Boss 击破爆发持续时间 ≥12 帧")
	_check(is_equal_approx(float(JuiceKitScript.EFFECTS["egg_hatch"]["hitstop"]), 0.025),
		"破壳顿帧约 25ms")
	_check(is_equal_approx(float(JuiceKitScript.EFFECTS["boss_death"]["hitstop"]), 0.16),
		"Boss 击破顿帧约 160ms")

	# 池化：连续播放同一组特效不应无限实例化
	var created_before := int(battle.juice.stats().get("created", 0))
	for i in 24:
		battle.juice.play("hit_spark", Vector2(800, 500))
	_check(int(battle.juice.stats().get("created", 0)) <= created_before + 24, "特效池复用不无限实例化")
	battle.juice.clear_all()

	_check(not battle._hud.has_method("flash_screen"), "整屏 flash_screen 已移除，改用局部白闪")
	battle.juice.local_flash(Vector2(900, 500), 120.0, Color.WHITE, 0.35)
	_check(battle.juice._flash.visible, "局部白闪可在世界坐标播放")
	_check(battle.juice.flash_area_ratio(230.0) <= 0.10, "Boss 局部白闪面积 ≤10% 屏幕")

	# Camera2D trauma 震屏 + punch zoom
	battle._on_screen_shake(20.0)
	battle.punch_zoom(0.1, 0.2)
	battle._update_camera(0.016)
	_check(battle._camera.offset.length() > 0.1, "Camera2D 接收 trauma 震屏位移")
	_check(battle._camera.zoom.x > battle._camera_base_zoom.x, "punch zoom 推近镜头")
	battle.trigger_hitstop(0.025, 0.05)
	_check(battle._hitstop_active and Engine.time_scale < 1.0, "顿帧降低时间倍率")
	battle._release_hitstop()
	_check(is_equal_approx(Engine.time_scale, 1.0), "顿帧结束恢复时间倍率")

	# 音频：8 条总线 / 3 组音效池 / 3 层 BGM / Boss 切换与静默
	_check(AudioManager.bus_count() >= 8, "音频总线数量 = 8")
	_check(AudioManager.sfx_group_count() == 3, "音效池分 3 组")
	_check(AudioManager.bgm_layer_count() == 3, "BGM 3 层")
	AudioManager.set_bgm_mode("boss")
	_check(AudioManager.current_bgm_mode == "boss", "Boss 段 BGM 切换")
	AudioManager.set_bgm_mode("silent")
	_check(AudioManager.current_bgm_mode == "silent", "结算 BGM 可静默")
	AudioManager.set_bgm_mode("calm")

	_check(battle._hud._count_label != null and battle._hud._record_label != null,
		"结算面板含 count-up 与最佳纪录标签")

	# 科技树 pop：refresh() 不能重置 scale
	var node_data: TechNodeData = MetaProgress.get_node_data("hammer_dmg_1")
	var button: Variant = NodeButtonScene.instantiate()
	button.setup(node_data)
	add_child(button)
	await get_tree().process_frame
	button.refresh()
	button.play_pop()
	button.refresh()
	_check(button.scale != Vector2.ONE, "科技树 refresh 不会吃掉点亮 pop 的 scale")
	button.queue_free()

	battle.queue_free()
	await get_tree().process_frame


# Day 12：gettext 翻译包 + 伪本地化可用
func _test_localization() -> void:
	var previous := TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	_check(tr("鸡舍") == "Henhouse", "gettext 语言包把中文 msgid 翻成英文")

	var untranslated: Array[String] = []
	for node_id in MetaProgress.node_order:
		var data: TechNodeData = MetaProgress.get_node_data(node_id)
		if _has_cjk(tr(data.title)) or _has_cjk(tr(data.description)):
			untranslated.append(node_id)
	_check(untranslated.is_empty(), "科技节点标题 / 描述都有英文翻译（缺失：%s）" % str(untranslated))

	untranslated.clear()
	for recipe in InventoryManager.recipes:
		if _has_cjk(tr(recipe.display_name)) or _has_cjk(tr(recipe.description)):
			untranslated.append(recipe.recipe_id)
	_check(untranslated.is_empty(), "配方名称 / 描述都有英文翻译（缺失：%s）" % str(untranslated))

	_check(PseudoLocale.install_pseudo_translation(), "伪本地化语言包可以生成")
	TranslationServer.set_locale(PseudoLocale.PSEUDO_LOCALE)
	var pseudo_text := tr("鸡舍")
	_check(pseudo_text != "Henhouse" and not _has_cjk(pseudo_text),
		"伪本地化把文本替换成膨胀后的拉丁字符（%s）" % pseudo_text)
	TranslationServer.set_locale(previous)


func _has_cjk(text: String) -> bool:
	for i in text.length():
		if text.unicode_at(i) >= 0x4E00 and text.unicode_at(i) <= 0x9FFF:
			return true
	return false

