extends Area2D
# 敌人：骷髅兵 / 哥布林投手 / 疾行哥布林
# 自动向左推进，被英雄拦截后互殴；无人拦截就敲鸡舍围栏
# 索敌 / 分离走物理空间查询（CombatQuery），本体是 Area2D 以便被 intersect_shape_into 命中

const FLASH_SHADER: Shader = preload("res://assets/shaders/character_toon.gdshader")
# 普通敌人 128 画布基线 119；Boss 256 画布基线 240
const SPRITE_BASELINE := 55.0
const BOSS_SPRITE_BASELINE := 112.0
# 普通 / 精英 / Boss 缩放：Boss 屏高目标 42~46%（1920×1080）
const NORMAL_SCALE := 1.48
const ELITE_SCALE := 1.72
const BOSS_SCALE := 2.02
# Boss 放大后整体下沉，让 42~46% 屏高的身体完整落在画面内（HUD 下方），脚底仍贴地
const BOSS_VISUAL_DROP := 150.0

# 索敌半径（沿用旧逻辑的 420）
const FIND_RADIUS := 420.0
# 与同类保持间距的距离
const SEPARATION_RADIUS := 52.0
# 本体碰撞圆半径：Boss 体型更大
const HIT_RADIUS := 26.0
const BOSS_HIT_RADIUS := 58.0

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
# 上一帧是否真的把闪白参数写进了材质（用于跳过稳态下的空写）
var _flash_applied: bool = false
var _dead: bool = false
var _flash_material: ShaderMaterial
var _sprite: AnimatedSprite2D
var _hit_shape: CollisionShape2D
# 范围检测：每个敌人持有一份可复用的查询器，稳态零分配
var _query := CombatQuery.new(256)
var _space: PhysicsDirectSpaceState2D

const NEST_LINE_X := 872.0
# 贴图脚底在 256/128 画布的 240/119 处；偏移由 _update_sprite_pose 动态保持脚底贴地
const SPRITE_OFFSET := Vector2(2, -SPRITE_BASELINE)
const BOSS_SPRITE_OFFSET := Vector2(2, -BOSS_SPRITE_BASELINE)
var _base_scale: float = 1.0
var _last_draw_scale: float = -1.0
var _moving: bool = false


func setup(enemy_kind: String, hp_scale: float, atk_scale: float, battle_ref: Variant,
		enemy_tier: String = "normal", speed_mult: float = 1.0,
		hp_mult: float = 1.0) -> void:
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
	# v1.2：移速 / HP 由 BattleScene 的局数曲线显式传入，Boss 的 hp_mult 走自己的 0.55 曲线
	move_speed *= speed_mult
	max_hp *= hp_mult
	hp = max_hp
	# 池化复用：清掉上一只敌人留下的瞬时状态
	_dead = false
	_attack_cd = 0.6
	_time = 0.0
	_flash = 0.0
	_flash_applied = false
	if _flash_material != null:
		_flash_material.set_shader_parameter("flash_amount", 0.0)
	if _hit_shape != null:
		(_hit_shape.shape as CircleShape2D).radius = BOSS_HIT_RADIUS if tier == "boss" else HIT_RADIUS
	if _sprite != null:
		_apply_anim_frames()
		_play_action("idle")
	queue_redraw()


func _apply_anim_frames() -> void:
	if _sprite == null:
		return
	_sprite.sprite_frames = ArtLibrary.enemy_frames(kind, tier)
	# Boss 贴图为 256 画布，天然是普通敌人 2 倍体型
	var scale_mul := NORMAL_SCALE
	match tier:
		"elite":
			scale_mul = ELITE_SCALE
		"boss":
			scale_mul = BOSS_SCALE
	if kind == "runner":
		scale_mul *= 0.94
	_base_scale = scale_mul
	_sprite.scale = Vector2(scale_mul, scale_mul) * ArtLibrary.depth_scale(global_position.y)
	# 白天底图对比度更高：精英只轻微偏红，不再二次压暗
	_sprite.modulate = Color(1.0, 0.82, 0.86) if tier == "elite" else Color.WHITE
	_sprite.offset = _sprite_offset(scale_mul)


func is_alive() -> bool:
	return not _dead


func _ready() -> void:
	_flash_material = ArtLibrary.make_character_material()

	_sprite = AnimatedSprite2D.new()
	_sprite.light_mask = 1
	# 闪白材质必须直接挂在子 Sprite 上：CanvasItem.material 不向子节点传播
	_sprite.material = _flash_material
	_sprite.animation_finished.connect(_on_anim_finished)
	_apply_anim_frames()
	add_child(_sprite)
	_sprite.play("idle")

	# 本体碰撞圆：只给范围查询做宽相位，默认关掉重叠监测避免额外开销
	collision_layer = 0
	collision_mask = 0
	monitoring = false
	monitorable = false
	_hit_shape = CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = HIT_RADIUS
	_hit_shape.shape = shape
	add_child(_hit_shape)


func _play_action(action: String) -> void:
	if _sprite == null or _sprite.sprite_frames == null:
		return
	if not _sprite.sprite_frames.has_animation(action):
		return
	_sprite.play(action)


func _on_anim_finished() -> void:
	# 先回 idle，下一帧 _move_towards 会按移动状态切回 walk
	if _sprite != null and _sprite.animation != "idle":
		_sprite.play("idle")


# 脚底锚点：offset 与贴图同处纹理坐标系，基线 55 / 112，取负后脚底恒落在节点 y
func _sprite_offset(_scale_value: float) -> Vector2:
	var baseline := BOSS_SPRITE_BASELINE if tier == "boss" else SPRITE_BASELINE
	return Vector2(2, -baseline)


# --- 对象池回调 ---

func on_pool_acquire() -> void:
	_dead = false
	visible = true
	set_process(true)
	collision_layer = CombatQuery.LAYER_ENEMY
	_space = CombatQuery.space_of(self)


func on_pool_release() -> void:
	_dead = true
	visible = false
	set_process(false)
	collision_layer = 0


func _process(delta: float) -> void:
	if _dead or battle == null:
		return
	_time += delta
	_flash = maxf(0.0, _flash - delta * 4.0)
	# 闪白参数只在真的受击时下发：稳态下不再每帧访问一次 ShaderMaterial
	if _flash_material != null and (_flash > 0.0 or _flash_applied):
		_flash_material.set_shader_parameter("flash_amount", _flash)
		_flash_applied = _flash > 0.0
	_attack_cd -= delta
	_update_sprite_pose()

	var target := _find_hero()
	var in_range := target != null and global_position.distance_to(target.global_position) <= attack_range
	if in_range and _attack_cd <= 0.0:
		_attack_cd = attack_interval
		_play_action("attack")
		if kind == "goblin":
			battle.spawn_hit_spark(target.global_position, Color(0.95, 0.55, 0.2))
		battle.damage_hero(target, attack)
	# v1.3：始终朝鸡舍推进（射程内 ×0.4 移速），不再停在英雄阵线前；可边打边走
	_move_towards(Vector2(NEST_LINE_X + 40.0, 540.0), delta, 0.4 if in_range else 1.0)
	# 冲到鸡舍：扣 1 点耐久后自毁
	if global_position.x <= NEST_LINE_X + 46.0:
		_breach()
	queue_redraw()


func _breach() -> void:
	if _dead:
		return
	_dead = true
	if battle != null:
		battle.on_enemy_breached(self)
		battle.release_enemy(self)
	else:
		queue_free()


func _move_towards(point: Vector2, delta: float, speed_scale: float = 1.0) -> void:
	# 行走循环：所有档位统一在 idle 时接 walk，攻击 / 受击结束由 _on_anim_finished 接回
	if _sprite != null and _sprite.animation == "idle":
		_sprite.play("walk")
		if _sprite.sprite_frames != null and not _sprite.sprite_frames.has_animation("walk"):
			_sprite.play("idle")
	var offset := point - global_position
	if offset.length() < 1.0:
		_moving = false
		return
	_moving = true
	var direction := offset.normalized()
	# 与同类保持间距，避免完全重叠：物理宽相位只返回附近的敌人
	if _space == null:
		_space = CombatQuery.space_of(self)
	var count := _query.query_circle(_space, global_position, SEPARATION_RADIUS + CombatQuery.QUERY_MARGIN,
		CombatQuery.LAYER_ENEMY)
	for i in count:
		var other: Node2D = _query.collider(i)
		if other == null or other == self or not is_instance_valid(other):
			continue
		var diff: Vector2 = global_position - other.global_position
		var d := diff.length()
		if d > 0.01 and d < SEPARATION_RADIUS:
			direction += diff.normalized() * (1.0 - d / SEPARATION_RADIUS) * 0.9
	global_position += direction.normalized() * move_speed * speed_scale * delta
	global_position.y = clampf(global_position.y, 250.0, 820.0)
	global_position.x = clampf(global_position.x, 862.0, 2000.0)


func _find_hero() -> Node2D:
	if _space == null:
		_space = CombatQuery.space_of(self)
	var count := _query.query_circle(_space, global_position, FIND_RADIUS + CombatQuery.QUERY_MARGIN,
		CombatQuery.LAYER_HERO)
	var best: Node2D = null
	var best_dist := FIND_RADIUS * FIND_RADIUS
	for i in count:
		var hero: Variant = _query.collider(i)
		if hero == null or not is_instance_valid(hero):
			continue
		if not hero.is_alive():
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
	if hp > 0.0:
		_play_action("hurt")
	if hp <= 0.0:
		_die()
	queue_redraw()


func _die() -> void:
	if _dead:
		return
	_dead = true
	if battle != null:
		# 死亡补帧一次性播放，实体立即回收，战斗时序不变
		battle.spawn_death_anim(global_position + Vector2(0, _visual_drop()), "enemy", kind, tier,
			_sprite.scale.x if _sprite != null else _base_scale,
			_sprite.offset if _sprite != null else _sprite_offset(_base_scale))
		battle.on_enemy_died(self, kind, global_position)
		battle.release_enemy(self)
	else:
		queue_free()


func _visual_drop() -> float:
	return BOSS_VISUAL_DROP if tier == "boss" else 0.0


func _draw() -> void:
	# 接地阴影画在精灵下层，脚底固定在节点 y（地面基线）
	var s := _sprite.scale.x if _sprite != null else _base_scale
	var shadow_r := (66.0 if tier == "boss" else 34.0) * s
	draw_set_transform(Vector2(0, _visual_drop()), 0.0, Vector2(1.0, 0.30))
	draw_circle(Vector2.ZERO, shadow_r, Color(0.07, 0.045, 0.03, 0.34))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 血条：Boss 的血量由 HUD 顶部专用血条承担，避免放大后头顶血条飞出画面
	if tier == "boss":
		return
	var top := -124.0
	var bar_w := 44.0
	UiKit.draw_bar(self, Rect2(-bar_w * 0.5 * s, top * s, bar_w * s, 6.0 * s), hp / max_hp,
		Color(0.93, 0.36, 0.29))


func _update_sprite_pose() -> void:
	if _sprite == null:
		return
	var s := _base_scale * ArtLibrary.depth_scale(global_position.y)
	_sprite.position = Vector2(0, sin(_time * 7.0) * 2.0 + _visual_drop())
	_sprite.scale = Vector2(s, s)
	_sprite.offset = _sprite_offset(s)
	if absf(s - _last_draw_scale) > 0.02:
		_last_draw_scale = s
		queue_redraw()
