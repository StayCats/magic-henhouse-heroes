extends Area2D
# 多段敲击破壳 + 溅射核心逻辑
# 白蛋 3 下 / 金蛋 5 下 / 巨蛋·彩虹蛋 8 下

var max_hits: int = 3
var current_hits: int = 0
var quality: int = 0 # 0:白 1:金 2:彩虹/巨蛋
var spec: Dictionary = {}
var hit_radius: float = 64.0
var slot_index: int = -1

var _time: float = 0.0
var _wobble: float = 0.0
var _spawn_scale: float = 0.2
var _hatched: bool = false
var _rolling: bool = false
var _body_sprite: Sprite2D
var _crack_sprite: Sprite2D

# 蛋贴图 128 画布，内容约 110×116；按 12 格 94px 间距取 1.0，避免相邻蛋互相遮挡
const BODY_SCALE := 1.0
const GIANT_SCALE := 1.5


func setup(egg_spec: Dictionary, slot: int) -> void:
	spec = egg_spec.duplicate(true)
	quality = int(spec.get("quality", 0))
	max_hits = int(spec.get("max_hits", 3))
	current_hits = 0
	slot_index = slot
	var giant := bool(spec.get("giant", false))
	hit_radius = 64.0 * (1.4 if giant else 1.0)
	if _body_sprite != null:
		_apply_textures()
	queue_redraw()


func _ready() -> void:
	_body_sprite = Sprite2D.new()
	_body_sprite.light_mask = 1
	# 蛋体压到信息层（剩余敲击 pips）之下，避免巨蛋 1.5 倍体型遮住 pips
	_body_sprite.z_index = -2
	add_child(_body_sprite)
	_crack_sprite = Sprite2D.new()
	_crack_sprite.light_mask = 1
	# 裂纹要盖住蛋体，但仍位于 pips 之下
	_crack_sprite.z_index = -1
	add_child(_crack_sprite)
	_apply_textures()
	queue_redraw()


func _apply_textures() -> void:
	if _body_sprite == null:
		return
	var giant := bool(spec.get("giant", false))
	var sprite_scale := GIANT_SCALE if giant else BODY_SCALE
	_body_sprite.texture = ArtLibrary.egg_texture(quality, giant)
	_body_sprite.scale = Vector2(sprite_scale, sprite_scale)
	_crack_sprite.texture = null
	_crack_sprite.scale = Vector2(sprite_scale * 1.02, sprite_scale * 1.02)
	_update_crack()


# 裂纹按 current_hits / max_hits 映射到 1~3 级叠加图
func _update_crack() -> void:
	if _crack_sprite == null:
		return
	if current_hits <= 0 or _hatched:
		_crack_sprite.texture = null
		return
	var stage := clampi(int(ceil(float(current_hits) / float(max_hits) * 3.0)), 1, 3)
	_crack_sprite.texture = ArtLibrary.crack_texture(stage)


func roll_to(target: Vector2, duration: float = 0.42) -> void:
	_rolling = true
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position", target, duration)
	tween.tween_callback(func() -> void: _rolling = false)


func _process(delta: float) -> void:
	_time += delta
	_wobble = maxf(0.0, _wobble - delta * 3.4)
	_spawn_scale = minf(1.0, _spawn_scale + delta * 6.0)
	_update_sprite_pose()
	queue_redraw()


func _update_sprite_pose() -> void:
	if _body_sprite == null:
		return
	var shake := sin(_time * 60.0) * _wobble * 3.0
	var rot := sin(_time * 34.0) * _wobble * 0.06
	var bob := sin(_time * 2.6 + float(slot_index)) * 2.0
	var grow := maxf(0.2, _spawn_scale)
	var giant := bool(spec.get("giant", false))
	var base_scale := (GIANT_SCALE if giant else BODY_SCALE) * grow
	_body_sprite.position = Vector2(shake, bob)
	_body_sprite.rotation = rot
	_body_sprite.scale = Vector2(base_scale, base_scale)
	_crack_sprite.position = Vector2(shake, bob)
	_crack_sprite.rotation = rot
	_crack_sprite.scale = Vector2(base_scale * 1.02, base_scale * 1.02)


func take_hammer_hit(damage: int, is_splash: bool = false) -> void:
	if _hatched:
		return
	current_hits += damage
	_wobble = 1.0
	AudioManager.play_crack_sfx(current_hits)
	_update_crack()

	# 锤击溅射：仅玩家主动砸击时向周围蛋扩散冲击波
	if not is_splash:
		var radius := MetaProgress.get_stat("hammer_splash_radius")
		if radius > 0.0:
			EventBus.hammer_splash_triggered.emit(self, global_position, radius)
		EventBus.screen_shake_requested.emit(2.0)

	if current_hits >= max_hits:
		_hatch()
	else:
		queue_redraw()


func _hatch() -> void:
	if _hatched:
		return
	_hatched = true
	spec["position"] = global_position
	spec["quality"] = quality
	spec["max_hits"] = max_hits
	# 先标记释放再广播：监听方（战斗场景）要立刻把这个槽位算作空出的
	queue_free()
	AudioManager.play_hatch()
	EventBus.screen_shake_requested.emit(5.0 if quality == 0 else 9.0)
	EventBus.egg_hatched.emit(spec)


func contains_point(world_pos: Vector2) -> bool:
	return global_position.distance_to(world_pos) <= hit_radius


func _draw() -> void:
	# 蛋体与裂纹已由子 Sprite2D 承载，这里只保留动态信息层
	var giant := bool(spec.get("giant", false))
	var base_r := 50.0 if not giant else 70.0

	# 剩余敲击次数：小圆点
	var stage := clampi(int(ceil(float(max_hits - current_hits))), 0, 8)
	var pips_total := mini(max_hits, 8)
	var start_x := -float(mini(pips_total, 8) - 1) * 7.0
	for i in pips_total:
		var filled := i < stage
		draw_circle(Vector2(start_x + float(i) * 14.0, base_r + 22.0), 4.0,
			Color(1.0, 0.85, 0.4, 0.95) if filled else Color(1, 1, 1, 0.3))

	if bool(spec.get("double_yolk", false)):
		draw_string(UiKit.FONT, Vector2(-30, -base_r - 24), tr("双黄"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
			Color(1.0, 0.93, 0.55))
	if giant:
		draw_string(UiKit.FONT, Vector2(-38, -base_r - 22), tr("巨无霸"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
			Color(0.9, 0.8, 1.0))
