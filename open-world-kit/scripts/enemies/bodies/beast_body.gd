extends BlockBody
## 시원의 짐승: 수정 갈기를 세운 거대한 네발짐승. 몸을 낮췄다가 그대로 들이받는다.

var _body: Node3D
var _head: Node3D
var _jaw: Node3D
var _tail: Node3D
var _legs: Array[Node3D] = []


func _build() -> void:
	_body = pivot(root)
	piece(_body, "beast_body")
	_head = pivot(_body, Vector3(0, 0.32, 0.92))
	piece(_head, "beast_head")
	_jaw = pivot(_head, Vector3(0, -0.1, 0.26))
	piece(_jaw, "beast_jaw")
	_tail = pivot(_body, Vector3(0, 0.12, -1.0))
	piece(_tail, "beast_tail")
	for spot: Vector3 in [Vector3(-0.32, 0, 0.55), Vector3(0.32, 0, 0.55), Vector3(-0.26, 0, -0.72), Vector3(0.26, 0, -0.72)]:
		var leg := pivot(_body, spot)
		piece(leg, "beast_leg")
		_legs.append(leg)


func _pose(_delta: float) -> void:
	var t := strike_phase()
	var pull := wind(t)
	var hit := blow(t)
	var swing := gait()
	_body.position = Vector3(0, 0.84 + absf(sin(_stride * 0.8)) * 0.1 * swing - 0.2 * pull + 0.25 * hit, -0.25 * pull + 0.4 * hit)
	_body.rotation = Vector3(0.14 * pull - 0.22 * hit + 0.03 * sin(_stride * 0.8) * swing, 0, 0)
	for i in 4:
		_legs[i].rotation.x = sin(_stride * 0.8 + (PI if i in [1, 2] else 0.0)) * 0.8 * swing + (-0.9 if i < 2 else 0.8) * hit + (0.5 if i < 2 else -0.3) * pull
	_head.rotation = Vector3(0.35 * pull - 0.25 * hit - 0.4 * roar(), sin(_clock * 0.9) * 0.25 * (1.0 - pull) * (1.0 - swing), 0)
	_jaw.rotation.x = 0.1 + 0.7 * maxf(hit, roar()) + 0.05 * sin(_clock * 3.0)
	_tail.rotation = Vector3(0.1, sin(_clock * 2.4) * 0.3, 0)
	settle(_body, 0.84)
