class_name UiStyle
## UI 공용 색상/글꼴/위젯.

const TITLE_FONT := preload("res://assets/fonts/Cinzel_700Bold.ttf")
const HEAD_FONT := preload("res://assets/fonts/NanumMyeongjo_800ExtraBold.ttf")
const BODY_FONT := preload("res://assets/fonts/NotoSansKR_500Medium.ttf")

const GOLD := Color(0.83, 0.69, 0.42)
const GOLD_DIM := Color(0.46, 0.38, 0.25)
const TEXT := Color(0.9, 0.87, 0.8)
const TEXT_DIM := Color(0.62, 0.61, 0.62)
const PANEL := Color(0.035, 0.035, 0.055, 0.9)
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
	node.add_theme_color_override(&"font_hover_color", Color(1.0, 0.9, 0.66))
	node.add_theme_color_override(&"font_focus_color", Color(1.0, 0.9, 0.66))
	node.add_theme_stylebox_override(&"normal", _box(Color(0.05, 0.05, 0.08, 0.82), GOLD_DIM))
	node.add_theme_stylebox_override(&"hover", _box(Color(0.15, 0.11, 0.08, 0.92), GOLD))
	node.add_theme_stylebox_override(&"focus", _box(Color(0.15, 0.11, 0.08, 0.6), GOLD))
	node.add_theme_stylebox_override(&"pressed", _box(Color(0.24, 0.17, 0.1, 0.95), GOLD))
	node.pressed.connect(func() -> void:
		Sfx.play(&"ui_click", -8.0)
		action.call())
	return node


static func _box(fill: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(2)
	box.border_width_left = 3
	box.border_width_right = 3
	return box


static func panel(fill := PANEL, border := GOLD_DIM) -> StyleBoxFlat:
	var box := _box(fill, border)
	box.border_width_left = 2
	box.border_width_right = 2
	box.set_content_margin_all(20)
	return box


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
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus"]:
		var box: StyleBoxFlat = node.get_theme_stylebox(state)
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
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.1, 0.1, 0.14)
	var front := StyleBoxFlat.new()
	front.bg_color = color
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
	frame.add_theme_stylebox_override(&"panel", panel(fill, border))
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
