class_name InventoryMenu
extends Modal
## 장비와 가방. 좌클릭 장착/해제, 우클릭 판매(거점에서만).

const COLUMNS := 8

var player: Player

var _detail: VBoxContainer


func _fill() -> void:
	column.add_child(UiStyle.label("장비와 소지품", UiStyle.HEAD_FONT, 42))
	var row := HBoxContainer.new()
	row.name = "Row"
	row.add_theme_constant_override(&"separation", 24)
	column.add_child(row)
	_rebuild()
	if Controls.touch:
		add_button("닫기", close)


func _rebuild() -> void:
	var row := column.get_node("Row")
	for child in row.get_children():
		row.remove_child(child)
		child.queue_free()
	row.add_child(_equipment_panel())
	row.add_child(_bag_panel())
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", UiStyle.panel())
	panel.custom_minimum_size = Vector2(390, 560)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override(&"separation", 8)
	panel.add_child(_detail)
	row.add_child(panel)
	_show_detail({}, false)


func _equipment_panel() -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", UiStyle.panel())
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 12)
	panel.add_child(box)
	box.add_child(UiStyle.label("%s   숙련도 %d" % [player.class_data.display_name, Profile.mastery_level()], UiStyle.HEAD_FONT, 24, UiStyle.GOLD))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override(&"h_separation", 8)
	grid.add_theme_constant_override(&"v_separation", 8)
	box.add_child(grid)
	for slot in ItemFactory.SLOTS:
		var item: Dictionary = Profile.equipped.get(slot, {})
		var button := ItemButton.create(item, ItemFactory.SLOT_NAMES[slot])
		if item:
			if Controls.touch:
				button.pressed.connect(_show_detail.bind(item, true))
			else:
				button.mouse_entered.connect(_show_detail.bind(item, true))
				button.pressed.connect(_unequip.bind(slot))
		grid.add_child(button)
	box.add_child(UiStyle.gap(4))
	for line in player.stat_lines():
		var text := UiStyle.label(line, UiStyle.BODY_FONT, 19)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		box.add_child(text)
	if Run.active:
		for build in player.class_data.builds:
			var have := build.count(Run.boons)
			var on := player.active_builds.has(build.id)
			var note := UiStyle.label("%s  %d/%d%s" % [build.display_name, have, BuildData.THRESHOLD, "  발동: " + build.bonus_text() if on else ""], UiStyle.BODY_FONT, 17, player.class_data.power_color if on else UiStyle.TEXT_DIM)
			note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			box.add_child(note)
	if Run.active and Run.boons:
		var icons := HFlowContainer.new()
		icons.custom_minimum_size.x = 320
		for id in Run.boons:
			var boon := Database.boon(id)
			var picture := UiStyle.icon(boon.icon, 36, Color(1.0, 0.68, 0.32) if boon.effect else Color(0.72, 0.8, 0.95))
			picture.mouse_filter = Control.MOUSE_FILTER_STOP
			picture.tooltip_text = "%s x%d\n%s" % [boon.display_name, Run.boons[id], boon.description]
			if Controls.touch:
				picture.gui_input.connect(func(event: InputEvent) -> void:
					if event is InputEventMouseButton and event.pressed:
						_show_boon(boon))
			icons.add_child(picture)
		box.add_child(icons)
	return panel


func _bag_panel() -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", UiStyle.panel())
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 12)
	panel.add_child(box)
	box.add_child(UiStyle.label("가방  %d / %d        금화  %d" % [Profile.bag.size(), Profile.BAG_SIZE, Profile.gold + (Run.gold if Run.active else 0)], UiStyle.HEAD_FONT, 22, UiStyle.GOLD))
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override(&"h_separation", 6)
	grid.add_theme_constant_override(&"v_separation", 6)
	box.add_child(grid)
	for i in Profile.BAG_SIZE:
		if i >= Profile.bag.size():
			var empty := ItemButton.create({})
			empty.disabled = true
			grid.add_child(empty)
			continue
		var item := Profile.bag[i]
		var button := ItemButton.create(item)
		if not Profile.can_equip(item):
			button.modulate = Color(1, 1, 1, 0.4)
		if Controls.touch:
			button.pressed.connect(_show_detail.bind(item, false))
		else:
			button.mouse_entered.connect(_show_detail.bind(item, false))
			button.gui_input.connect(func(event: InputEvent) -> void: _on_bag_input(event, item))
		grid.add_child(button)
	var hint := "장비를 누르면 자세히 볼 수 있다" if Controls.touch else "좌클릭 장착" if Run.active else "좌클릭 장착      우클릭 판매"
	box.add_child(UiStyle.label(hint, UiStyle.BODY_FONT, 17, UiStyle.TEXT_DIM))
	return panel


func _on_bag_input(event: InputEvent, item: Dictionary) -> void:
	if event is not InputEventMouseButton or not event.pressed:
		return
	if event.button_index == MOUSE_BUTTON_LEFT:
		_equip(item)
	elif event.button_index == MOUSE_BUTTON_RIGHT and not Run.active:
		_sell(item)


func _equip(item: Dictionary) -> void:
	if not Profile.can_equip(item):
		Sfx.play(&"deny", -10.0)
		return
	Profile.equip(item)
	_changed()


func _unequip(slot: String) -> void:
	if Profile.unequip(slot):
		_changed()


func _sell(item: Dictionary) -> void:
	Profile.sell(item)
	_changed()


## 터치에서는 설명을 먼저 보여주고, 실제 동작은 여기 버튼으로 한다.
func _add_actions(item: Dictionary, worn: bool) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	_detail.add_child(row)
	var actions: Array[Button] = []
	if worn:
		actions.append(UiStyle.button("해제", _unequip.bind(Profile.slot_for(item))))
	else:
		if Profile.can_equip(item):
			actions.append(UiStyle.button("장착", _equip.bind(item)))
		if not Run.active:
			actions.append(UiStyle.button("판매", _sell.bind(item)))
	for button in actions:
		button.custom_minimum_size = Vector2(165, 58)
		row.add_child(button)


func _show_boon(boon: BoonData) -> void:
	for child in _detail.get_children():
		child.queue_free()
	_detail.add_child(UiStyle.label("%s x%d" % [boon.display_name, Run.boons[boon.id]], UiStyle.HEAD_FONT, 27, UiStyle.GOLD))
	var text := boon.description
	for stat in boon.mods:
		text += ("\n" if text else "") + Stats.describe(stat, boon.mods[stat])
	var body := UiStyle.label(text, UiStyle.BODY_FONT, 19)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_child(body)


func _changed() -> void:
	Sfx.play(&"equip", -5.0)
	Profile.save()
	_rebuild.call_deferred()


func _show_detail(item: Dictionary, worn: bool) -> void:
	for child in _detail.get_children():
		child.queue_free()
	if item.is_empty():
		_detail.add_child(UiStyle.label("장비를 누르면\n자세한 정보를 볼 수 있다." if Controls.touch else "장비 위에 마우스를 올리면\n자세한 정보를 볼 수 있다.", UiStyle.BODY_FONT, 19, UiStyle.TEXT_DIM))
		return
	if Controls.touch:
		_add_actions(item, worn)
	_describe(item)
	if worn:
		return
	var current: Dictionary = Profile.equipped.get(Profile.slot_for(item), {})
	if current:
		var change := ItemFactory.power(item) - ItemFactory.power(current)
		_detail.add_child(UiStyle.gap(8))
		_detail.add_child(UiStyle.label("현재 장비보다 전투력 %+d" % change, UiStyle.BODY_FONT, 19, Color(0.5, 0.95, 0.55) if change >= 0 else Color(1.0, 0.45, 0.4)))
		_describe(current)


func _describe(item: Dictionary) -> void:
	_detail.add_child(UiStyle.label(ItemFactory.title(item), UiStyle.HEAD_FONT, 27, ItemFactory.color(item)))
	_detail.add_child(UiStyle.label("%s  전투력 %d" % [ItemFactory.RARITY_NAMES[item.rarity], ItemFactory.power(item)], UiStyle.BODY_FONT, 17, UiStyle.TEXT_DIM))
	var classes := ItemFactory.data(item).classes
	if classes:
		var owners := classes.map(func(id: StringName) -> String: return Database.player_class(id).display_name)
		_detail.add_child(UiStyle.label(", ".join(owners) + " 전용", UiStyle.BODY_FONT, 16, UiStyle.TEXT_DIM if Profile.can_equip(item) else Color(1.0, 0.45, 0.4)))
	for line in ItemFactory.describe(item):
		var text := UiStyle.label(line, UiStyle.BODY_FONT, 19, Color(1.0, 0.72, 0.38) if line.begins_with("고유") else UiStyle.TEXT)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail.add_child(text)
