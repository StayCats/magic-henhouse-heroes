extends Node2D
# 统一打击框架 Juice Kit
# - 参数表 EFFECTS：15 组特效的生命周期、颜色、半径与打击参数（震屏 / 顿帧 / punch zoom / 局部白闪）
# - 每组独立对象池：战斗稳态不实例化、不释放；特效节点挂在父容器下，回收时脱离场景树
# - 局部白闪替代整屏 flash_screen；拖影复用同一个池

const FxScript: GDScript = preload("res://scenes/vfx/JuiceFx.gd")

# 15 组特效参数表。trauma 单位为震屏强度，hitstop 为真实秒数，zoom 为 punch 比例
const EFFECTS := {
	"hammer_impact": {
		"kind": "spark", "life": 0.20, "count": 5, "radius": 28.0,
		"color": Color(1.0, 0.95, 0.78, 0.95), "color2": Color(1.0, 0.7, 0.35, 0.75),
		"dir": Vector2(0, 1), "spread": 2.4, "trauma": 0.8,
	},
	"hammer_splash": {
		"kind": "ring", "life": 0.42, "radius": 120.0, "ring_width": 6.0, "filled": true,
		"color": Color(1.0, 0.82, 0.4, 0.85), "color2": Color(1.0, 0.95, 0.7, 0.9), "trauma": 4.0,
	},
	"egg_crack": {
		"kind": "spark", "life": 0.16, "count": 4, "radius": 20.0, "spread": 2.8,
		"color": Color(1.0, 0.96, 0.85, 0.9), "color2": Color(0.95, 0.8, 0.5, 0.8), "trauma": 0.5,
	},
	"egg_hatch": {
		"kind": "burst", "life": 0.45, "count": 18, "radius": 140.0,
		"color": Color(1.0, 0.88, 0.48, 0.95), "color2": Color(1.0, 1.0, 0.85, 0.9),
		"trauma": 5.0, "hitstop": 0.025, "zoom": 0.045, "zoom_time": 0.18,
		"flash_radius": 120.0, "flash_strength": 0.35,
	},
	"egg_shell": {
		"kind": "shards", "life": 0.72, "count": 14, "radius": 120.0, "gravity": 760.0,
		"color": Color(0.97, 0.95, 0.88, 0.95), "color2": Color(1.0, 1.0, 1.0, 0.9),
	},
	"hit_spark": {
		"kind": "spark", "life": 0.16, "count": 4, "radius": 20.0, "spread": 3.2,
		"color": Color(1.0, 1.0, 1.0, 0.95), "color2": Color(1.0, 0.88, 0.55, 0.8),
	},
	"enemy_death": {
		"kind": "burst", "life": 0.38, "count": 10, "radius": 90.0,
		"color": Color(1.0, 0.62, 0.36, 0.9), "color2": Color(0.95, 0.85, 0.6, 0.8), "trauma": 1.6,
	},
	"elite_death": {
		"kind": "burst", "life": 0.50, "count": 16, "radius": 130.0,
		"color": Color(0.9, 0.55, 1.0, 0.95), "color2": Color(1.0, 0.85, 0.55, 0.9), "trauma": 3.2,
		"flash_radius": 90.0, "flash_strength": 0.2,
	},
	"boss_hit": {
		"kind": "spark", "life": 0.18, "count": 8, "radius": 34.0, "spread": 3.6,
		"color": Color(1.0, 0.62, 0.42, 0.95), "color2": Color(1.0, 0.9, 0.6, 0.9), "trauma": 1.2,
	},
	"boss_death": {
		"kind": "burst", "life": 0.70, "count": 26, "radius": 220.0,
		"color": Color(1.0, 0.85, 0.4, 1.0), "color2": Color(1.0, 0.42, 0.24, 0.95),
		"trauma": 14.0, "hitstop": 0.16, "zoom": 0.12, "zoom_time": 0.36,
		"flash_radius": 230.0, "flash_strength": 0.5,
	},
	"hero_death": {
		"kind": "burst", "life": 0.40, "count": 8, "radius": 80.0,
		"color": Color(0.82, 0.88, 1.0, 0.85), "color2": Color(1.0, 0.95, 0.85, 0.7),
	},
	"merge": {
		"kind": "beam", "life": 0.50, "radius": 480.0,
		"color": Color(1.0, 0.86, 0.4, 0.95), "color2": Color(1.0, 1.0, 0.8, 0.9), "trauma": 6.0,
	},
	"feed": {
		"kind": "ring", "life": 0.30, "radius": 66.0, "ring_width": 4.0,
		"color": Color(0.62, 0.92, 0.52, 0.85), "color2": Color(1.0, 1.0, 0.8, 0.7),
	},
	"loot": {
		"kind": "spark", "life": 0.20, "count": 3, "radius": 16.0, "spread": 3.0,
		"color": Color(1.0, 0.9, 0.6, 0.9), "color2": Color(1.0, 1.0, 0.85, 0.8),
	},
	"trail": {
		"kind": "trail", "life": 0.28, "alpha": 0.38,
	},
}

# 每组池容量：覆盖常规局的瞬时峰值，压测峰值由自动扩容兜底
const POOL_CAP := {
	"hammer_impact": 16, "hammer_splash": 20, "egg_crack": 12, "egg_hatch": 8,
	"egg_shell": 8, "hit_spark": 24, "enemy_death": 16, "elite_death": 8,
	"boss_hit": 10, "boss_death": 3, "hero_death": 8, "merge": 6,
	"feed": 6, "loot": 12, "trail": 24,
}

# 池的预热数量：常规局实际同屏最多 2~3 个同类特效
const PREWARM := {
	"hammer_impact": 4, "hammer_splash": 4, "egg_crack": 3, "egg_hatch": 2,
	"egg_shell": 2, "hit_spark": 6, "enemy_death": 4, "elite_death": 2,
	"boss_hit": 3, "boss_death": 1, "hero_death": 2, "merge": 2,
	"feed": 2, "loot": 3, "trail": 6,
}

var _pools: Dictionary = {}
var _active: Array = []
var _pending_recycle: Array = []
var _created: int = 0
var _played: int = 0
var _flash

# 特效耗时采样：每帧累计（含子节点 _process），用于 p99 验收
var _frame_accum_us: int = 0
var _frame_history: Array[float] = []
var _play_history: Array[float] = []
const SAMPLE_LIMIT := 900


func _ready() -> void:
	for effect_id in EFFECTS.keys():
		_pools[effect_id] = []
		for i in int(PREWARM.get(effect_id, 1)):
			_pools[effect_id].append(_new_fx(String(effect_id)))
	_build_flash()


func _build_flash() -> void:
	_flash = FxScript.new()
	_flash.effect_id = "__flash"
	_flash.manager = self
	_flash.kind = "flash"
	_flash.duration = 0.32
	_flash.radius = 120.0
	_flash.color = Color.WHITE
	_flash.visible = false
	_flash.set_process(false)
	add_child(_flash)


func _new_fx(effect_id: String):
	var node = FxScript.new()
	node.effect_id = effect_id
	node.manager = self
	node.set_meta("pooled", true)
	node.visible = false
	node.set_process(false)
	_created += 1
	return node


# 播放一组特效；position 为世界坐标，opts 可覆盖半径 / 颜色 / 贴图等
func play(effect_id: String, position: Vector2, opts: Dictionary = {}) -> Node2D:
	if not EFFECTS.has(effect_id):
		push_warning("[juice] 未知特效: %s" % effect_id)
		return null
	var started := Time.get_ticks_usec()
	var cfg: Dictionary = EFFECTS[effect_id]
	var node = _acquire(effect_id)
	if node == null:
		return null
	node.position = position
	node.setup(cfg, opts)

	if cfg.has("flash_radius") and bool(opts.get("flash", true)):
		local_flash(position, float(opts.get("flash_radius", cfg["flash_radius"])),
			opts.get("flash_color", Color.WHITE), float(opts.get("flash_strength", cfg.get("flash_strength", 0.35))) * float(opts.get("intensity", 1.0)))

	_played += 1
	_play_history.append(float(Time.get_ticks_usec() - started) / 1000.0)
	if _play_history.size() > SAMPLE_LIMIT:
		_play_history.pop_front()
	return node


# 打击参数：震屏 + 顿帧 + punch zoom 从同一张参数表取，避免各调用点各写一套
func impact(effect_id: String, battle: Variant, intensity: float = 1.0) -> void:
	if not EFFECTS.has(effect_id):
		return
	var cfg: Dictionary = EFFECTS[effect_id]
	var trauma := float(cfg.get("trauma", 0.0)) * intensity
	if trauma > 0.0:
		EventBus.screen_shake_requested.emit(trauma)
	if battle == null:
		return
	var hitstop := float(cfg.get("hitstop", 0.0)) * intensity
	if hitstop > 0.0 and battle.has_method("trigger_hitstop"):
		battle.trigger_hitstop(hitstop, 0.05)
	var zoom := float(cfg.get("zoom", 0.0)) * intensity
	if zoom > 0.0 and battle.has_method("punch_zoom"):
		battle.punch_zoom(zoom, float(cfg.get("zoom_time", 0.2)))


# 局部白闪：只在半径内叠加，替代整屏 flash_screen
func local_flash(position: Vector2, radius: float, color: Color = Color.WHITE, strength: float = 0.35) -> void:
	if _flash == null:
		return
	_flash.position = position
	_flash.radius = clampf(radius, 24.0, 240.0)
	_flash.color = Color(color.r, color.g, color.b, clampf(strength, 0.05, 0.75))
	_flash.duration = 0.32
	_flash.elapsed = 0.0
	_flash.finished = false
	_flash.visible = true
	_flash.set_process(true)
	_flash.queue_redraw()


# 拖影：把单位当前动画帧的半透明残影放进池里淡出
func trail(position: Vector2, texture: Texture2D, scale: Vector2, flip_h: bool,
		rotation: float, offset: Vector2, tint: Color = Color(1.0, 0.95, 0.8, 1.0)) -> void:
	if texture == null:
		return
	play("trail", position, {
		"texture": texture, "scale": scale, "flip_h": flip_h,
		"rotation": rotation, "offset": offset, "color": tint, "alpha": 0.26,
	})


func _acquire(effect_id: String):
	var pool: Array = _pools.get(effect_id, [])
	var node
	if pool.is_empty():
		node = _new_fx(effect_id)
	else:
		node = pool.pop_back()
	if node.get_parent() == null:
		var host := get_parent()
		if host != null:
			host.add_child(node)
		else:
			add_child(node)
	node.visible = true
	node.set_process(true)
	node.finished = false
	_active.append(node)
	return node


func request_recycle(node) -> void:
	if node == null:
		return
	if node == _flash:
		node.visible = false
		node.set_process(false)
		return
	if not _pending_recycle.has(node):
		_pending_recycle.append(node)


func _recycle(node) -> void:
	_active.erase(node)
	node.visible = false
	node.set_process(false)
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	var effect_id := String(node.effect_id)
	if not _pools.has(effect_id):
		node.queue_free()
		return
	var pool: Array = _pools[effect_id]
	if pool.size() < int(POOL_CAP.get(effect_id, 24)):
		pool.append(node)
	else:
		node.queue_free()


func add_fx_usec(usec: int) -> void:
	_frame_accum_us += maxi(0, usec)


func _process(_delta: float) -> void:
	if not _pending_recycle.is_empty():
		var pending := _pending_recycle.duplicate()
		_pending_recycle.clear()
		for node in pending:
			if is_instance_valid(node):
				_recycle(node)
	_frame_history.append(float(_frame_accum_us) / 1000.0)
	_frame_accum_us = 0
	if _frame_history.size() > SAMPLE_LIMIT:
		_frame_history.pop_front()


# 局末清场：所有活动特效立即回收
func clear_all() -> void:
	for node in _active.duplicate():
		if is_instance_valid(node):
			_recycle(node)
	_pending_recycle.clear()


func _percentile(values: Array[float], p: float) -> float:
	if values.is_empty():
		return 0.0
	var sorted_values := values.duplicate()
	sorted_values.sort()
	var idx := clampi(int(round(float(sorted_values.size() - 1) * p)), 0, sorted_values.size() - 1)
	return sorted_values[idx]


func perf_stats() -> Dictionary:
	return {
		"frame_ms": {
			"p50": snappedf(_percentile(_frame_history, 0.50), 0.001),
			"p95": snappedf(_percentile(_frame_history, 0.95), 0.001),
			"p99": snappedf(_percentile(_frame_history, 0.99), 0.001),
			"max": snappedf(_percentile(_frame_history, 1.0), 0.001),
			"avg": snappedf(_average(_frame_history), 0.001),
		},
		"play_ms": {
			"p99": snappedf(_percentile(_play_history, 0.99), 0.001),
			"max": snappedf(_percentile(_play_history, 1.0), 0.001),
		},
		"samples": _frame_history.size(),
		"active": _active.size(),
		"created": _created,
		"played": _played,
	}


func _average(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	var total := 0.0
	for v in values:
		total += v
	return total / float(values.size())


func _exit_tree() -> void:
	# 空闲池节点已脱离场景树，不会被父节点自动释放，必须显式清掉
	for pool in _pools.values():
		for node in pool:
			if is_instance_valid(node):
				if node.get_parent() != null:
					node.get_parent().remove_child(node)
				node.free()
	_pools.clear()
	_active.clear()
	_pending_recycle.clear()


func stats() -> Dictionary:
	var pool_sizes := {}
	for effect_id in _pools.keys():
		pool_sizes[effect_id] = (_pools[effect_id] as Array).size()
	return {
		"groups": EFFECTS.size(),
		"pools": pool_sizes,
		"active": _active.size(),
		"created": _created,
		"played": _played,
	}


# 局部白闪的屏幕占比估算（1920×1080 基准），用于验收「洗白像素 ≤10%」
func flash_area_ratio(radius: float) -> float:
	return (PI * radius * radius) / (1920.0 * 1080.0)
