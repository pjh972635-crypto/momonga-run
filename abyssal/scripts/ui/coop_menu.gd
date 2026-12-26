class_name CoopMenu
extends Modal
## 친구와 함께 던전에 들어가는 창: 방 만들기, 번호로 들어가기, 이어진 뒤의 대기실.

signal pick_region()

const PAD := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "지움", "0", "들어가기"]
const MATE_ICON := preload("res://assets/icons/two-shadows.svg")

## 초대 링크의 방 번호. 있으면 열자마자 들어간다.
var invite := ""

var _typing := false
var _digits := ""
var _slots: HBoxContainer
var _enter: Button
var _trouble := ""
var _note: Label

static var _invite_used := false


static func has_invite() -> bool:
	return _read_invite() != ""


## 초대는 한 번만 쓴다.
static func take_invite() -> String:
	var room := _read_invite()
	_invite_used = _invite_used or room != ""
	return room


static func _read_invite() -> String:
	if _invite_used or not OS.has_feature("web"):
		return ""
	var room := str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('room') || ''", true))
	return room if room.length() == RtcLink.DIGITS and room.is_valid_int() else ""


func _init() -> void:
	dim = 0.86


func _fill() -> void:
	Coop.changed.connect(_show)
	Coop.failed.connect(func(reason: String) -> void:
		_trouble = reason
		_show())
	Coop.left.connect(func(reason: String) -> void:
		_trouble = reason
		_show())
	if invite:
		Coop.join(invite)
	_show()


func _show() -> void:
	if is_queued_for_deletion():
		return
	clear_column()
	column.add_child(UiStyle.label("함께 내려가기", UiStyle.HEAD_FONT, 48, UiStyle.GOLD))
	column.add_child(UiStyle.rule())
	if Coop.is_linked():
		_trouble = ""
		_lobby()
	elif Coop.link and Coop.hosting:
		_waiting()
	elif Coop.link:
		column.add_child(UiStyle.gap(20))
		column.add_child(UiStyle.label("방 %s에 들어가는 중" % Coop.code, UiStyle.HEAD_FONT, 32))
		column.add_child(UiStyle.label(Coop.link.step if Coop.link.step else "중개 서버에 닿는 중", UiStyle.BODY_FONT, 22))
		column.add_child(UiStyle.label("길게는 30초쯤 걸린다. 방을 연 친구의 게임 화면이 켜져 있어야 한다", UiStyle.BODY_FONT, 19, UiStyle.TEXT_DIM))
		column.add_child(UiStyle.gap(20))
		add_button("그만두기", _quit, true)
	elif _typing:
		_keypad()
	else:
		_start()
	_fit.call_deferred()


func _start() -> void:
	column.add_child(UiStyle.label("친구와 둘이서 같은 던전에 들어간다", UiStyle.BODY_FONT, 23))
	if _trouble:
		column.add_child(UiStyle.label(_trouble, UiStyle.BODY_FONT, 20, Color(1.0, 0.6, 0.45)))
	if not RtcLink.is_supported() and Coop.uses_internet():
		column.add_child(UiStyle.gap(10))
		column.add_child(UiStyle.label("이 앱에서는 아직 함께할 수 없다. 웹 주소로 접속하면 할 수 있다", UiStyle.BODY_FONT, 21, Color(1.0, 0.75, 0.45)))
		column.add_child(UiStyle.gap(10))
		add_button("닫기", close, true)
		return
	column.add_child(UiStyle.gap(8))
	var row := UiStyle.row(column, 24)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var make := _choice(row, "방 만들기", "번호를 받아 친구에게 알려 준다", preload("res://assets/icons/magic-gate.svg"), Coop.host)
	_choice(row, "번호로 들어가기", "친구가 알려 준 여섯 자리를 누른다", preload("res://assets/icons/padlock-open.svg"), func() -> void:
		_typing = true
		_trouble = ""
		_digits = ""
		_show())
	(func() -> void:
		if is_instance_valid(make) and make.is_inside_tree():
			make.grab_focus()).call_deferred()
	column.add_child(UiStyle.gap(4))
	for line: String in ["적의 체력이 늘고, 둘 중 누구든 노린다", "쓰러진 친구 곁에 서면 일으킬 수 있다. 둘 다 쓰러지면 끝난다", "능력과 전리품은 저마다 따로 얻는다. 마을은 각자의 것이다"]:
		column.add_child(UiStyle.label("·  " + line, UiStyle.BODY_FONT, 19, UiStyle.TEXT_DIM.lightened(0.15)))
	column.add_child(UiStyle.gap(4))
	add_button("닫기", close)


func _choice(row: Control, title: String, words: String, picture: Texture2D, action: Callable) -> Button:
	var button := UiStyle.button("", action)
	button.custom_minimum_size = Vector2(350, 190)
	row.add_child(button)
	var box := UiStyle.column(button, 0, 10)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := UiStyle.icon(picture, 62, UiStyle.GOLD_BRIGHT)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(icon)
	box.add_child(UiStyle.label(title, UiStyle.HEAD_FONT, 27, UiStyle.GOLD_BRIGHT))
	box.add_child(UiStyle.label(words, UiStyle.BODY_FONT, 17, UiStyle.TEXT_DIM.lightened(0.2)))
	return button


func _waiting() -> void:
	if not Coop.code:
		column.add_child(UiStyle.gap(24))
		column.add_child(UiStyle.label("방을 여는 중", UiStyle.HEAD_FONT, 32))
		column.add_child(UiStyle.gap(24))
		add_button("그만두기", _quit, true)
		return
	column.add_child(UiStyle.label("친구에게 이 번호를 알려 주자", UiStyle.BODY_FONT, 22))
	_boxes(Coop.code, 92, 60)
	column.add_child(UiStyle.label("친구가 들어올 때까지 게임 화면을 켜 두자. 이 창은 닫아도 된다", UiStyle.BODY_FONT, 19, UiStyle.TEXT_DIM))
	_note = UiStyle.label("", UiStyle.BODY_FONT, 19, UiStyle.GOOD)
	if OS.has_feature("web"):
		add_button("초대 링크 보내기", _share, true)
		column.add_child(_note)
	add_button("방 닫기", _quit)
	add_button("창 닫기", close, not OS.has_feature("web"))


func _boxes(digits: String, side: float, font: int) -> HBoxContainer:
	var row := UiStyle.row(column, 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in RtcLink.DIGITS:
		var frame := PanelContainer.new()
		frame.custom_minimum_size = Vector2(side * 0.8, side)
		var filled := i < digits.length()
		frame.add_theme_stylebox_override(&"panel", UiStyle.panel(Color(0.05, 0.045, 0.07), UiStyle.GOLD if filled else UiStyle.GOLD_DIM))
		var digit := UiStyle.label(digits[i] if filled else "", UiStyle.HEAD_FONT, font, UiStyle.GOLD_BRIGHT)
		digit.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		frame.add_child(digit)
		row.add_child(frame)
	return row


## 휴대폰에는 공유 창을, 아니면 클립보드에.
func _share() -> void:
	var url := "location.origin + location.pathname + '?room=%s'" % Coop.code
	JavaScriptBridge.eval("(function(){const u=%s;if(navigator.share&&/Android|iPhone|iPad/i.test(navigator.userAgent)){navigator.share({title:'ABYSSAL',text:'같이 던전 가자. 방 번호 %s',url:u}).catch(()=>{});}else if(navigator.clipboard){navigator.clipboard.writeText(u).catch(()=>prompt('초대 링크',u));}else{prompt('초대 링크',u);}})()" % [url, Coop.code], true)
	_note.text = "초대 링크를 준비했다. 친구에게 붙여 넣어 보내자"


func _keypad() -> void:
	column.add_child(UiStyle.label("친구의 방 번호", UiStyle.BODY_FONT, 22))
	_slots = _boxes(_digits, 70, 44)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override(&"h_separation", 10)
	grid.add_theme_constant_override(&"v_separation", 10)
	column.add_child(grid)
	for key: String in PAD:
		var button := UiStyle.button(key, _press.bind(key))
		button.custom_minimum_size = Vector2(150, 64)
		grid.add_child(button)
		if key == "들어가기":
			_enter = UiStyle.primary(button)
			_enter.disabled = true
	add_button("뒤로", func() -> void:
		_typing = false
		_show())
	_paint_digits()


func _press(key: String) -> void:
	if key == "들어가기":
		if _digits.length() == RtcLink.DIGITS:
			_typing = false
			Coop.join(_digits)
		return
	_digits = _digits.left(-1) if key == "지움" else (_digits + key).left(RtcLink.DIGITS)
	_paint_digits()


func _paint_digits() -> void:
	for i in RtcLink.DIGITS:
		(_slots.get_child(i).get_child(0) as Label).text = _digits[i] if i < _digits.length() else ""
	_enter.disabled = _digits.length() < RtcLink.DIGITS


func _input(event: InputEvent) -> void:
	if not _typing or event is not InputEventKey or not event.pressed or event.echo:
		return
	var text := char(event.unicode)
	if text.is_valid_int():
		_press(text)
	elif event.keycode == KEY_BACKSPACE:
		_press("지움")
	elif event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_press("들어가기")
	else:
		return
	get_viewport().set_input_as_handled()


func _lobby() -> void:
	var row := UiStyle.row(column, 26)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_person(row, Profile.class_id, StoryData.of(Profile.class_id).hero, Profile.mastery_level(), "나")
	var knot := UiStyle.icon(MATE_ICON, 56, UiStyle.GOLD)
	knot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(knot)
	_person(row, StringName(Coop.friend.class), Coop.friend_name(), Coop.friend.get("level", 0), "친구")
	column.add_child(UiStyle.gap(6))
	if Coop.hosting:
		var here := Coop.friend_place in ["hub", "result"]
		column.add_child(UiStyle.label("길을 고르면 둘이 함께 내려간다. 난이도와 맹약도 고른 대로 따른다" if here else "친구가 아직 야영지에 없다. 돌아오면 떠날 수 있다", UiStyle.BODY_FONT, 20, UiStyle.TEXT_DIM.lightened(0.2)))
		if here:
			add_button("길 고르기", func() -> void:
				close()
				pick_region.emit(), true)
	else:
		column.add_child(UiStyle.label("방을 연 친구가 길을 고르면 함께 내려간다", UiStyle.BODY_FONT, 20, UiStyle.TEXT_DIM.lightened(0.2)))
	add_button("창 닫기", close, not Coop.hosting)
	add_button("헤어지기", _quit)


func _person(row: Control, id: StringName, title: String, level: int, whose: String) -> void:
	var data := Database.player_class(id)
	var box := UiStyle.card(row, Vector2(300, 220), data.power_color.darkened(0.3))
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(UiStyle.label(whose, UiStyle.BODY_FONT, 17, UiStyle.TEXT_DIM))
	var icon := UiStyle.icon(data.skills[0].icon, 70, data.power_color.lightened(0.15))
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(icon)
	box.add_child(UiStyle.label(title, UiStyle.HEAD_FONT, 28, UiStyle.GOLD_BRIGHT))
	box.add_child(UiStyle.label("%s   숙련도 %d" % [data.display_name, level], UiStyle.BODY_FONT, 19))


func _quit() -> void:
	_trouble = ""
	Coop.quit()
	_show()
