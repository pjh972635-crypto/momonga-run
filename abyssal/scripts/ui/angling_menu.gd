class_name AnglingMenu
extends Modal
## 심연 낚시. 미끼마다 무엇이 얼마나 자주 무는지 모두 적어 두고, 하나를 골라 드리운다.
## 결과는 드리우는 순간 정해져 저장된다. 창은 그것이 떠오르는 모습을 보여 줄 뿐이다.

const BOX := Vector2(400, 610)
const COLUMN := 118.0
## 무는 것이 떠오르는 데 걸리는 시간. 누르면 건너뛴다.
const CLIMB := 2.3

var catch_id: StringName = &""

var _water := ColorRect.new()
var _paint := ShaderMaterial.new()
var _rows: Dictionary[StringName, PanelContainer] = {}
var _baits: Array[Button] = []
var _word: Label
var _leave: Button
var _tween: Tween
var _dip := 0.0


func _init() -> void:
	dim = 0.88


func _fill() -> void:
	column.add_child(UiStyle.label("심연 낚시", UiStyle.HEAD_FONT, UiStyle.SIZE_TITLE, UiStyle.GOLD))
	_word = UiStyle.label("", UiStyle.BODY_FONT, 21, UiStyle.TEXT_DIM.lightened(0.15))
	column.add_child(_word)
	column.add_child(UiStyle.rule())
	var row := UiStyle.row(column, 22)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override(&"panel", UiStyle.panel(Color(0.03, 0.03, 0.06, 1.0), UiStyle.GOLD_DIM, true))
	row.add_child(frame)
	_paint.shader = preload("res://shaders/angling.gdshader")
	_paint.set_shader_parameter(&"box", BOX)
	_paint.set_shader_parameter(&"power", 0.0)
	_water.material = _paint
	_water.custom_minimum_size = BOX
	frame.add_child(_water)
	var line := Control.new()
	line.draw.connect(_draw_line.bind(line))
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_water.add_child(line)
	line.set_anchors_preset(Control.PRESET_FULL_RECT)
	var side := UiStyle.card(row, Vector2(880, BOX.y + 40))
	_table(side)
	_leave = add_button("돌아가기", close)
	_refresh()


func _table(side: Control) -> void:
	var head := UiStyle.row(side, 0)
	var title := UiStyle.label("무엇이 무는가", UiStyle.HEAD_FONT, 22, UiStyle.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_child(title)
	for bait in Angling.BAITS:
		var name_ := UiStyle.label(bait.name, UiStyle.BODY_FONT, 17, bait.color)
		name_.custom_minimum_size.x = COLUMN
		head.add_child(name_)
	for id in Angling.TABLE:
		var fish: Dictionary = Angling.TABLE[id]
		var plate := PanelContainer.new()
		plate.add_theme_stylebox_override(&"panel", UiStyle.panel(Color(fish.color.r * 0.08, fish.color.g * 0.08, fish.color.b * 0.1, 0.75), Color(fish.color, 0.14)))
		side.add_child(plate)
		_rows[id] = plate
		var inner := UiStyle.row(plate, 12)
		inner.add_child(UiStyle.icon(fish.icon, 34, fish.color))
		var words := UiStyle.column(inner, 0, 0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_child(UiStyle.text(fish.name, (fish.color as Color).lightened(0.3), 19, UiStyle.HEAD_FONT))
		words.add_child(UiStyle.text(fish.note, UiStyle.TEXT_DIM.lightened(0.12), 15))
		for bait in Angling.BAITS.size():
			var odds: float = fish.odds[bait]
			var number := UiStyle.label("%s%%" % String.num(odds, 1) if odds > 0.0 else "–", UiStyle.BODY_FONT, 19, UiStyle.TEXT if odds > 0.0 else UiStyle.TEXT_DIM.darkened(0.3))
			number.custom_minimum_size.x = COLUMN
			number.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			inner.add_child(number)
	var foot := UiStyle.row(side, 14)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in Angling.BAITS.size():
		var button := UiStyle.button("", cast.bind(i))
		button.custom_minimum_size = Vector2(268, 62)
		button.set_meta(&"bait", i)
		foot.add_child(button)
		_baits.append(button)


func _refresh() -> void:
	var held := Angling.held()
	for i in _baits.size():
		var bait: Dictionary = Angling.BAITS[i]
		_baits[i].text = "%s    금화 %d" % [bait.name, bait.cost]
		_baits[i].disabled = not Angling.can_cast(i)
	if held:
		_word.text = "건져 둔 것    %s  ·  %s" % [held.name, held.note]
		_word.add_theme_color_override(&"font_color", (held.color as Color).lightened(0.3))
	elif Angling.is_spent():
		_word.text = "이번에는 더 물지 않는다. 한 판을 다녀오면 다시 드리울 수 있다"
	else:
		_word.text = "한 판에 한 번만 드리운다. 건진 것은 다음 판의 첫머리에 풀린다    ·    가진 금화 %d" % Profile.gold


func cast(bait: int) -> void:
	if catch_id or not Angling.can_cast(bait):
		return
	catch_id = Angling.cast(bait)
	for button in _baits:
		button.disabled = true
	_word.text = "……"
	_leave.text = "건너뛰기"
	_leave.disabled = false
	Sfx.play(&"dodge", -10.0)
	var fish: Dictionary = Angling.TABLE[catch_id]
	_tween = create_tween()
	_tween.tween_callback(func() -> void: _paint.set_shader_parameter(&"ripple", 1.0))
	_tween.tween_interval(0.55)
	# 흐린 빛이 떠오르며 등급의 빛깔을 하나씩 지난다.
	var steps: Array[Color] = [Color(0.6, 0.6, 0.66)]
	for id in Angling.TABLE:
		if Angling.TABLE[id].tier <= fish.tier and Angling.TABLE[id].tier > 0:
			steps.append(Angling.TABLE[id].color)
	steps[-1] = fish.color
	_paint.set_shader_parameter(&"tone", steps[0])
	_tween.tween_property(_paint, "shader_parameter/power", 0.55, 0.3).from(0.0)
	_tween.parallel().tween_method(_climb.bind(steps), 0.0, 1.0, CLIMB).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_land)


func _climb(ratio: float, steps: Array[Color]) -> void:
	_paint.set_shader_parameter(&"rise", ratio * 0.94)
	_paint.set_shader_parameter(&"power", 0.45 + ratio * 0.5)
	_paint.set_shader_parameter(&"tone", steps[mini(int(ratio * steps.size()), steps.size() - 1)])
	_dip = sin(ratio * 34.0) * ratio


func _land() -> void:
	_tween = null
	_dip = 0.0
	var fish: Dictionary = Angling.TABLE[catch_id]
	var empty := catch_id == &"empty"
	_paint.set_shader_parameter(&"rise", 1.0)
	_paint.set_shader_parameter(&"tone", fish.color)
	_paint.set_shader_parameter(&"ripple", 0.0)
	create_tween().tween_property(_paint, "shader_parameter/power", 0.0 if empty else 0.9, 0.5).from(0.5 if empty else 2.6)
	Sfx.play(&"deny" if empty else &"achievement" if fish.tier >= 3 else &"card_flip", -6.0)
	for id in _rows:
		_rows[id].modulate.a = 1.0 if id == catch_id else 0.32
	var box: OrnateBox = _rows[catch_id].get_theme_stylebox(&"panel").duplicate()
	box.border = fish.color
	box.halo = 1.0
	_rows[catch_id].add_theme_stylebox_override(&"panel", box)
	_leave.text = "챙겨 둔다" if not empty else "돌아가기"
	_refresh()
	if empty:
		_word.text = "빈 바늘이 올라왔다"
	_leave.grab_focus()


func close() -> void:
	if _tween:
		_tween.kill()
		_land()
		return
	super()


## 낚싯대 끝에서 내려온 줄과 찌.
func _draw_line(on: Control) -> void:
	var at := Vector2(BOX.x * 0.5, BOX.y * 0.2 + _dip * 7.0)
	on.draw_line(Vector2(BOX.x * 0.92, -2), Vector2(BOX.x * 0.6, 26), Color(0.42, 0.32, 0.22), 7.0, true)
	var points: PackedVector2Array = []
	for i in 13:
		var t := i / 12.0
		points.append(Vector2(BOX.x * 0.6, 26).lerp(at, t) + Vector2(0, sin(t * PI) * 12.0))
	on.draw_polyline(points, Color(0.8, 0.8, 0.9, 0.7), 1.5, true)
	on.draw_circle(at, 9.0, Color(0.86, 0.3, 0.26), true, -1.0, true)
	on.draw_circle(at + Vector2(0, -4), 5.5, Color(0.95, 0.92, 0.86), true, -1.0, true)


func _process(_delta: float) -> void:
	_water.get_child(0).queue_redraw()
	if _tween == null:
		_dip = sin(Time.get_ticks_msec() * 0.0021) * 0.35
