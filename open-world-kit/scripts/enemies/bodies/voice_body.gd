extends BlockBody
## 태초의 첫 목소리: 가면을 쓴 거인. 네 손이 몸에서 떨어져 움직이고 등 뒤로 별바퀴가 돈다.

var _body: Node3D
var _mask: Node3D
var _halo: Node3D
var _robe: Node3D
var _hands: Array[Node3D] = []
var _blade: Node3D
var _turn := 0.35
var _hand := 0


func _build() -> void:
	_body = pivot(root)
	piece(_body, "voice_torso")
	_robe = pivot(_body, Vector3(0, -0.3, 0))
	piece(_robe, "voice_robe")
	_mask = pivot(_body, Vector3(0, 1.05, 0.05))
	piece(_mask, "voice_mask")
	var crown := RegionProps.node("gen_star_crown", 0.8)
	crown.position = Vector3(0, 0.62, -0.05)
	_mask.add_child(crown)
	_halo = pivot(_body, Vector3(0, 0.95, -0.6))
	_halo.add_child(RegionProps.node("gen_star_halo", 1.75))
	for i in 4:
		var hand := pivot(_body)
		var palm := piece(hand, "voice_hand", Vector3.ZERO, 1.15 if i < 2 else 0.85)
		palm.scale.x *= -1.0 if i % 2 == 0 else 1.0
		_hands.append(hand)
	_blade = RegionProps.node("gen_star_blade", 1.5)
	_blade.rotation = Vector3(PI * 0.5, 0, 0)
	_blade.position = Vector3(0, 0, 0.35)
	_hands[1].add_child(_blade)


func attack(data: AttackData, haste := 1.0) -> void:
	super(data, haste)
	_hand = 1 - _hand


func _pose(delta: float) -> void:
	var t := strike_phase()
	var pull := wind(t)
	var hit := blow(t)
	var melee := 1.0 if _attack and _attack.kind == AttackData.Kind.MELEE else 0.0
	var wide := 1.0 if melee > 0.0 and _attack.arc_deg > 100.0 else 0.0
	_turn = lerpf(_turn, 0.35 + 6.0 * maxf(pull * (1.0 - melee), roar()), 1.0 - exp(-4.0 * delta))
	_halo.rotation.z += _turn * delta
	_body.position = Vector3(0, 1.95 + sin(_clock * 1.2) * 0.1 + 0.3 * pull * (1.0 - melee), 0.4 * hit * melee)
	_body.rotation = Vector3(0.1 * gait() - 0.1 * pull + 0.25 * hit * melee, 0, 0)
	_robe.rotation = Vector3(0.18 * gait() + 0.04 * sin(_clock * 1.5), _clock * 0.15, 0)
	_mask.rotation = Vector3(0.08 - 0.2 * pull, sin(_clock * 0.6) * 0.15, sin(_clock * 0.8) * 0.06)
	for i in 4:
		var side := -1.0 if i % 2 == 0 else 1.0
		var low := i >= 2
		var rest := Vector3(side * (1.25 if not low else 0.95), (0.35 if not low else -0.35) + 0.08 * sin(_clock * 1.6 + i * 1.3), 0.35 if not low else 0.55)
		var goal := rest
		var tilt := Vector3(0.35, side * -0.2, 0)
		if melee > 0.0 and not low:
			var mine := 1.0 if i == 1 or wide > 0.0 else 0.4
			goal = rest.lerp(Vector3(side * (1.9 if wide > 0.0 else 0.8), 1.7, -0.3), pull * mine)
			goal = goal.lerp(Vector3(side * (-0.9 if wide > 0.0 else 0.2), -0.7, 1.9), hit * mine)
			tilt.x = 0.35 - 1.5 * pull * mine + 0.9 * hit * mine
			tilt.y = side * (-0.2 + 1.0 * pull * wide - 1.4 * hit * wide)
		else:
			# 주문을 외울 때 네 손이 가슴 앞으로 모였다 펼쳐진다.
			goal = rest.lerp(Vector3(side * 0.45, 0.35 if not low else -0.05, 0.95), pull * (1.0 - melee))
			goal = goal.lerp(Vector3(side * 1.9, 1.0 if not low else 0.0, 0.7), hit * (1.0 - melee))
			tilt.x = 0.35 - 1.3 * hit * (1.0 - melee) - 0.8 * roar()
		_hands[i].position = goal
		_hands[i].rotation = tilt
	if _spin and t >= 0.0 and melee > 0.0:
		_body.rotation.y = smoothstep(0.75, 1.35, t) * TAU
	settle(_body, 1.95, 4.0)
	if _dead >= 0.0:
		_body.position.y += 0.9
