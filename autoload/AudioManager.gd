extends Node
# 砸蛋升调连击音效池：全部音效由代码程序化合成，占位即可听出「咔→咔→砰」的升调
# 常规 UI 音效（悬停/点击）由 Theme 负责，这里只处理需要音高变化的战斗反馈

const MIX_RATE := 22050
const POOL_SIZE := 12

var muted: bool = false
# 砸蛋连击：连续命中越高，音高越亮
var combo_step: int = 0

var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _cache: Dictionary = {}
var _combo_timer: float = 0.0
var _headless: bool = false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_headless = DisplayServer.get_name() == "headless" or AudioServer.get_driver_name().to_lower() == "dummy"
	_rng.randomize()
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		player.volume_db = -6.0
		add_child(player)
		_players.append(player)
	_build_cache()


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


func _play(key: String, pitch: float = 1.0) -> void:
	if muted or _headless or not _cache.has(key):
		return
	var player := _players[_next_player]
	_next_player = (_next_player + 1) % POOL_SIZE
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
	# 总线级静音：后续接入 wav / BGM 时也一并生效
	var bus := AudioServer.get_bus_index("Master")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, value)


func _exit_tree() -> void:
	# 退出时停掉播放中的音效并释放流，避免 ObjectDB 泄漏告警
	for player in _players:
		if player.playing:
			player.stop()
		player.stream = null
	_cache.clear()
