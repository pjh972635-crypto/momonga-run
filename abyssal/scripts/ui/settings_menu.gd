class_name SettingsMenu
extends TabMenu

var capturing: StringName = &""

var _key_buttons: Dictionary[StringName, Button] = {}


func _init() -> void:
	super()
	title = "설정"
	dim = 0.94


func _tabs() -> Array:
	return [["화면", _screen], ["소리", _sound], ["게임", _game], ["조작", _controls]]


func _box(host: Control) -> VBoxContainer:
	var box := UiStyle.card(host, BODY)
	box.add_theme_constant_override(&"separation", 14)
	return box


func _screen(host: Control) -> void:
	var box := _box(host)
	var web := OS.has_feature("web")
	if not Controls.touch:
		_toggle(box, "전체 화면", "fullscreen")
		if not web:
			_choice(box, "창 크기", "resolution", Settings.RESOLUTIONS.map(func(s: Vector2i) -> String: return "%d × %d" % [s.x, s.y]), "창 모드에서 쓰는 크기")
			_toggle(box, "수직 동기화", "vsync")
	_choice(box, "그래픽 품질", "quality", Settings.QUALITY_NAMES, "그림자, 빛 번짐, 3D 해상도")
	_slider(box, "화면 글자 크기", "ui_scale", 0.8, 1.3)
	if Controls.touch:
		# 웹의 화면 갱신은 브라우저가 정한다.
		if not web:
			_choice(box, "프레임 제한", "fps_cap", Settings.FPS_CAPS.map(str), "", Settings.FPS_CAPS)
	if Controls.touch or web:
		_toggle(box, "자동 해상도", "auto_scale", "느려지면 3D 해상도를 스스로 낮춘다")
	_toggle(box, "성능 표시", "show_fps")


func _sound(host: Control) -> void:
	var box := _box(host)
	_slider(box, "전체 음량", "master")
	_slider(box, "배경음악", "music")
	_slider(box, "효과음", "sfx")


func _game(host: Control) -> void:
	var box := _box(host)
	_slider(box, "화면 흔들림", "shake")
	_slider(box, "이펙트 세기", "effects", 0.2, 1.0)
	_slider(box, "윤곽선", "ink")
	_choice(box, "피해 숫자", "numbers", ["모두", "치명타만", "끄기"])
	_choice(box, "적 체력바", "enemy_bars", ["맞은 적", "항상", "정예만"])
	_toggle(box, "자동 줍기", "auto_pickup", "전투가 끝나면 방에 떨어진 장비가 날아온다")
	_choice(box, "자동 장착", "auto_equip", ["끄기", "빈 자리만", "더 강하면"])
	_choice(box, "자동 분해", "auto_dismantle", ["끄기", "일반", "고급 이하"], "지금 장비보다 약한 것만 조각으로 바꾼다")


func _controls(host: Control) -> void:
	if Controls.touch:
		var box := _box(host)
		_slider(box, "버튼 크기", "touch_size", 0.8, 1.3)
		_toggle(box, "진동", "vibrate")
		box.add_child(UiStyle.text("왼쪽을 끌면 이동한다. 오른쪽 버튼은 누르면 자동으로 조준하고, 누른 채 끌면 그 방향으로 쏜다. 지도를 누르면 크게 열린다.", UiStyle.TEXT_DIM))
		return
	var box := _box(host)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override(&"h_separation", 30)
	grid.add_theme_constant_override(&"v_separation", 10)
	box.add_child(grid)
	_key_buttons.clear()
	for action in Controls.REBINDABLE:
		var text := UiStyle.label(Controls.LABELS[action], UiStyle.BODY_FONT, 20, UiStyle.TEXT_DIM)
		text.custom_minimum_size.x = 210
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		grid.add_child(text)
		var button := UiStyle.chip("", _capture.bind(action), 230)
		grid.add_child(button)
		_key_buttons[action] = button
	_refresh_keys()
	box.add_child(UiStyle.text("공격은 좌클릭, 보조 동작은 우클릭이다. 조준은 마우스 위치를 그대로 따라가므로 감도 설정이 없다.", UiStyle.TEXT_DIM, 17))
	var reset := UiStyle.chip("조작 초기화", func() -> void:
		Settings.reset_keys()
		_refresh_keys(), 200)
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(reset)


func _row(parent: Control, text: String, control: Control, note := "") -> void:
	var row := UiStyle.row(parent, 24)
	var name_label := UiStyle.label(text, UiStyle.BODY_FONT, 21)
	name_label.custom_minimum_size.x = 230
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(name_label)
	control.custom_minimum_size = Vector2(340, 62 if Controls.touch else 46)
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(control)
	if note:
		row.add_child(UiStyle.text(note, UiStyle.TEXT_DIM, 17))


func _slider(parent: Control, text: String, key: String, low := 0.0, high := 1.0) -> void:
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.05
	slider.value = Settings.values[key]
	var percent := UiStyle.label("%d%%" % roundi(slider.value * 100.0), UiStyle.BODY_FONT, 19, UiStyle.TEXT_DIM)
	slider.value_changed.connect(func(value: float) -> void:
		percent.text = "%d%%" % roundi(value * 100.0)
		# 화면 크기는 손을 뗄 때 바꿔야 막대가 손에서 달아나지 않는다.
		if key != "ui_scale":
			Settings.put(key, value)
		if key == "sfx":
			Sfx.play(&"ui_click", -8.0))
	if key == "ui_scale":
		slider.drag_ended.connect(func(_moved: bool) -> void: Settings.put(key, slider.value))
	_row(parent, text, slider)
	parent.get_child(-1).add_child(percent)


func _toggle(parent: Control, text: String, key: String, note := "") -> void:
	_choice(parent, text, key, ["꺼짐", "켜짐"], note, [false, true])


## 누를 때마다 다음 값으로 넘어가는 버튼. data가 없으면 순번을 저장한다.
func _choice(parent: Control, text: String, key: String, names: Array, note := "", data := []) -> void:
	var options := data if data else range(names.size())
	var button := UiStyle.button(names[maxi(options.find(Settings.values[key]), 0)], func() -> void: pass)
	button.name = key
	button.pressed.connect(func() -> void:
		var next := (options.find(Settings.values[key]) + 1) % options.size()
		Settings.put(key, options[next])
		button.text = names[next])
	button.add_theme_font_size_override(&"font_size", 20)
	_row(parent, text, button, note)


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
