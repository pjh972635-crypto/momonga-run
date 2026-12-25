extends BossTrial
## 묶는 사슬: 등 뒤에 박힌 닻 셋이 몸을 묶는다. 터지기 전에 멀리 달려 끊는다. 보스는 계속 싸운다.

const TIME := 6.5
const SNAP := 8.0

var _anchors: Array[Node3D] = []
var _lines: Array[ChainLine] = []
var _run_to := Vector3.ZERO


func _begin() -> void:
	holds = false
	title = "사슬이 몸을 묶는다"
	advice = "닻에서 멀리 달려 끊어라"
	var here := player.global_position * Vector3(1, 0, 1)
	var far := 0.0
	var best := -INF
	var way := Vector3.FORWARD
	# 보스를 뚫고 달리게 하지 않는다.
	var clear := (here - boss.global_position).slide(Vector3.UP).normalized()
	for i in 12:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 12.0)
		var end := walk_to(here, dir, 11.0)
		var worth := end.distance_to(here) + 5.0 * minf(dir.dot(clear), 0.3)
		if worth > best:
			best = worth
			far = end.distance_to(here)
			way = dir
	_run_to = here + way * far
	for i in 3:
		var spot := here - way.rotated(Vector3.UP, (i - 1) * 0.75) * 2.2
		var anchor := piece("a_trial_anchor", 1.0)
		add_child(anchor)
		anchor.global_position = Ground.lifted(spot)
		anchor.reset_physics_interpolation()
		Vfx.explosion(spot, 1.2, color)
		_anchors.append(anchor)
		_lines.append(ChainLine.stretch(anchor, player, "a_trial_link", TIME, color))
	gauge = 1.0


func _run(_delta: float) -> void:
	for i in range(_anchors.size() - 1, -1, -1):
		var away := (player.global_position - _anchors[i].global_position) * Vector3(1, 0, 1)
		# 방이 좁으면 달릴 수 있는 만큼만 요구한다.
		if away.length() >= minf(SNAP, _run_to.distance_to(_anchors[i].global_position * Vector3(1, 0, 1)) - 0.8):
			Vfx.shatter(_anchors[i].global_position * Vector3(1, 0, 1) + Vector3.UP, color, 10)
			Sfx.play(&"ice_break", -4.0)
			if is_instance_valid(_lines[i]):
				_lines[i].queue_free()
			_anchors[i].queue_free()
			_anchors.remove_at(i)
			_lines.remove_at(i)
	gauge = 1.0 - age / TIME
	if _anchors.is_empty():
		succeed(3.0)
	elif age >= TIME:
		fail(0.11 * _anchors.size())


func _clear() -> void:
	for line: Variant in _lines:
		if is_instance_valid(line):
			line.queue_free()


func task() -> Dictionary:
	return {"go": _run_to}
