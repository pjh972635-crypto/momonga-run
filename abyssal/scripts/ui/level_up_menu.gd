class_name LevelUpMenu
extends Modal
## 레벨업 능력 선택. 숫자키 1~3으로도 고를 수 있다.

var choices: Array[BoonData] = []
var _class_data: ClassData


func _init() -> void:
	dismissible = false


func _fill() -> void:
	var owned := {}
	var player: Player = get_tree().get_first_node_in_group(&"player")
	owned.assign(Run.boons)
	_class_data = player.class_data
	choices = BoonData.offer(owned, player.effects, player.class_data.id, Run.rng)
	if choices.is_empty():
		Run.echo_power(Run.pending_choices)
		Run.pending_choices = 0
		close.call_deferred()
		return
	column.add_child(UiStyle.label("심연이 힘을 건넨다", UiStyle.HEAD_FONT, 50, UiStyle.GOLD))
	column.add_child(UiStyle.label("하나를 선택하라" if Run.pending_choices <= 1 else "하나를 선택하라  (남은 선택 %d)" % Run.pending_choices, UiStyle.BODY_FONT, 21, UiStyle.TEXT_DIM))
	column.add_child(UiStyle.gap(18))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 26)
	column.add_child(row)
	for i in choices.size():
		row.add_child(_card(choices[i], i))
	Sfx.play(&"boon_open", -5.0)


func _card(boon: BoonData, index: int) -> Button:
	var card := UiStyle.button("", choose.bind(index))
	card.custom_minimum_size = Vector2(330, 420)
	var special := boon.effect != &""
	var accent := Color(0.6, 0.95, 0.75) if boon.skill else Color(1.0, 0.68, 0.32) if special else Color(0.72, 0.8, 0.95)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 26)
	box.add_theme_constant_override(&"separation", 14)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(box)
	box.add_child(UiStyle.icon(boon.icon, 112, accent))
	box.add_child(UiStyle.label(boon.display_name, UiStyle.HEAD_FONT, 30, accent))
	var stack: int = Run.boons.get(boon.id, 0)
	var kind := "스킬 강화" if boon.skill else "특수 효과" if special else "능력치"
	box.add_child(UiStyle.label(kind if boon.max_stacks == 1 else "%s   %d / %d" % [kind, stack + 1, boon.max_stacks], UiStyle.BODY_FONT, 17, UiStyle.TEXT_DIM))
	var builds := _builds_of(boon)
	box.add_child(UiStyle.label(builds, UiStyle.BODY_FONT, 16, _class_data.power_color if builds else UiStyle.TEXT_DIM))
	var text := boon.description
	for stat in boon.mods:
		text += ("\n" if text else "") + Stats.describe(stat, boon.mods[stat])
	var body := UiStyle.label(text, UiStyle.BODY_FONT, 20)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(body)
	box.add_child(UiStyle.label(str(index + 1), UiStyle.TITLE_FONT, 22, UiStyle.GOLD_DIM))
	return card


## "빌드 이름 (모은 수/필요 수)". 고르면 채워질 수를 보여준다.
func _builds_of(boon: BoonData) -> String:
	var names: PackedStringArray = []
	for build in _class_data.builds:
		if boon.tags.has(build.id):
			names.append("%s %d/%d" % [build.display_name, mini(build.count(Run.boons) + 1, BuildData.THRESHOLD), BuildData.THRESHOLD])
	return "  ".join(names)


func choose(index: int) -> void:
	if index >= choices.size() or is_queued_for_deletion():
		return
	var before := _active_builds()
	Run.add_boon(choices[index].id)
	for build in _active_builds():
		if not before.has(build):
			Events.toast.emit("빌드 완성: %s (%s)" % [build.display_name, build.bonus_text()], build.icon, _class_data.power_color)
	Run.pending_choices -= 1
	Sfx.play(&"boon_pick", -3.0)
	close()


func _active_builds() -> Array[BuildData]:
	return _class_data.builds.filter(func(build: BuildData) -> bool: return build.count(Run.boons) >= BuildData.THRESHOLD)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var index := int(event.physical_keycode) - KEY_1
		if index >= 0 and index < choices.size():
			get_viewport().set_input_as_handled()
			choose(index)
