extends BlockBody
## 잿빛 태양의 폭군: 떠 있는 상반신과 빛바퀴, 몸에서 떨어진 두 주먹.

var _body: Node3D
var _halo: Node3D
var _core: MeshInstance3D
var _head: Node3D
var _arms: Array[Node3D] = []
var _fists: Array[Node3D] = []
var _spin_speed := 0.4
## 번갈아 쓰는 팔.
var _hand := 0


func _build() -> void:
	_body = pivot(root)
	piece(_body, "sun_torso")
	piece(_body, "sun_skirt", Vector3(0, -0.1, 0))
	_core = piece(_body, "sun_core", Vector3(0, 0.42, 0.42))
	_head = pivot(_body, Vector3(0, 1.02, 0.05))
	piece(_head, "sun_head")
	_halo = pivot(_body, Vector3(0, 0.95, -0.55))
	piece(_halo, "sun_halo")
	for side: float in [-1.0, 1.0]:
		var arm := pivot(_body, Vector3(side * 1.0, 0.75, 0))
		piece(arm, "sun_arm")
		_arms.append(arm)
		var fist := pivot(arm, Vector3(0, 0, 1.05))
		piece(fist, "sun_fist")
		_fists.append(fist)


func attack(data: AttackData, haste := 1.0) -> void:
	super(data, haste)
	_hand = 1 - _hand


func _pose(delta: float) -> void:
	var t := strike_phase()
	var pull := wind(t)
	var hit := blow(t)
	var kind := _attack.kind if _attack else AttackData.Kind.MELEE
	var cast := 1.0 if kind != AttackData.Kind.MELEE else 0.0
	var wide := 1.0 if _attack and _attack.arc_deg > 100.0 and cast == 0.0 else 0.0
	_spin_speed = lerpf(_spin_speed, 0.4 + 5.0 * maxf(pull, roar()) + (6.0 if kind == AttackData.Kind.BEAM and t >= 1.0 else 0.0), 1.0 - exp(-4.0 * delta))
	_halo.rotation.z += _spin_speed * delta
	_core.scale = Vector3.ONE * (1.0 + 0.08 * sin(_clock * 3.0) + 0.7 * pull * cast + 0.3 * roar())
	_body.position = Vector3(0, 1.55 + sin(_clock * 1.5) * 0.08 + 0.25 * pull * cast - 0.2 * hit * (1.0 - cast), 0.45 * hit * (1.0 - cast))
	_body.rotation = Vector3(0.1 * gait() - 0.14 * pull + 0.28 * hit * (1.0 - cast), 0, 0)
	_head.rotation.x = -0.25 * pull + 0.2 * hit
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var mine := 1.0 if i == _hand or (_attack and _attack.kind == AttackData.Kind.GROUND_AOE) else 0.15
		var lift := (1.0 - cast) * mine * (1.0 - wide)
		var arc := (1.0 - cast) * mine * wide
		_arms[i].rotation = Vector3(0.75 + sin(_clock * 1.5 + i) * 0.06 - 2.5 * pull * lift + 0.15 * hit * lift - 1.9 * pull * cast - 0.6 * hit * cast - roar() * 1.5,
			side * (0.35 + 1.1 * pull * arc - 1.4 * hit * arc + 0.5 * pull * cast), 0)
		_fists[i].position.z = 1.05 + 0.2 * sin(_clock * 1.5 + i) * 0.3 + 0.9 * hit * (1.0 - cast) * mine
	settle(_body, 1.55, 3.4)
