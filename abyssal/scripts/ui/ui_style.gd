class_name UiStyle
## UI 공용 색상/글꼴/위젯.

const TITLE_FONT := preload("res://assets/fonts/Cinzel_700Bold.ttf")
const HEAD_FONT := preload("res://assets/fonts/NanumMyeongjo_800ExtraBold.ttf")
const BODY_FONT := preload("res://assets/fonts/NotoSansKR_500Medium.ttf")

const GOLD := Color(0.83, 0.69, 0.42)
const GOLD_BRIGHT := Color(1.0, 0.9, 0.66)
const GOLD_DIM := Color(0.46, 0.38, 0.25)
const TEXT := Color(0.9, 0.87, 0.8)
const TEXT_DIM := Color(0.62, 0.61, 0.62)
const PANEL := Color(0.066, 0.058, 0.082, 0.95)
const BLOOD := Color(0.72, 0.09, 0.1)
const STAMINA := Color(0.79, 0.66, 0.3)
const GOOD := Color(0.5, 0.95, 0.55)
const BAD := Color(1.0, 0.45, 0.4)

## 글자 크기는 이 네 가지만 쓴다.
const SIZE_TITLE := 42
const SIZE_HEAD := 25
const SIZE_BODY := 19
const SIZE_NOTE := 16


static func label(text: String, font: Font, size: int, color := TEXT) -> Label:
	var node := Label.new()
	node.text = text
	# 줄이 낱말 중간에서 바뀌지 않게 한다.
	node.language = "ko-u-lw-phrase"
	node.add_theme_font_override(&"font", font)
	node.add_theme_font_size_override(&"font_size", size)
	node.add_theme_color_override(&"font_color", color)
	node.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.8))
	node.add_theme_constant_override(&"shadow_offset_y", 2)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return node


static func button(text: String, action: Callable) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = Vector2(340, 62)
	node.add_theme_font_override(&"font", HEAD_FONT)
	node.add_theme_font_size_override(&"font_size", 25)
	node.add_theme_color_override(&"font_color", TEXT)
	node.add_theme_color_override(&"font_disabled_color", Color(TEXT_DIM, 0.55))
	for state: StringName in [&"font_hover_color", &"font_focus_color", &"font_hover_pressed_color"]:
		node.add_theme_color_override(state, GOLD_BRIGHT)
	paint(node, Color(0.075, 0.066, 0.092, 0.92), GOLD_DIM)
	node.pressed.connect(func() -> void:
		Sfx.play(&"ui_click", -8.0)
		action.call())
	node.mouse_entered.connect(func() -> void:
		if not node.disabled and not Controls.touch:
			Sfx.play(&"ui_click", -26.0))
	return node


## 버튼의 네 상태를 한 색에서 만든다.
static func paint(node: Button, fill: Color, border: Color, corner := 9.0) -> void:
	var lit := border.lerp(GOLD_BRIGHT, 0.55)
	node.add_theme_stylebox_override(&"normal", OrnateBox.make(fill, border, corner))
	node.add_theme_stylebox_override(&"disabled", OrnateBox.make(Color(0.04, 0.04, 0.05, 0.7), Color(border.lerp(Color(0.3, 0.3, 0.33), 0.7), 0.6), corner))
	var hover := OrnateBox.make(fill.lerp(border, 0.2), lit, corner)
	hover.halo = 0.9
	node.add_theme_stylebox_override(&"hover", hover)
	node.add_theme_stylebox_override(&"hover_pressed", hover)
	node.add_theme_stylebox_override(&"pressed", OrnateBox.make(fill.lerp(border, 0.38), GOLD_BRIGHT, corner))
	var focus := OrnateBox.make(Color.TRANSPARENT, lit, corner)
	focus.halo = 0.7
	node.add_theme_stylebox_override(&"focus", focus)


## 한 화면에서 가장 중요한 행동 하나에만 쓴다.
static func primary(node: Button) -> Button:
	paint(node, Color(0.36, 0.24, 0.1, 0.97), GOLD)
	node.add_theme_color_override(&"font_color", Color(1.0, 0.94, 0.78))
	return node


## 고른 탭과 거르기 단추.
static func select(node: Button, on: bool) -> void:
	node.add_theme_color_override(&"font_color", GOLD_BRIGHT if on else TEXT_DIM)
	var box: OrnateBox = node.get_theme_stylebox(&"normal")
	box.fill = Color(0.27, 0.19, 0.09, 0.95) if on else Color(0.06, 0.055, 0.075, 0.85)
	box.border = GOLD if on else Color(GOLD_DIM, 0.7)
	node.queue_redraw()


static func _box(fill: Color, border: Color) -> OrnateBox:
	return OrnateBox.make(fill, border)


static func panel(fill := PANEL, border := GOLD_DIM, ornate := false) -> OrnateBox:
	var box := OrnateBox.make(fill, border, 12.0, ornate)
	box.set_content_margin_all(20)
	return box


## 제목 아래의 가는 금줄과 가운데 마름모.
static func rule(width := 0.0, color := GOLD_DIM) -> Control:
	var node := Control.new()
	node.custom_minimum_size = Vector2(width, 14)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.draw.connect(func() -> void:
		var middle := node.size * 0.5
		var clear := Color(color, 0.0)
		for side: float in [-1.0, 1.0]:
			node.draw_polyline_colors(PackedVector2Array([middle + Vector2(12 * side, 0), Vector2(middle.x + middle.x * side, middle.y)]), PackedColorArray([color, clear]), 1.6, true)
		OrnateBox._diamond(node.get_canvas_item(), middle, 5.0, color.lightened(0.2)))
	return node


static func icon(texture: Texture2D, size: float, color := Color.WHITE) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.modulate = color
	rect.custom_minimum_size = Vector2.ONE * size
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


static func gap(height: float) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size.y = height
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return spacer


## 왼쪽 정렬로 줄을 바꾸는 본문.
static func text(content: String, color := TEXT, size := SIZE_BODY, font: Font = BODY_FONT) -> Label:
	var node := label(content, font, size, color)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return node


static func heading(content: String, color := GOLD) -> Label:
	return text(content, color, SIZE_HEAD, HEAD_FONT)


## 도구 모음에 쓰는 작은 버튼.
static func chip(content: String, action: Callable, width := 0.0) -> Button:
	var node := button(content, action)
	node.custom_minimum_size = Vector2(width, 58 if Controls.touch else 42)
	node.add_theme_font_size_override(&"font_size", 21 if Controls.touch else 18)
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled", &"hover_pressed"]:
		var box: StyleBox = node.get_theme_stylebox(state)
		box.content_margin_left = 14
		box.content_margin_right = 14
	return node


static func bar(value: float, top: float, color: Color, box := Vector2(250, 12)) -> ProgressBar:
	var node := ProgressBar.new()
	node.max_value = maxf(top, 0.001)
	node.step = 0.0
	node.value = value
	node.show_percentage = false
	node.custom_minimum_size = box
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := OrnateBox.make(Color(0.02, 0.02, 0.03), Color(color.darkened(0.45), 0.8), box.y * 0.3)
	back.line = 1.0
	var front := OrnateBox.make(color.lightened(0.12), Color.TRANSPARENT, box.y * 0.3)
	front.fill_low = color.darkened(0.3)
	node.add_theme_stylebox_override(&"background", back)
	node.add_theme_stylebox_override(&"fill", front)
	return node


static func column(parent: Node, width := 0.0, separation := 8) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = width
	box.add_theme_constant_override(&"separation", separation)
	parent.add_child(box)
	return box


static func row(parent: Node, separation := 12) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override(&"separation", separation)
	parent.add_child(box)
	return box


## 테두리 있는 칸. 안쪽 세로 상자를 돌려준다.
static func card(parent: Node, box: Vector2, border := GOLD_DIM, fill := PANEL) -> VBoxContainer:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override(&"panel", panel(fill, border, true))
	frame.custom_minimum_size = box
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(frame)
	return column(frame)


## 내용이 길면 굴려 보는 칸. 터치에서는 손가락으로 끈다.
static func scroll(parent: Node, box: Vector2) -> VBoxContainer:
	var view := ScrollContainer.new()
	view.custom_minimum_size = box
	view.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	view.scroll_deadzone = 14
	parent.add_child(view)
	var inner := column(view)
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return inner


static func clear(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


## 받침에 맞는 조사를 붙인다: particle("솔라크", "을", "를") -> "솔라크를"
static func particle(word: String, closed: String, open: String) -> String:
	var code := word.unicode_at(word.length() - 1) if word else 0
	return word + (closed if code >= 0xAC00 and code <= 0xD7A3 and (code - 0xAC00) % 28 else open)


## 직접 그리는 여러 줄 글이 낱말 중간에서 끊기지 않게, 글자 사이에 보이지 않는 이음표를 넣는다.
static func whole(content: String) -> String:
	var out := ""
	for i in content.length():
		out += content[i]
		if i + 1 < content.length() and content.unicode_at(i) >= 0xAC00 and content.unicode_at(i + 1) >= 0xAC00 and content.unicode_at(i + 1) <= 0xD7A3:
			out += char(0x2060)
	return out


## "묘지로", "망각으로", "뜰로".
static func toward(word: String) -> String:
	var code := word.unicode_at(word.length() - 1) if word else 0
	var closed := (code - 0xAC00) % 28 if code >= 0xAC00 and code <= 0xD7A3 else 0
	return word + ("로" if closed in [0, 8] else "으로")
