class_name ClassMenu
extends Modal
## 직업 선택과 관리. 새 게임과 야영지가 같은 화면을 쓴다.

signal chosen(id: StringName)

const PREVIEW := Vector2i(460, 700)
const STARS := "●●●○○○"

## 확정 버튼 문구. 야영지에서는 "이 직업으로 바꾼다"가 된다.
var confirm_text := "이 직업으로 시작"
var _data: ClassData
var _model: ModelPreview
var _tabs: Array[Button] = []
var _info: VBoxContainer
var _left_box: VBoxContainer
## 터치 화면은 글자를 크게 보이려고 설명을 네 쪽으로 나눈다.
var _page := 0
var _pages: Array[Button] = []


static func ordered() -> Array[ClassData]:
	var all: Array[ClassData] = []
	all.assign(Database.table("classes").values())
	all.sort_custom(func(a: ClassData, b: ClassData) -> bool: return a.order < b.order)
	return all


func _init() -> void:
	dim = 0.95


func _fill() -> void:
	if not Controls.touch:
		column.add_child(UiStyle.label("직업 선택", UiStyle.HEAD_FONT, 38, UiStyle.GOLD))
		column.add_child(UiStyle.rule())
	# 직업이 많으므로 한 줄에 다섯씩 두 줄로 놓는다.
	var tabs := GridContainer.new()
	tabs.columns = ceili(ordered().size() / 2.0)
	tabs.add_theme_constant_override(&"h_separation", 10)
	tabs.add_theme_constant_override(&"v_separation", 6 if Controls.touch else 8)
	tabs.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(tabs)
	for data in ordered():
		var tab := UiStyle.button(data.display_name, show_class.bind(data.id))
		tab.custom_minimum_size = Vector2(196 if Controls.touch else 224, 50)
		tab.icon = data.skills[0].icon
		tab.expand_icon = true
		tab.add_theme_constant_override(&"icon_max_width", 34)
		for state: StringName in [&"icon_normal_color", &"icon_hover_color", &"icon_pressed_color", &"icon_focus_color", &"icon_hover_pressed_color"]:
			tab.add_theme_color_override(state, data.power_color)
		tab.toggle_mode = true
		for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"hover_pressed"]:
			tab.get_theme_stylebox(state).content_margin_left = 14
			tab.get_theme_stylebox(state).content_margin_right = 14
		tab.set_meta(&"id", data.id)
		tabs.add_child(tab)
		_tabs.append(tab)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 30)
	column.add_child(row)
	if Controls.touch:
		row.add_child(_preview())
		_paged(row)
	else:
		_left_box = UiStyle.card(row, Vector2(500, 700))
		row.add_child(_preview())
		_info = UiStyle.card(row, Vector2(600, 700))
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override(&"separation", 20)
	column.add_child(buttons)
	var confirm := UiStyle.button(confirm_text, _confirm)
	confirm.name = "Confirm"
	UiStyle.primary(confirm)
	buttons.add_child(confirm)
	buttons.add_child(UiStyle.button("돌아가기", close))
	confirm.grab_focus.call_deferred()
	show_class(Profile.class_id)


func _paged(row: HBoxContainer) -> void:
	var side := _column_box(row, 700)
	side.alignment = BoxContainer.ALIGNMENT_BEGIN
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override(&"separation", 10)
	side.add_child(tabs)
	for title: String in ["소개", "이야기", "스킬", "빌드"]:
		var tab := UiStyle.button(title, _turn.bind(_pages.size()))
		tab.custom_minimum_size = Vector2(150, 50)
		tabs.add_child(tab)
		_pages.append(tab)
	_info = _column_box(side, 700)
	_left_box = _info


func _turn(page: int) -> void:
	_page = page
	for i in _pages.size():
		UiStyle.select(_pages[i], i == page)
	if page == 0:
		_show_left()
	elif page == 1:
		_show_story()
	else:
		_show_right()


func _column_box(parent: Control, width: float) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = width
	box.add_theme_constant_override(&"separation", 7)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(box)
	return box


func _preview() -> Control:
	_model = ModelPreview.create(Vector2(330, 500) if Controls.touch else Vector2(PREVIEW))
	return _model


func show_class(id: StringName) -> void:
	_data = Database.player_class(id)
	for tab in _tabs:
		tab.set_pressed_no_signal(tab.get_meta(&"id") == id)
		UiStyle.select(tab, tab.button_pressed)
	_show_model()
	if Controls.touch:
		_turn(_page)
	else:
		_show_left()
		_show_right()


func _show_model() -> void:
	_model.present(_data, _kit(), Profile.looks_of(_data.id))
	_model.swing()


## 이미 키운 직업이면 지금 입은 장비를, 아니면 시작 장비를 보여준다.
func _kit() -> Dictionary:
	if Profile.loadouts.has(String(_data.id)):
		return Profile.loadouts[String(_data.id)]
	var kit := {}
	for base in _data.start_items:
		kit[Database.item(base).slot] = {"base": String(base)}
	return kit


func _clear(box: VBoxContainer) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


func _line(box: Control, text: String, size: int, color := UiStyle.TEXT, font: Font = UiStyle.BODY_FONT) -> Label:
	var node := UiStyle.label(text, font, size, color)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(node)
	return node


func _show_left() -> void:
	_clear(_left_box)
	var box := _left_box
	_line(box, _data.display_name, 34 if Controls.touch else 58, UiStyle.GOLD, UiStyle.HEAD_FONT)
	_line(box, _data.playstyle, 21, _data.power_color)
	var story := StoryData.of(_data.id)
	if story and not Controls.touch:
		_line(box, "%s   %s" % [story.hero, story.epithet], 19, UiStyle.TEXT, UiStyle.HEAD_FONT)
		_line(box, story.background, 15, UiStyle.TEXT_DIM.lightened(0.15))
	_line(box, "난이도  " + STARS.substr(3 - _data.difficulty, 3), 19, UiStyle.TEXT_DIM)
	_line(box, _data.description, 20)
	_line(box, "+  " + _data.strength, 18, Color(0.6, 0.9, 0.6))
	_line(box, "–  " + _data.weakness, 18, Color(0.95, 0.55, 0.5))
	box.add_child(UiStyle.gap(6))
	for stat: Array in [["체력", _data.max_health, 150.0], ["공격력", _data.attack_power, 22.0], ["방어력", _data.defense, 12.0], ["이동 속도", _data.move_speed, 7.0], ["치명타", _data.crit_chance * 100.0, 26.0]]:
		_stat_bar(box, stat[0], stat[1], stat[2])
	box.add_child(UiStyle.gap(6))
	_line(box, "고유 자원  " + _data.power_name, 23, _data.power_color, UiStyle.HEAD_FONT)
	_line(box, Controls.hint(_data.power_note), 17, UiStyle.TEXT)
	_line(box, Controls.hint(_data.secondary_note), 17, UiStyle.TEXT_DIM)


## 터치 화면의 이야기 쪽: 누구이고, 누구와 함께, 어디서 시작하는가.
func _show_story() -> void:
	_clear(_info)
	var story := StoryData.of(_data.id)
	if story == null:
		return
	_line(_info, story.hero, 32, UiStyle.GOLD, UiStyle.HEAD_FONT)
	_line(_info, story.epithet, 21, _data.power_color)
	_line(_info, story.background, 21)
	_info.add_child(UiStyle.gap(8))
	_entry(story.partner_icon, story.partner, "함께 걷는 이", story.partner_note, story.partner_color)
	var set: Dictionary = PrologueStage.SETS[_data.id]
	_entry(preload("res://assets/icons/magic-gate.svg"), set.name, "이야기가 시작되는 곳", set.note, UiStyle.GOLD)


func _stat_bar(box: Control, title: String, value: float, top: float) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	var label_node := UiStyle.label(title, UiStyle.BODY_FONT, 17, UiStyle.TEXT_DIM)
	label_node.custom_minimum_size.x = 84
	label_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(label_node)
	row.add_child(UiStyle.bar(value, top, UiStyle.GOLD, Vector2(250, 12)))
	row.add_child(UiStyle.label("%d%%" % roundi(value) if title == "치명타" else ("%.1f" % value if title == "이동 속도" else str(roundi(value))), UiStyle.BODY_FONT, 17))
	box.add_child(row)


func _show_right() -> void:
	_clear(_info)
	if not Controls.touch:
		_line(_info, "스킬", 23, UiStyle.GOLD, UiStyle.HEAD_FONT)
	for skill in _data.skills if not Controls.touch or _page == 2 else []:
		var cost: PackedStringArray = ["대기 %d초" % roundi(skill.cooldown)]
		if skill.stamina_cost > 0.0:
			cost.append("기력 %d" % skill.stamina_cost)
		if skill.resource_cost > 0.0:
			cost.append("%s %d" % [_data.power_name, skill.resource_cost])
		if skill.unlock_level > 1:
			cost.append("Lv.%d 해금" % skill.unlock_level)
		_entry(skill.icon, skill.display_name, "  ·  ".join(cost), skill.description, UiStyle.GOLD)
	if Controls.touch and _page == 2:
		return
	if not Controls.touch:
		_info.add_child(UiStyle.gap(6))
		_line(_info, "추천 빌드", 23, UiStyle.GOLD, UiStyle.HEAD_FONT)
	for build in _data.builds:
		_entry(build.icon, build.display_name, "능력 %d개: %s" % [BuildData.THRESHOLD, build.bonus_text()], build.description, _data.power_color)
	for fusion in FusionData.of(_data.id):
		_entry(fusion.icon, "융합  " + fusion.display_name, fusion.recipe(), fusion.description if Controls.touch else fusion.description.get_slice(". ", 0).trim_suffix(".") + ".", fusion.color)


func _entry(icon: Texture2D, title: String, note: String, text: String, color: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	row.add_child(UiStyle.icon(icon, 64 if Controls.touch else 46, color))
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override(&"separation", 0)
	row.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 12)
	head.add_child(UiStyle.label(title, UiStyle.HEAD_FONT, 24 if Controls.touch else 19))
	head.add_child(UiStyle.label(note, UiStyle.BODY_FONT, 17 if Controls.touch else 14, UiStyle.TEXT_DIM))
	box.add_child(head)
	_line(box, text, 19 if Controls.touch else 16, UiStyle.TEXT_DIM.lightened(0.15))
	_info.add_child(row)


func _confirm() -> void:
	chosen.emit(_data.id)
	close()
