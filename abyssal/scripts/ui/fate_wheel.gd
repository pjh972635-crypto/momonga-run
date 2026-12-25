class_name FateWheel
extends Control
## 걸기의 바퀴. 색칠한 만큼이 이기는 자리이고, 바늘은 실제로 굴린 수에 멈춘다. 아깝게 보이도록 꾸미지 않는다.

const RADIUS := 124.0
const SPIN := 1.05

var chance := 0.5
## 굴린 수(0~1). chance보다 작으면 이긴다.
var cast := 0.0
var tone := Color.WHITE
var _time := 0.0


static func spin(parent: Control, odds: float, number: float, color: Color) -> FateWheel:
	var node := FateWheel.new()
	node.chance = odds
	node.cast = number
	node.tone = color
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(node)
	return node


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var middle := size * 0.5
	var open := 1.0 - exp(-_time * 14.0)
	var ring := RADIUS * (0.7 + 0.3 * open)
	var done := _time >= SPIN
	var won := cast < chance
	var top := -PI * 0.5
	draw_circle(middle, ring + 26.0, Color(0.02, 0.015, 0.03, 0.97 * open), true, -1.0, true)
	draw_arc(middle, ring + 22.0, 0.0, TAU, 72, Color(UiStyle.GOLD_DIM, open), 2.0, true)
	draw_arc(middle, ring - 20.0, 0.0, TAU, 72, Color(UiStyle.GOLD_DIM, 0.6 * open), 1.4, true)
	draw_arc(middle, ring, top, top + TAU, 72, Color(0.2, 0.17, 0.22, open), 26.0, true)
	var shine := 0.75 + 0.25 * sin(_time * 22.0) if done and won else 0.8
	draw_arc(middle, ring, top, top + TAU * chance, 72, Color(tone, open * shine), 26.0, true)
	for i in 24:
		var way := Vector2.from_angle(top + TAU * i / 24.0)
		draw_line(middle + way * (ring + 14.0), middle + way * (ring + (20.0 if i % 6 else 8.0)), Color(UiStyle.GOLD, 0.6 * open), 1.6, true)
	# 두 바퀴를 돌고 천천히 멈춘다.
	var gone := clampf(_time / SPIN, 0.0, 1.0)
	var angle := top + TAU * (cast + 2.0) * (1.0 - pow(1.0 - gone, 3.2))
	var way := Vector2.from_angle(angle)
	var side := way.orthogonal()
	var needle := Color.WHITE if not done else tone.lightened(0.4) if won else UiStyle.BAD
	draw_polygon(PackedVector2Array([middle + way * (ring + 17.0), middle + side * 8.0, middle - way * 20.0, middle - side * 8.0]), PackedColorArray([Color(needle, open)]))
	draw_circle(middle, 38.0, Color(0.05, 0.04, 0.065, open), true, -1.0, true)
	draw_arc(middle, 38.0, 0.0, TAU, 40, Color(needle, open), 2.4, true)
	var words := "%d%%" % roundi(chance * 100.0)
	var wide := UiStyle.HEAD_FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	draw_string(UiStyle.HEAD_FONT, middle + Vector2(-wide * 0.5, 10.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(tone.lightened(0.3), open))
