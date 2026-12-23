class_name RegionMenu
extends Modal
## 거점의 관문: 갈 지역을 고른다.

signal chosen(id: StringName)


func _fill() -> void:
	column.add_child(UiStyle.label("어디로 내려갈까", UiStyle.HEAD_FONT, 44, UiStyle.GOLD))
	column.add_child(UiStyle.gap(8))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 18)
	column.add_child(row)
	var latest: Button = null
	for region in RegionData.ordered():
		var button := _card(region)
		row.add_child(button)
		if region.is_open():
			latest = button
	if latest:
		latest.grab_focus.call_deferred()
	column.add_child(UiStyle.gap(10))
	add_button("돌아가기", close)


func _card(region: RegionData) -> Button:
	var open := region.is_open()
	var card := UiStyle.button("", func() -> void:
		close()
		chosen.emit(region.id))
	card.custom_minimum_size = Vector2(330, 470)
	card.disabled = not open
	card.set_meta(&"id", region.id)
	var tone := region.accent if open else UiStyle.TEXT_DIM
	card.add_theme_stylebox_override(&"normal", UiStyle.panel(Color(tone.r * 0.1, tone.g * 0.1, tone.b * 0.12, 0.95), tone.darkened(0.45)))
	card.add_theme_stylebox_override(&"disabled", UiStyle.panel(Color(0.03, 0.03, 0.04, 0.9), Color(0.2, 0.2, 0.22)))
	var lit := UiStyle.panel(Color(tone.r * 0.2, tone.g * 0.2, tone.b * 0.22, 0.97), tone)
	for state: StringName in [&"hover", &"focus", &"pressed"]:
		card.add_theme_stylebox_override(state, lit)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 20)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 10)
	card.add_child(box)
	box.add_child(UiStyle.icon(region.icon if open else preload("res://assets/icons/padlock.svg"), 96, tone))
	box.add_child(UiStyle.label(region.display_name, UiStyle.HEAD_FONT, 30, tone.lightened(0.25)))
	var text := region.description
	if not open:
		text = "%s의 주인을 쓰러뜨리면 길이 열린다." % Database.region(region.unlock_after).display_name
	var body := UiStyle.label(text, UiStyle.BODY_FONT, 18, UiStyle.TEXT if open else UiStyle.TEXT_DIM)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = 280
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(body)
	if open:
		var clears: int = Profile.region_clears.get(String(region.id), 0)
		var pages := PageData.of_region(region.id)
		var found := pages.filter(func(page: PageData) -> bool: return Profile.pages.has(String(page.id))).size()
		for line: String in ["돌파 %d회" % clears if clears else "아직 돌파하지 못했다", "기록 조각 %d / %d" % [found, pages.size()], "금화 ×%.1f   좋은 장비 ×%.1f" % [region.gold_mult, 1.0 + region.luck]]:
			box.add_child(UiStyle.label(line, UiStyle.BODY_FONT, 16, UiStyle.TEXT_DIM))
	return card
