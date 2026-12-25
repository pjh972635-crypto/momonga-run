class_name FateCard
extends Control
## 뽑기판의 한 장. 뒷면으로 놓였다가 뒤집힌다. 뒷면의 빛이 등급을 귀띔하지만, 뒤집히며 더 높은 색으로 바뀌기도 한다.

signal chosen()

const GLOW := preload("res://shaders/card_glow.gdshader")

## 휴대폰은 좌우가 남고 글씨가 작아진다. 넓은 카드에 큰 글씨를 쓴다.
static var BOX: Vector2:
	get:
		return Vector2(432, 436) if Controls.touch else Vector2(336, 468)

var boon: BoonData
## 뒷면이 귀띔하는 등급. 진짜보다 높게 속이지는 않는다.
var omen := 0
var is_open := false
## 귀퉁이에 붙는 한마디. 맡긴 장이면 적힌다.
var ribbon := ""
var card: Button
var _class_data: ClassData
var _back: Control
var _face: Control
var _glow: ShaderMaterial
var _pulse := 0.0
var _picked := false
var _tween: Tween


static func make(data: BoonData, class_data: ClassData, hint: int, note := "") -> FateCard:
	var node := FateCard.new()
	node.boon = data
	node.omen = mini(hint, data.tier)
	node.ribbon = note
	node._class_data = class_data
	node.custom_minimum_size = BOX
	return node


func _ready() -> void:
	card = UiStyle.button("", func() -> void: chosen.emit())
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.pivot_offset = BOX * 0.5
	add_child(card)
	_build_back()


func _paint(tier: int) -> void:
	var accent := BoonData.TIER_COLORS[tier]
	UiStyle.paint(card, Color(accent.r * 0.1, accent.g * 0.1, accent.b * 0.12, 0.97), accent.darkened(0.3 - 0.07 * tier), 16.0)
	for state: StringName in [&"normal", &"hover", &"pressed"]:
		var frame: OrnateBox = card.get_theme_stylebox(state)
		frame.inner = true
		frame.studs = tier >= BoonData.Tier.RARE
		frame.line = 1.8 + 0.5 * tier
		frame.halo = maxf(frame.halo, [0.0, 0.0, 0.5, 1.0, 1.6][tier])


func _add_glow(tier: int) -> void:
	var glow := ColorRect.new()
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow = ShaderMaterial.new()
	_glow.shader = GLOW
	_glow.set_shader_parameter(&"tone", BoonData.TIER_COLORS[tier])
	_glow.set_shader_parameter(&"tier", float(tier))
	_glow.set_shader_parameter(&"box", BOX)
	glow.material = _glow
	card.add_child(glow)


## 뒷면: 감긴 눈과 겹친 마름모. 아직 뜨지 않은 운.
func _build_back() -> void:
	_paint(omen)
	_add_glow(omen)
	_back = Control.new()
	_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.draw.connect(_draw_back)
	card.add_child(_back)


func _draw_back() -> void:
	draw_eye(_back, BoonData.TIER_COLORS[omen], (0.5 + 0.5 * sin(_pulse * 9.0)) * float(_pulse > 0.0))


static func draw_eye(back: Control, tone: Color, beat: float) -> void:
	var middle := BOX * 0.5
	for i in 5:
		var reach := Vector2(132.0 - i * 24.0, 196.0 - i * 36.0)
		var shape := PackedVector2Array([middle + Vector2(0, -reach.y), middle + Vector2(reach.x, 0), middle + Vector2(0, reach.y), middle + Vector2(-reach.x, 0), middle + Vector2(0, -reach.y)])
		back.draw_polyline(shape, Color(tone, 0.16 + 0.1 * i + 0.25 * beat), 1.6, true)
	var lid: PackedVector2Array = []
	for i in 25:
		var x := lerpf(-1.0, 1.0, i / 24.0)
		lid.append(middle + Vector2(x * 46.0, 14.0 * (1.0 - x * x)))
	back.draw_polyline(lid, tone, 3.0, true)
	for i in 5:
		var x := (i - 2) * 0.42
		var from := middle + Vector2(x * 46.0, 14.0 * (1.0 - x * x))
		back.draw_line(from, from + Vector2(x * 13.0, 13.0 - absf(x) * 4.0), tone, 2.4, true)
	for corner: Vector2 in [Vector2(34, 34), Vector2(BOX.x - 34, 34), BOX - Vector2(34, 34), Vector2(34, BOX.y - 34)]:
		OrnateBox._diamond(back.get_canvas_item(), corner, 7.0, Color(tone, 0.7))


## 두 장의 색이 같을 때, 남은 한 장이 뒤집히기 전의 두근거림.
func tremble(seconds: float) -> void:
	_tween = create_tween()
	_tween.tween_method(func(value: float) -> void:
		_pulse = value
		card.rotation = sin(value * 60.0) * 0.012 * value
		card.scale = Vector2.ONE * (1.0 + 0.05 * value)
		_back.queue_redraw(), 0.0, 1.0, seconds)
	_tween.tween_callback(func() -> void: card.rotation = 0.0)


func flip(at_once := false) -> void:
	if is_open:
		return
	is_open = true
	if _tween:
		_tween.kill()
	card.rotation = 0.0
	if at_once:
		_show_face()
		card.scale = Vector2.ONE
		return
	_tween = create_tween()
	if omen < boon.tier:
		# 뒷면의 빛이 갈라지며 더 높은 색이 새어 나온다.
		_tween.tween_method(func(value: float) -> void:
			_glow.set_shader_parameter(&"tone", BoonData.TIER_COLORS[omen].lerp(boon.color(), value))
			_glow.set_shader_parameter(&"flash", value * 0.9)
			card.position.x = sin(value * 40.0) * 5.0 * (1.0 - value), 0.0, 1.0, 0.24)
	_tween.tween_property(card, "scale:x", 0.0, 0.08).set_ease(Tween.EASE_IN)
	_tween.tween_callback(func() -> void:
		_show_face()
		Sfx.play(&"card_flip", -6.0, 0.05)
		if boon.tier >= BoonData.Tier.LEGENDARY:
			Sfx.play(&"achievement" if boon.tier == BoonData.Tier.LEGENDARY else &"secret", -4.0))
	_tween.tween_property(card, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if boon.tier >= BoonData.Tier.RARE:
		_tween.parallel().tween_method(_flash, 0.35 * (boon.tier - 1), 0.0, 0.35 + 0.2 * (boon.tier - 1))


func _flash(value: float) -> void:
	_glow.set_shader_parameter(&"flash", value)


func _show_face() -> void:
	for child in card.get_children():
		card.remove_child(child)
		child.queue_free()
	var tier := boon.tier
	var accent := boon.color()
	_paint(tier)
	_add_glow(tier)
	_face = UiStyle.column(card, 0, 5)
	_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 20)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kind := "둘이서" if boon.asks == &"pair" else "운을 다룬다" if boon.tags.has(ClassData.LUCK.id) else "스킬 강화" if boon.skill else "특수 효과" if boon.effect else "능력치"
	_face.add_child(UiStyle.label(BoonData.TIER_NAMES[tier], UiStyle.HEAD_FONT, font(23), accent.lightened(0.1)))
	_face.add_child(UiStyle.label(ribbon if ribbon else kind, UiStyle.BODY_FONT, font(15), UiStyle.GOLD_BRIGHT if ribbon else accent.lerp(UiStyle.TEXT_DIM, 0.6)))
	_face.add_child(UiStyle.icon(boon.icon, 84 if Controls.touch else 96, accent.lightened([0.12, 0.12, 0.15, 0.55, 0.75][tier])))
	_face.add_child(UiStyle.label(boon.display_name, UiStyle.HEAD_FONT, font(28), accent.lightened(0.3)))
	if boon.max_stacks > 1:
		_face.add_child(_pips(Run.boons.get(boon.id, 0), boon.max_stacks, accent))
	_face.add_child(UiStyle.rule(0.0, accent.darkened(0.4)))
	var body := UiStyle.label(words(boon), UiStyle.BODY_FONT, font(20))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_face.add_child(body)
	for note: Array in progress(boon, _class_data):
		_face.add_child(UiStyle.label(note[0], UiStyle.BODY_FONT, font(16), note[1]))
	var mark := CardBook.rim(String(boon.id))
	if mark >= CardBook.Rim.SILVER or CardBook.is_new(boon):
		var top := Control.new()
		top.set_anchors_preset(Control.PRESET_FULL_RECT)
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.draw.connect(_draw_mark.bind(top, mark))
		card.add_child(top)


static func font(points: int) -> int:
	return roundi(points * 1.27) if Controls.touch else points


static func words(boon: BoonData) -> String:
	var text := boon.description
	var worth := Run.fortune.worth(boon)
	for stat in worth:
		text += ("\n" if text else "") + Stats.describe(stat, worth[stat])
	return text


## 고른 장은 떠오르고 나머지는 가라앉는다.
func pick(on: bool, any: bool) -> void:
	_picked = on
	var move := create_tween().set_parallel()
	move.tween_property(card, "position:y", -16.0 if on else 0.0, 0.12)
	move.tween_property(card, "modulate", Color.WHITE if on or not any else Color(0.55, 0.55, 0.6), 0.12)


## 걸다가 깨졌다.
func shatter() -> void:
	var fall := create_tween().set_parallel()
	fall.tween_property(card, "scale", Vector2(1.15, 0.0), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	fall.tween_property(card, "modulate", Color(1.0, 0.25, 0.2, 0.0), 0.3)


## 패첩의 테. 한 번도 가져 보지 않은 카드면 귀퉁이에 적어 준다.
func _draw_mark(top: Control, mark: CardBook.Rim) -> void:
	SmallCard.draw_rim(top, Rect2(Vector2.ZERO, BOX), mark, 16.0)
	if mark == CardBook.Rim.NONE:
		top.draw_string(UiStyle.HEAD_FONT, Vector2(BOX.x - 92.0, 38.0), "새 카드", HORIZONTAL_ALIGNMENT_RIGHT, 72.0, font(16), UiStyle.GOLD_BRIGHT)


## 이 증강을 얻으면 나아가는 시너지. 깨어나는 것이 먼저, 셋까지.
static func progress(boon: BoonData, class_data: ClassData) -> Array:
	var after := Run.boons.duplicate()
	after[boon.id] = after.get(boon.id, 0) + 1
	var wakes := []
	var grows := []
	for build in class_data.lines():
		var have := build.count(after)
		if have == build.count(Run.boons):
			continue
		if build.rank(after) > build.rank(Run.boons):
			wakes.append(["%s 깨어남!" % build.display_name if build.rank(after) == 1 else "%s 극의!" % build.display_name, UiStyle.GOLD_BRIGHT])
		elif have <= BuildData.MASTERY:
			grows.append(["%s  %d / %d" % [build.display_name, have, build.goal(Run.boons)], class_data.power_color.lightened(0.15)])
	for fusion in FusionData.of(class_data.id):
		var have := fusion.progress(after)
		if have == fusion.progress(Run.boons):
			continue
		if fusion.is_awake(after):
			wakes.push_front(["융합  %s 깨어남!" % fusion.display_name, fusion.color.lightened(0.25)])
		else:
			grows.append(["융합  %s  %d / %d" % [fusion.display_name, have, FusionData.NEED * 2], fusion.color.lerp(UiStyle.TEXT, 0.3)])
	return (wakes + grows).slice(0, 3)


## 모은 단계. 이번에 얻으면 채워질 칸은 테두리로 보인다.
static func _pips(have: int, top: int, color: Color) -> Control:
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
