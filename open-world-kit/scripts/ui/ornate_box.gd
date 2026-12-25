class_name OrnateBox
extends StyleBox
## 모서리를 깎은 금테 판. 그림 없이 그리므로 어떤 크기와 배율에서도 선이 또렷하다.

var fill := Color(0.05, 0.045, 0.065, 0.94)
## 아래로 갈수록 이 색이 된다. 투명하면 fill을 어둡게 한 색.
var fill_low := Color.TRANSPARENT
var border := Color(0.46, 0.38, 0.25)
var cut := 10.0
var line := 1.6
## 안쪽에 한 줄 더 긋는다.
var inner := false
## 모서리의 마름모 장식.
var studs := false
## 테 바깥으로 번지는 빛.
var halo := 0.0


static func make(fill_color: Color, border_color: Color, corner := 10.0, ornate := false) -> OrnateBox:
	var box := OrnateBox.new()
	box.fill = fill_color
	box.border = border_color
	box.cut = corner
	box.inner = ornate
	box.studs = ornate
	return box


func _outline(rect: Rect2, corner: float) -> PackedVector2Array:
	var c := minf(corner, minf(rect.size.x, rect.size.y) * 0.5)
	var a := rect.position
	var b := rect.end
	return PackedVector2Array([Vector2(a.x + c, a.y), Vector2(b.x - c, a.y), Vector2(b.x, a.y + c), Vector2(b.x, b.y - c), Vector2(b.x - c, b.y), Vector2(a.x + c, b.y), Vector2(a.x, b.y - c), Vector2(a.x, a.y + c)])


func _draw(item: RID, rect: Rect2) -> void:
	if rect.size.x < 2.0 or rect.size.y < 2.0:
		return
	var shape := _outline(rect, cut)
	if fill.a > 0.0:
		var low := fill_low if fill_low.a > 0.0 else Color(fill.r * 0.55, fill.g * 0.55, fill.b * 0.6, fill.a)
		var colors: PackedColorArray = []
		for point in shape:
			colors.append(fill.lerp(low, clampf((point.y - rect.position.y) / rect.size.y, 0.0, 1.0)))
		RenderingServer.canvas_item_add_polygon(item, shape, colors)
	if halo > 0.0:
		for i in 3:
			_line(item, _outline(rect.grow(2.0 + i * 2.5), cut + 1.0 + i), Color(border, halo * (0.3 - i * 0.09)), 2.5)
	if border.a > 0.0 and line > 0.0:
		_line(item, _outline(rect.grow(-line * 0.5), cut), border, line)
	if inner and rect.size.y > 60.0:
		_line(item, _outline(rect.grow(-6.0), cut), Color(border, border.a * 0.28), 1.0)
	if studs and rect.size.y > 60.0:
		var c := cut * 0.5
		for spot: Vector2 in [rect.position + Vector2(c, c), Vector2(rect.end.x - c, rect.position.y + c), rect.end - Vector2(c, c), Vector2(rect.position.x + c, rect.end.y - c)]:
			_diamond(item, spot, 5.0, border.lightened(0.15))


func _line(item: RID, shape: PackedVector2Array, color: Color, width: float) -> void:
	shape.append(shape[0])
	shape.append(shape[1])
	RenderingServer.canvas_item_add_polyline(item, shape, PackedColorArray([color]), width, true)


static func _diamond(item: RID, at: Vector2, size: float, color: Color) -> void:
	RenderingServer.canvas_item_add_polygon(item, PackedVector2Array([at + Vector2(0, -size), at + Vector2(size, 0), at + Vector2(0, size), at + Vector2(-size, 0)]), PackedColorArray([color]))
