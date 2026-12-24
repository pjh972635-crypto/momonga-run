extends BossTrial
## 일섬: 보스가 방 끝에서 겨누고 다섯 번 가로지른다. 갈수록 빨라진다. 구르거나 흘리거나 줄에서 비켜라.

const DELAYS: Array[float] = [1.15, 0.95, 0.8, 0.7, 0.62]
const GAP := 0.4
const ATTACK := preload("res://resources/attacks/mk_flash.tres")

var _turn := 0
var _next := 0.7
var _missed := 0
var _line: Array[Vector3] = []


func _begin() -> void:
	title = "일섬"
	advice = "겨눈 줄에서 비켜라. 맞는 순간 막으면 흘려낼 수 있다"
	pose = &"2H_Melee_Idle"
	gauge = 1.0


func _run(_delta: float) -> void:
	if age < _next:
		return
	if _turn >= DELAYS.size():
		if _missed == 0:
			succeed(5.0)
		elif _missed >= 4:
			fail(0.1)
		else:
			_close()
		return
	var delay := DELAYS[_turn]
	_turn += 1
	_next = age + delay + GAP
	gauge = 1.0 - float(_turn) / DELAYS.size()
	var here := player.global_position * Vector3(1, 0, 1)
	var way := (here - boss.global_position) * Vector3(1, 0, 1)
	if way.length() < 4.0:
		# 너무 가까우면 먼저 물러난다.
		var back := walk_to(here, Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU), 7.0)
		Vfx.dust(boss.global_position, 12, Color(0.05, 0.05, 0.07, 0.8))
		boss.global_position = back
		boss.reset_physics_interpolation()
		way = here - back
	var from := boss.global_position * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 0.1 else Vector3.FORWARD
	var end := walk_to(here, way, 6.0)
	if end.distance_to(from) < 5.0:
		end = from + way * 5.0
	_line = [from, end]
	boss.face_direction(way)
	Sfx.play(&"boon_open", -5.0)
	boss.visual.flash(Color(1.0, 0.9, 0.8), 0.6)
	var stroke := InkStroke.draw(get_parent(), boss, from, end, 2.0, delay, ATTACK)
	stroke.cut.connect(_on_cut)
	var tween := boss.create_tween()
	tween.tween_interval(delay - 0.12)
	tween.tween_callback(func() -> void:
		if not over:
			boss.visual.once(ATTACK.anim, 0.4))
	tween.tween_property(boss, "global_position", walk_to(from, way, from.distance_to(end)), 0.12)


func _on_cut(result: int) -> void:
	_line.clear()
	if result == DamageInfo.Result.HIT:
		_missed += 1


func task() -> Dictionary:
	if _line.is_empty():
		return {}
	var here := player.global_position * Vector3(1, 0, 1)
	var way := (_line[1] - _line[0]).normalized()
	var side := way.cross(Vector3.UP)
	var off := (here - _line[0]).dot(side)
	var far := [walk_to(here, side, 3.0), walk_to(here, -side, 3.0)]
	var best: Vector3 = far[0] if absf((far[0] - _line[0]).dot(side)) > absf((far[1] - _line[0]).dot(side)) else far[1]
	return {"go": best if absf(off) < 1.9 else here}
