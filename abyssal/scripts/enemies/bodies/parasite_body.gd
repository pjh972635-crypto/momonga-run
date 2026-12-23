extends BlockBody
## 기생왕: 지네 같은 하반신 위로 상반신을 세우고 두 낫을 휘두른다.

const RINGS := 7

var _torso: Node3D
var _head: Node3D
var _rings: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _blades: Array[Node3D] = []


func _build() -> void:
	for i in RINGS:
		var ring := pivot(root)
		piece(ring, "para_ring", Vector3.ZERO, 1.1 - i * 0.09)
		_rings.append(ring)
		if i < RINGS - 1:
			add_legs(ring, 1, Vector3(0.3, 0, 0), 0.62, "para_upper", "para_lower", 0.78 - i * 0.05)
	for i in _legs_set.size():
		_legs_set[i].phase = PI * (i % 2) + (i / 2) * 1.1
	_torso = pivot(root)
	piece(_torso, "para_torso")
	_head = pivot(_torso, Vector3(0, 0.98, 0.1))
	piece(_head, "para_head")
	for side: float in [-1.0, 1.0]:
		var arm := pivot(_torso, Vector3(side * 0.4, 0.8, 0.02))
		piece(arm, "para_arm")
		_arms.append(arm)
		var blade := pivot(arm, Vector3(0, 0, 0.95))
		piece(blade, "para_scythe")
		_blades.append(blade)


func _pose(_delta: float) -> void:
	var t := strike_phase()
	var pull := wind(t)
	var hit := blow(t)
	var leap := 1.0 if _attack and _attack.lunge > 3.0 else 0.0
	var cast := 1.0 if _attack and _attack.kind != AttackData.Kind.MELEE else 0.0
	var sunk := (1.0 - smoothstep(0.0, 1.0, _rise)) * 3.0
	var fall := smoothstep(0.0, 0.7, _dead) if _dead >= 0.0 else 0.0
	var high := 0.95 - 0.2 * pull + 0.6 * hit * leap - sunk - fall * 0.55
	_torso.position = Vector3(0, high, 0.1 + 0.3 * hit)
	_torso.rotation = Vector3(-0.35 * pull + 0.45 * hit * (1.0 - cast) - 0.3 * roar() + fall * 1.2, sin(_clock * 1.2) * 0.08, 0)
	_head.rotation = Vector3(0.2 - 0.3 * roar(), sin(_clock * 1.7) * 0.25 * (1.0 - pull), sin(_clock * 2.3) * 0.12)
	step_legs(maxf(gait(), 0.12), 0.4, 0.4)
	for i in RINGS:
		var share := float(i) / RINGS
		_rings[i].position = Vector3(sin(_clock * 1.9 - i * 0.7 + _stride * 0.5) * 0.3 * share, high * (1.0 - share * 0.42) - 0.12, -0.15 - i * 0.48)
		_rings[i].rotation.y = cos(_clock * 1.9 - i * 0.7 + _stride * 0.5) * 0.2 * share
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var lag := 0.14 * i
		var cut := blow(maxf(t - lag, 0.0)) if t >= 0.0 else 0.0
		_arms[i].rotation = Vector3(-0.45 - 1.05 * pull + 1.2 * cut - 0.8 * roar(), side * (0.6 + 0.6 * pull - 1.0 * cut), 0)
		_blades[i].rotation = Vector3(1.35 - 0.5 * pull - 1.2 * cut, 0, 0)
	root.rotation.y = smoothstep(0.75, 1.35, t) * TAU if _spin and t >= 0.0 else 0.0
