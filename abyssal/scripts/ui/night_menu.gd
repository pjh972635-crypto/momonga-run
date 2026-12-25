class_name NightMenu
extends Modal
## 내려가기 전: 어느 밤에 내려갈지 고른다. 밤마다 하나씩 더 어려워지고, 이기면 다음 밤이 열린다.

signal chosen()
## 오늘의 판으로 간다.
signal turned_daily()

const LEFT := Vector2(470, 700)
const RIGHT := Vector2(800, 700)

## 둘이 내려가는가. 열린 밤을 따로 센다.
var pair := false
var picked := 0

var _reach := 0
var _moon: NightMoon
var _name: Label
var _note: Label
var _record: Label
var _back: Button
var _next: Button
var _rows: Array[Button] = []
var _slide: ScrollContainer


func _init() -> void:
	dim = 0.86


func _fill() -> void:
	_reach = Profile.open_night(pair)
	picked = Profile.night_now(pair)
	column.add_child(UiStyle.label("심연으로", UiStyle.HEAD_FONT, 46, UiStyle.GOLD))
	var both := UiStyle.row(column, 20)
	_fill_left(UiStyle.card(both, LEFT))
	_fill_right(UiStyle.card(both, RIGHT))
	var buttons := UiStyle.row(column, 18)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	var go := UiStyle.primary(UiStyle.button("내려간다", leave))
	go.custom_minimum_size = Vector2(300, 62)
	buttons.add_child(go)
	if not pair:
		var today := UiStyle.button("오늘의 판  %s" % ("이어서" if Bookmark.exists(true) else "·  %s" % ("끝까지" if Daily.record(Daily.today()).won else "%d걸음" % Daily.record(Daily.today()).step) if Daily.record(Daily.today()) else ""), _turn_daily)
		today.name = "Today"
		buttons.add_child(today)
	buttons.add_child(UiStyle.button("돌아가기", close))
	go.grab_focus.call_deferred()
	pick(picked)


func _fill_left(card: VBoxContainer) -> void:
	card.alignment = BoxContainer.ALIGNMENT_CENTER
	var row := UiStyle.row(card, 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_back = _arrow("◀", -1)
	_next = _arrow("▶", 1)
	_moon = NightMoon.create(picked, 230 if Controls.touch else 280)
	for node: Control in [_back, _moon, _next]:
		node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(node)
	_name = UiStyle.label("", UiStyle.HEAD_FONT, 44, UiStyle.TEXT)
	card.add_child(_name)
	_note = UiStyle.label("", UiStyle.BODY_FONT, 27 if Controls.touch else 21, UiStyle.TEXT)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size = Vector2(LEFT.x - 60.0, 96)
	card.add_child(_note)
	card.add_child(UiStyle.rule())
	_record = UiStyle.label("", UiStyle.BODY_FONT, 24 if Controls.touch else 19, UiStyle.TEXT_DIM.lightened(0.15))
	_record.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_record.custom_minimum_size = Vector2(LEFT.x - 60.0, 60)
	card.add_child(_record)


func _arrow(text: String, by: int) -> Button:
	var node := UiStyle.button(text, func() -> void: pick(picked + by))
	node.custom_minimum_size = Vector2(62, 96)
	return node


func _fill_right(card: VBoxContainer) -> void:
	card.add_theme_constant_override(&"separation", 3)
	var list := card
	if Controls.touch:
		# 휴대폰에서는 줄을 키우고 밀어서 본다.
		list = UiStyle.scroll(card, RIGHT - Vector2(40, 30))
		list.add_theme_constant_override(&"separation", 6)
		_slide = list.get_parent() as ScrollContainer
	for i in Night.MAX:
		var night := i + 1
		var row := UiStyle.button("", func() -> void: pick(night))
		row.custom_minimum_size = Vector2(RIGHT.x - 60.0, 88 if Controls.touch else 43)
		row.set_meta(&"night", night)
		list.add_child(row)
		_rows.append(row)


## 고른 밤까지의 것이 모두 겹친다. 앞의 줄은 밝고 뒤의 줄은 어둡다.
func _paint_row(row: Button, night: int) -> void:
	var one: Dictionary = Night.TABLE[night - 1]
	var open := night <= _reach
	var on := night <= picked
	var rule := Night.is_rule(night)
	var tone := NightMoon.tone(night)
	row.disabled = not open
	UiStyle.paint(row, Color(tone.r * 0.13, tone.g * 0.12, tone.b * 0.14, 0.95) if on else Color(0.05, 0.045, 0.07, 0.8), UiStyle.GOLD_BRIGHT if night == picked else tone.darkened(0.35) if on else Color(0.2, 0.19, 0.25), 6.0)
	UiStyle.clear(row)
	var line := UiStyle.row(row, 12)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.modulate.a = 1.0 if on else 0.72 if open else 0.42
	line.add_child(NightMoon.create(night, 58.0 if Controls.touch else 34.0) if open else _lock())
	if Controls.touch:
		var both := UiStyle.column(line, 0, 0)
		both.alignment = BoxContainer.ALIGNMENT_CENTER
		both.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for part: Array in [["%s   %s%s" % [Night.ORDER[night - 1], "◆ " if rule else "", one.name], UiStyle.HEAD_FONT, 28, UiStyle.GOLD_BRIGHT if rule else tone.lightened(0.2)], [one.text, UiStyle.BODY_FONT, 25, UiStyle.TEXT]]:
			var label := UiStyle.label(part[0], part[1], part[2], part[3])
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			both.add_child(label)
		return
	for part: Array in [[Night.ORDER[night - 1], 86.0, UiStyle.BODY_FONT, 18, UiStyle.TEXT_DIM], [("◆ " if rule else "") + one.name, 178.0, UiStyle.HEAD_FONT, 21, UiStyle.GOLD_BRIGHT if rule else tone.lightened(0.2)], [one.text, 0.0, UiStyle.BODY_FONT, 18, UiStyle.TEXT]]:
		var label := UiStyle.label(part[0], part[2], part[3], part[4])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.custom_minimum_size.x = part[1]
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(label)


func _lock() -> TextureRect:
	var node := UiStyle.icon(preload("res://assets/icons/padlock.svg"), 24, UiStyle.TEXT_DIM)
	node.custom_minimum_size.x = 58.0 if Controls.touch else 34.0
	return node


func pick(night: int) -> void:
	picked = clampi(night, Night.STORY, _reach)
	_moon.night = picked
	_name.text = Night.title(picked)
	_name.add_theme_color_override(&"font_color", NightMoon.tone(picked).lightened(0.15))
	if picked < 0:
		_note.text = "적이 덜 아프고 빨리 쓰러진다. 금화가 조금 적고, 이겨도 다음 밤은 열리지 않는다"
	elif picked == 0:
		_note.text = "아무것도 더하지 않은 심연. 끝의 목소리를 이기면 첫째 밤이 열린다"
	else:
		_note.text = "앞선 밤의 것이 모두 겹친다\n금화 +%d%%" % roundi(Night.GOLD * picked * 100.0)
	var mine := Profile.descent_record()
	var won: int = mine.get("deep2" if pair else "deep", 0)
	var past := "이 직업은 아직 끝까지 내려가지 못했다" if won == 0 else "이 직업이 이긴 가장 깊은 밤: %s" % Night.title(won - 1)
	_record.text = ("둘이서.  " if pair else "") + past + ("\n%s 이기면 다음 밤이 열린다" % UiStyle.particle(Night.title(_reach), "을", "를") if won <= Night.MAX else "\n모든 밤을 지났다")
	_back.disabled = picked <= Night.STORY
	_next.disabled = picked >= _reach
	for row in _rows:
		_paint_row(row, row.get_meta(&"night"))
	if _slide:
		_slide.set_deferred(&"scroll_vertical", maxi(0, picked - 4) * 94)


func _turn_daily() -> void:
	close()
	turned_daily.emit()


func leave() -> void:
	Profile.night = picked
	Profile.save()
	close()
	chosen.emit()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var by := int(key.physical_keycode in [KEY_D, KEY_RIGHT]) - int(key.physical_keycode in [KEY_A, KEY_LEFT])
	if by:
		get_viewport().set_input_as_handled()
		pick(picked + by)
