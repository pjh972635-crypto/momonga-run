class_name EventMenu
extends Modal
## 사건방의 이야기와 선택지.

signal chosen(choice: Dictionary)

var event: EventData


func _fill() -> void:
	column.add_child(UiStyle.label(event.title, UiStyle.HEAD_FONT, 44, Run.region().accent.lightened(0.25)))
	var text := UiStyle.label(event.text, UiStyle.BODY_FONT, 22)
	text.custom_minimum_size.x = 760
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(text)
	column.add_child(UiStyle.label("금화 %d" % Run.gold, UiStyle.BODY_FONT, 19, UiStyle.GOLD))
	column.add_child(UiStyle.gap(6))
	for choice in event.choices:
		var button := add_button(choice.label, _pick.bind(choice))
		button.custom_minimum_size.x = 620
		button.disabled = not EventData.affordable(choice)
		column.add_child(UiStyle.label(choice.note, UiStyle.BODY_FONT, 18, UiStyle.TEXT_DIM))
	column.add_child(UiStyle.gap(6))
	add_button("나중에 결정한다", close)


func _pick(choice: Dictionary) -> void:
	close()
	chosen.emit(choice)
