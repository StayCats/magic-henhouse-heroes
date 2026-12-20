extends Control
# 最小启动验证场景：证明工程配置、主场景与脚本在 Godot 4.8 下均可正常加载并运行。
# 后续轮次会把这里替换为 BattleScene（母鸡下蛋 → 砸蛋 → 破壳冲锋 → 掉落 → 合成投喂）。

@onready var _status: Label = $Layout/Status
@onready var _frames_label: Label = $Layout/Frames
@onready var _ping_button: Button = $Layout/PingButton

var _frames: int = 0


func _ready() -> void:
	var info: Dictionary = Engine.get_version_info()
	_status.text = "boot ok | Godot %s" % str(info.get("string", "unknown"))
	_ping_button.pressed.connect(_on_ping_pressed)


func _process(_delta: float) -> void:
	_frames += 1
	if _frames % 15 == 0:
		_frames_label.text = "frames: %d" % _frames


func _on_ping_pressed() -> void:
	_frames_label.text = "ping ok at frame %d" % _frames
