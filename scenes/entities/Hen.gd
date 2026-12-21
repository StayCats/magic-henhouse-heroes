extends Node2D
# 母鸡：吃饲料积累饱腹度 → 下蛋；支持狂暴连环下蛋与蓄力巨蛋
# 视觉全部由 _draw 占位绘制，后续替换为 Dev B 的 2 帧贴图即可

var data: HenData
var battle: Variant
var nest_index: int = 0

var satiety: float = 0.0
var lay_cooldown: float = 0.6
var mods: Array[Dictionary] = []
var rage_timer: float = 0.0
# 狂暴槽：0~1，狂暴辣椒丸每次充能 50%，充满后触发 6 秒连环下蛋
var rage_charge: float = 0.0
var charge_timer: float = 0.0
var flash: float = 0.0
var squash: float = 0.0

var _time: float = 0.0
var _nameplate: Label
var _anim: AnimatedSprite2D
var _celebrate: float = 0.0
var _alert_scan: float = 0.35
var _alerted: bool = false

# 母鸡贴图：256 画布，脚底基线 240（相对中心 +112）；放大到 0.92 后仍把脚底固定在草垫
const SPRITE_BASELINE := 112.0
const SPRITE_OFFSET := Vector2(6, -50)
const SPRITE_SCALE := 0.84
# 脚底落在鸡窝草垫中心所需的向下位移
const FOOT_ANCHOR_Y := 48.0


func setup(hen_data: HenData, battle_ref: Variant, index: int) -> void:
	data = hen_data
	battle = battle_ref
	nest_index = index
	satiety = data.lay_satiety * 0.5
	lay_cooldown = 0.6
	if _nameplate != null:
		_nameplate.text = tr(data.display_name)
	_refresh_anim_frames()
	queue_redraw()


func _ready() -> void:
	_nameplate = UiKit.label(tr(data.display_name) if data != null else "", 18, Color(1.0, 0.94, 0.82))
	_nameplate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nameplate.size = Vector2(190, 26)
	# 名牌与饱腹条放在鸡窝下沿，既不会被顶部 HUD 压住，也不会和上一窝的鸡混淆
	_nameplate.position = Vector2(-95, 84)
	add_child(_nameplate)

	_anim = _make_anim()
	_refresh_anim_frames()
	_anim.play("idle")
	queue_redraw()


func _make_anim() -> AnimatedSprite2D:
	var anim := AnimatedSprite2D.new()
	anim.offset = SPRITE_OFFSET
	anim.light_mask = 1
	anim.animation_finished.connect(_on_anim_finished)
	add_child(anim)
	return anim


func _refresh_anim_frames() -> void:
	if _anim == null or data == null:
		return
	_anim.sprite_frames = ArtLibrary.hen_frames(data.hen_id)


func _play_action(action: String) -> void:
	if _anim == null or _anim.sprite_frames == null:
		return
	if not _anim.sprite_frames.has_animation(action):
		return
	_anim.play(action)


func _on_anim_finished() -> void:
	if _anim == null or _anim.animation == "idle":
		return
	if _alerted and _anim.sprite_frames != null and _anim.sprite_frames.has_animation("alert"):
		_anim.play("alert")
	else:
		_anim.play("idle")


func _process(delta: float) -> void:
	if data == null:
		return
	_time += delta
	flash = maxf(0.0, flash - delta * 3.0)
	squash = maxf(0.0, squash - delta * 4.5)
	lay_cooldown -= delta
	_celebrate = maxf(0.0, _celebrate - delta)
	_tick_alert(delta)

	_update_sprite_pose()
	# 下蛋 / 投喂后的开心小跳：只替换 idle，不打断 lay / peck
	if _celebrate > 0.0 and not _alerted and _anim != null and _anim.animation == "idle":
		_play_action("happy")

	if charge_timer > 0.0:
		charge_timer -= delta
		if charge_timer <= 0.0:
			_lay_egg(true)
	elif rage_timer > 0.0:
		rage_timer = maxf(0.0, rage_timer - delta)
		if lay_cooldown <= 0.0:
			_lay_egg(false)
	elif lay_cooldown <= 0.0 and satiety >= data.lay_satiety:
		_lay_egg(false)

	# 狂暴槽满且当前没有蓄力/狂暴时自动触发（避免充能被浪费）
	if rage_charge >= 0.999 and rage_timer <= 0.0 and charge_timer <= 0.0:
		if _trigger_rage(6.0):
			rage_charge = 0.0

	if _nameplate != null:
		_nameplate.position = Vector2(-95, 84 + sin(_time * 2.0) * 1.5)
	queue_redraw()


# 警觉：敌人推进到鸡舍附近时切 alert；远离后回到 idle
func _tick_alert(delta: float) -> void:
	_alert_scan -= delta
	if _alert_scan > 0.0:
		return
	_alert_scan = 0.4
	var threatened := false
	if battle != null:
		for enemy in battle.get_enemies():
			if not is_instance_valid(enemy) or not enemy.is_alive():
				continue
			if enemy.global_position.x < 1080.0:
				threatened = true
				break
	if threatened != _alerted:
		_alerted = threatened
		if _anim == null or _anim.sprite_frames == null:
			return
		if _anim.animation == "idle" or _anim.animation == "alert":
			_anim.play("alert" if threatened else "idle")


func _update_sprite_pose() -> void:
	if _anim == null:
		return
	var depth := ArtLibrary.depth_scale(global_position.y)
	var bob := sin(_time * 2.2) * 2.5
	var stretch := Vector2(1.0 + squash * 0.08, 1.0 - squash * 0.06 + flash * 0.03)
	_anim.position = Vector2(0, bob)
	_anim.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE) * depth * stretch
	# 脚底锚点：offset 与贴图同坐标系，先按缩放补偿，再让脚底落在草垫中心
	_anim.offset = Vector2(SPRITE_OFFSET.x, FOOT_ANCHOR_Y / maxf(0.01, _anim.scale.y) - SPRITE_BASELINE)


func lay_interval() -> float:
	var speed_mult := 1.0 + MetaProgress.get_stat("lay_speed_mult")
	return data.base_lay_interval / maxf(0.4, speed_mult)


func is_hungry() -> bool:
	return satiety < data.lay_satiety and charge_timer <= 0.0 and rage_timer <= 0.0


# --- 投喂 ---

func feed_material(material_id: String) -> bool:
	if data == null:
		return false
	if not InventoryManager.consume_material(material_id, 1):
		return false
	var info: Dictionary = InventoryManager.MATERIAL_INFO.get(material_id, {})
	satiety = minf(data.max_satiety, satiety + float(info.get("satiety", 8.0)))
	var mod: Dictionary = info.get("egg_mod", {}).duplicate()
	if not mod.is_empty():
		mods.append(mod)
	AudioManager.play_feed()
	flash = 1.0
	squash = 1.0
	_celebrate = 1.4
	_play_action("peck")
	_after_feed()
	queue_redraw()
	return true


func feed_special(feed: Dictionary) -> void:
	if data == null:
		return
	match String(feed.get("effect", "")):
		"gold_corn":
			satiety = minf(data.max_satiety, satiety + 30.0)
			mods.append({"quality_bonus": 1})
		"armor_knight":
			satiety = minf(data.max_satiety, satiety + 10.0)
			mods.append({"unit_kind": "knight", "shield": true, "hp_mult": 1.6})
		"fire_mage":
			satiety = minf(data.max_satiety, satiety + 10.0)
			mods.append({"unit_kind": "mage", "splash": true})
		"double_yolk":
			satiety = minf(data.max_satiety, satiety + 10.0)
			mods.append({"double_yolk": true, "atk_speed_bonus": 0.25})
		"giant_egg":
			charge_timer = 2.0
		"rage_charge":
			satiety = minf(data.max_satiety, satiety + 10.0)
			charge_rage(0.5)
	flash = 1.0
	squash = 1.0
	_celebrate = 1.6
	_play_action("peck")
	AudioManager.play_feed()
	EventBus.hen_fed.emit(self, String(feed.get("name", tr("饲料"))))
	EventBus.toast_requested.emit(tr("%s 吃下了 %s") % [tr(data.display_name), String(feed.get("name", tr("饲料")))])
	_after_feed()
	queue_redraw()


func _after_feed() -> void:
	# 狂暴下蛋：吃满 50 饲料触发 6 秒机关枪吐蛋
	if MetaProgress.has_stat("rage_enabled") and satiety >= data.max_satiety:
		_trigger_rage(6.0)


# 狂暴槽充能：每次 +50%，充满后触发 6 秒连环下蛋
func charge_rage(amount: float) -> void:
	if data == null or amount <= 0.0:
		return
	rage_charge = clampf(rage_charge + amount, 0.0, 1.0)
	if rage_charge >= 0.999:
		if _trigger_rage(6.0):
			rage_charge = 0.0
	else:
		EventBus.toast_requested.emit(tr("%s 狂暴槽充能 +%d%%（当前 %d%%）") % [
			tr(data.display_name), int(round(amount * 100.0)), int(round(rage_charge * 100.0)),
		])


func _trigger_rage(duration: float = 6.0) -> bool:
	if rage_timer > 0.0 or charge_timer > 0.0:
		return false
	rage_timer = duration
	satiety = 0.0
	AudioManager.play_merge()
	EventBus.toast_requested.emit(tr("%s 进入狂暴！6 秒连环下蛋") % tr(data.display_name))
	return true


# --- 下蛋 ---

func _lay_egg(giant: bool) -> void:
	var interval := lay_interval()
	lay_cooldown = 0.34 if rage_timer > 0.0 else interval
	if not giant and rage_timer <= 0.0:
		satiety = maxf(0.0, satiety - data.lay_satiety)
	var spec := _build_spec(giant)
	squash = 1.0
	_celebrate = 1.8
	_play_action("lay")
	AudioManager.play_lay()
	if battle != null:
		battle.lay_egg(self, spec)


func _build_spec(giant: bool) -> Dictionary:
	var mod: Dictionary = {}
	if not mods.is_empty():
		mod = mods.pop_front()

	var quality := 0
	if randf() < data.gold_egg_chance:
		quality = 1
	quality += int(mod.get("quality_bonus", 0))
	if giant:
		quality = 2
	quality = clampi(quality, 0, 2)

	var hits_table := [3, 5, 8]
	var star_table := [1, 2, 3]
	var spec := {
		"quality": quality,
		"max_hits": hits_table[quality],
		"star": star_table[quality],
		"unit_kind": String(mod.get("unit_kind", _pick_kind())),
		"double_yolk": bool(mod.get("double_yolk", false)),
		"shield": bool(mod.get("shield", false)),
		"splash": bool(mod.get("splash", false)),
		"hp_mult": float(mod.get("hp_mult", 1.0)),
		"atk_speed_bonus": float(mod.get("atk_speed_bonus", 0.0)),
		"giant": giant,
		"hen_name": data.display_name,
	}
	if giant:
		spec["star"] = 2
	return spec


func _pick_kind() -> String:
	if data.default_unit_kind != "random":
		return data.default_unit_kind
	return "knight" if randf() < 0.6 else "archer"


# --- 动态叠层绘制（母鸡本体已由 Sprite2D 贴图承载） ---

func _draw() -> void:
	if data == null:
		return
	var bob := sin(_time * 2.2) * 2.5

	# 接地阴影：脚底固定在草垫中心，避免母鸡看起来悬在窝上方
	var depth := (_anim.scale.x / SPRITE_SCALE) if _anim != null else 1.0
	draw_set_transform(Vector2(0, FOOT_ANCHOR_Y), 0.0, Vector2(1.0, 0.26))
	draw_circle(Vector2.ZERO, 78.0 * depth, Color(0.06, 0.04, 0.03, 0.26))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 饱腹度条：达到下一颗蛋需求时变金色
	var bar_w := 108.0
	var need := maxf(1.0, data.lay_satiety)
	var ratio := satiety / need
	var fill := Color(0.969, 0.784, 0.361) if satiety >= need else Color(0.878, 0.706, 0.353)
	UiKit.draw_bar(self, Rect2(-bar_w * 0.5, 60, bar_w, 14), ratio, fill)

	# 饱腹度数字
	draw_string(UiKit.FONT, Vector2(-bar_w * 0.5, 58), "%d / %d" % [int(satiety), int(need)],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.9))

	# 狂暴槽（辣椒丸充能进度）
	if rage_charge > 0.0 and rage_timer <= 0.0:
		UiKit.draw_bar(self, Rect2(-bar_w * 0.5, 118, bar_w, 8), rage_charge, Color(1.0, 0.44, 0.18))
		draw_string(UiKit.FONT, Vector2(-bar_w * 0.5, 140), tr("狂暴槽 %d%%") % int(round(rage_charge * 100.0)),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.72, 0.4, 0.95))

	# 狂暴光环 + 金羽特效
	if rage_timer > 0.0:
		draw_arc(Vector2(0, bob), 96, 0.0, TAU, 48, Color(1.0, 0.44, 0.18, 0.85), 4.0)
		draw_arc(Vector2(0, bob), 108, 0.0, TAU, 48, Color(1.0, 0.72, 0.28, 0.35), 8.0)
		_draw_gold_feathers(bob)

	# 蓄力巨蛋
	if charge_timer > 0.0:
		var charge_ratio := 1.0 - charge_timer / 2.0
		draw_arc(Vector2(0, bob), 100, -PI * 0.5, -PI * 0.5 + TAU * charge_ratio, 48,
			Color(0.86, 0.66, 1.0, 0.95), 6.0)
		draw_string(UiKit.FONT, Vector2(-42, 52), tr("蓄力巨蛋"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
			Color(0.9, 0.78, 1.0, 0.95))

	# 饥饿提示
	if is_hungry() and fmod(_time, 1.6) < 0.8:
		draw_string(UiKit.FONT, Vector2(-58, 52), tr("饿了…喂我"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
			Color(1.0, 0.85, 0.55, 0.9))


func feed_radius() -> float:
	return 96.0


# 狂暴金羽：围绕母鸡旋转的金色羽毛与上扬碎光
func _draw_gold_feathers(bob: float) -> void:
	var feather_count := 12
	for i in feather_count:
		var angle := _time * 4.4 + TAU * float(i) / float(feather_count)
		var radius := 84.0 + sin(_time * 7.0 + float(i) * 1.7) * 10.0
		var point := Vector2(cos(angle), sin(angle)) * radius + Vector2(0, bob)
		var tangent := Vector2(-sin(angle), cos(angle)) * 8.0
		var radial := Vector2(cos(angle), sin(angle)) * 4.0
		draw_colored_polygon(PackedVector2Array([
			point + tangent, point + radial, point - tangent, point - radial,
		]), Color(1.0, 0.84, 0.32, 0.72))
	# 上扬金羽碎光
	for i in 5:
		var rise := fmod(_time * 1.6 + float(i) * 0.21, 1.0)
		var px := sin(float(i) * 2.3 + _time * 2.0) * 54.0
		var py := 40.0 - rise * 110.0 + bob
		var alpha := (1.0 - rise) * 0.7
		draw_line(Vector2(px, py), Vector2(px + 2.0, py - 12.0),
			Color(1.0, 0.86, 0.38, alpha), 2.5)
