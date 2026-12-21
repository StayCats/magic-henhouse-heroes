extends Node2D
# 单局战斗主控：母鸡下蛋 → 手动砸蛋 → 英雄冲锋 → 怪物波次与掉落 → 结算
# 场景结构：Backdrop（庭院） + World（Nests/Eggs/Heroes/Enemies/Loot/Vfx） + UI/BattleHUD

const HenScene: PackedScene = preload("res://scenes/entities/Hen.tscn")
const EggScene: PackedScene = preload("res://scenes/entities/Egg.tscn")
const HeroScene: PackedScene = preload("res://scenes/entities/HeroUnit.tscn")
const EnemyScene: PackedScene = preload("res://scenes/entities/EnemyUnit.tscn")
const LootScene: PackedScene = preload("res://scenes/entities/LootOrb.tscn")
const FloatingTextScene: PackedScene = preload("res://scenes/vfx/FloatingText.tscn")
const JuiceKitScript: GDScript = preload("res://scenes/vfx/JuiceKit.gd")
const AutopilotScript: GDScript = preload("res://tools/autopilot.gd")

const HEN_NORMAL: Resource = preload("res://resources/hens/normal_hen.tres")
const HEN_FIRE: Resource = preload("res://resources/hens/fire_hen.tres")
const HEN_GOLD: Resource = preload("res://resources/hens/gold_hen.tres")
const UNIT_KNIGHT: Resource = preload("res://resources/units/knight.tres")
const UNIT_ARCHER: Resource = preload("res://resources/units/archer.tres")
const UNIT_MAGE: Resource = preload("res://resources/units/mage.tres")

const NEST_SLOTS: Array[Vector2] = [
	Vector2(254, 322), Vector2(254, 542), Vector2(254, 762),
]

const EGG_SLOTS: Array[Vector2] = [
	Vector2(566, 320), Vector2(660, 320), Vector2(754, 320),
	Vector2(566, 442), Vector2(660, 442), Vector2(754, 442),
	Vector2(566, 564), Vector2(660, 564), Vector2(754, 564),
	Vector2(566, 686), Vector2(660, 686), Vector2(754, 686),
]

const NEST_LINE_X := 600.0
const SPAWN_X := 1800.0
# 底图透视下的 6 条纵深地面线：越靠下越近，脚底统一落在这些 y 上
const ENEMY_LANES: Array[float] = [340.0, 425.0, 510.0, 595.0, 680.0, 765.0]
const BATTLE_SCENE_PATH := "res://scenes/battle/BattleScene.tscn"
const TECH_TREE_SCENE_PATH := "res://scenes/tech_tree/TechTreeScene.tscn"

# 鸡舍耐久：每个冲进鸡舍的敌人扣 1 点并自毁，归零立即结算（收益全额）
const NEST_MAX_DURABILITY := 3
# 击杀金羽毛基础值（普通 / 精英 / Boss）
const FEATHER_BY_TIER := {"normal": 1, "elite": 3, "boss": 8}
# 每次掉落的槽位数：第 1 槽固定谷粒，其余空位可被自动磁铁补成谷粒
const DROP_SLOTS := 3
# 结算奖励（v1.2 §2）：清波 +1/窗口（上限 5）、5 窗口全清 +2、Boss 参与 floor(伤害%/10) 上限 8
const WAVE_CLEAR_BONUS := 1
const WAVE_CLEAR_CAP := 5
const ALL_CLEAR_BONUS := 2
const BOSS_PARTICIPATION_MAX := 8
# v1.2 P0-1：流式刷怪下「整波全清」不可达，改为 12s 窗口清空率判定
const WINDOW_SECONDS := 12.0
const WINDOW_CLEAR_RATIO := 0.7
const WINDOW_ALIVE_FALLBACK := 2
# 第 5 波 Boss：巨型哥布林王
const BOSS_WAVE := 5
const BOSS_WARNING_TIME := 2.5
# v1.3 P0-7：Boss 基础 HP 105 → 120（哥布林基础 30 × Boss 体型 3.5 = 105）
# v1.7：120 → 545，把验收口径从「首局承伤 15–35%」改成「首局 Boss TTK ≥5s」
const BOSS_BASE_HP := 545.0
const BOSS_BASE_HP_TIER := 105.0
# 伤害跳字对象池容量：高频战斗下复用，避免 create/free 抖动
const TEXT_POOL_SIZE := 64
# 实体对象池预热容量：覆盖常规局的同屏峰值，局内不再实例化
const POOL_EGGS := 16
const POOL_HEROES := 24
const POOL_ENEMIES := 40
const POOL_LOOT := 40
# 砸蛋点选：蛋的命中半径烘焙在各自的碰撞圆里，查询半径只补一个物理步的余量
const HAMMER_QUERY_RADIUS := 8.0

var battle_active: bool = false
var time_left: float = 60.0
var total_time: float = 60.0
var elapsed: float = 0.0
var kills: int = 0
var run_feathers: float = 0.0
var nest_hp: int = NEST_MAX_DURABILITY
var nest_hp_max: int = NEST_MAX_DURABILITY
var wave: int = 1
var summary: Dictionary = {}
var boss: Variant = null
var boss_defeated: bool = false
# v1.3 P0-10：Boss 被击破的局内秒数（-1 = 未击破），用于直接判定「剩 ≤4s / ≤3s」
var boss_kill_time: float = -1.0
# v1.1 奖励结构：清波计数 / Boss 累计承伤
var wave_clears: int = 0
var boss_damage_dealt: float = 0.0
var boss_max_hp_seen: float = 0.0
# v1.2 P0-4：未击杀去向分开计数（击杀用 kills，越界与局末存活独立统计）
var breached: int = 0
# v1.2 守恒式：spawned = killed + breached + timed_out（Boss 也计入）
var spawned: int = 0
# v1.2 P0-3：窗口计数，窗口切换清零；Boss 不计入窗口（它不属于流式刷怪）
var _win_spawned: int = 0
var _win_cleared: int = 0

var hens: Array = []
var eggs: Array = []
var heroes: Array = []
var enemies: Array = []

var _hud: Variant
var _world: Node2D
var _backdrop: Node2D
var _lighting: Node2D
var _foreground: Node2D
var _atmosphere: Node2D
var _postfx: CanvasLayer
var _camera_time: float = 0.0
var _egg_slot_used: Array[bool] = []
# 蛋槽满时排队待落的蛋（spec + 出壳起点），空出槽位后补位
var _pending_eggs: Array[Dictionary] = []
var _egg_full_notice_cd: float = 0.0
var _spawn_timer: float = 2.2
var _auto_hammer_timer: float = 0.0
var _merge_timer: float = 1.0
var _shake: float = 0.0
var _battle_over: bool = false
var _boss_spawned: bool = false
var _boss_pending: bool = false
var _boss_warning_timer: float = 0.0
var _text_pool: Array = []
var _text_free: Array = []
# 实体对象池（蛋 / 英雄 / 敌人 / 掉落物）
var _pool_egg: EntityPool
var _pool_hero: EntityPool
var _pool_enemy: EntityPool
var _pool_loot: EntityPool
# 砸蛋范围检测：可复用的零分配物理查询器
var _egg_query := CombatQuery.new(64)
var _space: PhysicsDirectSpaceState2D
# 局末批量清场的统计（压测 / 自检可读）
var bulk_clear_count: int = 0
var _hitstop_active: bool = false
var _hitstop_until_ms: int = 0
var _hitstop_base_scale: float = 1.0
# 统一打击框架：特效池 + 局部白闪 + 拖影
var juice: Node2D
# Camera2D trauma 震屏与 punch zoom
var _camera: Camera2D
var _camera_base_zoom: Vector2 = Vector2.ONE
var _trauma: float = 0.0
var _zoom_punch: float = 0.0
var _zoom_punch_rate: float = 1.0
var _camera_time_offset: float = 0.0
# 纯视觉随机源：特效细节不消耗游戏全局 RNG，避免影响战斗结果
var _vfx_rng := RandomNumberGenerator.new()
# 局末结算用的历史最佳（settle_run 会覆盖 best_feathers，必须先记下来）
var _best_before: int = 0


func _ready() -> void:
	_world = $World
	_backdrop = $Backdrop
	_lighting = $Lighting
	_foreground = $Foreground
	_atmosphere = $Atmosphere
	_postfx = $PostFX
	_hud = $UI/BattleHUD
	_camera = $Camera2D
	_vfx_rng.seed = 20261222
	if _camera != null:
		_camera_base_zoom = _camera.zoom
	if _lighting.has_method("set_backdrop"):
		_lighting.set_backdrop(_backdrop)
	_init_juice()
	for i in EGG_SLOTS.size():
		_egg_slot_used.append(false)
	_init_text_pool()
	_init_pools()
	_space = CombatQuery.space_of(self)

	EventBus.egg_hatched.connect(_on_egg_hatched)
	EventBus.hammer_splash_triggered.connect(_on_hammer_splash)
	EventBus.screen_shake_requested.connect(_on_screen_shake)
	AudioManager.set_bgm_mode("calm")

	InventoryManager.start_run()
	var hen_count := _spawn_initial_hens()
	var backdrop: Variant = $Backdrop
	if backdrop.has_method("configure"):
		backdrop.configure(hen_count)

	total_time = MetaProgress.get_battle_duration()
	time_left = total_time
	nest_hp_max = NEST_MAX_DURABILITY
	nest_hp = nest_hp_max
	battle_active = true
	_hud.bind(self)
	_hud._refresh_currency()
	GameSettings.changed.connect(_on_settings_changed)
	_apply_speed()
	EventBus.battle_started.emit()

	if OS.get_cmdline_user_args().has("--autoplay"):
		var pilot: Node = AutopilotScript.new()
		add_child(pilot)


# Juice Kit 挂在 Vfx 下，但特效节点直接加到 Vfx，保持 World/Vfx 的层级与旧接口一致
func _init_juice() -> void:
	var vfx: Node2D = $World/Vfx
	juice = JuiceKitScript.new()
	juice.name = "JuiceKit"
	juice.set_meta("pooled", true)
	vfx.add_child(juice)


func _spawn_initial_hens() -> int:
	var extra := int(MetaProgress.get_stat("extra_nests"))
	var count := clampi(1 + extra, 1, NEST_SLOTS.size())
	for i in count:
		var hen: Variant = HenScene.instantiate()
		hen.position = NEST_SLOTS[i]
		hen.setup(_pick_hen_data(i), self, i)
		$World/Nests.add_child(hen)
		hens.append(hen)
	return count


func _pick_hen_data(index: int) -> HenData:
	if index == 1:
		if MetaProgress.has_stat("gold_hen_unlocked"):
			return HEN_GOLD as HenData
		if MetaProgress.has_stat("fire_hen_unlocked"):
			return HEN_FIRE as HenData
	elif index == 2:
		if MetaProgress.has_stat("gold_hen_unlocked"):
			return HEN_GOLD as HenData
		if MetaProgress.has_stat("fire_hen_unlocked"):
			return HEN_FIRE as HenData
	return HEN_NORMAL as HenData


# --- 实体对象池 ---

# 四个池统一挂在 y-sort 的 Actors 下，蛋 / 英雄 / 敌人 / 掉落物才会按脚底 y 正确互相遮挡
func _init_pools() -> void:
	var actors: Node2D = $World/Actors
	_pool_egg = EntityPool.new(EggScene, actors, POOL_EGGS)
	_pool_hero = EntityPool.new(HeroScene, actors, POOL_HEROES)
	_pool_enemy = EntityPool.new(EnemyScene, actors, POOL_ENEMIES)
	_pool_loot = EntityPool.new(LootScene, actors, POOL_LOOT)


# 压测 / 调试：把池一次性扩到指定容量，确保稳态测量不再触发实例化
func prewarm_pools(eggs: int, heroes: int, enemies: int, loot: int) -> void:
	_pool_egg.prewarm(eggs)
	_pool_hero.prewarm(heroes)
	_pool_enemy.prewarm(enemies)
	_pool_loot.prewarm(loot)


func pool_stats() -> Dictionary:
	return {
		"egg": [_pool_egg.created, _pool_egg.reused, _pool_egg.free_count()],
		"hero": [_pool_hero.created, _pool_hero.reused, _pool_hero.free_count()],
		"enemy": [_pool_enemy.created, _pool_enemy.reused, _pool_enemy.free_count()],
		"loot": [_pool_loot.created, _pool_loot.reused, _pool_loot.free_count()],
	}


# --- 实体归还对象池 ---
# 单位死亡 / 破壳 / 拾取时调回这些接口，用复用代替 queue_free

func release_enemy(enemy: Variant) -> void:
	if enemy == null:
		return
	enemies.erase(enemy)
	if enemy == boss:
		boss = null
	_pool_enemy.release(enemy)


func release_hero(hero: Variant) -> void:
	if hero == null:
		return
	heroes.erase(hero)
	_pool_hero.release(hero)


func release_egg(egg: Variant) -> void:
	if egg == null:
		return
	eggs.erase(egg)
	var idx := int(egg.slot_index)
	if idx >= 0 and idx < _egg_slot_used.size():
		_egg_slot_used[idx] = false
	_pool_egg.release(egg)


func release_loot(orb: Variant) -> void:
	if orb == null:
		return
	_pool_loot.release(orb)


func _process(delta: float) -> void:
	# 顿帧用真实时间恢复，避免被 Engine.time_scale 拖慢
	if _hitstop_active and Time.get_ticks_msec() >= _hitstop_until_ms:
		Engine.time_scale = _hitstop_base_scale
		_hitstop_active = false
	if not battle_active:
		return
	elapsed += delta
	time_left = maxf(0.0, time_left - delta)
	_egg_full_notice_cd = maxf(0.0, _egg_full_notice_cd - delta)

	_update_wave()
	_tick_boss_warning(delta)
	_update_spawning(delta)
	_update_auto_hammer(delta)
	_update_merging(delta)
	InventoryManager.try_auto_craft()

	_update_camera(delta)

	if time_left <= 0.0:
		end_battle("time_up")


# 倍速只作用于战斗过程：结算 / 科技树一律 1x，避免流程被加速
func _apply_speed() -> void:
	if not battle_active:
		Engine.time_scale = 1.0
		return
	var speed := GameSettings.speed_multiplier()
	if _hitstop_active:
		# 顿帧中改倍速：同步顿帧基准，恢复时用新倍速
		_hitstop_base_scale = speed
		return
	Engine.time_scale = speed


func _on_settings_changed() -> void:
	_apply_speed()


# 微视差：镜头呼吸 ±3px + 鼠标偏移 ±8px；震屏由 Camera2D trauma 承担
func _update_camera(delta: float) -> void:
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 26.0)
	_camera_time += delta
	_camera_time_offset += delta
	var breath := Vector2(sin(_camera_time * 1.1), sin(_camera_time * 0.73 + 1.7)) * 3.0
	var center := get_viewport_rect().size * 0.5
	var mouse := Vector2.ZERO
	if center.x > 0.0 and center.y > 0.0:
		mouse = get_viewport().get_mouse_position() - center
		mouse = Vector2(clampf(mouse.x / center.x, -1.0, 1.0), clampf(mouse.y / center.y, -1.0, 1.0)) * 8.0
	var shift := breath + mouse

	# trauma 平方后驱动震屏，避免小事件把镜头抖成泥石流
	_trauma = maxf(0.0, _trauma - delta * 1.7)
	var trauma2 := _trauma * _trauma
	var shake_offset := Vector2(
		sin(_camera_time_offset * 47.0) + sin(_camera_time_offset * 31.0) * 0.6,
		cos(_camera_time_offset * 53.0) + cos(_camera_time_offset * 37.0) * 0.6
	) * trauma2 * 9.0
	if _camera != null:
		_camera.offset = shake_offset
		_camera.rotation = sin(_camera_time_offset * 41.0) * trauma2 * 0.012
		# punch zoom：破壳 / Boss 击破瞬间轻推镜头，随后快速回落
		_zoom_punch = move_toward(_zoom_punch, 0.0, delta * _zoom_punch_rate)
		_camera.zoom = _camera_base_zoom * (1.0 + _zoom_punch)

	# 战斗层只吃呼吸与震屏，保持鼠标点击/拖拽的判定与画面一致
	_world.position = breath * 0.4
	if _backdrop != null:
		_backdrop.position = -mouse * 0.35 - breath * 0.25
	if _foreground != null and _foreground.has_method("apply_camera_shift"):
		_foreground.apply_camera_shift(mouse + breath * 0.5)
	if _lighting != null and _lighting.has_method("apply_camera_shift"):
		_lighting.apply_camera_shift(shift)
	if _atmosphere != null and _atmosphere.has_method("apply_camera_shift"):
		_atmosphere.apply_camera_shift(shift + shake_offset * 0.5)


# 波次按 12 秒推进；第 5 波进入 Boss 预警
func _update_wave() -> void:
	var new_wave := 1 + int(elapsed / WINDOW_SECONDS)
	if new_wave == wave:
		return
	_close_window()
	wave = new_wave
	EventBus.wave_changed.emit(wave)
	if wave >= BOSS_WAVE and not _boss_spawned and not _boss_pending:
		_begin_boss_warning()


# v1.2 P0-1：窗口结算。清空率 C_w ≥ 0.6 × N_w，或窗口末同屏 ≤4，即算守住一波
# 奖励在窗口结束时结算（不是局末），让玩家立刻看到反馈
func _close_window() -> void:
	var cleared := true
	if _win_spawned > 0:
		cleared = float(_win_cleared) >= WINDOW_CLEAR_RATIO * float(_win_spawned)
	cleared = cleared or enemies.size() <= WINDOW_ALIVE_FALLBACK
	if cleared and wave_clears < WAVE_CLEAR_CAP:
		wave_clears += 1
		EventBus.toast_requested.emit(tr("第 %d 波清空 +%d 金羽毛") % [wave_clears, WAVE_CLEAR_BONUS])
	_win_spawned = 0
	_win_cleared = 0


func _begin_boss_warning() -> void:
	_boss_pending = true
	_boss_warning_timer = BOSS_WARNING_TIME
	EventBus.boss_warning_started.emit(BOSS_WARNING_TIME)
	# 预警文案由 HUD 顶部木牌单独承载，不再额外弹 toast，避免文字压住 HUD / 场景
	AudioManager.play_error()
	AudioManager.set_bgm_mode("boss")
	# Boss 段切 dusk：只切参数预设，不替换贴图
	if _lighting != null and _lighting.has_method("transition_to"):
		_lighting.transition_to("dusk", 0.8)
	if _atmosphere != null and _atmosphere.has_method("set_mood"):
		_atmosphere.set_mood("dusk")
	if _postfx != null and _postfx.has_method("transition_to"):
		_postfx.transition_to("dusk", 0.8)


func _tick_boss_warning(delta: float) -> void:
	if not _boss_pending:
		return
	_boss_warning_timer -= delta
	if _boss_warning_timer <= 0.0:
		_boss_pending = false
		_spawn_boss()


func _spawn_boss() -> void:
	if _boss_spawned:
		return
	_boss_spawned = true
	var enemy: Variant = _pool_enemy.acquire()
	enemy.position = Vector2(1520.0, 540.0)
	# v1.3 §5.2：Boss HP = BOSS_BASE_HP × (1 + t/42) × (1 + 0.15×(run−1))
	# v1.7：run 曲线 0.60 → 0.15，避免高局 Boss HP 指数膨胀把 TTK 拉到 20s+
	# hp_mult 显式传 Boss 自己的 run 曲线，不吃 _enemy_hp_mult；BOSS_BASE_HP_TIER = 30×3.5
	enemy.setup("goblin", (1.0 + elapsed / 42.0) * BOSS_BASE_HP / BOSS_BASE_HP_TIER,
		1.0 + elapsed / 70.0, self, "boss", 1.0, _boss_run_mult())
	enemy.set_meta("spawn_wave", wave)
	enemies.append(enemy)
	spawned += 1
	boss = enemy
	boss_max_hp_seen = float(enemy.max_hp)
	EventBus.boss_spawned.emit(enemy)
	EventBus.toast_requested.emit(tr("哥布林王降临！守住鸡舍！"))
	EventBus.screen_shake_requested.emit(12.0)
	spawn_splash(enemy.global_position, 150.0, Color(1.0, 0.38, 0.26, 0.9), true)


func boss_warning_active() -> bool:
	return _boss_pending


func get_boss_warning_progress() -> float:
	if not _boss_pending:
		return 0.0
	return clampf(1.0 - _boss_warning_timer / BOSS_WARNING_TIME, 0.0, 1.0)


func get_boss_warning_time_left() -> float:
	return maxf(0.0, _boss_warning_timer)


func has_boss() -> bool:
	return boss != null and is_instance_valid(boss) and boss.is_alive()


# 英雄索敌时优先集火 Boss（Boss 在场上时）
func get_boss_target() -> Variant:
	if has_boss():
		return boss
	return null


func get_boss_hp_ratio() -> float:
	if not has_boss():
		return 0.0
	return clampf(float(boss.hp) / maxf(1.0, float(boss.max_hp)), 0.0, 1.0)


# --- 难度曲线（v1.2 §5.2，按局数爬升，只作用于杂兵；Boss 走 §5.4 独立曲线） ---

func _run_index() -> int:
	return MetaProgress.total_runs + 1


func _spawn_interval_mult() -> float:
	return maxf(0.70, 1.0 - 0.03 * float(_run_index() - 1))


# v1.2 P0-10：移速是唯一能产生 breached 又不压收入的杠杆
func _enemy_speed_mult() -> float:
	# v1.5：第 8 局（1+0.10×7=1.7）之后固定 1.7×，不再随局数线性抬到 2.90×
	return minf(1.0 + 0.10 * float(_run_index() - 1), 1.70)


func _enemy_hp_mult() -> float:
	# v1.5 A/B 结论：0.11 比 0.06 多 1–3 局被攻破，回到 v1.3 的 0.06（上限 1.60）
	return minf(1.0 + 0.06 * float(_run_index() - 1), 1.60)


func _boss_run_mult() -> float:
	return 1.0 + 0.15 * float(_run_index() - 1)


# v1.5 A/B 结论：同屏 26 优于 30（0.06 下 7/20 vs 10/20），维持 v1.4 的恒定 26
func _max_alive() -> int:
	return 26


# --- 波次 ---

func _update_spawning(delta: float) -> void:
	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return
	var pressure := clampf(elapsed / 55.0, 0.0, 1.0)
	# v1.3 P0-6：同屏满时不重置计时器（旧逻辑会吞掉整批），下一帧直接重试
	if enemies.size() >= _max_alive():
		_spawn_timer = 0.0
		return
	_spawn_timer = lerpf(3.0, 1.2, pressure) * randf_range(0.9, 1.15) * _spawn_interval_mult()
	var count := 1
	if randf() < clampf(elapsed / 50.0, 0.0, 0.7):
		count += 1
	if elapsed > 35.0 and randf() < 0.3:
		count += 1
	for i in count:
		_spawn_enemy(_pick_tier(i == 0))


# 第 1 只可能是精英：20 秒后开始概率刷精英；Boss 由第 5 波预警单独触发
func _pick_tier(is_first: bool) -> String:
	if not is_first:
		return "normal"
	if elapsed >= 20.0 and randf() < 0.16:
		return "elite"
	return "normal"


func _spawn_enemy(tier: String = "normal") -> void:
	var roll := randf()
	var kind := "skeleton"
	if roll > 0.78:
		kind = "runner"
	elif roll > 0.55:
		kind = "goblin"

	var enemy: Variant = _pool_enemy.acquire()
	var lane_y: float = ENEMY_LANES[randi() % ENEMY_LANES.size()] + randf_range(-10.0, 10.0)
	enemy.position = Vector2(SPAWN_X + randf_range(0.0, 110.0), lane_y)
	enemy.setup(kind, 1.0 + elapsed / 42.0, 1.0 + elapsed / 70.0, self, tier,
		_enemy_speed_mult(), _enemy_hp_mult())
	enemy.set_meta("spawn_wave", wave)
	enemies.append(enemy)
	spawned += 1
	_win_spawned += 1
	EventBus.enemy_spawned.emit(enemy)


# --- 蛋 ---

func lay_egg(hen: Variant, spec: Dictionary) -> void:
	var origin: Vector2 = hen.position + Vector2(34, 18)
	var slot := _find_free_egg_slot()
	if slot < 0:
		# 12 格全满：先排队，等砸开蛋空出槽位再落下，避免两颗蛋叠在同一格
		if _pending_eggs.size() >= EGG_SLOTS.size():
			_pending_eggs.pop_front()
		_pending_eggs.append({"spec": spec, "origin": origin})
		_notice_egg_slots_full()
		return
	_place_egg(spec, slot, origin)


func _place_egg(spec: Dictionary, slot: int, origin: Vector2) -> void:
	var egg: Variant = _pool_egg.acquire()
	egg.battle = self
	egg.position = origin
	egg.setup(spec, slot)
	egg.roll_to(_slot_position(slot), 0.45)
	eggs.append(egg)
	_egg_slot_used[slot] = true
	EventBus.egg_laid.emit(egg)


# 没有空槽时返回 -1（旧实现返回 eggs.size() % 12，会拿到已占用槽位）
func _find_free_egg_slot() -> int:
	for i in _egg_slot_used.size():
		if not _egg_slot_used[i]:
			return i
	return -1


# 空出槽位后把排队的蛋补位落下
func _flush_pending_eggs() -> void:
	while not _pending_eggs.is_empty():
		var slot := _find_free_egg_slot()
		if slot < 0:
			return
		var pending: Dictionary = _pending_eggs.pop_front()
		_place_egg(pending["spec"], slot, pending["origin"])


func _notice_egg_slots_full() -> void:
	if _egg_full_notice_cd > 0.0:
		return
	_egg_full_notice_cd = 6.0
	EventBus.toast_requested.emit(tr("蛋槽满了：先砸开几个蛋再说"))


func _slot_position(slot: int) -> Vector2:
	return EGG_SLOTS[clampi(slot, 0, EGG_SLOTS.size() - 1)]


func _refresh_egg_slots() -> void:
	for i in _egg_slot_used.size():
		_egg_slot_used[i] = false
	var kept: Array[Node2D] = []
	for egg in eggs:
		if is_instance_valid(egg) and not egg.is_queued_for_deletion():
			kept.append(egg)
			var idx := int(egg.slot_index)
			if idx >= 0 and idx < _egg_slot_used.size():
				_egg_slot_used[idx] = true
	eggs = kept
	_flush_pending_eggs()


func _on_egg_hatched(spec: Dictionary) -> void:
	var spawn_pos: Vector2 = spec.get("position", Vector2(650, 480))
	var quality := int(spec.get("quality", 0))
	_spawn_heroes_from_egg(spec, spawn_pos)
	spawn_egg_shells(spawn_pos, quality, bool(spec.get("giant", false)))
	# 破壳爆发：统一走 Juice Kit，持续 0.45s（≥12 帧）+ 25ms 顿帧 + 轻推镜头 + 局部白闪
	var hatch_color := Color(1.0, 0.86, 0.45, 0.9) if quality == 0 else Color(1.0, 0.92, 0.6, 0.95)
	juice.play("egg_hatch", spawn_pos, {
		"color": hatch_color, "radius": 128.0 + 24.0 * float(clampi(quality, 0, 2)),
		"intensity": 1.0 + 0.25 * float(quality),
	})
	juice.impact("egg_hatch", self, 1.0 + 0.25 * float(quality))
	spawn_splash(spawn_pos, 52.0 + quality * 18.0, hatch_color, quality >= 1)
	_refresh_egg_slots()


func _spawn_heroes_from_egg(spec: Dictionary, spawn_pos: Vector2) -> void:
	var unit_kind := String(spec.get("unit_kind", "knight"))
	var unit := _unit_data_for(unit_kind)
	var star := clampi(int(spec.get("star", 1)), 1, 3)
	if randf() < MetaProgress.get_stat("lucky_gold_chance") and star < 3:
		star += 1
		spawn_floating_text(spawn_pos + Vector2(0, -70), tr("幸运+1星"), Color(1.0, 0.9, 0.5), 20)

	var count := 2 if bool(spec.get("double_yolk", false)) else 1
	for i in count:
		var hero: Variant = _pool_hero.acquire()
		var offset := Vector2(-28.0 + float(i) * 56.0, (float(i) - (float(count) - 1.0) * 0.5) * 52.0)
		hero.position = spawn_pos + offset
		hero.setup(unit, star, spec, self)
		heroes.append(hero)
		EventBus.hero_spawned.emit(hero)


func _unit_data_for(kind: String) -> UnitData:
	match kind:
		"archer":
			return UNIT_ARCHER as UnitData
		"mage":
			return UNIT_MAGE as UnitData
		_:
			return UNIT_KNIGHT as UnitData


# --- 砸蛋输入 ---

func _unhandled_input(event: InputEvent) -> void:
	if not battle_active:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		try_hammer(get_global_mouse_position())


func try_hammer(world_pos: Vector2) -> bool:
	var target: Variant = null
	var best := INF
	# 物理宽相位只返回点选附近的蛋（命中半径烘焙在各自碰撞圆里），
	# 再用实时坐标精确判定一次，结果与旧的 12 格线性遍历一致
	if _space == null:
		_space = CombatQuery.space_of(self)
	var count := _egg_query.query_circle(_space, world_pos, HAMMER_QUERY_RADIUS, CombatQuery.LAYER_EGG)
	for i in count:
		var egg: Variant = _egg_query.collider(i)
		if egg == null or not is_instance_valid(egg):
			continue
		var d: float = egg.global_position.distance_to(world_pos)
		if d <= egg.hit_radius and d < best:
			best = d
			target = egg

	spawn_hammer_vfx(world_pos)
	if target == null:
		return false
	var damage := maxi(1, int(MetaProgress.get_stat("hammer_damage")))
	target.take_hammer_hit(damage)
	EventBus.hammer_hit.emit(target, damage)
	return true


func _on_hammer_splash(source: Node, position: Vector2, radius: float) -> void:
	spawn_splash(position, radius, Color(1.0, 0.82, 0.4, 0.85))
	if _space == null:
		_space = CombatQuery.space_of(self)
	var count := _egg_query.query_circle(_space, position, radius + CombatQuery.QUERY_MARGIN,
		CombatQuery.LAYER_EGG)
	for i in count:
		var egg: Variant = _egg_query.collider(i)
		if egg == null or egg == source or not is_instance_valid(egg):
			continue
		if egg.global_position.distance_to(position) <= radius:
			egg.take_hammer_hit(1, true)
	juice.impact("hammer_splash", self)


func _update_auto_hammer(delta: float) -> void:
	var interval := MetaProgress.get_stat("auto_hammer_interval")
	if interval <= 0.0:
		return
	_auto_hammer_timer -= delta
	if _auto_hammer_timer > 0.0:
		return
	_auto_hammer_timer = interval
	if eggs.is_empty():
		return
	_refresh_egg_slots()
	if eggs.is_empty():
		return
	var egg: Variant = eggs[randi() % eggs.size()]
	if is_instance_valid(egg):
		egg.take_hammer_hit(1)
		spawn_hammer_vfx(egg.global_position)


# --- 战斗数值 ---

func get_enemies() -> Array:
	return enemies


func get_heroes() -> Array:
	return heroes


func get_hens() -> Array:
	return hens


func damage_enemy(enemy: Variant, amount: float, show_number: bool = true) -> void:
	if not is_instance_valid(enemy):
		return
	# Boss 参与奖按累计承伤计算，需在扣血前记录
	if enemy == boss:
		boss_damage_dealt += amount
	enemy.take_damage(amount)
	if enemy == boss and juice != null and _vfx_rng.randf() < 0.3:
		juice.play("boss_hit", enemy.global_position + Vector2(_vfx_rng.randf_range(-40, 40), _vfx_rng.randf_range(-70, 20)))
	if is_instance_valid(enemy) and enemy.tier == "boss" and enemy.is_alive() and _vfx_rng.randf() < 0.18:
		spawn_unit_trail(enemy)
	if show_number:
		spawn_floating_text(enemy.global_position + Vector2(randf_range(-12, 12), -44),
			str(int(round(amount))), Color(1.0, 0.92, 0.6), 24)


func damage_hero(hero: Variant, amount: float) -> void:
	if not is_instance_valid(hero):
		return
	hero.take_damage(amount)
	spawn_floating_text(hero.global_position + Vector2(randf_range(-10, 10), -38),
		"-%d" % int(round(amount)), Color(1.0, 0.5, 0.45), 20)


func on_enemy_breached(enemy: Variant) -> void:
	if not battle_active:
		return
	var breach_y: float = enemy.global_position.y if is_instance_valid(enemy) else 540.0
	enemies.erase(enemy)
	breached += 1
	_win_cleared += 1
	if enemy == boss:
		boss = null
		EventBus.toast_requested.emit(tr("哥布林王冲破了防线！"))
	nest_hp = maxi(0, nest_hp - 1)
	EventBus.nest_damaged.emit(float(nest_hp), float(nest_hp_max))
	EventBus.screen_shake_requested.emit(10.0)
	spawn_splash(Vector2(NEST_LINE_X, breach_y), 110.0, Color(1.0, 0.42, 0.32, 0.9), true)
	spawn_floating_text(Vector2(NEST_LINE_X + 90.0, breach_y - 70.0),
		tr("鸡舍 -1 耐久"), Color(1.0, 0.48, 0.38), 28)
	AudioManager.play_error()
	if nest_hp <= 0:
		# 归零当帧结算，本局收益全额保留
		end_battle("nest_broken")
	else:
		EventBus.toast_requested.emit(tr("怪物冲进鸡舍！耐久 %d / %d") % [nest_hp, nest_hp_max])


func on_hero_died(hero: Variant) -> void:
	heroes.erase(hero)


func on_enemy_died(enemy: Variant, kind: String, position: Vector2) -> void:
	var tier := String(enemy.tier) if is_instance_valid(enemy) else "normal"
	enemies.erase(enemy)
	kills += 1
	_win_cleared += 1
	# 击杀收益：基础 1 / 3 / 8，再乘黄金掠夺倍率（材料折算不参与）
	var base := float(FEATHER_BY_TIER.get(tier, 1))
	run_feathers += base * MetaProgress.get_feather_multiplier()
	if tier == "boss":
		if enemy == boss:
			boss = null
		_on_boss_defeated(position)
	else:
		var fx_id := "elite_death" if tier == "elite" else "enemy_death"
		juice.play(fx_id, position, {"intensity": 1.0 if tier == "elite" else 0.8})
		juice.impact(fx_id, self)
	if tier != "normal":
		spawn_floating_text(position + Vector2(0, -60), tr("+%d 金羽毛") % roundi(base * MetaProgress.get_feather_multiplier()),
			Color(1.0, 0.88, 0.45), 24)
	_spawn_loot(kind, position)


func _on_boss_defeated(position: Vector2) -> void:
	boss_defeated = true
	boss_kill_time = elapsed
	EventBus.boss_defeated.emit()
	EventBus.toast_requested.emit(tr("第 5 波 BOSS 击破！鸡舍守住了！"))
	# Boss 击破爆发：0.7s（≥12 帧）+ 160ms 顿帧 + 强震屏 + punch zoom + 230px 局部白闪
	juice.play("boss_death", position)
	juice.impact("boss_death", self)
	# 过关烟花：多圈金色波纹错落炸开
	for i in 6:
		var offset := Vector2(randf_range(-220.0, 220.0), randf_range(-120.0, 80.0))
		spawn_splash(position + offset, 130.0 + float(i) * 26.0,
			Color(1.0, 0.82, 0.35, 0.95), i % 2 == 0)
	spawn_floating_text(position + Vector2(0, -120), tr("BOSS 击破！"), Color(1.0, 0.9, 0.5), 44)
	AudioManager.play_merge()
	AudioManager.set_bgm_mode("calm")
	if _lighting != null and _lighting.has_method("transition_to"):
		_lighting.transition_to("daylight", 1.2)
	if _atmosphere != null and _atmosphere.has_method("set_mood"):
		_atmosphere.set_mood("daylight")
	if _postfx != null and _postfx.has_method("transition_to"):
		_postfx.transition_to("daylight", 1.2)


func _spawn_loot(kind: String, position: Vector2) -> void:
	var magnet_level := int(MetaProgress.get_stat("magnet_level"))
	var drops := _roll_drops(kind)
	for drop in drops:
		var orb: Variant = _pool_loot.acquire()
		orb.position = position + Vector2(randf_range(-24, 24), randf_range(-18, 18))
		var material_id := String(drop.get("material", "grain"))
		var target: Vector2 = _hud.get_loot_target(material_id)
		orb.setup(material_id, target, magnet_level, self)


func _roll_drops(kind: String) -> Array[Dictionary]:
	var drops: Array[Dictionary] = []
	# 槽 1：谷粒（丰收掉落科技可能多 1 份）
	var grain_count := 1
	if randf() < MetaProgress.get_stat("grain_drop_mult"):
		grain_count += 1
	drops.append({"material": "grain", "amount": grain_count})

	# 槽 2~3：元素掉落；默认 8% 概率（v1.2 P0-4，掐断首局正反馈环），解锁科技后提升到 58%
	var element_unlocked := MetaProgress.has_stat("element_drops_unlocked")
	var element_chance := 0.58 if element_unlocked else 0.08
	var convert_chance := _magnet_convert_chance()
	for i in DROP_SLOTS - 1:
		if randf() < element_chance:
			drops.append({"material": _element_for(kind), "amount": 1})
			continue
		if randf() < convert_chance:
			drops.append({"material": "grain", "amount": 1})
	return drops


func _element_for(kind: String) -> String:
	match kind:
		"skeleton":
			return "iron"
		"runner":
			return "spark"
		_:
			return "ember"


# 自动磁铁 Lv1 = 50%，Lv2 = 100%
func _magnet_convert_chance() -> float:
	var level := int(MetaProgress.get_stat("magnet_level"))
	if level <= 0:
		return 0.0
	if level == 1:
		return 0.5
	return 1.0


# --- 3 合 1 升星 ---

func _update_merging(delta: float) -> void:
	if not MetaProgress.has_stat("merge_unlocked"):
		return
	_merge_timer -= delta
	if _merge_timer > 0.0:
		return
	_merge_timer = 0.7

	var buckets: Dictionary = {}
	for hero in heroes:
		if not is_instance_valid(hero) or not hero.is_alive() or hero.star >= 3:
			continue
		var key: String = hero.merge_key()
		if not buckets.has(key):
			buckets[key] = []
		buckets[key].append(hero)

	for key in buckets.keys():
		var group: Array = buckets[key]
		if group.size() < 3:
			continue
		var keeper: Variant = group[0]
		for i in range(1, 3):
			var consumed: Variant = group[i]
			release_hero(consumed)
		keeper.upgrade_star()
		spawn_splash(keeper.global_position, 74.0, Color(1.0, 0.88, 0.45, 0.95), true)
		spawn_merge_beam(keeper.global_position, keeper.star)
		AudioManager.play_merge()
		EventBus.hero_merged.emit(keeper)
		EventBus.toast_requested.emit(tr("三合一升星！英雄提升到 %d 星") % keeper.star)
		return


# --- 投喂接口（HUD 拖拽调用） ---

func hen_at(world_pos: Vector2):
	var best: Variant = null
	var best_dist := 140.0
	for hen in hens:
		if not is_instance_valid(hen):
			continue
		var d: float = hen.global_position.distance_to(world_pos)
		if d < best_dist:
			best_dist = d
			best = hen
	return best


func drop_material_on_hen(material_id: String, world_pos: Vector2) -> bool:
	var hen: Variant = hen_at(world_pos)
	if hen == null:
		EventBus.toast_requested.emit(tr("要把材料拖到左侧母鸡身上才能投喂"))
		return false
	if InventoryManager.get_material(material_id) <= 0:
		EventBus.toast_requested.emit(tr("没有%s了") % InventoryManager.material_name(material_id))
		return false
	var fed: bool = hen.feed_material(material_id)
	if fed:
		juice.play("feed", hen.global_position + Vector2(0, -20))
	return fed


func drop_feed_on_hen(feed_index: int, world_pos: Vector2) -> bool:
	var hen: Variant = hen_at(world_pos)
	if hen == null:
		EventBus.toast_requested.emit(tr("要把饲料拖到左侧母鸡身上才能投喂"))
		return false
	var feed := InventoryManager.take_feed(feed_index)
	if feed.is_empty():
		return false
	hen.feed_special(feed)
	juice.play("feed", hen.global_position + Vector2(0, -20))
	EventBus.feed_consumed.emit(feed)
	return true


# --- 特效 / 反馈 ---

func spawn_splash(position: Vector2, radius: float, color: Color, filled: bool = false) -> void:
	juice.play("hammer_splash", position, {"radius": radius, "color": color, "filled": filled})


func spawn_hit_spark(position: Vector2, color: Color) -> void:
	juice.play("hit_spark", position + Vector2(randf_range(-8, 8), randf_range(-8, 8)),
		{"color": Color(color.r, color.g, color.b, 0.85)})


# K4 死亡补帧：一次性播放各单位 death 动画，播完淡出回收；不改变实体回收时序
func spawn_death_anim(world_pos: Vector2, group: String, ident: String, tier: String,
		sprite_scale: float, sprite_offset: Vector2) -> void:
	var frames := ArtLibrary.death_frames(group, ident, tier)
	if frames == null or not frames.has_animation("death"):
		return
	var anim := AnimatedSprite2D.new()
	anim.sprite_frames = frames
	anim.centered = true
	anim.position = world_pos
	anim.scale = Vector2(sprite_scale, sprite_scale)
	anim.offset = sprite_offset
	anim.z_index = 3
	anim.light_mask = 1
	anim.material = ArtLibrary.make_character_material()
	$World/Vfx.add_child(anim)
	anim.play("death")
	anim.animation_finished.connect(func() -> void:
		if not is_instance_valid(anim):
			return
		var tween := create_tween()
		tween.tween_property(anim, "modulate:a", 0.0, 0.25)
		tween.tween_callback(anim.queue_free)
	)


func spawn_hammer_vfx(position: Vector2) -> void:
	juice.play("hammer_impact", position, {"dir": Vector2(0, 1)})
	juice.impact("hammer_impact", self)


func spawn_egg_shells(position: Vector2, quality: int, giant: bool) -> void:
	var shell_colors := [Color(0.973, 0.949, 0.878), Color(0.976, 0.808, 0.353), Color(0.792, 0.647, 0.965)]
	juice.play("egg_shell", position, {
		"color": shell_colors[clampi(quality, 0, 2)], "radius": 150.0 if giant else 110.0,
		"duration": 0.78 if giant else 0.72, "count": 18 if giant else 14,
	})


func spawn_merge_beam(position: Vector2, star: int) -> void:
	juice.play("merge", position, {"radius": 400.0 + 70.0 * float(star)})
	juice.impact("merge", self)


# 单位拖影：复制当前动画帧的半透明残影，强化冲锋与受击的方向感
func spawn_unit_trail(unit: Variant) -> void:
	if unit == null or not is_instance_valid(unit) or juice == null:
		return
	var now := Time.get_ticks_msec()
	if now - int(unit.get_meta("last_trail_ms", 0)) < 120:
		return
	unit.set_meta("last_trail_ms", now)
	var sprite: Variant = unit._sprite
	if sprite == null or sprite.sprite_frames == null:
		return
	var texture: Texture2D = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if texture == null:
		return
	juice.trail(unit.global_position + sprite.position, texture, sprite.scale, sprite.flip_h,
		sprite.rotation, sprite.offset, Color(1.0, 0.92, 0.72, 1.0))


# 伤害跳字对象池：预分配后循环复用
func _init_text_pool() -> void:
	for i in TEXT_POOL_SIZE:
		var label: Variant = FloatingTextScene.instantiate()
		label.pool = self
		label.active = false
		label.visible = false
		label.set_process(false)
		$World/Vfx.add_child(label)
		_text_pool.append(label)
		_text_free.append(label)


func release_floating_text(label: Variant) -> void:
	label.active = false
	label.visible = false
	label.set_process(false)
	if not _text_free.has(label):
		_text_free.append(label)


func spawn_floating_text(position: Vector2, text: String, color: Color, size: int = 24) -> void:
	if _text_pool.is_empty():
		return
	var label: Variant
	if _text_free.is_empty():
		# 池已满：复用最早的一个，优先保证不产生新节点
		label = _text_pool[randi() % _text_pool.size()]
	else:
		label = _text_free.pop_back()
	label.position = position
	label.setup(text, color, _adaptive_font_size(text, size), 0.75)


# 自适应字号：数字越大字号越大，同时保证不超出气泡宽度
func _adaptive_font_size(text: String, base_size: int) -> int:
	var size := base_size
	var numeric := text.strip_edges().lstrip("+-")
	if numeric.is_valid_int():
		size += clampi((numeric.length() - 2) * 3, 0, 18)
	else:
		size -= clampi((text.length() - 6) * 1, 0, 6)
	size = clampi(size, 16, 60)
	var width := UiKit.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	while width > 220.0 and size > 16:
		size -= 2
		width = UiKit.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	return size


# 顿帧：用真实时间恢复，避免影响自动演示倍速；Boss 击破可覆盖更长的顿帧
func trigger_hitstop(duration: float = 0.025, slow_scale: float = 0.05) -> void:
	var until := Time.get_ticks_msec() + int(maxf(0.005, duration) * 1000.0)
	if _hitstop_active:
		if until > _hitstop_until_ms:
			_hitstop_until_ms = until
			Engine.time_scale = minf(Engine.time_scale, _hitstop_base_scale * slow_scale)
		return
	_hitstop_active = true
	_hitstop_base_scale = Engine.time_scale
	_hitstop_until_ms = until
	Engine.time_scale = _hitstop_base_scale * slow_scale


func punch_zoom(strength: float, duration: float = 0.2) -> void:
	var amount := clampf(strength, 0.0, 0.2)
	_zoom_punch = maxf(_zoom_punch, amount)
	_zoom_punch_rate = amount / maxf(0.05, duration)


func _release_hitstop() -> void:
	if _hitstop_active:
		Engine.time_scale = _hitstop_base_scale
		_hitstop_active = false


func _on_screen_shake(strength: float) -> void:
	_shake = maxf(_shake, strength)
	_trauma = clampf(_trauma + strength * 0.06, 0.0, 1.0)


# --- 结算 / 场景切换 ---

func end_battle(reason: String) -> void:
	if _battle_over:
		return
	_battle_over = true
	battle_active = false
	_best_before = MetaProgress.best_feathers
	_release_hitstop()
	# 结算面板固定 1x 播放，倍速只在战斗内生效
	Engine.time_scale = 1.0
	AudioManager.set_bgm_mode("silent")
	_boss_pending = false
	_boss_warning_timer = 0.0
	var boss_hp_left := 0.0
	var boss_hp_total := 0.0
	# P0-4：局末仍存活的敌人（第三种去向），与击杀 / 越界分开统计
	var timed_out := enemies.size()
	var boss_alive := 1 if has_boss() else 0
	if has_boss():
		boss_hp_left = float(boss.hp)
		boss_hp_total = float(boss.max_hp)
	boss = null
	_shake = 0.0
	_trauma = 0.0
	_zoom_punch = 0.0
	_world.position = Vector2.ZERO
	if _camera != null:
		_camera.offset = Vector2.ZERO
		_camera.rotation = 0.0
		_camera.zoom = _camera_base_zoom
	if _backdrop != null:
		_backdrop.position = Vector2.ZERO
	if _foreground != null and _foreground.has_method("apply_camera_shift"):
		_foreground.apply_camera_shift(Vector2.ZERO)
	if _lighting != null and _lighting.has_method("transition_to"):
		_lighting.transition_to("daylight", 0.6)
	if _atmosphere != null and _atmosphere.has_method("set_mood"):
		_atmosphere.set_mood("daylight")
	if _postfx != null and _postfx.has_method("transition_to"):
		_postfx.transition_to("daylight", 0.6)
	if juice != null:
		juice.clear_all()
	_world.process_mode = Node.PROCESS_MODE_DISABLED

	var leftover := InventoryManager.total_materials()
	var materials := {}
	for material_id in InventoryManager.MATERIAL_ORDER:
		materials[material_id] = InventoryManager.get_material(material_id)
	# 击杀羽毛（已乘黄金掠夺倍率，取整）+ 材料折算（1 材料 = 1 羽毛，不吃倍率）
	var kill_feathers := int(round(run_feathers))

	# v1.2 奖励结构：窗口结束时结算清波（局末补结当前窗口）
	_close_window()
	var all_clear := wave_clears >= WAVE_CLEAR_CAP
	var wave_bonus := mini(wave_clears, WAVE_CLEAR_CAP) * WAVE_CLEAR_BONUS
	var all_clear_bonus := ALL_CLEAR_BONUS if all_clear else 0
	if all_clear:
		EventBus.toast_requested.emit(tr("5 波全清 +%d 金羽毛") % ALL_CLEAR_BONUS)
	var boss_participation := 0
	if boss_defeated:
		boss_participation = BOSS_PARTICIPATION_MAX
	elif boss_max_hp_seen > 0.0:
		var pct := clampf(boss_damage_dealt / boss_max_hp_seen * 100.0, 0.0, 100.0)
		boss_participation = clampi(int(floor(pct / 10.0)), 0, BOSS_PARTICIPATION_MAX)
	var total_feathers := kill_feathers + leftover + wave_bonus + all_clear_bonus + boss_participation

	# v1.3 §6：timed_out 保持含 Boss（守恒不变），另补小怪口径与 Boss 归因字段
	var timed_out_minion := maxi(0, timed_out - boss_alive)
	var boss_hp_left_pct := 0.0
	if boss_hp_total > 0.0:
		boss_hp_left_pct = clampf(boss_hp_left / boss_hp_total * 100.0, 0.0, 100.0)

	summary = {
		"reason": reason,
		"kills": kills,
		"killed": kills,
		"breached": breached,
		"timed_out": timed_out,
		"timed_out_minion": timed_out_minion,
		"boss_alive": boss_alive,
		"boss_kill_time": boss_kill_time,
		"boss_hp_left_pct": boss_hp_left_pct,
		"spawned": spawned,
		"run_index": _run_index(),
		"spawn_interval_mult": _spawn_interval_mult(),
		"enemy_hp_mult": _enemy_hp_mult(),
		"enemy_speed_mult": _enemy_speed_mult(),
		"boss_run_mult": _boss_run_mult(),
		"run_feathers": kill_feathers,
		"leftover": leftover,
		"feathers": total_feathers,
		"wave_clears": wave_clears,
		"wave_bonus": wave_bonus,
		"all_clear": all_clear,
		"all_clear_bonus": all_clear_bonus,
		"boss_participation": boss_participation,
		"materials": materials,
		"nest_hp": nest_hp,
		"nest_hp_max": nest_hp_max,
		"time_used": elapsed,
		"boss_defeated": boss_defeated,
		"boss_hp_left": boss_hp_left,
		"boss_hp_total": boss_hp_total,
		# 结算面板用：settle_run 会覆盖 best_feathers，这里先带出「本局之前」的历史最佳
		"best_before": _best_before,
		"new_record": total_feathers > _best_before,
		"best_feathers": maxi(_best_before, total_feathers),
	}
	MetaProgress.settle_run(total_feathers, kills)
	EventBus.battle_ended.emit(summary)
	_hud.show_settlement(summary)
	_bulk_clear_world()


# 局末清场：一次遍历把存活单位全部归还对象池（不逐帧 queue_free），
# 场上残余的瞬时特效在这里 gather 成一个批次，交给 4.8 的延迟释放机制
# 在帧末统一 flush，避免边打边删造成的节点抖动。
func _bulk_clear_world() -> void:
	bulk_clear_count = 0
	bulk_clear_count += _pool_enemy.release_all()
	bulk_clear_count += _pool_hero.release_all()
	bulk_clear_count += _pool_egg.release_all()
	bulk_clear_count += _pool_loot.release_all()
	enemies.clear()
	heroes.clear()
	eggs.clear()
	boss = null
	for i in _egg_slot_used.size():
		_egg_slot_used[i] = false
	var batch := 0
	for child in $World/Vfx.get_children():
		if child.get_meta("pooled", false):
			continue
		child.queue_free()
		batch += 1
	bulk_clear_count += batch


func go_to_tech_tree() -> void:
	get_tree().change_scene_to_file(TECH_TREE_SCENE_PATH)


func restart_battle() -> void:
	get_tree().change_scene_to_file(BATTLE_SCENE_PATH)


func _exit_tree() -> void:
	_release_hitstop()
	# 离场（进科技树 / 重开）恢复 1x，倍速不泄漏到下一场景
	Engine.time_scale = 1.0
	if GameSettings.changed.is_connected(_on_settings_changed):
		GameSettings.changed.disconnect(_on_settings_changed)
