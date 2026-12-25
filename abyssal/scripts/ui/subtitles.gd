class_name Subtitles
extends Control
## 싸움을 멈추지 않고 흐르는 대사. 한 줄씩 아래쪽에 떴다가 사라진다.

const HOLD := 1.5
const PER_LETTER := 0.062

## {who, text, color}
var _queue: Array[Dictionary] = []
var _left := 0.0
var _age := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## 앞의 대사를 끊고 새 대사를 흘린다.
func say(lines: Array[Dictionary]) -> void:
	_queue.clear()
	for line in lines:
		if line.kind != StoryData.CHOICE:
			_queue.append(line)
	_next()


func current() -> String:
	return _queue[0].text if _queue else ""


func is_talking() -> bool:
	return not _queue.is_empty()


func stop() -> void:
	_queue.clear()
	queue_redraw()


func _next() -> void:
	_age = 0.0
	_left = HOLD + _queue[0].text.length() * PER_LETTER if _queue else 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if _queue.is_empty() or get_tree().paused or Router.busy:
		return
	_age += delta
	_left -= delta
	if _left <= 0.0:
		_queue.pop_front()
		_next()
	queue_redraw()


func _draw() -> void:
	if _queue.is_empty() or Router.busy:
		return
	var line := _queue[0]
	var alpha := clampf(minf(_age * 6.0, _left * 4.0), 0.0, 1.0)
	var font_size := 23 if Controls.touch else 22
	var wide := minf(size.x * (0.46 if Controls.touch else 0.56), 860.0)
	var text := UiStyle.whole(line.text)
	var box := UiStyle.BODY_FONT.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, wide, font_size)
	var tall := box.y + (30.0 if line.who else 0.0)
	var top := size.y * (0.86 if Controls.touch else 0.815) - tall
	var middle := size.x * (0.47 if Controls.touch else 0.5)
	var dark := Color(0.02, 0.018, 0.03, 0.62 * alpha)
	var clear := Color(dark, 0.0)
	var half := box.x * 0.5 + 70.0
	for side in [-1.0, 1.0]:
		draw_polygon([Vector2(middle, top - 12), Vector2(middle + side * half, top - 12), Vector2(middle + side * half, top + tall + 12), Vector2(middle, top + tall + 12)], [dark, clear, clear, dark])
	if line.who:
		var width := UiStyle.HEAD_FONT.get_string_size(line.who, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		draw_string_outline(UiStyle.HEAD_FONT, Vector2(middle - width * 0.5, top + 17), line.who, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 5, Color(0, 0, 0, alpha * 0.8))
		draw_string(UiStyle.HEAD_FONT, Vector2(middle - width * 0.5, top + 17), line.who, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(line.color, alpha))
		top += 30.0
	var tone := Color(UiStyle.TEXT if line.kind == StoryData.SAY else UiStyle.TEXT_DIM.lightened(0.25), alpha)
	var origin := Vector2(middle - wide * 0.5, top + UiStyle.BODY_FONT.get_ascent(font_size))
	draw_multiline_string_outline(UiStyle.BODY_FONT, origin, text, HORIZONTAL_ALIGNMENT_CENTER, wide, font_size, -1, 5, Color(0, 0, 0, alpha * 0.8))
	draw_multiline_string(UiStyle.BODY_FONT, origin, text, HORIZONTAL_ALIGNMENT_CENTER, wide, font_size, -1, tone)
