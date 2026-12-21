extends Node2D
# 掉落物：怪物死亡后弹出，短暂停留后飞入底部材料槽
# 「自动磁铁」科技按等级提高拾取速度：Lv1 飞行 0.15 秒，Lv2 瞬时拾取

var material_id: String = "grain"
var target_position: Vector2 = Vector2.ZERO
var pickup_level: int = 0
var delay: float = 0.3
var flight_time: float = 0.4
# 战斗主控引用：拾取后把掉落物归还对象池（自检里创建的无主掉落物退化为 queue_free）
var battle: Variant

var _elapsed: float = 0.0
var _fly_t: float = 0.0
var _start: Vector2 = Vector2.ZERO
var _flying: bool = false
var _hop: float = 0.0
var _spin: float = 0.0
var _collected: bool = false
var _sprite: Sprite2D


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = ArtLibrary.drop_texture(material_id)
	_sprite.light_mask = 1
	add_child(_sprite)
	queue_redraw()


# --- 对象池回调 ---

func on_pool_acquire() -> void:
	_collected = false
	_elapsed = 0.0
	_fly_t = 0.0
	_flying = false
	_hop = 0.0
	_spin = 0.0
	visible = true
	set_process(true)


func on_pool_release() -> void:
	_collected = true
	visible = false
	set_process(false)


func setup(id: String, target: Vector2, magnet_level: int = 0, battle_ref: Variant = null) -> void:
	material_id = id
	target_position = target
	pickup_level = magnet_level
	battle = battle_ref
	match pickup_level:
		0:
			delay = randf_range(0.22, 0.42)
			flight_time = 0.4
		1:
			delay = 0.04
			flight_time = 0.15
		_:
			delay = 0.0
			flight_time = 0.0
	_start = position
	if _sprite != null:
		_sprite.texture = ArtLibrary.drop_texture(material_id)
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	_spin += delta * 6.0
	if _sprite != null:
		_sprite.position = Vector2(0, -_hop)
		_sprite.rotation = sin(_spin) * 0.12
	if _elapsed < delay:
		_hop = sin(clampf(_elapsed / maxf(delay, 0.001), 0.0, 1.0) * PI) * 22.0
		queue_redraw()
		return
	if not _flying:
		_flying = true
		_hop = 0.0
		_start = position
	if flight_time <= 0.0:
		position = target_position
		queue_redraw()
		_collect()
		return
	_fly_t += delta
	var t := clampf(_fly_t / flight_time, 0.0, 1.0)
	position = _start.lerp(target_position, t * t)
	queue_redraw()
	if t >= 1.0:
		_collect()


func _collect() -> void:
	if _collected:
		return
	_collected = true
	InventoryManager.add_material(material_id, 1)
	AudioManager.play_coin()
	if battle != null and battle.juice != null:
		battle.juice.play("loot", global_position)
	if battle != null:
		battle.release_loot(self)
	else:
		queue_free()


func _draw() -> void:
	if _collected:
		return
	# 掉落物贴图由 Sprite2D 承载，这里保留 20px 彩色光晕
	var info: Dictionary = InventoryManager.MATERIAL_INFO.get(material_id, {})
	var color: Color = info.get("color", Color.WHITE)
	var center := Vector2(0, -_hop)
	var pulse := 0.16 + 0.06 * absf(sin(_elapsed * 4.0))
	draw_circle(center, 22.0, Color(color.r, color.g, color.b, pulse))
	draw_arc(center, 15.0, 0.0, TAU, 20, Color(1, 1, 1, 0.35), 1.5)
