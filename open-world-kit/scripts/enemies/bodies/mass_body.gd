extends BlockBody
## 뒤엉킨 것: 네 지역의 조각이 한 덩어리로 굳었다. 세 팔이 저마다 다른 힘을 쓴다.

var _body: Node3D
var _arms: Array[Node3D] = []
var _hand := 0


func _build() -> void:
	_body = pivot(root)
	piece(_body, "mass_core")
	for i in 3:
		var turn := [-1.05, 1.05, 3.14][i] as float
		var arm := pivot(_body, Vector3(sin(turn) * 0.7, 0.35 if i == 2 else 0.05, cos(turn) * 0.5))
		piece(arm, ["mass_arm_fire", "mass_arm_ice", "mass_arm_root"][i], Vector3.ZERO, 1.05)
		arm.set_meta(&"yaw", [-0.75, 0.75, 0.0][i])
		_arms.append(arm)


func attack(data: AttackData, haste := 1.0) -> void:
	super(data, haste)
	_hand = (_hand + 1) % 3


func _pose(_delta: float) -> void:
	var t := strike_phase()
	var pull := wind(t)
	var hit := blow(t)
	var cast := 1.0 if _attack and _attack.kind == AttackData.Kind.GROUND_AOE else 0.0
	_body.position = Vector3(0, 1.0 + sin(_clock * 1.6) * 0.06 + absf(sin(_stride * 0.7)) * 0.12 * gait() + 0.3 * pull * cast - 0.35 * hit * cast, 0.3 * hit * (1.0 - cast))
	_body.rotation = Vector3(0.15 * hit, 0, sin(_stride * 0.7) * 0.1 * gait())
	for i in 3:
		var mine := 1.0 if i == _hand or cast > 0.5 else 0.2
		var yaw: float = _arms[i].get_meta(&"yaw")
		_arms[i].rotation = Vector3((-0.9 if i == 2 else 0.35) - 1.7 * pull * mine + (1.3 if i == 2 else 0.6) * hit * mine + 0.08 * sin(_clock * 2.0 + i * 2.0) - roar(), yaw * (1.0 - 0.7 * hit * mine), 0)
	if _spin and t >= 0.0:
		_body.rotation.y = smoothstep(0.75, 1.35, t) * TAU
	settle(_body, 1.0)
