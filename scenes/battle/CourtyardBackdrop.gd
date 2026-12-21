extends Node2D
# 庭院底图：docs/art/v2_ART_PACK.md 高调白天底图 + 动态状态层（扩建状态 / 孵化区虚线 / 中文标签）
# 静态天空、草地、木台、围栏落影已烘焙进 courtyard_bg_1920x1080.png

const NEST_POSITIONS: Array[Vector2] = [
	Vector2(254, 322), Vector2(254, 542), Vector2(254, 762),
]

# 白天底图上的文字改用深棕，避免亮底上浅字发糊
const INK_ON_WOOD := Color(0.23, 0.14, 0.07, 0.82)
const INK_ON_GRASS := Color(0.12, 0.2, 0.11, 0.78)
const INK_ON_DIRT := Color(0.3, 0.19, 0.08, 0.85)

var hen_count: int = 1
var _time: float = 0.0
var _bg: Sprite2D


func configure(count: int) -> void:
	hen_count = count
	queue_redraw()


func _ready() -> void:
	_bg = Sprite2D.new()
	_bg.texture = ArtLibrary.COURTYARD
	_bg.centered = true
	_bg.position = Vector2(960, 540)
	# 1.02 留出微视差位移余量，避免镜头晃动时露边
	_bg.scale = Vector2(1.02, 1.02)
	_bg.z_index = -10
	# 场景明暗已烘焙，不吃 2D 灯光
	_bg.light_mask = 0
	add_child(_bg)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	_draw_nests()
	_draw_hatch_zone()
	_draw_labels()


# 底图已画好草窝，这里只在窝前立一块「未扩建」小木牌，不再用木板盖住鸡窝本体
func _draw_nests() -> void:
	for i in NEST_POSITIONS.size():
		if i < hen_count:
			continue
		var pos: Vector2 = NEST_POSITIONS[i]
		# 窝内轻微压暗，表示还没启用；不遮挡草窝与木箱轮廓
		draw_set_transform(Vector2(pos.x, pos.y + 16.0), 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, 86.0, Color(0.12, 0.08, 0.04, 0.20))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# 立在鸡窝前的告示牌：两根短支柱 + 横向木板
		var sign_rect := Rect2(pos.x - 80.0, pos.y + 14.0, 160.0, 44.0)
		draw_line(Vector2(sign_rect.position.x + 18.0, sign_rect.position.y + 16.0),
			Vector2(sign_rect.position.x + 12.0, sign_rect.position.y + 52.0),
			Color(0.24, 0.15, 0.08, 0.9), 7.0)
		draw_line(Vector2(sign_rect.end.x - 18.0, sign_rect.position.y + 16.0),
			Vector2(sign_rect.end.x - 12.0, sign_rect.position.y + 52.0),
			Color(0.24, 0.15, 0.08, 0.9), 7.0)
		draw_rect(sign_rect, Color(0.43, 0.28, 0.15, 0.97), true)
		for band in 3:
			var y := sign_rect.position.y + 11.0 + float(band) * 13.0
			draw_line(Vector2(sign_rect.position.x + 6.0, y), Vector2(sign_rect.end.x - 6.0, y),
				Color(0.33, 0.21, 0.11, 0.55), 2.0)
		draw_rect(sign_rect, Color(0.16, 0.09, 0.04, 0.95), false, 3.0)
		# 铆钉
		for corner in [Vector2(sign_rect.position.x + 9.0, sign_rect.position.y + 9.0),
				Vector2(sign_rect.end.x - 9.0, sign_rect.position.y + 9.0),
				Vector2(sign_rect.position.x + 9.0, sign_rect.end.y - 9.0),
				Vector2(sign_rect.end.x - 9.0, sign_rect.end.y - 9.0)]:
			draw_circle(corner, 3.2, Color(0.85, 0.65, 0.36, 0.95))
			draw_circle(corner + Vector2(-0.6, -0.6), 1.2, Color(1.0, 0.91, 0.66, 0.9))
		draw_string(UiKit.FONT, Vector2(sign_rect.position.x + 32.0, sign_rect.position.y + 30.0),
			tr("未扩建"), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.95, 0.84, 0.96))


func _draw_hatch_zone() -> void:
	var rect := Rect2(520, 268, 272, 508)
	var glow := 0.10 + 0.05 * sin(_time * 2.0)
	draw_rect(rect, Color(1.0, 0.86, 0.45, 0.05))
	# 虚线边框
	_draw_dashed_rect(rect, Color(0.72, 0.45, 0.12, 0.5 + glow), 6.0, 18.0)
	# 内部四角装饰
	var corner_color := Color(0.62, 0.38, 0.1, 0.55)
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
	draw_string(UiKit.FONT, Vector2(150, 246), tr("鸡舍"), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, INK_ON_WOOD)
	draw_string(UiKit.FONT, Vector2(532, 250), tr("孵化区 · 点击蛋砸开"), HORIZONTAL_ALIGNMENT_LEFT, -1, 20,
		INK_ON_DIRT)
	draw_string(UiKit.FONT, Vector2(1090, 250), tr("战场 · 英雄自动冲锋"), HORIZONTAL_ALIGNMENT_LEFT, -1, 20,
		INK_ON_GRASS)
	draw_string(UiKit.FONT, Vector2(814, 236), tr("防线"), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK_ON_WOOD)
	# 刷怪方向箭头
	var arrow_y := 560.0
	var wobble := sin(_time * 3.0) * 6.0
	draw_line(Vector2(1830 + wobble, arrow_y), Vector2(1880 + wobble, arrow_y), Color(0.55, 0.16, 0.08, 0.55), 5.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(1886 + wobble, arrow_y), Vector2(1868 + wobble, arrow_y - 11),
		Vector2(1868 + wobble, arrow_y + 11),
	]), Color(0.55, 0.16, 0.08, 0.55))
