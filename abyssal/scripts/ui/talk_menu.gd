class_name TalkMenu
extends Modal
## 화면을 멈추고 나누는 대화. 누르면 글이 마저 나오고, 다시 누르면 다음으로 넘어간다.

signal finished()

const LETTERS := 46.0

var lines: Array[Dictionary] = []
## 대화가 끝난 뒤 보여줄 단추: [글, 할 일]
var extras: Array[Array] = []

var _index := -1
var _shown := 0.0
var _box: PanelContainer
var _name: Label
var _text: Label
var _more: Label
var _options: VBoxContainer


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
	_advance()


## 창을 화면 아래쪽에 붙인다.
func _fit() -> void:
	super()
	var need := column.get_combined_minimum_size() * _center.scale
	_center.position.y += maxf(0.0, (size.y - need.y) * 0.5 - 26.0)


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


func _offer() -> void:
	_name.text = ""
	_text.text = ""
	_more.text = ""
	for extra: Array in extras:
		var button := UiStyle.button(extra[0], func() -> void:
			_done()
			extra[1].call())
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
	Profile.lean(option.mind)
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
