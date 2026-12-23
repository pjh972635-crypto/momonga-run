extends BlockBody
## 기생 유충: 재빠르게 기어 와 튀어 올라 문다.

var _body: Node3D


func _build() -> void:
	_body = pivot(root)
	piece(_body, "larva_body")
	add_legs(_body, 3, Vector3(0.12, 0, 0.18), 0.3, "worm_upper", "worm_lower", 0.55, 0.6)


func _pose(_delta: float) -> void:
	var t := strike_phase()
	var pull := wind(t)
	var hit := blow(t)
	_body.position = Vector3(0, 0.3 - 0.1 * pull + 0.6 * hit, 0.1 * hit)
	_body.rotation = Vector3(-0.35 * pull + 0.1 * hit, sin(_stride * 1.5) * 0.18 * gait(), 0)
	step_legs(maxf(gait(), hit), 0.5, 0.5)
	settle(_body, 0.3, 0.8)
