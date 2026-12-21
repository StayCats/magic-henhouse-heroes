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


# 底图已画好草窝，这里只补「未扩建」状态遮罩与文字
func _draw_nests() -> void:
	for i in NEST_POSITIONS.size():
		if i < hen_count:
			continue
		var pos: Vector2 = NEST_POSITIONS[i]
		var board := Rect2(pos.x - 88.0, pos.y + 2.0, 176.0, 112.0)
		# 半透明木板遮罩：亮木墙上一块深色椭圆会像污渍，改用叠板 + 板缝
		var bands := 3
		var band_h := board.size.y / float(bands)
		for b in bands:
			var band := Rect2(board.position.x, board.position.y + band_h * float(b), board.size.x, band_h - 3.0)
			draw_rect(band, Color(0.36, 0.24, 0.13, 0.46) if b % 2 == 0 else Color(0.29, 0.19, 0.1, 0.46))
			draw_line(Vector2(band.position.x, band.position.y), Vector2(band.end.x, band.position.y),
				Color(0.19, 0.12, 0.06, 0.5), 2.0)
		draw_rect(board, Color(0.2, 0.12, 0.06, 0.62), false, 3.0)
		draw_string(UiKit.FONT, pos + Vector2(-46, 52), tr("未扩建"), HORIZONTAL_ALIGNMENT_LEFT, -1, 18,
			Color(1.0, 0.95, 0.84, 0.92))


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
	draw_string(UiKit.FONT, Vector2(84, 336), tr("鸡舍"), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, INK_ON_WOOD)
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
