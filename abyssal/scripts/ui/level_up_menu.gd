class_name LevelUpMenu
extends Modal
## 레벨업 능력 선택. 숫자키 1~3으로 고르고 R로 다시 뽑는다.

const CARD := Vector2(350, 500)
const GLOW := preload("res://shaders/card_glow.gdshader")

var choices: Array[BoonData] = []
var reroll_button: Button
var _class_data: ClassData
var _player: Player
var _chips := {}


func _init() -> void:
	dismissible = false
	shelters = true


func _fill() -> void:
	_player = get_tree().get_first_node_in_group(&"player")
	_class_data = _player.class_data
	_draw_choices()
	if choices.is_empty():
		Run.echo_power(Run.pending_choices)
		Run.pending_choices = 0
		close.call_deferred()
		return
	_show()


func _draw_choices() -> void:
	var owned := {}
	owned.assign(Run.boons)
	var level := Run.choice_level()
	choices = BoonData.offer(owned, _player.effects, _class_data.id, Run.rng, 2 if Vow.on(&"narrow") else 3, level if level else Run.level, BoonData.promised(level), Run.dry)


func _show() -> void:
	clear_column()
	_chips.clear()
	var level := Run.choice_level()
	var promise := BoonData.promised(level)
	column.add_child(UiStyle.label("심연이 힘을 건넨다", UiStyle.HEAD_FONT, 46, UiStyle.GOLD))
	column.add_child(UiStyle.rule())
	var row_top := UiStyle.row(column, 26)
	row_top.alignment = BoxContainer.ALIGNMENT_CENTER
	if promise > BoonData.Tier.COMMON:
		row_top.add_child(UiStyle.label("레벨 %d의 약속   %s%s" % [level, BoonData.TIER_NAMES[promise], "" if promise == BoonData.Tier.MYTHIC else " 이상"], UiStyle.HEAD_FONT, 24, BoonData.TIER_COLORS[promise]))
	else:
		var next := BoonData.next_promise(maxi(level, Run.level))
		var coming := BoonData.promised(next)
		row_top.add_child(UiStyle.label("레벨 %d에 %s 확정" % [next, BoonData.TIER_NAMES[coming]], UiStyle.BODY_FONT, 19, BoonData.TIER_COLORS[coming].lerp(UiStyle.TEXT_DIM, 0.45)))
	if Run.pending_choices > 1:
		row_top.add_child(UiStyle.label("남은 선택 %d" % Run.pending_choices, UiStyle.BODY_FONT, 19, UiStyle.TEXT_DIM))
	column.add_child(UiStyle.gap(6))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 26)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	for i in choices.size():
		row.add_child(_card(choices[i], i))
	column.add_child(UiStyle.gap(4))
	_synergies()
	reroll_button = add_button("다시 뽑기   %d번 남음%s" % [Run.rerolls, "" if Controls.touch else "   R"], reroll)
	reroll_button.disabled = Run.rerolls <= 0
	var best: int = choices.map(func(b: BoonData) -> int: return b.tier).max()
	Sfx.play(&"boon_open", -5.0)
	if best >= BoonData.Tier.LEGENDARY:
		Sfx.play(&"achievement" if best == BoonData.Tier.LEGENDARY else &"secret", -4.0)


func reroll() -> void:
	if Run.rerolls <= 0 or is_queued_for_deletion():
		return
	Run.rerolls -= 1
	_draw_choices()
	_show()


## 지금 모으는 시너지 여섯: 빌드 셋과 융합 셋.
func _synergies() -> void:
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override(&"separation", 10)
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(strip)
	for build in _class_data.builds:
		var rank := build.rank(Run.boons)
		_chip(strip, build.id, build.icon, build.display_name, build.count(Run.boons), build.goal(Run.boons), _class_data.power_color, rank > 0)
	for fusion in FusionData.of(_class_data.id):
		_chip(strip, fusion.id, fusion.icon, fusion.display_name, fusion.progress(Run.boons), FusionData.NEED * 2, fusion.color, fusion.is_awake(Run.boons))


func _chip(strip: Control, id: StringName, icon: Texture2D, title: String, have: int, need: int, color: Color, on: bool) -> void:
	var holder := PanelContainer.new()
	holder.custom_minimum_size = Vector2(184, 62)
	var frame := OrnateBox.make(Color(color.r * 0.16, color.g * 0.16, color.b * 0.18, 0.92) if on else Color(0.05, 0.045, 0.065, 0.85), color if on else UiStyle.GOLD_DIM.darkened(0.25), 8.0)
	frame.halo = 0.8 if on else 0.0
	for side: Side in [SIDE_LEFT, SIDE_RIGHT]:
		frame.set_content_margin(side, 10)
	holder.add_theme_stylebox_override(&"panel", frame)
	strip.add_child(holder)
	var line := UiStyle.row(holder, 8)
	var tone := color.lightened(0.2) if on else color.lerp(UiStyle.TEXT_DIM, 0.35) if have else UiStyle.TEXT_DIM.darkened(0.25)
	line.add_child(UiStyle.icon(icon, 34, tone))
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(box)
	box.add_child(UiStyle.label(title, UiStyle.HEAD_FONT, 17, tone))
	var note := UiStyle.label("깨어남" if on and have >= need else "%d / %d" % [have, need], UiStyle.BODY_FONT, 14, tone)
	box.add_child(note)
	_chips[id] = holder


func _card(boon: BoonData, index: int) -> Button:
	var card := UiStyle.button("", choose.bind(index))
	card.custom_minimum_size = CARD
	card.pivot_offset = CARD * 0.5
	var accent := boon.color()
	UiStyle.paint(card, Color(accent.r * 0.1, accent.g * 0.1, accent.b * 0.12, 0.97), accent.darkened(0.3 - 0.07 * boon.tier), 16.0)
	for state: StringName in [&"normal", &"hover", &"pressed"]:
		var frame: OrnateBox = card.get_theme_stylebox(state)
		frame.inner = true
		frame.studs = boon.tier >= BoonData.Tier.RARE
		frame.line = 1.8 + 0.5 * boon.tier
		frame.halo = maxf(frame.halo, [0.0, 0.0, 0.5, 1.0, 1.6][boon.tier])
	var glow := ColorRect.new()
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = GLOW
	material.set_shader_parameter(&"tone", accent)
	material.set_shader_parameter(&"tier", float(boon.tier))
	material.set_shader_parameter(&"box", CARD)
	glow.material = material
	card.add_child(glow)
	var box := UiStyle.column(card, 0, 6)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 22)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stack: int = Run.boons.get(boon.id, 0)
	var kind := "스킬 강화" if boon.skill else "특수 효과" if boon.effect else "능력치"
	box.add_child(UiStyle.label(BoonData.TIER_NAMES[boon.tier], UiStyle.HEAD_FONT, 23, accent.lightened(0.1)))
	box.add_child(UiStyle.label(kind, UiStyle.BODY_FONT, 15, accent.lerp(UiStyle.TEXT_DIM, 0.6)))
	box.add_child(UiStyle.icon(boon.icon, 108, accent.lightened([0.12, 0.12, 0.15, 0.55, 0.75][boon.tier])))
	box.add_child(UiStyle.label(boon.display_name, UiStyle.HEAD_FONT, 29, accent.lightened(0.3)))
	if boon.max_stacks > 1:
		box.add_child(_pips(stack, boon.max_stacks, accent))
	box.add_child(UiStyle.rule(0.0, accent.darkened(0.4)))
	var text := boon.description
	for stat in boon.mods:
		text += ("\n" if text else "") + Stats.describe(stat, boon.mods[stat])
	var body := UiStyle.label(text, UiStyle.BODY_FONT, 20)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(body)
	var after := Run.boons.duplicate()
	after[boon.id] = after.get(boon.id, 0) + 1
	for note: Array in _progress_of(after):
		box.add_child(UiStyle.label(note[0], UiStyle.BODY_FONT, 16, note[1]))
	if not Controls.touch:
		box.add_child(UiStyle.label(str(index + 1), UiStyle.TITLE_FONT, 19, UiStyle.GOLD_DIM))
	# 하나씩 떠오르고, 등급이 높을수록 크게 번쩍인다.
	card.modulate.a = 0.0
	card.scale = Vector2.ONE * 0.86
	var rise := card.create_tween()
	rise.tween_interval(0.08 * index)
	rise.tween_property(card, "modulate:a", 1.0, 0.16)
	rise.parallel().tween_property(card, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if boon.tier >= BoonData.Tier.RARE:
		var strength := 0.25 * (boon.tier - 1)
		rise.parallel().tween_method(func(value: float) -> void: material.set_shader_parameter(&"flash", value), strength, 0.0, 0.3 + 0.2 * (boon.tier - 1))
	return card


## 이 능력을 고르면 나아가는 시너지. 깨어나는 것이 먼저, 셋까지.
func _progress_of(after: Dictionary) -> Array:
	var wakes := []
	var grows := []
	for build in _class_data.builds:
		var have := build.count(after)
		if have == build.count(Run.boons):
			continue
		if build.rank(after) > build.rank(Run.boons):
			wakes.append(["%s 깨어남!" % build.display_name if build.rank(after) == 1 else "%s 극의!" % build.display_name, UiStyle.GOLD_BRIGHT])
		elif have <= BuildData.MASTERY:
			grows.append(["%s  %d / %d" % [build.display_name, have, build.goal(Run.boons)], _class_data.power_color.lightened(0.15)])
	for fusion in FusionData.of(_class_data.id):
		var have := fusion.progress(after)
		if have == fusion.progress(Run.boons):
			continue
		if fusion.is_awake(after):
			wakes.push_front(["융합  %s 깨어남!" % fusion.display_name, fusion.color.lightened(0.25)])
		else:
			grows.append(["융합  %s  %d / %d" % [fusion.display_name, have, FusionData.NEED * 2], fusion.color.lerp(UiStyle.TEXT, 0.3)])
	return (wakes + grows).slice(0, 3)


## 모은 단계. 이번에 고르면 채워질 칸은 밝게 깜박이지 않고 테두리로 보인다.
func _pips(have: int, top: int, color: Color) -> Control:
	var node := Control.new()
	node.custom_minimum_size = Vector2(top * 24, 18)
	node.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.draw.connect(func() -> void:
		for i in top:
			var at := Vector2(12 + i * 24, 9)
			OrnateBox._diamond(node.get_canvas_item(), at, 8.0, color if i <= have else color.darkened(0.6))
			if i >= have:
				OrnateBox._diamond(node.get_canvas_item(), at, 5.0, Color(0.08, 0.07, 0.1)))
	return node


func choose(index: int) -> void:
	if index >= choices.size() or is_queued_for_deletion():
		return
	var picked := choices[index]
	var before := Run.boons.duplicate()
	Run.add_boon(picked.id)
	for build in _class_data.builds:
		if build.rank(Run.boons) > build.rank(before):
			var title := "시너지" if build.rank(Run.boons) == 1 else "극의"
			Events.toast.emit("%s: %s (%s)" % [title, build.display_name, build.bonus_text(build.rank(Run.boons))], build.icon, _class_data.power_color)
	for fusion in FusionData.of(_class_data.id):
		if fusion.is_awake(Run.boons) and not fusion.is_awake(before):
			Events.toast.emit("융합 시너지: %s" % fusion.display_name, fusion.icon, fusion.color)
	Run.dry = 0 if choices.any(func(b: BoonData) -> bool: return b.tier >= BoonData.Tier.LEGENDARY) else Run.dry + 1
	Run.finish_choice()
	Sfx.play(&"boon_pick", -3.0)
	close()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_R:
			get_viewport().set_input_as_handled()
			reroll()
			return
		var index := int(event.physical_keycode) - KEY_1
		if index >= 0 and index < choices.size():
			get_viewport().set_input_as_handled()
			choose(index)
