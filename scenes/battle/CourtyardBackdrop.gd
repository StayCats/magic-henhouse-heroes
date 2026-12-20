extends Node2D
# 庭院底图（占位）：夜空 + 远山 + 草地 + 鸡舍区 + 孵化区 + 防线围栏
# 全部用 _draw 绘制，后续直接替换为 Dev B 的 1920x1080 分层底图

const NEST_POSITIONS: Array[Vector2] = [
	Vector2(238, 322), Vector2(238, 542), Vector2(238, 762),
]

const SKY := Color(0.075, 0.065, 0.105)
const GRASS := Color(0.118, 0.157, 0.145)
const DIRT := Color(0.169, 0.149, 0.129)
const WOOD := Color(0.408, 0.302, 0.212)
const WOOD_DARK := Color(0.267, 0.192, 0.133)

var hen_count: int = 1
var _time: float = 0.0


func configure(count: int) -> void:
	hen_count = count
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	_draw_sky()
	_draw_ground()
	_draw_fence()
	_draw_nests()
	_draw_hatch_zone()
	_draw_labels()


func _draw_sky() -> void:
	draw_rect(Rect2(0, 0, 1920, 300), SKY)
	for i in 14:
		var t := float(i) / 14.0
		var band := SKY.lerp(Color(0.157, 0.129, 0.192), t * 0.75)
		draw_rect(Rect2(0, 96.0 + t * 120.0, 1920, 12), band)

	# 星星（伪随机但固定，避免闪烁跳位）
	for i in 90:
		var x := fmod(float(i) * 197.3, 1920.0)
		var y := 100.0 + fmod(float(i) * 71.7, 165.0)
		var twinkle := 0.35 + 0.65 * absf(sin(_time * 0.8 + float(i)))
		draw_circle(Vector2(x, y), 1.6, Color(1, 1, 0.94, 0.35 * twinkle))

	# 月亮与光晕
	var moon := Vector2(1608, 168)
	draw_circle(moon, 118, Color(0.98, 0.93, 0.76, 0.035))
	draw_circle(moon, 82, Color(0.98, 0.93, 0.76, 0.06))
	draw_circle(moon, 52, Color(1.0, 0.965, 0.85, 0.92))
	draw_circle(moon + Vector2(-16, -12), 12, Color(0.93, 0.88, 0.75, 0.6))
	draw_circle(moon + Vector2(18, 14), 8, Color(0.93, 0.88, 0.75, 0.5))

	# 远山
	var hills := PackedVector2Array([
		Vector2(0, 300), Vector2(0, 258), Vector2(180, 214), Vector2(360, 268),
		Vector2(540, 200), Vector2(760, 262), Vector2(980, 218), Vector2(1220, 276),
		Vector2(1460, 224), Vector2(1700, 268), Vector2(1920, 232), Vector2(1920, 300),
	])
	draw_colored_polygon(hills, Color(0.118, 0.106, 0.157))
	var hills2 := PackedVector2Array([
		Vector2(0, 302), Vector2(240, 282), Vector2(520, 300), Vector2(820, 272),
		Vector2(1120, 302), Vector2(1460, 274), Vector2(1780, 300), Vector2(1920, 288),
		Vector2(1920, 320), Vector2(0, 320),
	])
	draw_colored_polygon(hills2, Color(0.098, 0.09, 0.137))


func _draw_ground() -> void:
	draw_rect(Rect2(0, 300, 1920, 592), GRASS)
	# 草地明暗分层
	draw_rect(Rect2(0, 300, 1920, 26), Color(0.145, 0.192, 0.169))
	draw_rect(Rect2(0, 840, 1920, 52), Color(0.098, 0.129, 0.122))
	# 孵化区泥地
	draw_rect(Rect2(496, 300, 372, 592), DIRT)
	# 战场泥地
	draw_rect(Rect2(868, 300, 1052, 592), Color(0.129, 0.169, 0.157))

	# 草叶点缀
	for i in 150:
		var x := fmod(float(i) * 131.7, 1920.0)
		if x > 496.0 and x < 868.0:
			continue
		var y := 320.0 + fmod(float(i) * 53.9, 540.0)
		var tint := Color(0.18, 0.24, 0.19, 0.5)
		draw_line(Vector2(x, y), Vector2(x + 4, y - 10), tint, 2.0)

	# 战场车道虚线
	for i in 5:
		var y := 380.0 + float(i) * 100.0
		var x := 900.0
		while x < 1880.0:
			draw_line(Vector2(x, y), Vector2(x + 22, y), Color(1, 1, 1, 0.045), 3.0)
			x += 52.0

	# 前沿刷怪提示
	var pulse := 0.12 + 0.08 * absf(sin(_time * 1.6))
	draw_rect(Rect2(1880, 300, 40, 592), Color(0.94, 0.38, 0.3, pulse))


func _draw_fence() -> void:
	# 防线木栅栏：把孵化区和战场隔开
	var base_x := 806.0
	for i in 5:
		var x := base_x + float(i) * 13.0
		draw_rect(Rect2(x, 250, 9, 600), WOOD if i % 2 == 0 else WOOD_DARK)
		draw_rect(Rect2(x - 2, 246, 13, 12), WOOD_DARK)
	draw_rect(Rect2(base_x - 8, 386, 84, 12), WOOD_DARK)
	draw_rect(Rect2(base_x - 8, 700, 84, 12), WOOD_DARK)
	# 防线警示
	draw_string(UiKit.FONT, Vector2(base_x - 46, 236), "防线", HORIZONTAL_ALIGNMENT_LEFT, -1, 18,
		Color(1.0, 0.82, 0.5, 0.8))


func _draw_nests() -> void:
	draw_rect(Rect2(60, 300, 400, 592), Color(0.18, 0.145, 0.129))
	draw_rect(Rect2(60, 300, 400, 6), Color(0.29, 0.225, 0.19))
	for i in NEST_POSITIONS.size():
		var pos: Vector2 = NEST_POSITIONS[i]
		var locked := i >= hen_count
		# 干草窝
		draw_set_transform(pos + Vector2(6, 52), 0.0, Vector2(1.0, 0.32))
		draw_circle(Vector2.ZERO, 104, Color(0.24, 0.19, 0.15))
		draw_circle(Vector2.ZERO, 88, Color(0.361, 0.29, 0.196) if not locked else Color(0.22, 0.20, 0.19))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# 稻草纹理
		for k in 9:
			var a := TAU * float(k) / 9.0
			var p1 := pos + Vector2(cos(a) * 52.0, 52.0 + sin(a) * 16.0)
			var p2 := pos + Vector2(cos(a) * 92.0, 52.0 + sin(a) * 29.0)
			draw_line(p1, p2, Color(0.478, 0.392, 0.243, 0.55), 3.0)
		if locked:
			draw_string(UiKit.FONT, pos + Vector2(-52, 46), "未扩建", HORIZONTAL_ALIGNMENT_LEFT, -1, 18,
				Color(0.6, 0.55, 0.5, 0.8))


func _draw_hatch_zone() -> void:
	var rect := Rect2(520, 268, 272, 508)
	var glow := 0.10 + 0.05 * sin(_time * 2.0)
	draw_rect(rect, Color(1.0, 0.85, 0.45, 0.03))
	# 虚线边框
	_draw_dashed_rect(rect, Color(1.0, 0.85, 0.45, 0.28 + glow), 6.0, 18.0)
	# 内部四角装饰
	var corner_color := Color(1.0, 0.85, 0.45, 0.4)
	var corners := [
		[rect.position, Vector2(28, 0), Vector2(0, 28)],
		[rect.position + Vector2(rect.size.x, 0), Vector2(-28, 0), Vector2(0, 28)],
		[rect.position + Vector2(0, rect.size.y), Vector2(28, 0), Vector2(0, -28)],
		[rect.position + rect.size, Vector2(-28, 0), Vector2(0, -28)],
	]
	for corner in corners:
		var origin: Vector2 = corner[0]
		draw_line(origin, origin + corner[1], corner_color, 4.0)
		draw_line(origin, origin + corner[2], corner_color, 4.0)


func _draw_dashed_rect(rect: Rect2, color: Color, width: float, dash: float) -> void:
	var x := rect.position.x
	while x < rect.position.x + rect.size.x:
		var x2: float = minf(x + dash, rect.position.x + rect.size.x)
		draw_line(Vector2(x, rect.position.y), Vector2(x2, rect.position.y), color, width)
		draw_line(Vector2(x, rect.position.y + rect.size.y), Vector2(x2, rect.position.y + rect.size.y), color, width)
		x += dash * 2.0
	var y := rect.position.y
	while y < rect.position.y + rect.size.y:
		var y2: float = minf(y + dash, rect.position.y + rect.size.y)
		draw_line(Vector2(rect.position.x, y), Vector2(rect.position.x, y2), color, width)
		draw_line(Vector2(rect.position.x + rect.size.x, y), Vector2(rect.position.x + rect.size.x, y2), color, width)
		y += dash * 2.0


func _draw_labels() -> void:
	draw_string(UiKit.FONT, Vector2(84, 336), "鸡舍", HORIZONTAL_ALIGNMENT_LEFT, -1, 26,
		Color(0.85, 0.78, 0.62, 0.75))
	draw_string(UiKit.FONT, Vector2(532, 250), "孵化区 · 点击蛋砸开", HORIZONTAL_ALIGNMENT_LEFT, -1, 20,
		Color(1.0, 0.86, 0.5, 0.85))
	draw_string(UiKit.FONT, Vector2(1090, 250), "战场 · 英雄自动冲锋", HORIZONTAL_ALIGNMENT_LEFT, -1, 20,
		Color(0.8, 0.86, 0.82, 0.65))
	# 刷怪方向箭头
	var arrow_y := 560.0
	var wobble := sin(_time * 3.0) * 6.0
	draw_line(Vector2(1830 + wobble, arrow_y), Vector2(1880 + wobble, arrow_y), Color(0.94, 0.45, 0.35, 0.6), 5.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(1886 + wobble, arrow_y), Vector2(1868 + wobble, arrow_y - 11),
		Vector2(1868 + wobble, arrow_y + 11),
	]), Color(0.94, 0.45, 0.35, 0.6))
