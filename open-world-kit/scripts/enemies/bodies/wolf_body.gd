extends BlockBody
## 네발짐승: 달리기, 웅크렸다 덮치기, 물기.

var _body := Node3D.new()
var _head := Node3D.new()
var _jaw := Node3D.new()
var _tail := Node3D.new()
var _legs: Array[Node3D] = []


func _build() -> void:
	# 눈밭에서 묻히지 않게 몸은 어둡게, 등과 머리만 서리빛으로 한다.
	paint(Color(0.13, 0.2, 0.34), Color(0.3, 0.44, 0.64), Color(0.5, 0.9, 1.0))
	root.add_child(_body)
	block(_body, Vector3(0.56, 0.56, 0.66), Vector3(0, 0.06, 0.26), _light_material)
	block(_body, Vector3(0.42, 0.44, 0.74), Vector3(0, 0.0, -0.36), _material)
	# 등에 돋은 얼음 가시
	for i in 5:
		spike(_body, 0.1, 0.5 - i * 0.05, Vector3(0, 0.42 - i * 0.03, 0.42 - i * 0.24), Vector3(-0.5, 0, 0), _glow_material if i == 1 else _light_material, 4)
	_body.add_child(_head)
	block(_head, Vector3(0.48, 0.42, 0.44), Vector3(0, 0.06, 0.06), _light_material)
	block(_head, Vector3(0.25, 0.19, 0.34), Vector3(0, -0.01, 0.4), _material)
	for x in [-0.15, 0.15]:
		spike(_head, 0.1, 0.32, Vector3(x, 0.38, -0.04), Vector3(-0.2, 0, -x), _material, 4)
		block(_head, Vector3(0.09, 0.06, 0.04), Vector3(x, 0.11, 0.285), _glow_material)
	_head.add_child(_jaw)
	_jaw.position = Vector3(0, -0.11, 0.24)
	block(_jaw, Vector3(0.2, 0.06, 0.3), Vector3(0, -0.02, 0.14), _material)
	for x in [-0.08, 0.08]:
		spike(_jaw, 0.025, 0.1, Vector3(x, 0.05, 0.25), Vector3.ZERO, _light_material, 4)
	_body.add_child(_tail)
	_tail.position = Vector3(0, 0.12, -0.7)
	block(_tail, Vector3(0.2, 0.2, 0.55), Vector3(0, 0.05, -0.25), _light_material, Vector3(0.35, 0, 0))
	for spot: Vector3 in [Vector3(-0.2, -0.12, 0.4), Vector3(0.2, -0.12, 0.4), Vector3(-0.17, -0.12, -0.55), Vector3(0.17, -0.12, -0.55)]:
		var leg := Node3D.new()
		leg.position = spot
		_body.add_child(leg)
		block(leg, Vector3(0.17, 0.46, 0.19), Vector3(0, -0.2, 0), _material)
		block(leg, Vector3(0.19, 0.11, 0.26), Vector3(0, -0.47, 0.05), _light_material)
		_legs.append(leg)


func _pose(_delta: float) -> void:
	var moving := _motion != &"Idle" and _strike < 0.0
	var swing := (1.0 if String(_motion).begins_with("Run") else 0.5) if moving else 0.0
	for i in 4:
		_legs[i].rotation.x = sin(_stride + (PI if i in [1, 2] else 0.0)) * 0.95 * swing
	_body.position = Vector3(0, 0.7 + absf(sin(_stride)) * 0.1 * swing + sin(_clock * 3.0) * 0.012, 0)
	_body.rotation = Vector3.ZERO
	_tail.rotation = Vector3(0.2, sin(_clock * 6.0) * 0.3, 0)
	_head.position = Vector3(0, 0.34, 0.68)
	_head.rotation.x = 0.05 * sin(_clock * 2.0)
	_jaw.rotation.x = 0.1
	var t := strike_phase()
	if t >= 0.0:
		var crouch := smoothstep(0.0, 0.7, t) * (1.0 - smoothstep(0.75, 1.0, t))
		var leap := smoothstep(0.75, 1.0, t) * (1.0 - smoothstep(1.1, 1.7, t))
		_body.position.y += -0.22 * crouch + 0.35 * leap
		_body.position.z += -0.25 * crouch + 0.45 * leap
		_body.rotation.x = 0.18 * crouch - 0.32 * leap
		_jaw.rotation.x = 0.85 * maxf(crouch * 0.6, leap)
		_legs[0].rotation.x = -1.1 * leap
		_legs[1].rotation.x = -1.1 * leap
		_legs[2].rotation.x = 0.9 * leap
		_legs[3].rotation.x = 0.9 * leap
	if _rise < 1.0:
		_body.position.y -= (1.0 - _rise) * 1.6
	if _dead >= 0.0:
		var fall := minf(_dead * 2.6, 1.0)
		_body.rotation.z = fall * PI * 0.5
		_body.position.y = lerpf(0.7, 0.28, fall)
