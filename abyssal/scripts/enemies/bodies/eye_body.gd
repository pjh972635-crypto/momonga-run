extends BlockBody
## 심연의 눈: 떠다니며 노려보고, 눈꺼풀이 열리면 광선이 나온다.

var _body: Node3D
var _ring: Node3D
var _lids: Array[Node3D] = []
var _tails: Array[Node3D] = []


func _build() -> void:
	_body = pivot(root)
	piece(_body, "eye_ball")
	_ring = pivot(_body, Vector3.ZERO, Vector3(0.3, 0, 0.2))
	piece(_ring, "eye_ring")
	for side: float in [1.0, -1.0]:
		var lid := pivot(_body)
		var shell := piece(lid, "eye_lid", Vector3(0, side * 0.34, -0.02), 1.0)
		shell.scale = Vector3(1.0, 0.52, 1.0)
		_lids.append(lid)
	for i in 4:
		var tail := pivot(_body, Vector3(sin(i * PI * 0.5 + 0.7) * 0.34, -0.42, cos(i * PI * 0.5 + 0.7) * 0.34))
		piece(tail, "eye_tail", Vector3.ZERO, 0.85)
		_tails.append(tail)


func _pose(delta: float) -> void:
	var t := strike_phase()
	var pull := wind(t)
	var hot := smoothstep(0.7, 1.0, t) * (1.0 - smoothstep(1.7, 2.0, t)) if t >= 0.0 else 0.0
	_body.position = Vector3(0, 1.35 + sin(_clock * 1.7) * 0.14, -0.15 * pull)
	_body.rotation = Vector3(0.12 * gait(), 0, sin(_clock * 1.1) * 0.08)
	_ring.rotation.y += delta * (0.8 + 7.0 * maxf(pull, hot))
	var open := 0.45 + 0.2 * sin(_clock * 0.7) - 0.55 * pull + 0.7 * hot
	for i in 2:
		_lids[i].rotation.x = (-1.0 if i == 0 else 1.0) * clampf(open, 0.0, 1.1)
	for i in _tails.size():
		_tails[i].rotation = Vector3(sin(_clock * 2.0 + i) * 0.25 + 0.4 * gait(), 0, cos(_clock * 1.7 + i) * 0.2)
	settle(_body, 1.35, 2.4)
