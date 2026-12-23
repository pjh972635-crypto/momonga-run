class_name ItemButton
extends Button
## 장비 한 칸.

const SIZE := 74.0


static func create(item: Dictionary, empty_text := "") -> ItemButton:
	var node := ItemButton.new()
	node.custom_minimum_size = Vector2.ONE * SIZE
	node.focus_mode = Control.FOCUS_NONE
	var border := ItemFactory.color(item) if item else UiStyle.GOLD_DIM * Color(1, 1, 1, 0.5)
	var fill := Color(border.r * 0.13, border.g * 0.13, border.b * 0.13, 0.9)
	var box := UiStyle.panel(fill, border)
	box.set_content_margin_all(4)
	box.cut = 8.0
	box.line = 2.2 if item else 1.2
	node.add_theme_stylebox_override(&"normal", box)
	node.add_theme_stylebox_override(&"disabled", box)
	var hover := UiStyle.panel(fill.lightened(0.12), border.lightened(0.25))
	hover.set_content_margin_all(4)
	hover.cut = 8.0
	hover.line = 2.6
	hover.halo = 0.8
	node.add_theme_stylebox_override(&"hover", hover)
	node.add_theme_stylebox_override(&"pressed", hover)
	if item:
		var picture := UiStyle.icon(ItemFactory.data(item).icon, SIZE - 22, border.lerp(Color.WHITE, 0.25))
		picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
		node.add_child(picture)
		if item.upgrade > 0:
			var level := UiStyle.label("+%d" % item.upgrade, UiStyle.BODY_FONT, 15, UiStyle.GOLD)
			level.position = Vector2(6, 2)
			node.add_child(level)
	else:
		node.text = empty_text
		node.add_theme_font_override(&"font", UiStyle.BODY_FONT)
		node.add_theme_font_size_override(&"font_size", 15)
		node.add_theme_color_override(&"font_color", UiStyle.TEXT_DIM * Color(1, 1, 1, 0.7))
	return node


## 잠금 표시와, 지금 장비보다 나을 때의 초록 화살표.
func mark(item: Dictionary, better: bool) -> void:
	if item.get("fav", false):
		var lock := UiStyle.icon(preload("res://assets/icons/padlock.svg"), 20, UiStyle.GOLD)
		lock.position = Vector2(SIZE - 25, SIZE - 25)
		add_child(lock)
	if better:
		var arrow := UiStyle.label("▲", UiStyle.BODY_FONT, 15, UiStyle.GOOD)
		arrow.position = Vector2(SIZE - 23, 1)
		add_child(arrow)
