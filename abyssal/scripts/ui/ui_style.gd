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
