extends BlockBody
## 포격 보행기: 네 다리로 버티고 서서 포신을 들어 쏜다. 가까이 오면 화염을 뿜는다.

var _body: Node3D
var _barrel: Node3D


func _build() -> void:
	_body = pivot(root)
	piece(_body, "walker_body")
	add_legs(_body, 2, Vector3(0.42, 0.0, 0.7), 0.7, "mech_upper", "mech_lower", 1.0, 0.75)
	_barrel = pivot(_body, Vector3(0, 0.42, 0))
	piece(_barrel, "walker_barrel")


func _pose(_delta: float) -> void:
	var t := strike_phase()
	var pull := wind(t)
	var hit := blow(t)
	var lob := 1.0 if _attack == null or _attack.kind == AttackData.Kind.GROUND_AOE else 0.0
	_body.position = Vector3(0, 0.98 - 0.22 * pull + 0.1 * hit + sin(_stride) * 0.03 * gait(), -0.22 * hit * lob)
	_body.rotation = Vector3(0.16 * hit * lob, 0, sin(_stride) * 0.03 * gait())
	step_legs(gait(), 0.45, 0.25)
	_barrel.rotation = Vector3(lerpf(-0.75, -1.05, pull) * lob + 0.12 * (1.0 - lob) * (1.0 if t >= 0.0 else -4.0), 0, 0)
	_barrel.position.z = -0.35 * hit * lob
	settle(_body, 0.98)
