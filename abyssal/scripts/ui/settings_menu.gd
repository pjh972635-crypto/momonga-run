class_name SettingsMenu
extends Modal

var capturing: StringName = &""

var _key_buttons: Dictionary[StringName, Button] = {}


func _init() -> void:
	dim = 0.94


func _fill() -> void:
	column.add_child(UiStyle.label("설정", UiStyle.HEAD_FONT, 48))
	column.add_child(UiStyle.gap(8))
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 80)
	column.add_child(body)
	var left := VBoxContainer.new()
	left.add_theme_constant_override(&"separation", 12)
	body.add_child(left)
	_slider(left, "전체 음량", "master")
	_slider(left, "배경음악", "music")
	_slider(left, "효과음", "sfx")
	_slider(left, "화면 흔들림", "shake")
	if Controls.touch:
		_touch_options(left, body)
		return
	_toggle(left, "전체 화면", "fullscreen")
	if not OS.has_feature("web"):
		_toggle(left, "수직 동기화", "vsync")
	_quality(left)
	var right := GridContainer.new()
	right.columns = 2
	right.add_theme_constant_override(&"h_separation", 24)
	right.add_theme_constant_override(&"v_separation", 6)
	body.add_child(right)
	for action in Controls.REBINDABLE:
		var text := UiStyle.label(Controls.LABELS[action], UiStyle.BODY_FONT, 20, UiStyle.TEXT_DIM)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		right.add_child(text)
		var button := UiStyle.button("", func() -> void: _capture(action))
		button.custom_minimum_size = Vector2(170, 38)
		button.add_theme_font_size_override(&"font_size", 19)
		right.add_child(button)
		_key_buttons[action] = button
	_refresh_keys()
	column.add_child(UiStyle.gap(10))
	add_button("조작 초기화", func() -> void:
		Settings.reset_keys()
		_refresh_keys())
	add_button("닫기", close, true)


func _touch_options(left: VBoxContainer, body: HBoxContainer) -> void:
	_slider(left, "버튼 크기", "touch_size", 0.8, 1.3)
	var right := VBoxContainer.new()
	right.add_theme_constant_override(&"separation", 12)
	body.add_child(right)
	_quality(right)
	# 웹의 화면 갱신은 브라우저가 정한다.
	if not OS.has_feature("web"):
		_cycle(right, "프레임 제한", "fps_cap", Settings.FPS_CAPS)
	_toggle(right, "자동 해상도", "auto_scale")
	_toggle(right, "진동", "vibrate")
	_toggle(right, "성능 표시", "show_fps")
	column.add_child(UiStyle.gap(6))
	add_button("닫기", close)


func _cycle(parent: Control, text: String, key: String, options: Array[int]) -> void:
	var button := UiStyle.button(str(Settings.values[key]), func() -> void: pass)
	button.pressed.connect(func() -> void:
		Settings.put(key, options[(options.find(Settings.values[key]) + 1) % options.size()])
		button.text = str(Settings.values[key]))
	button.add_theme_font_size_override(&"font_size", 19)
	_row(parent, text, button)


func _row(parent: Control, text: String, control: Control) -> void:
	var row := HBoxContainer.new()
	var name_label := UiStyle.label(text, UiStyle.BODY_FONT, 20, UiStyle.TEXT_DIM)
	name_label.custom_minimum_size.x = 170
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(name_label)
	control.custom_minimum_size = Vector2(270, 58 if Controls.touch else 40)
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(control)
	parent.add_child(row)


func _slider(parent: Control, text: String, key: String, low := 0.0, high := 1.0) -> void:
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.05
	slider.value = Settings.values[key]
	slider.value_changed.connect(func(value: float) -> void:
		Settings.put(key, value)
		if key == "sfx":
			Sfx.play(&"ui_click", -8.0))
	_row(parent, text, slider)


func _toggle(parent: Control, text: String, key: String) -> void:
	var button := UiStyle.button("켜짐" if Settings.values[key] else "꺼짐", func() -> void: pass)
	button.pressed.connect(func() -> void:
		Settings.put(key, not Settings.values[key])
		button.text = "켜짐" if Settings.values[key] else "꺼짐")
	button.add_theme_font_size_override(&"font_size", 19)
	_row(parent, text, button)


func _quality(parent: Control) -> void:
	var button := UiStyle.button(Settings.QUALITY_NAMES[Settings.values.quality], func() -> void: pass)
	button.pressed.connect(func() -> void:
		Settings.put("quality", (Settings.values.quality + 1) % 3)
		button.text = Settings.QUALITY_NAMES[Settings.values.quality])
	button.add_theme_font_size_override(&"font_size", 19)
	_row(parent, "그래픽 품질", button)


func _capture(action: StringName) -> void:
	capturing = action
	_refresh_keys()
	_key_buttons[action].text = "키를 누르세요"


func _refresh_keys() -> void:
	for action in _key_buttons:
		_key_buttons[action].text = Controls.key_text(action)


func _input(event: InputEvent) -> void:
	if capturing == &"" and event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		close()
		return
	if capturing == &"" or event is not InputEventKey or not event.pressed:
		return
	get_viewport().set_input_as_handled()
	if event.physical_keycode != KEY_ESCAPE:
		Settings.bind_key(capturing, event.physical_keycode)
	capturing = &""
	_refresh_keys()
