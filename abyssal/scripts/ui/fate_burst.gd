class_name FateBurst
extends Control
## 잭팟과 신화의 폭죽. 가운데서 빛살이 퍼지고 마름모가 쏟아진다. 저절로 사라진다.

var tone := Color.WHITE
var title := ""
var sub := ""
var strength := 1.0
var _time := 0.0
var _bits: Array[Array] = []

const LIFE := 1.5


static func pop(parent: Node, color: Color, words: String, note := "", power := 1.0) -> FateBurst:
	var node := FateBurst.new()
	node.tone = color
	node.title = words
	node.sub = note
	node.strength = power
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(node)
	return node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in int(46 * strength):
		var way := Vector2.from_angle(randf() * TAU)
		_bits.append([way * Vector2(randf_range(380, 1150), randf_range(300, 900)) + Vector2(0, -260), randf_range(5, 13), randf_range(0.0, 0.18), randf_range(0.75, 1.25)])


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _time > LIFE:
		queue_free()


func _draw() -> void:
	var middle := size * Vector2(0.5, 0.44)
	var fade := 1.0 - smoothstep(LIFE * 0.55, LIFE, _time)
	var open := 1.0 - exp(-_time * 9.0)
	for i in 22:
		var way := Vector2.from_angle(TAU * i / 22.0 + _time * 0.35)
		var wide := way.orthogonal() * (26.0 if i % 2 else 13.0) * open
		var far := middle + way * lerpf(200.0, 900.0, open)
		draw_polygon(PackedVector2Array([middle, far + wide * 2.4, far - wide * 2.4]), PackedColorArray([Color(tone, 0.34 * fade * strength), Color(tone, 0.0), Color(tone, 0.0)]))
	for bit: Array in _bits:
		var age := maxf(_time - bit[2], 0.0)
		var at: Vector2 = middle + bit[0] * (1.0 - exp(-age * 2.4)) + Vector2(0, 620.0 * age * age)
		OrnateBox._diamond(get_canvas_item(), at, bit[1] * (0.6 + 0.4 * absf(sin(age * 11.0 * bit[3]))), Color(tone.lerp(Color.WHITE, 0.45), fade))
	if title == "":
		return
	# 글자 뒤에 어두운 띠를 깔아 카드의 글과 섞이지 않게 한다.
	var dark := Color(0.02, 0.015, 0.03, 0.82 * fade)
	var clear := Color(dark, 0.0)
	var reach := minf(760.0, middle.x)
	for side: float in [-1.0, 1.0]:
		draw_polygon(PackedVector2Array([middle + Vector2(0, -80), middle + Vector2(reach * side, -80), middle + Vector2(reach * side, 108), middle + Vector2(0, 108)]), PackedColorArray([dark, clear, clear, dark]))
		for edge: Array in [[-80.0, -140.0], [108.0, 168.0]]:
			draw_polygon(PackedVector2Array([middle + Vector2(0, edge[0]), middle + Vector2(reach * side, edge[0]), middle + Vector2(0, edge[1])]), PackedColorArray([dark, clear, clear]))
	var pop := 1.0 + 0.9 * exp(-_time * 13.0)
	var font: Font = UiStyle.HEAD_FONT
	var points := int(104 * minf(pop, 1.7))
	var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	var at := Vector2(middle.x - width * 0.5, middle.y + points * 0.36)
	draw_string_outline(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, points, 22, Color(0.03, 0.02, 0.04, 0.9 * fade))
	draw_string(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Color(tone.lerp(Color.WHITE, 0.4), fade))
	if sub:
		var small := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		var low := Vector2(middle.x - small * 0.5, middle.y + 92)
		draw_string_outline(font, low, sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 12, Color(0.03, 0.02, 0.04, 0.9 * fade))
		draw_string(font, low, sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(UiStyle.TEXT, fade))
