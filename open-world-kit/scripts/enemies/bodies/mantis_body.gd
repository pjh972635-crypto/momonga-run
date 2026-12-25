extends BlockBody
## 칼날 사마귀: 낫 두 개를 접고 흔들리다 순식간에 벤다.

var _body: Node3D
var _head: Node3D
var _arms: Array[Node3D] = []
var _blades: Array[Node3D] = []


func _build() -> void:
	_body = pivot(root)
	piece(_body, "mantis_body")
	add_legs(_body, 2, Vector3(0.14, 0.0, 0.42), 0.62, "leaf_upper", "leaf_lower", 1.0, 0.8)
	_head = pivot(_body, Vector3(0, 0.82, 0.4))
	piece(_head, "mantis_head")
	for side: float in [-1.0, 1.0]:
		var arm := pivot(_body, Vector3(side * 0.16, 0.66, 0.32))
		piece(arm, "mantis_arm")
		_arms.append(arm)
		var blade := pivot(arm, Vector3(0, 0, 0.5))
		piece(blade, "mantis_scythe")
		_blades.append(blade)


func _pose(_delta: float) -> void:
	var t := strike_phase()
	var pull := wind(t)
	var hit := blow(t)
	var jump := 1.0 if _attack and _attack.lunge > 2.5 else 0.0
	_body.position = Vector3(0, 0.82 - 0.2 * pull + 0.55 * hit * jump + sin(_clock * 2.2) * 0.03, 0.25 * hit)
	_body.rotation = Vector3(-0.2 * pull + 0.35 * hit, 0, sin(_clock * 1.6) * 0.05 * (1.0 - gait()))
	step_legs(gait(), 0.35, 0.4)
	_head.rotation = Vector3(0.1, sin(_clock * 0.8) * 0.4 * (1.0 - pull), sin(_clock * 1.1) * 0.15)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var lag := 0.12 * i
		var cut := blow(maxf(t - lag, 0.0)) if t >= 0.0 else 0.0
		_arms[i].rotation = Vector3(-0.75 - 0.95 * pull + 1.05 * cut, side * (0.3 + 0.7 * pull - 0.75 * cut), 0)
		_blades[i].rotation = Vector3(1.9 - 0.75 * pull - 1.85 * cut + 0.06 * sin(_clock * 5.0 + i), 0, 0)
	settle(_body, 0.82)
