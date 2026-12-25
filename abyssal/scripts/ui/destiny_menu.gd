class_name DestinyMenu
extends Modal
## 오늘의 운명. 셋(낚시로 한 장을 더 건졌으면 넷) 가운데 하나를 고른다. 마음에 들지 않으면 한 번은 다시 펼 수 있다.

signal chosen(id: StringName)

var offer: Array[StringName] = []
## 다시 편 횟수.
var tries := 0
var _row: HBoxContainer
var _again: Button


func _init() -> void:
	dismissible = false
	shelters = true
	dim = 0.86


func _fill() -> void:
	column.add_child(UiStyle.label("오늘의 운명", UiStyle.HEAD_FONT, FateCard.font(50), UiStyle.GOLD))
	column.add_child(UiStyle.label("하나를 고른다. 이 판이 끝날 때까지 뽑기의 규칙이 바뀐다", UiStyle.BODY_FONT, FateCard.font(21), UiStyle.TEXT_DIM.lightened(0.15)))
	column.add_child(UiStyle.rule())
	_row = UiStyle.row(column, 26)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.custom_minimum_size.y = FateCard.BOX.y + 10
	_show_myths()
	_again = add_button("", again)
	# 다음에 열릴 운명. 이 판에서 무엇을 해 볼지가 하나 더 생긴다.
	if Run.open_fates.size() < Destiny.TABLE.size():
		for id in Unlocks.nearest(1, Profile.class_id, Unlocks.FATES.keys()):
			var next := UiStyle.row(column, 0)
			next.alignment = BoxContainer.ALIGNMENT_CENTER
			next.add_child(UnlockRow.make(id, 620.0, FateCard.font(17)))
	_lay()


## 이번 판의 덱에 섞인 신화. 운명을 고르기 전에 무엇을 노릴 수 있는지 본다.
func _show_myths() -> void:
	var tone := BoonData.TIER_COLORS[BoonData.Tier.MYTHIC]
	var row := UiStyle.row(column, 20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(UiStyle.label("이번 판의 신화", UiStyle.HEAD_FONT, FateCard.font(21), tone))
	for boon in Deck.of(BoonData.Tier.MYTHIC, Profile.class_id):
		var cell := UiStyle.row(row, 7)
		cell.tooltip_text = FateCard.words(boon)
		cell.add_child(UiStyle.icon(boon.icon, 30, tone.lightened(0.3)))
		cell.add_child(UiStyle.label(boon.display_name, UiStyle.BODY_FONT, FateCard.font(18), UiStyle.TEXT))


func _lay() -> void:
	# 둘이 내려가면 저마다 다른 셋을 본다.
	offer = Destiny.offer(Run.run_seed, tries + (100 if Coop.follows() else 0), 3 + Run.more_fates, Run.open_fates, offer)
	UiStyle.clear(_row)
	for i in offer.size():
		var card := face(offer[i], pick.bind(offer[i]), i)
		_row.add_child(card)
		card.modulate.a = 0.0
		card.scale = Vector2(0.0, 1.0)
		card.pivot_offset = FateCard.BOX * 0.5
		var tween := card.create_tween()
		tween.tween_interval(0.08 + 0.12 * i)
		tween.tween_callback(func() -> void:
			card.modulate.a = 1.0
			Sfx.play(&"card_flip", -8.0, 0.05))
		tween.tween_property(card, "scale:x", 1.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_again.text = "다시 편다  (한 번)" if tries == 0 else "더는 바꿀 수 없다"
	_again.disabled = tries > 0


## 운명 한 장의 얼굴. 도감도 이것을 쓴다. index가 0 이상이면 누를 숫자를 적는다.
static func face(id: StringName, action: Callable, index := -1) -> Button:
	var fate: Dictionary = Destiny.TABLE[id]
	var tone: Color = fate.color
	var card := UiStyle.button("", action)
	card.custom_minimum_size = FateCard.BOX
	card.set_meta(&"id", id)
	UiStyle.paint(card, Color(tone.r * 0.1, tone.g * 0.1, tone.b * 0.12, 0.97), tone.darkened(0.15), 16.0)
	var glow := ColorRect.new()
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paint := ShaderMaterial.new()
	paint.shader = FateCard.GLOW
	paint.set_shader_parameter(&"tone", tone)
	paint.set_shader_parameter(&"tier", 2.0)
	paint.set_shader_parameter(&"box", FateCard.BOX)
	glow.material = paint
	card.add_child(glow)
	var box := UiStyle.column(card, 0, 14)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 26)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var picture := UiStyle.icon(fate.icon, 112, tone.lightened(0.3))
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(picture)
	box.add_child(UiStyle.label(fate.name, UiStyle.HEAD_FONT, FateCard.font(34), tone.lightened(0.35)))
	box.add_child(UiStyle.rule(180, tone))
	for line: Array in [[fate.gain, UiStyle.TEXT], [fate.cost, Color(1.0, 0.62, 0.55)]]:
		var text := UiStyle.label(line[0], UiStyle.BODY_FONT, FateCard.font(23), line[1])
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size.x = FateCard.BOX.x - 64.0
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(text)
	if index >= 0 and not Controls.touch:
		box.add_child(UiStyle.label("[%d]" % (index + 1), UiStyle.BODY_FONT, 17, UiStyle.TEXT_DIM))
	var won: int = Profile.descent_record().get("fate:" + String(id), 0)
	if won:
		box.add_child(UiStyle.label("이 운명으로 %d번 이겼다" % won, UiStyle.BODY_FONT, FateCard.font(16), UiStyle.GOLD))
	return card


func again() -> void:
	if tries > 0:
		return
	tries += 1
	_lay()


func pick(id: StringName) -> void:
	if is_queued_for_deletion():
		return
	Sfx.play(&"achievement", -6.0)
	close()
	chosen.emit(id)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.physical_keycode >= KEY_1 and key.physical_keycode < KEY_1 + offer.size():
		get_viewport().set_input_as_handled()
		pick(offer[key.physical_keycode - KEY_1])
