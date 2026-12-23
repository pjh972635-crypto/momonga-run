class_name TouchDriver
extends Node
## 봇의 판단을 손가락 터치로 바꿔 넣는다. 조준은 넣지 않으므로 자동 조준만으로 싸운다.

var bot: BotInput
var player: Player
var pad: TouchControls

var _wiggle := 1.0
var _down: Dictionary[int, Vector2] = {}
const STICK := Vector2(220, 520)


func _ready() -> void:
	# 플레이어가 입력을 읽기 전에 손가락을 움직인다.
	process_physics_priority = -10
	process_mode = Node.PROCESS_MODE_ALWAYS


func _send(index: int, pos: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = get_viewport().get_screen_transform() * pos
	event.pressed = pressed
	Input.parse_input_event(event)
	if pressed:
		_down[index] = pos
	else:
		_down.erase(index)


func _finger(index: int, pos: Vector2, want: bool) -> void:
	if want != _down.has(index):
		_send(index, pos, want)


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(player) or not Run.active:
		return
	if not pad.active():
		# 창이 떠도 이동 엄지는 화면에 댄 채로 둔다.
		for index: int in _down.keys():
			if index > 0:
				_finger(index, _down[index], false)
		return
	bot.poll(player)
	var spots := pad.buttons()
	var at := func(id: StringName) -> Vector2: return Vector2(spots[id].x, spots[id].y)
	var yaw := get_viewport().get_camera_3d().global_rotation.y
	var stick := bot.move.rotated(Vector3.UP, -yaw)
	_finger(0, STICK, bot.move.length() > 0.1)
	_wiggle = -_wiggle
	if _down.has(0):
		var drag := InputEventScreenDrag.new()
		drag.index = 0
		drag.position = get_viewport().get_screen_transform() * (STICK + Vector2(stick.x, stick.z) * (80.0 + _wiggle))
		Input.parse_input_event(drag)
	_finger(1, at.call(TouchControls.ATTACK), bot.attack_held or bot.attack_pressed)
	_finger(2, at.call(TouchControls.SECOND), bot.guard_held)
	# 마우스 봇처럼 피해야 하는 동안 계속 두드린다.
	_finger(3, at.call(TouchControls.DODGE), bot.dodge_pressed and not _down.has(3))
	# 스킬은 누른 다음 틱에 떼야 나간다.
	if _down.has(4):
		_finger(4, _down[4], false)
	elif bot.skill_pressed >= 0:
		_finger(4, at.call(StringName("skill_%d" % (bot.skill_pressed + 1))), true)
