class_name EventMenu
extends Modal
## 사건방의 이야기와 선택지.

signal chosen(choice: Dictionary)

var event: EventData


func _init() -> void:
	shelters = true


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
	for choice in event.options():
		if choice.has("own"):
			_own(box, choice)
			continue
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


## 직업만의 답은 그 직업의 빛깔과 얼굴로 따로 띄운다.
func _own(box: Container, choice: Dictionary) -> void:
	var story := StoryData.of(Profile.class_id)
	var tone: Color = Database.table("classes")[Profile.class_id].rim_color.lerp(Color.WHITE, 0.25)
	var button := UiStyle.button("", _pick.bind(choice))
	button.custom_minimum_size = Vector2(800, 100)
	box.add_child(button)
	var stripe := ColorRect.new()
	stripe.color = tone
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(stripe)
	stripe.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	stripe.offset_right = 6
	var lines := UiStyle.column(button, 0, 1)
	lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_child(UiStyle.label(story.hero + ("" if Profile.has_seen(choice.own) else "  !"), UiStyle.HEAD_FONT, 17, tone))
	lines.add_child(UiStyle.label(choice.label, UiStyle.HEAD_FONT, 25, UiStyle.TEXT))
	lines.add_child(UiStyle.label(choice.note, UiStyle.BODY_FONT, 17, UiStyle.TEXT_DIM.lightened(0.15)))


func _pick(choice: Dictionary) -> void:
	close()
	chosen.emit(choice)
