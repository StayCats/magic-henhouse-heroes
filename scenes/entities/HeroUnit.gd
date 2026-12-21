extends Area2D
# Q 版英雄：骑士（前排）/ 弓手（远程）/ 火法（溅射）
# 破壳后自动向右冲锋、索敌、攻击；支持 3 合 1 升星
# 索敌 / 分离走物理空间查询（CombatQuery），本体是 Area2D 以便被 intersect_shape_into 命中

const FLASH_SHADER: Shader = preload("res://assets/shaders/character_toon.gdshader")
# 128 画布脚底基线在 119，居中贴图相对中心的偏移量
const SPRITE_BASELINE := 55.0
# 英雄屏高目标 17~19%（1920×1080）：基础缩放 1.68，升星再加 0.10
const BASE_SCALE := 1.68
const STAR_SCALE_STEP := 0.02

# 索敌半径：覆盖全场（旧逻辑是对全部敌人取最近，这里取一个足够大的上限）
const FIND_RADIUS := 2200.0
# 分级索敌：从小半径往上试，命中即停。只要某一级里有敌人，最近的那个必定在这一级里，
# 因此结果与「遍历全部敌人取最近」完全一致，但常态只会返回身边的一两个候选。
const FIND_RADII: Array[float] = [260.0, 620.0, 1400.0, FIND_RADIUS]
# Boss 集火优先半径
const BOSS_PRIORITY_RADIUS := 300.0
# 英雄之间的分离距离
const SEPARATION_RADIUS := 58.0
# 本体碰撞圆半径（只用于范围查询，不参与任何伤害判定）
const HIT_RADIUS := 30.0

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
# 上一帧是否真的把闪白参数写进了材质（用于跳过稳态下的空写）
var _flash_applied: bool = false
var _swing: float = 0.0
var _dead: bool = false
var _flash_material: ShaderMaterial

var _star_mult: float = 1.0
var _hp_mult: float = 1.0
var _atk_speed_bonus: float = 0.0
var _power_mult: float = 1.0
var _sprite: AnimatedSprite2D
var _last_draw_scale: float = -1.0
var _moving: bool = false
# 范围检测：每个英雄持有一份可复用的查询器，稳态零分配
var _query := CombatQuery.new(256)
var _space: PhysicsDirectSpaceState2D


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
	# 池化复用：清掉上一只英雄留下的瞬时状态
	_dead = false
	_attack_cd = 0.0
	_time = 0.0
	_flash = 0.0
	_flash_applied = false
	_swing = 1.0
	if _flash_material != null:
		_flash_material.set_shader_parameter("flash_amount", 0.0)
	_refresh_anim_frames()
	_play_action("idle")
	queue_redraw()


func _ready() -> void:
	_flash_material = ArtLibrary.make_character_material()

	_sprite = AnimatedSprite2D.new()
	# 128 画布，脚底在 119；偏移由 _update_sprite_pose 按缩放动态保持脚底落在节点 y
	_sprite.offset = Vector2(6, -SPRITE_BASELINE)
	_sprite.light_mask = 1
	# 闪白材质必须直接挂在子 Sprite 上：CanvasItem.material 不向子节点传播
	_sprite.material = _flash_material
	_sprite.animation_finished.connect(_on_anim_finished)
	_refresh_anim_frames()
	add_child(_sprite)
	_play_action("idle")

	# 本体碰撞圆：只给范围查询做宽相位，默认关掉重叠监测避免额外开销
	collision_layer = 0
	collision_mask = 0
	monitoring = false
	monitorable = false
	var hit := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = HIT_RADIUS
	hit.shape = shape
	add_child(hit)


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
	# 先回 idle，下一帧由 _update_locomotion_anim 根据是否移动切 walk
	if _sprite != null and _sprite.animation != "idle":
		_sprite.play("idle")


# --- 对象池回调 ---

func on_pool_acquire() -> void:
	_dead = false
	visible = true
	set_process(true)
	collision_layer = CombatQuery.LAYER_HERO
	_space = CombatQuery.space_of(self)


func on_pool_release() -> void:
	_dead = true
	visible = false
	set_process(false)
	collision_layer = 0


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
	# 闪白参数只在真的受击时下发：稳态下不再每帧访问一次 ShaderMaterial
	if _flash_material != null and (_flash > 0.0 or _flash_applied):
		_flash_material.set_shader_parameter("flash_amount", _flash)
		_flash_applied = _flash > 0.0
	_swing = maxf(0.0, _swing - delta * 4.0)
	_attack_cd -= delta
	_update_sprite_pose()
	# 信息层（星级 / 护盾环 / 血条）里只有护盾环随时间呼吸，其余靠受击 / 升星触发重绘
	if has_shield and shield_hp > 0.0:
		queue_redraw()

	var target := _find_enemy()
	if target == null:
		# 场上清空时继续向右推进，压到刷怪线附近待命
		_moving = global_position.x < 1520.0
		if _moving:
			global_position.x += move_speed * delta
		_update_locomotion_anim()
		return

	var offset: Vector2 = target.global_position - global_position
	var dist := offset.length()
	if dist > attack_range * 0.9:
		var direction := offset.normalized()
		direction += _separation() * 0.7
		global_position += direction.normalized() * move_speed * delta
		global_position.x = clampf(global_position.x, 796.0, 1580.0)
		global_position.y = clampf(global_position.y, 250.0, 820.0)
		_moving = true
	elif _attack_cd <= 0.0:
		_moving = false
		_attack_cd = attack_interval
		_perform_attack(target)
	else:
		_moving = false
	_update_locomotion_anim()


# 行走 / 待机由移动状态驱动；攻击、受击、死亡动画播放期间不打断
func _update_locomotion_anim() -> void:
	if _sprite == null or _sprite.sprite_frames == null:
		return
	var playing := _sprite.animation
	if playing == "attack" or playing == "hurt" or playing == "death":
		return
	var want := "walk" if (_moving and battle != null) else "idle"
	if playing != want and _sprite.sprite_frames.has_animation(want):
		_sprite.play(want)


func _find_enemy() -> Node2D:
	if battle == null:
		return null
	# Boss 靠近时优先集火，但远处的英雄仍先清理小怪，避免被偷家
	if battle.has_method("get_boss_target"):
		var boss_target: Variant = battle.get_boss_target()
		if boss_target != null and is_instance_valid(boss_target) and boss_target.is_alive():
			if global_position.distance_squared_to(boss_target.global_position) <= BOSS_PRIORITY_RADIUS * BOSS_PRIORITY_RADIUS:
				return boss_target
	if _space == null:
		_space = CombatQuery.space_of(self)
	for radius in FIND_RADII:
		var limit := radius * radius
		var count := _query.query_circle(_space, global_position, radius + CombatQuery.QUERY_MARGIN,
			CombatQuery.LAYER_ENEMY)
		if count == 0:
			continue
		var best: Node2D = null
		var best_dist := INF
		for i in count:
			var enemy: Variant = _query.collider(i)
			if enemy == null or enemy == self or not is_instance_valid(enemy):
				continue
			if not enemy.is_alive():
				continue
			var d: float = global_position.distance_squared_to(enemy.global_position)
			if d <= limit and d < best_dist:
				best_dist = d
				best = enemy
		if best != null:
			return best
	return null


func _separation() -> Vector2:
	if _space == null:
		_space = CombatQuery.space_of(self)
	var count := _query.query_circle(_space, global_position, SEPARATION_RADIUS + CombatQuery.QUERY_MARGIN,
		CombatQuery.LAYER_HERO)
	var push := Vector2.ZERO
	for i in count:
		var other: Node2D = _query.collider(i)
		if other == null or other == self or not is_instance_valid(other):
			continue
		var diff: Vector2 = global_position - other.global_position
		var d := diff.length()
		if d > 0.01 and d < SEPARATION_RADIUS:
			push += diff.normalized() * (1.0 - d / SEPARATION_RADIUS)
	return push


func _perform_attack(target: Node2D) -> void:
	_swing = 1.0
	_play_action("attack")
	if battle != null and battle.has_method("spawn_unit_trail"):
		battle.spawn_unit_trail(self)
	AudioManager.play_hit()
	if splash_radius > 0.0:
		battle.damage_enemy(target, attack, true)
		if _space == null:
			_space = CombatQuery.space_of(self)
		var count := _query.query_circle(_space, target.global_position, splash_radius + CombatQuery.QUERY_MARGIN,
			CombatQuery.LAYER_ENEMY)
		for i in count:
			var enemy: Variant = _query.collider(i)
			if enemy == null or enemy == target or not is_instance_valid(enemy):
				continue
			if not enemy.is_alive():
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
	if _dead:
		return
	_dead = true
	EventBus.hero_died.emit(self)
	if battle != null:
		# 死亡补帧作为一次性 VFX 播放，实体对象池照常立即回收，不影响战斗时序
		battle.spawn_death_anim(global_position, "hero", data.kind, "normal",
			_sprite.scale.x if _sprite != null else BASE_SCALE,
			_sprite.offset if _sprite != null else Vector2(6, -SPRITE_BASELINE))
		battle.spawn_splash(global_position, 46.0, Color(0.85, 0.85, 0.95, 0.7))
		if battle.juice != null:
			battle.juice.play("hero_death", global_position)
		battle.on_hero_died(self)
		battle.release_hero(self)
	else:
		queue_free()


func _update_sprite_pose() -> void:
	if _sprite == null:
		return
	var size_scale := BASE_SCALE + STAR_SCALE_STEP * float(star - 1)
	# 屏高目标 17~19%：不再乘纵深系数，避免后排英雄变小破坏占比（纵深只影响阴影）
	var s := size_scale
	var bob := sin(_time * 8.0) * 2.2
	var lean := -0.12 + _swing * 0.35
	_sprite.position = Vector2(0, bob)
	_sprite.rotation = lean * 0.35
	_sprite.scale = Vector2(s, s)
	# 脚底锚点：AnimatedSprite2D.offset 与贴图同处纹理坐标系，基线 119（相对中心 +55），
	# 因此 offset 恒为 -55 时，无论缩放多少脚底都落在节点 y 上
	_sprite.offset = Vector2(6, -SPRITE_BASELINE)
	if absf(s - _last_draw_scale) > 0.02:
		_last_draw_scale = s
		queue_redraw()


func _draw() -> void:
	# 英雄本体由 Sprite2D 承载，这里保留星级 / 护盾 / 血条信息层
	if data == null:
		return
	var s := _sprite.scale.x if _sprite != null else 1.14
	var bob := sin(_time * 8.0) * 2.2

	# 接地阴影
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.30))
	draw_circle(Vector2.ZERO, 32.0 * s, Color(0.07, 0.05, 0.035, 0.34))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 星级
	var pip_count := star
	for i in pip_count:
		var px := -float(pip_count - 1) * 7.0 + float(i) * 14.0
		draw_circle(Vector2(px, -122.0 * s), 3.5 * s, Color(1.0, 0.84, 0.35))
	# 护盾环：剩余护盾越多，光环越亮
	if has_shield and shield_hp > 0.0:
		var shield_ratio := clampf(shield_hp / maxf(1.0, shield_max), 0.0, 1.0)
		draw_arc(Vector2(0, -55.0 * s + bob), 30.0 * s, 0.0, TAU, 28,
			Color(0.55, 0.78, 1.0, 0.4 + 0.45 * shield_ratio), 1.5 + 2.5 * shield_ratio)
		draw_arc(Vector2(0, -55.0 * s + bob), 34.0 * s, -PI * 0.5, -PI * 0.5 + TAU * shield_ratio, 28,
			Color(0.78, 0.93, 1.0, 0.92), 3.0)
	# 血条
	var bar_w := 46.0
	UiKit.draw_bar(self, Rect2(-bar_w * 0.5 * s, -114.0 * s, bar_w * s, 7.0 * s), hp / max_hp,
		Color(0.45, 0.86, 0.45) if star < 3 else Color(1.0, 0.78, 0.3))
