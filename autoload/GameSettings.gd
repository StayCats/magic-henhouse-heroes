extends Node
# 全局设置：静音开关 + 战斗倍速（1x / 2x / 3x）
# 静音直接走 Master 总线；倍速只在战斗场景内写 Engine.time_scale，
# 结算与科技树固定 1x（由 BattleScene 在结束 / 离场时复位）。

signal changed

const SETTINGS_PATH := "user://settings.cfg"
const SPEED_OPTIONS: Array[float] = [1.0, 2.0, 3.0]

var muted: bool = false
var speed_index: int = 0


func _ready() -> void:
	load_settings()
	_apply_audio()


func speed_multiplier() -> float:
	return SPEED_OPTIONS[clampi(speed_index, 0, SPEED_OPTIONS.size() - 1)]


func speed_text() -> String:
	return "%dx" % int(speed_multiplier())


func set_speed_index(index: int) -> void:
	var next := clampi(index, 0, SPEED_OPTIONS.size() - 1)
	if next == speed_index:
		return
	speed_index = next
	save_settings()
	changed.emit()


# 1x → 2x → 3x → 1x
func cycle_speed() -> float:
	speed_index = (speed_index + 1) % SPEED_OPTIONS.size()
	save_settings()
	changed.emit()
	return speed_multiplier()


func set_muted(value: bool) -> void:
	if muted == value:
		return
	muted = value
	_apply_audio()
	save_settings()
	changed.emit()


func toggle_mute() -> bool:
	set_muted(not muted)
	return muted


# 单测 / 回归用：回到 1x + 非静音
func reset_to_defaults() -> void:
	speed_index = 0
	muted = false
	_apply_audio()
	save_settings()
	changed.emit()


func _apply_audio() -> void:
	AudioManager.set_muted(muted)


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "muted", muted)
	config.set_value("battle", "speed_index", speed_index)
	var err := config.save(SETTINGS_PATH)
	if err != OK:
		push_warning("设置写入失败: %s (%d)" % [SETTINGS_PATH, err])


func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	muted = bool(config.get_value("audio", "muted", false))
	speed_index = clampi(int(config.get_value("battle", "speed_index", 0)), 0, SPEED_OPTIONS.size() - 1)
