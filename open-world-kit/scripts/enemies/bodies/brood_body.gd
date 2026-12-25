extends BlockBody
## 알주머니 운반체: 커다란 거미 몸에 알주머니를 매달고 다닌다.

var _body: Node3D
var _sac: Node3D


func _build() -> void:
	_body = pivot(root)
	piece(_body, "brood_body")
	_sac = pivot(_body, Vector3(0, 0.1, 0))
	piece(_sac, "brood_sac")
	add_legs(_body, 4, Vector3(0.36, 0.05, 0.24), 1.0, "brood_upper", "brood_lower", 1.0, 0.42)


func _pose(_delta: float) -> void:
	var t := strike_phase()
	var pull := wind(t)
	var hit := blow(t)
	var lay := 1.0 if _attack and _attack.special == &"eggs" else 0.0
	_body.position = Vector3(0, 0.98 + 0.12 * pull - 0.25 * hit + sin(_clock * 2.0) * 0.03, -0.3 * pull + 0.55 * hit * (1.0 - lay))
	_body.rotation = Vector3((-0.38 * pull + 0.35 * hit) * (1.0 - lay) + 0.25 * pull * lay, 0, sin(_stride) * 0.03 * gait())
	step_legs(gait(), 0.35, 0.3)
	# 앞다리를 들어 내려찍는다.
	for i in 2:
		var leg := _legs_set[_legs_set.size() - 1 - i]
		leg.hip.rotation.x -= (0.9 * pull + 0.6 * roar()) * (1.0 - lay)
	_sac.scale = Vector3.ONE * (1.0 + 0.04 * sin(_clock * 3.0) + 0.14 * pull * lay - 0.12 * hit * lay)
	_sac.rotation.x = -0.35 * pull * lay
	settle(_body, 0.98)
