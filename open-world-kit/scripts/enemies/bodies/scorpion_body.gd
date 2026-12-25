extends BlockBody
## 잿빛 전갈: 꼬리를 말아 세웠다가 내리꽂는다. 땅을 파고들 줄 안다.

var _body: Node3D
var _tail: Array[Node3D] = []
var _claws: Array[Node3D] = []


func _build() -> void:
	_body = pivot(root)
	piece(_body, "scorp_body")
	add_legs(_body, 3, Vector3(0.34, 0.0, 0.32), 0.55, "bug_upper", "bug_lower", 1.0, 0.5)
	for side: float in [-1.0, 1.0]:
		var claw := pivot(_body, Vector3(side * 0.34, 0.02, 0.45), Vector3(0, side * 0.55, 0))
		piece(claw, "scorp_claw")
		_claws.append(claw)
	var at := pivot(_body, Vector3(0, 0.12, -0.85))
	for i in 6:
		var link := pivot(at, Vector3(0, 0, -0.3 if i else 0.0))
		piece(link, "scorp_tail" if i < 5 else "scorp_sting", Vector3.ZERO, 1.0 - i * 0.05 if i < 5 else 1.05)
		_tail.append(link)
		at = link


func _pose(_delta: float) -> void:
	var t := strike_phase()
	var pull := wind(t)
	var hit := blow(t)
	var sting := 1.0 if _attack and _attack.arc_deg < 60.0 else 0.0
	_body.position = Vector3(0, 0.55 - 0.12 * pull + sin(_clock * 3.0) * 0.015, -0.2 * pull + 0.3 * hit)
	_body.rotation = Vector3(-0.12 * pull + 0.1 * hit * sting, 0, sin(_stride * 2.0) * 0.04 * gait())
	step_legs(gait())
	for i in _tail.size():
		_tail[i].rotation = Vector3(0.52 + 0.05 * sin(_clock * 2.2 - i * 0.5) + 0.14 * pull * sting - 0.17 * hit * sting + roar() * 0.12, sin(_clock * 1.6 - i * 0.4) * 0.06, 0)
	_tail[0].rotation.x += 0.35 * hit * sting
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_claws[i].rotation = Vector3(-0.2 - 0.25 * sin(_clock * 2.0 + i), side * (0.55 + 0.45 * pull * (1.0 - sting) - 0.85 * hit * (1.0 - sting)), 0)
	settle(_body, 0.55)
