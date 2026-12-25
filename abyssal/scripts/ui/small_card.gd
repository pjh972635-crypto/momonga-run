class_name SmallCard
extends Button
## 패첩에 꽂힌 작은 한 장. 가져 본 적이 없으면 뒷면이다.

const BOX := Vector2(150, 166)

var tone := Color.WHITE
var rim := CardBook.Rim.NONE
## 아직 열리지 않아 뽑기판에 나오지 않는 카드
var sealed := false


static func make(icon: Texture2D, title: String, color: Color, mark: CardBook.Rim, on: bool, action: Callable, locked := false) -> SmallCard:
	var node := SmallCard.new()
	node.sealed = locked
	node.tone = color
	node.rim = mark
	node.custom_minimum_size = BOX
	node.pressed.connect(action)
	node.pressed.connect(Sfx.play.bind(&"ui_click", -10.0))
	var known := mark != CardBook.Rim.NONE
	var dim := 0.13 if known else 0.05
	UiStyle.paint(node, Color(color.r * dim, color.g * dim, color.b * dim + 0.015, 0.97), UiStyle.GOLD_BRIGHT if on else color.darkened(0.25 if known else 0.62), 12.0)
	if on:
		(node.get_theme_stylebox(&"normal") as OrnateBox).halo = 1.0
	if known:
		var box := UiStyle.column(node, 0, 3)
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(UiStyle.icon(icon, 68, color.lightened(0.2)))
		var line := UiStyle.label(title, UiStyle.HEAD_FONT, 19, color.lightened(0.35))
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size = Vector2(BOX.x - 24, 50)
		line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		box.add_child(line)
	var top := Control.new()
	top.set_anchors_preset(Control.PRESET_FULL_RECT)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.draw.connect(node._draw_top.bind(top))
	node.add_child(top)
	return node


func _draw_top(top: Control) -> void:
	if rim == CardBook.Rim.NONE:
		var middle := BOX * 0.5
		if sealed:
			top.draw_texture_rect(Unlocks.LOCK, Rect2(middle - Vector2(27, 27), Vector2(54, 54)), false, Color(tone.lerp(UiStyle.TEXT_DIM, 0.55), 0.8))
			return
		for i in 4:
			var reach := Vector2(44.0 - i * 10.0, 58.0 - i * 13.0)
			top.draw_polyline(PackedVector2Array([middle - Vector2(0, reach.y), middle + Vector2(reach.x, 0), middle + Vector2(0, reach.y), middle - Vector2(reach.x, 0), middle - Vector2(0, reach.y)]), Color(tone.darkened(0.3), 0.3 + 0.1 * i), 1.4, true)
		return
	draw_rim(top, Rect2(Vector2.ZERO, BOX), rim, 12.0)


## 은테와 금테: 안쪽으로 한 줄 더 두르고, 네 모서리와 위아래 가운데에 보석을 박는다.
static func draw_rim(node: Control, rect: Rect2, mark: CardBook.Rim, cut: float) -> void:
	if mark < CardBook.Rim.SILVER:
		return
	var color := CardBook.RIM_COLORS[mark]
	var item := node.get_canvas_item()
	var gold := mark == CardBook.Rim.GOLD
	var box := OrnateBox.make(Color.TRANSPARENT, color, cut)
	box.line = 3.0 if gold else 2.0
	box.halo = 0.7 if gold else 0.0
	box.draw(item, rect.grow(-3.0))
	var c := cut * 0.5 + 3.0
	for spot: Vector2 in [rect.position + Vector2(c, c), Vector2(rect.end.x - c, rect.position.y + c), rect.end - Vector2(c, c), Vector2(rect.position.x + c, rect.end.y - c)]:
		OrnateBox._diamond(item, spot, 6.0 if gold else 4.5, color)
	if gold:
		for spot: Vector2 in [Vector2(rect.get_center().x, rect.position.y + 3.0), Vector2(rect.get_center().x, rect.end.y - 3.0)]:
			OrnateBox._diamond(item, spot, 10.0, color)
			OrnateBox._diamond(item, spot, 5.0, Color(1.0, 0.97, 0.85))
