extends Node
## 입력 동작 등록과 키 변경.

const DEFAULTS := {
	&"move_up": [KEY_W, KEY_UP],
	&"move_down": [KEY_S, KEY_DOWN],
	&"move_left": [KEY_A, KEY_LEFT],
	&"move_right": [KEY_D, KEY_RIGHT],
	&"dodge": [KEY_SPACE],
	&"skill_1": [KEY_Q],
	&"skill_2": [KEY_E],
	&"skill_3": [KEY_R],
	&"skill_4": [KEY_F],
	&"walk": [KEY_SHIFT],
	&"inventory": [KEY_TAB],
	&"map": [KEY_M],
	&"mount": [KEY_G],
	&"draw": [KEY_C],
	&"attack": [MOUSE_BUTTON_LEFT],
	&"secondary": [MOUSE_BUTTON_RIGHT],
	&"pause": [KEY_ESCAPE],
}
const REBINDABLE: Array[StringName] = [
	&"move_up", &"move_down", &"move_left", &"move_right", &"dodge",
	&"skill_1", &"skill_2", &"skill_3", &"skill_4", &"walk", &"inventory", &"map", &"draw", &"mount",
]
const LABELS := {
	&"move_up": "위로 이동", &"move_down": "아래로 이동", &"move_left": "왼쪽 이동", &"move_right": "오른쪽 이동",
	&"dodge": "회피", &"skill_1": "스킬 1", &"skill_2": "스킬 2 / 상호작용", &"skill_3": "스킬 3", &"skill_4": "스킬 4",
	&"walk": "천천히 걷기", &"inventory": "모험가 창", &"map": "지도", &"draw": "뽑기", &"mount": "탈것 부르기 / 내리기",
}


## 휴대폰·태블릿에서 켜진다. PC에서는 실행 인자 "-- --touch"로 시험할 수 있다.
## 웹에서는 페이지가 휴대폰인지 판단해 같은 인자를 넘긴다.
var touch := OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--touch")
## 지금 화면에 떠 있는 터치 조작판.
var pad: TouchControls


## 마우스 조작 설명을 터치 조작에 맞게 바꾼다.
func hint(text: String) -> String:
	if not touch:
		return text
	return text.replace("방어 중 좌클릭", "방어한 채 공격").replace("우클릭: ", "보조 버튼: ").replace("우클릭 ", "보조 버튼 ").replace("좌클릭", "공격")


## 안드로이드 뒤로 가기는 ESC와 같다.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		for pressed: bool in [true, false]:
			var event := InputEventAction.new()
			event.action = &"pause"
			event.pressed = pressed
			Input.parse_input_event(event)


func _init() -> void:
	for action: StringName in DEFAULTS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		for code: int in DEFAULTS[action]:
			InputMap.action_add_event(action, _make_event(code))


func _make_event(code: int) -> InputEvent:
	if code <= MOUSE_BUTTON_XBUTTON2:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = code as MouseButton
		return mouse
	var key := InputEventKey.new()
	key.physical_keycode = code as Key
	return key


## 첫 번째 키만 바꾸고 방향키 같은 보조 키는 유지한다.
func rebind(action: StringName, code: int) -> void:
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, _make_event(code))
	for extra: int in DEFAULTS[action].slice(1):
		if extra != code:
			InputMap.action_add_event(action, _make_event(extra))


func key_of(action: StringName) -> int:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			return event.physical_keycode
	return 0


func key_text(action: StringName) -> String:
	return OS.get_keycode_string(key_of(action))
