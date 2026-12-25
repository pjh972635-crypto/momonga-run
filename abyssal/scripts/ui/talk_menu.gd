class_name TalkMenu
extends Modal
## 화면을 멈추고 나누는 대화. 누르면 글이 마저 나오고, 다시 누르면 다음으로 넘어간다.

signal finished()
## 고른 답. 1은 빛, -1은 어둠 쪽이다.
signal chose(mind: int)

const LETTERS := 46.0
const FACE := Vector2(216, 216)

## 다시 듣는 이야기의 답은 마음에 쌓이지 않는다.
var replay := false
var lines: Array[Dictionary] = []
## 대화가 끝난 뒤 보여줄 단추: [글, 할 일]
var extras: Array[Array] = []
## 마주 선 사람. 그 사람이 말할 때 초상이 나온다.
var guest: NpcData

var _index := -1
var _shown := 0.0
var _box: PanelContainer
var _name: Label
var _text: Label
var _more: Label
var _options: VBoxContainer
var _hero_face: ModelPreview
var _guest_face: ModelPreview
var _partner_face: ModelPreview
## 마주 선 주인공의 짝
var _second_face: ModelPreview
var _emblem: TextureRect
var _halo: TextureRect
var _plate: Panel
var _others: Array[Node] = []


func _init() -> void:
	dim = 0.0
	dismissible = false


func _fill() -> void:
	var shade := TextureRect.new()
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(0.01, 0.01, 0.02, 0.0), Color(0.01, 0.01, 0.02, 0.85)])
	var texture := GradientTexture2D.new()
	texture.gradient = ramp
	texture.fill_from = Vector2(0, 0.35)
	texture.fill_to = Vector2(0, 1)
	shade.texture = texture
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	move_child(shade, 1)
	column.custom_minimum_size = Vector2(1180, 0)
	_box = PanelContainer.new()
	_box.add_theme_stylebox_override(&"panel", UiStyle.panel(Color(0.045, 0.04, 0.06, 0.94), UiStyle.GOLD_DIM, true))
	_box.custom_minimum_size = Vector2(1180, 214)
	var inner := UiStyle.column(_box, 1100, 10)
	_name = UiStyle.label("", UiStyle.HEAD_FONT, 26, UiStyle.GOLD)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	inner.add_child(_name)
	_text = UiStyle.text("", UiStyle.TEXT, 24)
	_text.custom_minimum_size = Vector2(1080, 100)
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	inner.add_child(_text)
	_options = UiStyle.column(inner, 0, 8)
	_more = UiStyle.label("", UiStyle.BODY_FONT, 16, UiStyle.TEXT_DIM)
	_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	inner.add_child(_more)
	column.add_child(_box)
	_portraits()
	_wake()
	_advance()


## 말하는 이의 얼굴. 주인공은 왼쪽, 다른 이는 오른쪽에 선다.
func _portraits() -> void:
	_plate = Panel.new()
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.size = FACE + Vector2(8, 8)
	_plate.add_theme_stylebox_override(&"panel", UiStyle.panel(Color(0.07, 0.065, 0.1, 0.92), UiStyle.GOLD_DIM, true))
	add_child(_plate)
	move_child(_plate, 2)
	var player: Player = get_tree().get_first_node_in_group(&"player")
	_hero_face = ModelPreview.create(FACE)
	_hero_face.close_up(16.0)
	_plate.add_child(_hero_face)
	_hero_face.present(player.class_data if player else Database.player_class(Profile.class_id), Profile.equipped, Profile.looks_of(Profile.class_id))
	if guest:
		_guest_face = ModelPreview.create(FACE)
		_guest_face.close_up(-16.0)
		_plate.add_child(_guest_face)
		_guest_face.present_villager(guest)
	# 몸이 없는 이들은 저마다의 빛깔로 어른거린다.
	_halo = TextureRect.new()
	var glow := Gradient.new()
	glow.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0.0)])
	glow.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	var disc := GradientTexture2D.new()
	disc.gradient = glow
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(0.5, 0.0)
	_halo.texture = disc
	_halo.size = FACE
	_halo.position = Vector2(4, 4)
	_halo.pivot_offset = FACE * 0.5
	_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(_halo)
	_emblem = TextureRect.new()
	_emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_emblem.size = FACE * 0.62
	_emblem.position = Vector2(4, 4) + FACE * 0.19
	_emblem.pivot_offset = _emblem.size * 0.5
	_plate.add_child(_emblem)
	if StoryData.of(Profile.class_id):
		_partner_face = ModelPreview.create(FACE)
		_partner_face.close_up(-22.0)
		_plate.add_child(_partner_face)
		_partner_face.present_shape(Companion.shape(Profile.class_id), 0.75 if Profile.class_id == &"mage" else 0.0)
	var other := _other_story()
	if other:
		_second_face = ModelPreview.create(FACE)
		_second_face.close_up(-22.0)
		_plate.add_child(_second_face)
		_second_face.present_shape(Companion.shape(other.id), 0.75 if other.id == &"mage" else 0.0)
	for face: Control in [_hero_face, _guest_face, _partner_face, _second_face]:
		if face:
			face.position = Vector2(4, 4)
			face.size = FACE


## 마주 선 이도 이야기의 주인공이면 그 이야기.
func _other_story() -> StoryData:
	return StoryData.of(guest.body) if guest and guest.id == StringName("fellow_" + guest.body) else null


func _show_face(entry: Dictionary) -> void:
	var story := StoryData.of(Profile.class_id)
	var hero: bool = story != null and entry.who == story.hero
	var known: bool = guest != null and entry.who == guest.display_name
	_hero_face.visible = hero
	if _guest_face:
		_guest_face.visible = known
	var partner: bool = story != null and entry.who == story.partner
	if _partner_face:
		_partner_face.visible = partner
	if _second_face:
		_second_face.visible = entry.who == _other_story().partner
		partner = partner or _second_face.visible
	_emblem.visible = not hero and not known and not partner
	_halo.visible = not hero and not known
	_halo.modulate = entry.color
	if _emblem.visible:
		_emblem.texture = preload("res://assets/icons/shouting.svg")
		_emblem.modulate = entry.color.lightened(0.35)
	_plate.visible = entry.who != ""
	_plate.set_meta(&"left", hero)
	_place_face()


func _place_face() -> void:
	if _plate == null:
		return
	var corner := _box.get_global_rect()
	var ratio := _center.scale.x
	_plate.scale = Vector2.ONE * ratio
	_plate.position = Vector2(corner.position.x + 18.0 * ratio if _plate.get_meta(&"left", true) else corner.end.x - (_plate.size.x + 18.0) * ratio, corner.position.y - (_plate.size.y - 6.0) * ratio) - global_position


## 창이 세계를 멈춰도 마주 선 이들은 숨을 쉰다.
func _wake() -> void:
	for visual in get_tree().current_scene.find_children("*", "CharacterVisual", true, false):
		if visual.process_mode == Node.PROCESS_MODE_INHERIT and visual.is_visible_in_tree():
			visual.process_mode = Node.PROCESS_MODE_ALWAYS
			_others.append(visual)


func _exit_tree() -> void:
	for visual in _others:
		if is_instance_valid(visual):
			visual.process_mode = Node.PROCESS_MODE_INHERIT


## 창을 화면 아래쪽에 붙인다.
func _fit() -> void:
	super()
	var need := column.get_combined_minimum_size() * _center.scale
	_center.position.y += maxf(0.0, (size.y - need.y) * 0.5 - 26.0)
	_place_face.call_deferred()


func line() -> Dictionary:
	return lines[_index] if _index < lines.size() else {}


func _advance() -> void:
	_index += 1
	UiStyle.clear(_options)
	if _index >= lines.size():
		if extras:
			_offer()
			return
		_done()
		return
	_shown = 0.0
	var entry := lines[_index]
	_name.text = entry.who
	_name.add_theme_color_override(&"font_color", entry.color)
	_text.text = entry.text
	_text.add_theme_color_override(&"font_color", UiStyle.TEXT if entry.kind != StoryData.TELL else UiStyle.TEXT_DIM.lightened(0.3))
	_text.visible_ratio = 0.0
	_more.text = ""
	_show_face(entry)


func _offer() -> void:
	_plate.visible = guest != null
	if guest:
		_show_face({"who": guest.display_name, "color": UiStyle.TEXT})
	_name.text = ""
	_text.text = ""
	_more.text = ""
	for extra: Array in extras:
		var button := UiStyle.button(extra[0], func() -> void:
			_done()
			extra[1].call())
		if extra.size() > 2:
			button.add_theme_color_override(&"font_color", extra[2])
		_options.add_child(button)
	_options.add_child(UiStyle.button("떠난다", _done))
	(_options.get_child(0) as Button).grab_focus.call_deferred()


func _done() -> void:
	close()
	finished.emit()


func is_waiting() -> bool:
	return _options.get_child_count() > 0


func _process(delta: float) -> void:
	if _index >= lines.size():
		return
	var entry := lines[_index]
	var length := maxf(entry.text.length(), 1.0)
	# 얼굴 없는 이는 말하는 동안 문양이 숨을 쉰다.
	var beat := Time.get_ticks_msec() * 0.001
	_emblem.scale = Vector2.ONE * (1.0 + (0.05 * sin(beat * 12.0) if _shown < length else 0.0))
	_emblem.position.y = 4.0 + FACE.y * 0.19 + sin(beat * 1.7) * 5.0
	_halo.scale = Vector2.ONE * (0.92 + 0.08 * sin(beat * 2.3) + (0.1 * absf(sin(beat * 9.0)) if _shown < length else 0.0))
	if _shown < length:
		_shown += delta * LETTERS
		_text.visible_ratio = clampf(_shown / length, 0.0, 1.0)
		if _shown >= length:
			_settle(entry)


func _settle(entry: Dictionary) -> void:
	if entry.kind == StoryData.CHOICE:
		if _options.get_child_count():
			return
		for option: Dictionary in entry.options:
			var button := UiStyle.button(option.text, choose.bind(option))
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			_options.add_child(button)
		(_options.get_child(0) as Button).grab_focus.call_deferred()
	else:
		_more.text = "눌러서 계속  ▶" if Controls.touch else "[%s] 또는 클릭  ▶" % Controls.key_text(&"skill_2")


## 고른 대답과 그에 돌아오는 말을 대화에 끼워 넣는다.
func choose(option: Dictionary) -> void:
	if not is_waiting():
		return
	Sfx.play(&"ui_click", -8.0)
	if not replay:
		Profile.lean(option.mind)
	chose.emit(option.mind)
	for i in option.reply.size():
		lines.insert(_index + 1 + i, option.reply[i])
	_advance()


## 다음으로. 아직 글이 나오는 중이면 마저 보여준다.
func next() -> void:
	if is_waiting() or _index >= lines.size():
		return
	var entry := lines[_index]
	if _shown < entry.text.length():
		_shown = entry.text.length()
		_text.visible_ratio = 1.0
		_settle(entry)
		return
	Sfx.play(&"ui_click", -16.0)
	_advance()


## 남은 말을 건너뛴다. 고를 것이 있으면 거기서 멈춘다.
func skip() -> void:
	while _index < lines.size() and lines[_index].kind != StoryData.CHOICE:
		_index += 1
		if _index >= lines.size() or lines[_index].kind == StoryData.CHOICE:
			_index -= 1
			_advance()
			return


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion() or Router.busy:
		return
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		skip()
		return
	if is_waiting():
		return
	var pressed: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if pressed or event.is_action_pressed(&"skill_2") or event.is_action_pressed(&"dodge") or event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		next()
