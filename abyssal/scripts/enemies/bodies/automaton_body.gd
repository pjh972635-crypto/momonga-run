extends BlockBody
## 고대 전쟁 기계: 방패로 앞을 막고 걷다가 망치를 내려친다. 움직임이 톱니처럼 끊긴다.

var _hips: Node3D
var _chest: Node3D
var _head: Node3D
var _hammer: Node3D
var _shield: Node3D
var _feet: Array[Node3D] = []


func _build() -> void:
	_hips = pivot(root)
	for side: float in [-1.0, 1.0]:
		var leg := pivot(_hips, Vector3(side * 0.24, 0, 0))
		piece(leg, "auto_leg", Vector3.ZERO, 1.05)
		_feet.append(leg)
	_chest = pivot(_hips, Vector3(0, 0.12, 0))
	piece(_chest, "auto_chest")
	_head = pivot(_chest, Vector3(0, 0.72, 0.04))
	piece(_head, "auto_head")
	_hammer = pivot(_chest, Vector3(-0.62, 0.42, 0))
	piece(_hammer, "auto_arm")
	piece(_hammer, "auto_hammer")
	_shield = pivot(_chest, Vector3(0.58, 0.3, 0))
	piece(_shield, "auto_arm", Vector3.ZERO, 0.85)
	piece(_shield, "auto_shield", Vector3(-0.12, 0, -0.1))


func _pose(_delta: float) -> void:
	var t := strike_phase()
	var pull := wind(t)
	var hit := blow(t)
	var bash := 1.0 if _attack and _attack.id == &"automaton_bash" else 0.0
	var beat := snappedf(_stride, 0.35)
	_hips.position = Vector3(0, 0.84 + absf(sin(beat)) * 0.05 * gait(), 0.35 * hit)
	_hips.rotation = Vector3(0.05 * gait(), 0, sin(beat) * 0.05 * gait())
	_feet[0].rotation.x = sin(beat) * 0.6 * gait()
	_feet[1].rotation.x = -sin(beat) * 0.6 * gait()
	_chest.rotation = Vector3(0.28 * hit - 0.15 * pull, (-0.5 * pull + 0.55 * hit) * (1.0 - bash) + (0.5 * pull - 0.4 * hit) * bash, 0)
	_head.rotation.y = snappedf(sin(_clock * 0.9) * 0.5, 0.25) * (1.0 - pull)
	_hammer.rotation = Vector3(0.9 - (2.9 * pull - 0.1 * hit) * (1.0 - bash) - roar() * 1.6, 0, 0)
	_shield.rotation = Vector3(0.12 - 0.3 * roar(), -0.35 + 0.9 * pull * (1.0 - bash) * 0.6, 0)
	_shield.position.z = -0.25 * pull * bash + 0.55 * hit * bash
	settle(_hips, 0.84)
