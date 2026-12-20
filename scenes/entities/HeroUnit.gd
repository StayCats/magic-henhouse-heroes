extends Node2D
# Q 版英雄：骑士（前排）/ 弓手（远程）/ 火法（溅射）
# 破壳后自动向右冲锋、索敌、攻击；支持 3 合 1 升星

const FLASH_SHADER: Shader = preload("res://assets/shaders/flash_white.gdshader")

var data: UnitData
var battle: Variant
var star: int = 1
var max_hp: float = 60.0
var hp: float = 60.0
var attack: float = 8.0
var attack_interval: float = 0.9
var attack_range: float = 72.0
var move_speed: float = 130.0
var splash_radius: float = 0.0
var has_shield: bool = false
# 护盾骑士：护盾优先吸收伤害，可被打破
var shield_hp: float = 0.0
var shield_max: float = 0.0

var _attack_cd: float = 0.0
var _time: float = 0.0
var _flash: float = 0.0
var _swing: float = 0.0
var _dead: bool = false
var _flash_material: ShaderMaterial

var _star_mult: float = 1.0
var _hp_mult: float = 1.0
var _atk_speed_bonus: float = 0.0
var _power_mult: float = 1.0
var _sprite: AnimatedSprite2D


func setup(unit_data: UnitData, unit_star: int, mods: Dictionary, battle_ref: Variant) -> void:
	data = unit_data
	battle = battle_ref
	star = clampi(unit_star, 1, 3)
	has_shield = bool(mods.get("shield", false))
	splash_radius = data.splash_radius
	if bool(mods.get("splash", false)) and splash_radius <= 0.0:
		splash_radius = 86.0
	_hp_mult = float(mods.get("hp_mult", 1.0)) * (1.35 if has_shield else 1.0)
	_atk_speed_bonus = float(mods.get("atk_speed_bonus", 0.0))
	_power_mult = 1.0 + MetaProgress.get_stat("hero_power_mult")
	_apply_stats()
	hp = max_hp
	_init_shield()
	_swing = 1.0
	_refresh_anim_frames()
	queue_redraw()


func _ready() -> void:
	_flash_material = ShaderMaterial.new()
	_flash_material.shader = FLASH_SHADER
	_flash_material.set_shader_parameter("flash_amount", 0.0)

	_sprite = AnimatedSprite2D.new()
	# 128 画布，脚底约 +59，偏移让脚底贴近节点落点
	_sprite.offset = Vector2(6, -5)
	_sprite.light_mask = 1
	# 闪白材质必须直接挂在子 Sprite 上：CanvasItem.material 不向子节点传播
	_sprite.material = _flash_material
	_sprite.animation_finished.connect(_on_anim_finished)
	_refresh_anim_frames()
	add_child(_sprite)
	_sprite.play("idle")


func _refresh_anim_frames() -> void:
	if _sprite == null or data == null:
		return
	_sprite.sprite_frames = ArtLibrary.hero_frames(data.kind)


func _play_action(action: String) -> void:
	if _sprite == null or _sprite.sprite_frames == null:
		return
	if not _sprite.sprite_frames.has_animation(action):
		return
	_sprite.play(action)


func _on_anim_finished() -> void:
	if _sprite != null and _sprite.animation != "idle":
		_sprite.play("idle")


func _init_shield() -> void:
	if not has_shield:
		shield_hp = 0.0
		shield_max = 0.0
		return
	shield_max = max_hp * 0.4
	shield_hp = shield_max


func _rescale_shield() -> void:
	if not has_shield:
		return
	var ratio := shield_hp / maxf(1.0, shield_max)
	shield_max = max_hp * 0.4
	shield_hp = shield_max * clampf(ratio, 0.25, 1.0)


func _apply_stats() -> void:
	var mults := [1.0, 1.75, 2.7]
	_star_mult = mults[clampi(star, 1, 3) - 1]
	max_hp = data.max_hp * _star_mult * _power_mult * _hp_mult
	attack = data.attack * _star_mult * _power_mult
	attack_interval = data.attack_interval / (1.0 + _atk_speed_bonus)
	move_speed = data.move_speed * (1.0 + 0.06 * float(star - 1))


func upgrade_star() -> void:
	if star >= 3:
		return
	var ratio := clampf(hp / max_hp, 0.05, 1.0)
	star += 1
	_apply_stats()
	hp = max_hp * ratio + max_hp * 0.25
	_rescale_shield()
	_swing = 1.0
	queue_redraw()


func is_alive() -> bool:
	return not _dead


func merge_key() -> String:
	return "%s_%d" % [data.unit_id, star]


func _process(delta: float) -> void:
	if _dead or data == null:
		return
	_time += delta
	_flash = maxf(0.0, _flash - delta * 4.0)
	if _flash_material != null:
		_flash_material.set_shader_parameter("flash_amount", _flash)
	_swing = maxf(0.0, _swing - delta * 4.0)
	_attack_cd -= delta
	_update_sprite_pose()

	var target := _find_enemy()
	if target == null:
		# 场上清空时继续向右推进，压到刷怪线附近待命
		if global_position.x < 1520.0:
			global_position.x += move_speed * delta
		queue_redraw()
		return

	var offset: Vector2 = target.global_position - global_position
	var dist := offset.length()
	if dist > attack_range * 0.9:
		var direction := offset.normalized()
		direction += _separation() * 0.7
		global_position += direction.normalized() * move_speed * delta
		global_position.x = clampf(global_position.x, 796.0, 1580.0)
		global_position.y = clampf(global_position.y, 250.0, 820.0)
	elif _attack_cd <= 0.0:
		_attack_cd = attack_interval
		_perform_attack(target)
	queue_redraw()


func _find_enemy() -> Node2D:
	if battle == null:
		return null
	# Boss 靠近时优先集火，但远处的英雄仍先清理小怪，避免被偷家
	if battle.has_method("get_boss_target"):
		var boss_target: Variant = battle.get_boss_target()
		if boss_target != null and is_instance_valid(boss_target) and boss_target.is_alive():
			if global_position.distance_squared_to(boss_target.global_position) <= 300.0 * 300.0:
				return boss_target
	var best: Node2D = null
	var best_dist := INF
	for enemy in battle.get_enemies():
		if not is_instance_valid(enemy) or not enemy.is_alive():
			continue
		var d: float = global_position.distance_squared_to(enemy.global_position)
		if d < best_dist:
			best_dist = d
			best = enemy
	return best


func _separation() -> Vector2:
	var push := Vector2.ZERO
	for other in battle.get_heroes():
		if other == self or not is_instance_valid(other):
			continue
		var diff: Vector2 = global_position - other.global_position
		var d := diff.length()
		if d > 0.01 and d < 58.0:
			push += diff.normalized() * (1.0 - d / 58.0)
	return push


func _perform_attack(target: Node2D) -> void:
	_swing = 1.0
	_play_action("attack")
	AudioManager.play_hit()
	if splash_radius > 0.0:
		battle.damage_enemy(target, attack, true)
		for enemy in battle.get_enemies():
			if enemy == target or not is_instance_valid(enemy) or not enemy.is_alive():
				continue
			if enemy.global_position.distance_to(target.global_position) <= splash_radius:
				battle.damage_enemy(enemy, attack * 0.55, false)
		battle.spawn_splash(target.global_position, splash_radius, Color(1.0, 0.62, 0.24, 0.85))
	else:
		battle.damage_enemy(target, attack, true)
		battle.spawn_hit_spark(target.global_position, data.accent_color)


func take_damage(amount: float) -> void:
	if _dead:
		return
	var incoming := amount
	# 护盾优先吸收伤害，破盾时补一圈蓝色冲击
	if has_shield and shield_hp > 0.0:
		var absorbed := minf(shield_hp, incoming)
		shield_hp -= absorbed
		incoming -= absorbed
		if shield_hp <= 0.0 and battle != null:
			battle.spawn_splash(global_position, 44.0, Color(0.55, 0.78, 1.0, 0.85), false)
	if incoming > 0.0:
		hp -= incoming
	_flash = 1.0
	if _flash_material != null:
		_flash_material.set_shader_parameter("flash_amount", 1.0)
	if hp > 0.0:
		_play_action("hurt")
	if hp <= 0.0:
		_die()
	queue_redraw()


func _die() -> void:
	_dead = true
	EventBus.hero_died.emit(self)
	if battle != null:
		battle.spawn_splash(global_position, 46.0, Color(0.85, 0.85, 0.95, 0.7))
		battle.on_hero_died(self)
	queue_free()


func _update_sprite_pose() -> void:
	if _sprite == null:
		return
	var size_scale := 1.14 + 0.18 * float(star - 1)
	var bob := sin(_time * 8.0) * 2.2
	var lean := -0.12 + _swing * 0.35
	_sprite.position = Vector2(0, bob)
	_sprite.rotation = lean * 0.35
	_sprite.scale = Vector2(size_scale, size_scale)


func _draw() -> void:
	# 英雄本体由 Sprite2D 承载，这里保留星级 / 护盾 / 血条信息层
	if data == null:
		return
	var size_scale := 1.14 + 0.18 * float(star - 1)
	var bob := sin(_time * 8.0) * 2.2

	# 星级
	var pip_count := star
	for i in pip_count:
		var px := -float(pip_count - 1) * 7.0 + float(i) * 14.0
		draw_circle(Vector2(px, -88 * size_scale), 3.5, Color(1.0, 0.84, 0.35))
	# 护盾环：剩余护盾越多，光环越亮
	if has_shield and shield_hp > 0.0:
		var shield_ratio := clampf(shield_hp / maxf(1.0, shield_max), 0.0, 1.0)
		draw_arc(Vector2(0, bob), 30.0 * size_scale, 0.0, TAU, 28,
			Color(0.55, 0.78, 1.0, 0.4 + 0.45 * shield_ratio), 1.5 + 2.5 * shield_ratio)
		draw_arc(Vector2(0, bob), 34.0 * size_scale, -PI * 0.5, -PI * 0.5 + TAU * shield_ratio, 28,
			Color(0.78, 0.93, 1.0, 0.92), 3.0)
	# 血条
	var bar_w := 46.0
	UiKit.draw_bar(self, Rect2(-bar_w * 0.5, -78 * size_scale, bar_w, 7), hp / max_hp,
		Color(0.45, 0.86, 0.45) if star < 3 else Color(1.0, 0.78, 0.3))
