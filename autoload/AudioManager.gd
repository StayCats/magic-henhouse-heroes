extends Node
# 音频层：三组音效池 + 8 条总线 + 三层程序化 BGM（Boss 段切换 / 结算静默）
# 全部音频由代码合成，占位即可听出「咔→咔→砰」的升调与 Boss 段推力

const MIX_RATE := 22050
const GROUP_SIZE := 6
const SFX_VOLUME_DB := -6.0
const BGM_LOOP_SECONDS := 8.0

# 8 条总线：Master + 3 组音效 + 3 层 BGM + 1 条环境层
const BUS_LAYOUT: Array[String] = [
	"Master", "SFX_Combat", "SFX_UI", "SFX_World",
	"BGM_Bed", "BGM_Melody", "BGM_Boss", "BGM_Air",
]

# 音效分组：combat 打斗 / ui 界面 / world 鸡舍与掉落
const SFX_GROUP := {
	"crack_1": "combat", "crack_2": "combat", "crack_3": "combat",
	"hit": "combat", "merge": "combat",
	"click": "ui", "tech": "ui", "craft": "ui", "error": "ui",
	"hatch": "world", "coin": "world", "feed": "world", "lay": "world",
}

const BGM_BUS := ["BGM_Bed", "BGM_Melody", "BGM_Boss"]
const SFX_GROUP_BUS := {"combat": "SFX_Combat", "ui": "SFX_UI", "world": "SFX_World"}
const BGM_BASE_DB := [-15.0, -19.0, -12.0]
# 三层 BGM 在三种模式下的目标音量
const BGM_MIX := {
	"calm": [-15.0, -19.0, -60.0],
	"boss": [-26.0, -27.0, -11.0],
	"silent": [-60.0, -60.0, -60.0],
}

var muted: bool = false
# 砸蛋连击：连续命中越高，音高越亮
var combo_step: int = 0
var current_bgm_mode: String = "calm"

var _group_players: Dictionary = {}
var _group_next: Dictionary = {}
var _bgm_players: Array[AudioStreamPlayer] = []
var _bgm_tweens: Array = []
var _cache: Dictionary = {}
var _combo_timer: float = 0.0
var _headless: bool = false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_headless = DisplayServer.get_name() == "headless" or AudioServer.get_driver_name().to_lower() == "dummy"
	_rng.randomize()
	_setup_buses()
	_build_sfx_pools()
	_build_cache()
	_build_bgm()
	if not _headless:
		set_bgm_mode("calm")


func _setup_buses() -> void:
	# 固定 8 条总线：多出来的（例如别处临时加的调试总线）先移除
	while AudioServer.bus_count > BUS_LAYOUT.size():
		AudioServer.remove_bus(AudioServer.bus_count - 1)
	while AudioServer.bus_count < BUS_LAYOUT.size():
		AudioServer.add_bus(AudioServer.bus_count)
	for i in BUS_LAYOUT.size():
		if i == 0:
			continue
		AudioServer.set_bus_name(i, BUS_LAYOUT[i])
		AudioServer.set_bus_send(i, "Master")
		AudioServer.set_bus_mute(i, false)


func _build_sfx_pools() -> void:
	for group in ["combat", "ui", "world"]:
		var players: Array[AudioStreamPlayer] = []
		for i in GROUP_SIZE:
			var player := AudioStreamPlayer.new()
			player.bus = String(SFX_GROUP_BUS[group])
			player.volume_db = SFX_VOLUME_DB
			add_child(player)
			players.append(player)
		_group_players[group] = players
		_group_next[group] = 0


func _build_cache() -> void:
	# 砸蛋三段：音高递增，第三下是爆壳
	_cache["crack_1"] = _make_tone(360.0, 300.0, 0.09, "square", 0.32)
	_cache["crack_2"] = _make_tone(470.0, 400.0, 0.09, "square", 0.34)
	_cache["crack_3"] = _make_tone(640.0, 520.0, 0.12, "square", 0.36)
	_cache["hatch"] = _make_tone(520.0, 1180.0, 0.22, "sine", 0.42)
	_cache["coin"] = _make_tone(980.0, 1460.0, 0.12, "sine", 0.3)
	_cache["craft"] = _make_tone(300.0, 900.0, 0.24, "triangle", 0.3)
	_cache["tech"] = _make_tone(700.0, 1400.0, 0.35, "sine", 0.36)
	_cache["error"] = _make_tone(200.0, 120.0, 0.18, "saw", 0.28)
	_cache["feed"] = _make_tone(420.0, 620.0, 0.14, "sine", 0.3)
	_cache["lay"] = _make_tone(280.0, 380.0, 0.16, "triangle", 0.26)
	_cache["click"] = _make_tone(560.0, 520.0, 0.05, "square", 0.18)
	_cache["hit"] = _make_tone(180.0, 90.0, 0.07, "saw", 0.2)
	_cache["merge"] = _make_tone(440.0, 1320.0, 0.4, "sine", 0.4)


# 生成一段带包络的单音；frequency 由 start 线性滑到 end
func _make_tone(freq_start: float, freq_end: float, duration: float, wave: String, volume: float) -> AudioStreamWAV:
	var sample_count := int(MIX_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)
	var phase := 0.0
	var attack := 0.005
	for i in sample_count:
		var t := float(i) / float(MIX_RATE)
		var progress := float(i) / float(max(1, sample_count - 1))
		var freq := lerpf(freq_start, freq_end, progress)
		phase += TAU * freq / float(MIX_RATE)
		var value := 0.0
		match wave:
			"sine":
				value = sin(phase)
			"square":
				value = 1.0 if sin(phase) >= 0.0 else -1.0
			"triangle":
				value = asin(sin(phase)) * 2.0 / PI
			"saw":
				value = fmod(phase / TAU, 1.0) * 2.0 - 1.0
		var env := clampf(t / attack, 0.0, 1.0) * pow(1.0 - progress, 1.6)
		var sample := int(clampf(value * env * volume, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = bytes
	return stream


# --- 三层 BGM ---

func _build_bgm() -> void:
	for i in 3:
		var player := AudioStreamPlayer.new()
		player.name = "Bgm%s" % BGM_BUS[i]
		player.bus = BGM_BUS[i]
		player.volume_db = -60.0
		add_child(player)
		if not _headless:
			player.stream = _make_bgm_loop(BGM_BUS[i])
		_bgm_players.append(player)


# 三层循环：低频铺底 / 五声音阶拨弦 / Boss 推进段
func _make_bgm_loop(kind: String) -> AudioStreamWAV:
	var sample_count := int(MIX_RATE * BGM_LOOP_SECONDS)
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261222
	var melody := [523.25, 659.25, 783.99, 880.0, 783.99, 659.25, 587.33, 523.25,
		659.25, 783.99, 1046.5, 880.0, 783.99, 659.25, 587.33, 523.25]
	var boss_roots := [110.0, 110.0, 146.83, 110.0, 164.81, 146.83, 110.0, 123.47]
	for i in sample_count:
		var t := float(i) / float(MIX_RATE)
		var v := 0.0
		match kind:
			"BGM_Bed":
				var beat := fmod(t, 2.0)
				var pulse := exp(-beat * 2.2)
				v = sin(TAU * 55.0 * t) * 0.20 + sin(TAU * 82.5 * t) * 0.10
				v *= 0.55 + 0.45 * pulse
				v += sin(TAU * 110.0 * t) * 0.04
			"BGM_Melody":
				var step := int(floor(t / 0.5)) % melody.size()
				var local := fmod(t, 0.5)
				var env := minf(local / 0.012, 1.0) * exp(-local * 4.2)
				v = (sin(TAU * float(melody[step]) * t) * 0.16
					+ sin(TAU * float(melody[step]) * 2.0 * t) * 0.04) * env
				if step == 3 or step == 7 or step == 11:
					v *= 0.45
			"BGM_Boss":
				var step8 := int(floor(t / 0.25)) % boss_roots.size()
				var local8 := fmod(t, 0.25)
				var env8 := minf(local8 / 0.008, 1.0) * exp(-local8 * 5.5)
				var phase := sin(TAU * float(boss_roots[step8]) * t)
				v = (1.0 if phase >= 0.0 else -1.0) * 0.14 * env8
				v += sin(TAU * 55.0 * t) * 0.07
				if fmod(t, 1.0) < 0.045:
					v += rng.randf_range(-0.07, 0.07)
		var sample := int(clampf(v, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = bytes
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = sample_count
	return stream


func set_bgm_mode(mode: String) -> void:
	if not BGM_MIX.has(mode):
		return
	current_bgm_mode = mode
	if _headless:
		return
	var target: Array = BGM_MIX[mode]
	for i in _bgm_players.size():
		var player := _bgm_players[i]
		if player.stream == null:
			continue
		if not player.playing:
			player.volume_db = -60.0
			player.play()
		if i < _bgm_tweens.size() and _bgm_tweens[i] != null and _bgm_tweens[i].is_valid():
			_bgm_tweens[i].kill()
		var tween := create_tween()
		tween.tween_property(player, "volume_db", float(target[i]), 0.9).set_trans(Tween.TRANS_QUAD)
		if _bgm_tweens.size() <= i:
			_bgm_tweens.append(tween)
		else:
			_bgm_tweens[i] = tween


func bgm_layer_count() -> int:
	return _bgm_players.size()


func sfx_group_count() -> int:
	return _group_players.size()


func bus_count() -> int:
	return AudioServer.bus_count


func group_stats() -> Dictionary:
	var stats := {}
	for group in _group_players.keys():
		stats[group] = (_group_players[group] as Array).size()
	return stats


func _play(key: String, pitch: float = 1.0) -> void:
	if muted or _headless or not _cache.has(key):
		return
	var group := String(SFX_GROUP.get(key, "combat"))
	var players: Array = _group_players.get(group, [])
	if players.is_empty():
		return
	var index := int(_group_next.get(group, 0)) % players.size()
	_group_next[group] = (index + 1) % players.size()
	var player: AudioStreamPlayer = players[index]
	player.stream = _cache[key]
	player.pitch_scale = pitch
	player.play()


# 砸蛋音效：hit_index 越大音高越高（1.0 → 1.25 → 1.5），
# 并且 0.9 秒内连续砸击会继续升调，形成连击爽感
func play_crack_sfx(hit_index: int) -> void:
	combo_step = mini(combo_step + 1, 12)
	_combo_timer = 0.9
	var stage := clampi(hit_index, 1, 3)
	var pitch := (1.0 + 0.08 * float(stage - 1)) * (1.0 + 0.035 * float(combo_step - 1))
	_play("crack_%d" % stage, pitch)


func reset_combo() -> void:
	combo_step = 0
	_combo_timer = 0.0


func _process(delta: float) -> void:
	if _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			combo_step = 0


func play_hatch() -> void:
	_play("hatch", _rng.randf_range(0.96, 1.06))


func play_coin() -> void:
	_play("coin", _rng.randf_range(0.98, 1.04))


func play_craft() -> void:
	_play("craft")


func play_tech() -> void:
	_play("tech")


func play_error() -> void:
	_play("error")


func play_feed() -> void:
	_play("feed")


func play_lay() -> void:
	_play("lay")


func play_click() -> void:
	_play("click")


func play_hit() -> void:
	_play("hit", _rng.randf_range(0.9, 1.1))


func play_merge() -> void:
	_play("merge")


func set_muted(value: bool) -> void:
	muted = value
	# 总线级静音：三组音效 + 三层 BGM 全部走 Master
	var bus := AudioServer.get_bus_index("Master")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, value)


func _exit_tree() -> void:
	# 退出时停掉播放中的音效并释放流，避免 ObjectDB 泄漏告警
	for players in _group_players.values():
		for player in players:
			if player.playing:
				player.stop()
			player.stream = null
	for player in _bgm_players:
		if player.playing:
			player.stop()
		player.stream = null
	_cache.clear()
