extends BossTrial
## 안전한 자리 밟기: 방 전체가 네 번 타오르고, 매번 한 원만 남는다. 다음 원은 점선으로 미리 보인다.

const BEATS := 4
const BEAT := 1.9
const RADIUS := 2.3

var _spots: Array[Vector3] = []
var _beat := 0
var _missed := 0
var _floor: ShaderMaterial


func _begin() -> void:
	title = "대지가 타오른다"
	advice = "빛나는 원 안으로. 점선이 다음 자리다"
	var here := player.global_position * Vector3(1, 0, 1)
	for i in BEATS:
		var next := here
		for attempt in 12:
			next = walk_to(here, Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU), randf_range(4.0, 5.2))
			if next.distance_to(here) > 3.2 and next.distance_to(center) < 9.5:
				break
		_spots.append(next)
		here = next
	_floor = floor_mark(0, color.lerp(Color(1.0, 0.25, 0.1), 0.5), Color(0.5, 1.0, 0.85), 16.0)
	_paint()


func _paint() -> void:
	var spot := _spots[_beat]
	_floor.set_shader_parameter(&"safe", Vector3(spot.x, spot.z, RADIUS))
	var next := _spots[_beat + 1] if _beat + 1 < BEATS else Vector3.ZERO
	_floor.set_shader_parameter(&"later", Vector3(next.x, next.z, RADIUS if _beat + 1 < BEATS else 0.0))
	gauge = 1.0 - float(_beat) / BEATS


func _run(_delta: float) -> void:
	# 첫 박자는 알아볼 틈을 더 준다.
	var clock := (age - 0.9 - _beat * BEAT) / BEAT
	_floor.set_shader_parameter(&"progress", clampf(clock, 0.0, 1.0))
	if clock < 1.0:
		return
	burst()
	if player.global_position.distance_to(_spots[_beat]) > RADIUS + 0.2:
		_missed += 1
		hurt(0.17)
	_beat += 1
	if _beat < BEATS:
		_paint()
	elif _missed == 0:
		succeed(4.0)
	else:
		_close()


func task() -> Dictionary:
	return {"go": _spots[mini(_beat, BEATS - 1)]}
