extends BossTrial
## 기억의 패: 족자 다섯이 무늬를 잠깐 보이고 뒤집힌다. 보스가 부르는 무늬의 족자 앞에 서야 한다.

const COUNT := 5
const CALLS := 3
const SHOW := 3.4
const BEAT := 3.3
const NEAR := 1.9
const ADVICE := "무늬가 어디 있었는지 외워라"

var _spots: Array[Vector3] = []
## 자리마다의 무늬.
var _marks: Array[int] = []
var _faces: Array[Node3D] = []
var _rings: Array[ShaderMaterial] = []
var _calls: Array[int] = []
var _call: Node3D
var _beat := -1
var _missed := 0


func _begin() -> void:
	title = "기억의 패"
	advice = ADVICE
	boss.global_position = center
	boss.reset_physics_interpolation()
	for i in COUNT:
		_marks.append(i)
	_marks.shuffle()
	# 부르는 차례. 같은 무늬를 두 번 부르지 않는다.
	_calls = _marks.duplicate()
	_calls.shuffle()
	_calls.resize(CALLS)
	behold()
	# 화면의 아래쪽에 하나를 두면 나머지 넷이 보스 뒤에 숨지 않는다.
	var turn := PI * 0.25
	for i in COUNT:
		var way := Vector3(sin(turn + TAU * i / COUNT), 0, cos(turn + TAU * i / COUNT))
		var spot := walk_to(center, way, 5.2)
		_spots.append(spot)
		var card := piece("draft_scroll", 1.0)
		add_child(card)
		card.global_position = Ground.lifted(spot + way * 0.9)
		# 카메라는 (+x, +z)에서 내려다본다. 무늬가 언제나 화면을 본다.
		card.rotation.y = PI * 0.25
		card.reset_physics_interpolation()
		var face := piece("draft_mark%d" % _marks[i], 1.05)
		card.add_child(face)
		face.position = Vector3(0, 1.4, 0.12)
		_faces.append(face)
		var ring := InkBoard.paint(3, NEAR, color)
		var sheet := InkBoard.sheet(NEAR, ring, 4)
		add_child(sheet)
		sheet.global_position = spot
		_rings.append(ring)
	gauge = 1.0


func taken() -> float:
	return 0.5


func _run(_delta: float) -> void:
	if _beat < 0:
		if age < SHOW:
			gauge = 1.0 - age / SHOW
			return
		for face in _faces:
			_flip(face, false)
		Sfx.play(&"swing_heavy", -6.0)
		_next()
		return
	var clock := (age - SHOW - _beat * BEAT) / BEAT
	gauge = 1.0 - clampf(clock, 0.0, 1.0)
	for ring in _rings:
		ring.set_shader_parameter(&"heat", clampf(clock, 0.0, 1.0))
	if is_instance_valid(_call):
		_call.global_position = _over_head()
	if clock < 1.0:
		return
	burst()
	var right := _marks.find(_calls[_beat])
	_flip(_faces[right], true)
	if player.global_position.slide(Vector3.UP).distance_to(_spots[right]) > NEAR:
		_missed += 1
		hurt(0.15)
	_call.queue_free()
	if _beat + 1 < CALLS:
		_next()
	elif _missed == 0:
		succeed(5.0)
	else:
		_close()


func _next() -> void:
	_beat += 1
	advice = "이 무늬가 있던 족자 앞으로   %d / %d" % [_beat + 1, CALLS]
	_call = piece("draft_mark%d" % _calls[_beat], 1.0)
	add_child(_call)
	_call.rotation.y = PI * 0.25
	_call.global_position = _over_head()
	_call.reset_physics_interpolation()


## 부르는 무늬는 언제나 플레이어의 머리 위에 뜬다. 어디에 서 있어도 보인다.
func _over_head() -> Vector3:
	return Ground.feet(player) + Vector3.UP * (2.9 + 0.1 * sin(age * 4.0))


func _flip(face: Node3D, shown: bool) -> void:
	face.visible = shown
	Vfx.dust(face.global_position * Vector3(1, 0, 1), 6, Color(0.05, 0.05, 0.07, 0.8))


func task() -> Dictionary:
	if _beat < 0:
		return {"hit": boss}
	# 보스를 뚫고 지나갈 수는 없다. 보스가 지금 선 자리를 스치면 옆으로 돌아간다.
	var goal := _spots[_marks.find(_calls[_beat])]
	var here := player.global_position * Vector3(1, 0, 1)
	var body := boss.global_position * Vector3(1, 0, 1)
	if InkStroke.across(here, goal, body, 1.7):
		var side := (goal - here).normalized().cross(Vector3.UP)
		goal = body + side * (2.6 if (body - here).dot(side) <= 0.0 else -2.6)
	return {"go": goal}
