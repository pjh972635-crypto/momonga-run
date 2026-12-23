class_name SmithMenu
extends Modal
## 대장간: 장착 중인 장비를 금화로 강화한다.


func _fill() -> void:
	clear_column()
	column.add_child(UiStyle.label("대장간", UiStyle.HEAD_FONT, 46, UiStyle.GOLD))
	column.add_child(UiStyle.label("금화  %d" % Profile.gold, UiStyle.BODY_FONT, 22))
	column.add_child(UiStyle.gap(8))
	if Profile.equipped.is_empty():
		column.add_child(UiStyle.label("장착한 장비가 없다.", UiStyle.BODY_FONT, 21, UiStyle.TEXT_DIM))
	for slot in ItemFactory.SLOTS:
		if not Profile.equipped.has(slot):
			continue
		var item: Dictionary = Profile.equipped[slot]
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 20)
		row.add_child(ItemButton.create(item))
		var next: Dictionary = item.duplicate()
		next.upgrade += 1
		var maxed: bool = item.upgrade >= ItemFactory.MAX_UPGRADE
		var text := "%s\n전투력 %.1f" % [ItemFactory.title(item), ItemFactory.score(item)]
		if not maxed:
			text += "  →  %.1f" % ItemFactory.score(next)
		var info := UiStyle.label(text, UiStyle.BODY_FONT, 20, ItemFactory.color(item))
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		info.custom_minimum_size.x = 320
		row.add_child(info)
		var cost := ItemFactory.upgrade_cost(item)
		var button := UiStyle.button("최대 강화" if maxed else "강화  %d" % cost, func() -> void:
			if Profile.upgrade(item):
				Sfx.play(&"upgrade", -3.0)
				Profile.save()
				_fill.call_deferred())
		button.custom_minimum_size.x = 200
		button.disabled = maxed or Profile.gold < cost
		row.add_child(button)
		column.add_child(row)
	column.add_child(UiStyle.gap(12))
	add_button("닫기", close, true)
