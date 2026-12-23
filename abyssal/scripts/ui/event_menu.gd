class_name EventMenu
extends Modal
## 사건방의 이야기와 선택지.

signal chosen(choice: Dictionary)

var event: EventData


func _fill() -> void:
	var accent := Run.region().accent
	var box := UiStyle.card(column, Vector2(860, 0), accent.darkened(0.35))
	box.add_theme_constant_override(&"separation", 14)
	box.add_child(UiStyle.label(event.title, UiStyle.HEAD_FONT, 42, accent.lightened(0.25)))
	box.add_child(UiStyle.rule(0.0, accent.darkened(0.3)))
	var text := UiStyle.label(event.text, UiStyle.BODY_FONT, 22)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(text)
	box.add_child(UiStyle.label("가진 금화  %d" % Run.gold, UiStyle.BODY_FONT, 19, UiStyle.GOLD))
	for choice in event.choices:
		var open := EventData.affordable(choice)
		var button := UiStyle.button("", _pick.bind(choice))
		button.custom_minimum_size = Vector2(800, 88)
		button.disabled = not open
		box.add_child(button)
		var lines := UiStyle.column(button, 0, 2)
		lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
		lines.alignment = BoxContainer.ALIGNMENT_CENTER
		lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lines.add_child(UiStyle.label(choice.label, UiStyle.HEAD_FONT, 24, UiStyle.TEXT if open else UiStyle.TEXT_DIM))
		lines.add_child(UiStyle.label(choice.note if open else choice.note + "   (금화가 모자라다)", UiStyle.BODY_FONT, 17, UiStyle.TEXT_DIM.lightened(0.15) if open else UiStyle.BAD))
	add_button("나중에 결정한다", close)


func _pick(choice: Dictionary) -> void:
	close()
	chosen.emit(choice)
