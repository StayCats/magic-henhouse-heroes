extends Node2D
# 敌人：骷髅兵 / 哥布林投手 / 疾行哥布林
# 自动向左推进，被英雄拦截后互殴；无人拦截就敲鸡舍围栏

const FLASH_SHADER: Shader = preload("res://assets/shaders/flash_white.gdshader")

var kind: String = "skeleton"
var tier: String = "normal"  # normal / elite / boss
var battle: Variant
var max_hp: float = 26.0
var hp: float = 26.0
var attack: float = 6.0
var attack_interval: float = 1.1
var move_speed: float = 62.0
var attack_range: float = 64.0

var _attack_cd: float = 0.6
var _time: float = 0.0
var _flash: float = 0.0
var _dead: bool = false
var _flash_material: ShaderMaterial

const NEST_LINE_X := 872.0


func setup(enemy_kind: String, hp_scale: float, atk_scale: float, battle_ref: Variant,
		enemy_tier: String = "normal") -> void:
	kind = enemy_kind
	tier = enemy_tier
	battle = battle_ref
	match kind:
		"goblin":
			max_hp = 30.0 * hp_scale
			attack = 7.0 * atk_scale
			move_speed = 58.0
			attack_interval = 1.2
			attack_range = 260.0
		"runner":
			max_hp = 20.0 * hp_scale
			attack = 5.0 * atk_scale
			move_speed = 104.0
			attack_interval = 0.9
			attack_range = 58.0
		_:
			max_hp = 34.0 * hp_scale
			attack = 8.0 * atk_scale
			move_speed = 52.0
			attack_interval = 1.15
			attack_range = 62.0
	# 精英 / Boss 只是更肉更疼，掉落按 tier 结算
	match tier:
		"elite":
			max_hp *= 3.0
			attack *= 1.6
			move_speed *= 0.92
		"boss":
			max_hp *= 3.5
			attack *= 2.2
			attack_interval *= 1.25
			move_speed *= 0.9
	hp = max_hp
	queue_redraw()


func is_alive() -> bool:
	return not _dead


func _ready() -> void:
	_flash_material = ShaderMaterial.new()
	_flash_material.shader = FLASH_SHADER
	_flash_material.set_shader_parameter("flash_amount", 0.0)
	material = _flash_material


func _process(delta: float) -> void:
	if _dead or battle == null:
		return
	_time += delta
	_flash = maxf(0.0, _flash - delta * 4.0)
	if _flash_material != null:
		_flash_material.set_shader_parameter("flash_amount", _flash)
	_attack_cd -= delta

	var target := _find_hero()
	if target != null:
		var dist: float = global_position.distance_to(target.global_position)
		if dist > attack_range * 0.85:
			_move_towards(target.global_position, delta)
		elif _attack_cd <= 0.0:
			_attack_cd = attack_interval
			if kind == "goblin":
				battle.spawn_hit_spark(target.global_position, Color(0.95, 0.55, 0.2))
			battle.damage_hero(target, attack)
	else:
		_move_towards(Vector2(NEST_LINE_X + 40.0, 540.0), delta)
		# 冲到鸡舍：扣 1 点耐久后自毁（不再原地无限敲围栏）
		if global_position.x <= NEST_LINE_X + 46.0:
			_breach()
	queue_redraw()


func _breach() -> void:
	if _dead:
		return
	_dead = true
	if battle != null:
		battle.on_enemy_breached(self)
	queue_free()


func _move_towards(point: Vector2, delta: float) -> void:
	var offset := point - global_position
	if offset.length() < 1.0:
		return
	var direction := offset.normalized()
	# 与同类保持间距，避免完全重叠
	for other in battle.get_enemies():
		if other == self or not is_instance_valid(other):
			continue
		var diff: Vector2 = global_position - other.global_position
		var d := diff.length()
		if d > 0.01 and d < 52.0:
			direction += diff.normalized() * (1.0 - d / 52.0) * 0.9
	global_position += direction.normalized() * move_speed * delta
	global_position.y = clampf(global_position.y, 250.0, 820.0)
	global_position.x = clampf(global_position.x, 862.0, 2000.0)


func _find_hero() -> Node2D:
	var best: Node2D = null
	var best_dist := 420.0 * 420.0
	for hero in battle.get_heroes():
		if not is_instance_valid(hero) or not hero.is_alive():
			continue
		var d: float = global_position.distance_squared_to(hero.global_position)
		if d < best_dist:
			best_dist = d
			best = hero
	return best


func take_damage(amount: float) -> void:
	if _dead:
		return
	hp -= amount
	_flash = 1.0
	if _flash_material != null:
		_flash_material.set_shader_parameter("flash_amount", 1.0)
	if hp <= 0.0:
		_die()
	queue_redraw()


func _die() -> void:
	_dead = true
	if battle != null:
		battle.on_enemy_died(self, kind, global_position)
	queue_free()


func _draw() -> void:
	var size_scale := 1.0
	var bob := sin(_time * 7.0) * 2.0
	var body_color := Color(0.90, 0.89, 0.84)
	var accent := Color(0.45, 0.42, 0.45)
	match kind:
		"goblin":
			body_color = Color(0.45, 0.72, 0.36)
			accent = Color(0.30, 0.47, 0.24)
		"runner":
			body_color = Color(0.78, 0.80, 0.36)
			accent = Color(0.50, 0.50, 0.22)
			size_scale = 0.9
	# 精英 / Boss 体型变大、配色偏紫红，方便一眼分辨掉落档位
	match tier:
		"elite":
			size_scale *= 1.22
			body_color = body_color.lerp(Color(0.85, 0.45, 0.5), 0.35)
			accent = accent.lerp(Color(0.6, 0.2, 0.3), 0.4)
		"boss":
			size_scale *= 2.1
			body_color = body_color.lerp(Color(0.55, 0.35, 0.75), 0.45)
			accent = Color(0.35, 0.18, 0.45)

	draw_set_transform(Vector2(0, 26 * size_scale), 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, 22.0 * size_scale, Color(0.0, 0.0, 0.0, 0.24))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	draw_set_transform(Vector2(0, bob), 0.0, Vector2(size_scale, size_scale))
	draw_circle(Vector2(0, 2), 19, body_color)
	draw_circle(Vector2(0, -12), 14, body_color.lightened(0.05))
	# 精英 / Boss 头顶皇冠
	if tier != "normal":
		var crown_color := Color(1.0, 0.84, 0.36) if tier == "boss" else Color(0.86, 0.56, 0.5)
		draw_colored_polygon(PackedVector2Array([
			Vector2(-13, -24), Vector2(-13, -34), Vector2(-6.5, -28),
			Vector2(0, -37), Vector2(6.5, -28), Vector2(13, -34), Vector2(13, -24),
		]), crown_color)
	# 眼睛：骷髅是空洞眼窝，哥布林是亮眼
	if kind == "skeleton":
		draw_circle(Vector2(5, -13), 3.4, Color(0.15, 0.12, 0.16))
		draw_circle(Vector2(-5, -13), 3.4, Color(0.15, 0.12, 0.16))
		draw_line(Vector2(-8, -2), Vector2(8, -2), accent, 2.0)
		draw_line(Vector2(-6, 4), Vector2(6, 4), accent, 2.0)
		draw_line(Vector2(12, 2), Vector2(24, -12), Color(0.72, 0.7, 0.66), 3.0)
	else:
		draw_circle(Vector2(5, -13), 3.0, Color(1.0, 0.9, 0.4))
		draw_circle(Vector2(-5, -13), 3.0, Color(1.0, 0.9, 0.4))
		# 尖耳
		draw_colored_polygon(PackedVector2Array([Vector2(-12, -16), Vector2(-24, -22), Vector2(-13, -8)]), accent)
		draw_colored_polygon(PackedVector2Array([Vector2(12, -16), Vector2(24, -22), Vector2(13, -8)]), accent)
		if kind == "goblin":
			if tier == "boss":
				# 巨型哥布林王：肩扛狼牙棒
				draw_line(Vector2(18, 2), Vector2(32, -18), Color(0.42, 0.28, 0.18), 5.0)
				draw_circle(Vector2(34, -22), 8.5, Color(0.36, 0.24, 0.16))
				for j in 5:
					var angle := TAU * float(j) / 5.0
					draw_circle(Vector2(34, -22) + Vector2(cos(angle), sin(angle)) * 8.5, 2.5,
						Color(0.78, 0.7, 0.58))
			else:
				draw_circle(Vector2(16, 4), 6.0, Color(0.85, 0.55, 0.25))
		else:
			draw_line(Vector2(-16, 4), Vector2(-26, 10), accent, 3.0)
			draw_line(Vector2(14, 4), Vector2(24, 10), accent, 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var bar_w := 44.0 * size_scale
	UiKit.draw_bar(self, Rect2(-bar_w * 0.5, -38 * size_scale, bar_w, 6), hp / max_hp,
		Color(0.93, 0.36, 0.29))
