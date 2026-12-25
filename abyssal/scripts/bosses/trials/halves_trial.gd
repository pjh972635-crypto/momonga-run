extends BossTrial
## 해와 달: 방이 둘로 갈린다. 보스 위의 문양이 하나씩 떨어질 때마다 그 무늬의 땅에 서 있어야 한다.

const BEATS := 5
const BEAT := 1.75
const SUN := Color(1.0, 0.72, 0.25)
const MOON := Color(0.4, 0.6, 1.0)

var _order: Array[int] = []
var _signs: Array[Node3D] = []
var _beat := 0
var _missed := 0
var _angle := 0.0
var _floor: ShaderMaterial


func _begin() -> void:
	title = "해와 달"
	advice = "보스 위에 다음으로 떨어질 무늬의 땅에 서라"
	_angle = randf() * TAU
	for i in BEATS:
		_order.append(1 if randf() < 0.5 else -1)
	# 한쪽에만 서 있어도 되는 순서는 나오지 않는다.
	if _order.count(_order[0]) == BEATS:
		_order[2] *= -1
	_floor = floor_mark(1, SUN, MOON, 13.0)
	_floor.set_shader_parameter(&"angle", _angle)
	_floor.set_shader_parameter(&"doomed", float(-_order[0]))
	for i in BEATS:
		var mark := piece("a_trial_sun" if _order[i] > 0 else "a_trial_moon", 0.85)
		add_child(mark)
		_signs.append(mark)
	_place_signs(1.0)
	gauge = 1.0


## 가장 앞의 문양은 크고 낮게 내려온다.
func _place_signs(weight: float) -> void:
	var side := Vector3.RIGHT.rotated(Vector3.UP, PI * 0.25)
	for i in range(_beat, BEATS):
		var order := i - _beat
		var goal := Ground.lifted(boss.global_position) + Vector3.UP * (3.4 + (0.0 if order == 0 else 0.9)) + side * ((order - 1) * 0.95 + (0.0 if order else 0.95))
		_signs[i].global_position = _signs[i].global_position.lerp(goal, weight)
		_signs[i].scale = Vector3.ONE * (1.25 if order == 0 else 0.6)


func _run(delta: float) -> void:
	_place_signs(1.0 - exp(-10.0 * delta))
	var clock := (age - 1.1 - _beat * BEAT) / BEAT
	_floor.set_shader_parameter(&"progress", clampf(clock, 0.0, 1.0))
	if clock < 1.0:
		return
	burst()
	if _side(player.global_position) * _order[_beat] < 0.0:
		_missed += 1
		hurt(0.17)
	_signs[_beat].queue_free()
	_beat += 1
	gauge = 1.0 - float(_beat) / BEATS
	if _beat < BEATS:
		_floor.set_shader_parameter(&"doomed", float(-_order[_beat]))
	elif _missed == 0:
		succeed(4.5)
	else:
		_close()


func omens() -> Array[int]:
	return _order.slice(_beat)


func _side(pos: Vector3) -> float:
	var p := pos - center
	return p.x * cos(_angle) + p.z * sin(_angle)


func task() -> Dictionary:
	var want := _order[mini(_beat, BEATS - 1)]
	var axis := Vector3(cos(_angle), 0, sin(_angle))
	var here := player.global_position * Vector3(1, 0, 1)
	return {"go": here - axis * _side(here) + axis * want * 1.6} if _side(here) * want < 1.0 else {"hit": boss}
