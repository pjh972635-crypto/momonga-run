class_name UnlockRow
extends HBoxContainer
## 잠긴 것 하나를 한 줄로: 그림, 이름과 여는 법, 얼마나 왔는지의 막대. 이미 열렸으면 막대 대신 하는 일을 적는다.


static func make(id: StringName, wide: float, size := 18) -> UnlockRow:
	var node := UnlockRow.new()
	node.add_theme_constant_override(&"separation", 12)
	node.alignment = BoxContainer.ALIGNMENT_CENTER
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tone := Unlocks.tone(id)
	var open := Unlocks.is_open(id)
	var picture := UiStyle.icon(Unlocks.icon(id), size * 2.0, tone.lightened(0.2) if open else tone.lerp(UiStyle.TEXT_DIM, 0.4))
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node.add_child(picture)
	var both := UiStyle.column(node, 0, 1)
	both.alignment = BoxContainer.ALIGNMENT_CENTER
	both.custom_minimum_size.x = wide - size * 2.0 - 12.0
	var head := UiStyle.row(both, 10)
	head.add_child(UiStyle.label(Unlocks.title(id), UiStyle.HEAD_FONT, size + 2, tone.lightened(0.3)))
	head.add_child(UiStyle.label(("새 " if open else "잠긴 ") + Unlocks.kind(id), UiStyle.BODY_FONT, size - 2, UiStyle.GOLD if open else UiStyle.TEXT_DIM))
	if open:
		var fate: Dictionary = Destiny.TABLE.get(id, {})
		var line := UiStyle.label(fate.gain if fate else FateCard.words(Database.boon(id)), UiStyle.BODY_FONT, size, UiStyle.TEXT)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = both.custom_minimum_size.x
		both.add_child(line)
		return node
	var now := mini(Unlocks.progress(id), Unlocks.need(id))
	head.add_child(UiStyle.label("%s   %d / %d" % [Unlocks.how(id), now, Unlocks.need(id)], UiStyle.BODY_FONT, size, UiStyle.TEXT))
	var bar := UiStyle.bar(now, Unlocks.need(id), tone.lerp(UiStyle.GOLD, 0.35), Vector2(both.custom_minimum_size.x, 7))
	both.add_child(bar)
	return node
