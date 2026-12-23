extends BlockBody
## 포자 버섯: 뒤뚱거리며 걷고, 갓을 눌러 포자를 뿜는다.

var _body: Node3D
var _cap: Node3D
var _feet: Array[Node3D] = []
var _hands: Array[Node3D] = []


func _build() -> void:
	_body = pivot(root)
	piece(_body, "shroom_body")
	_cap = pivot(_body, Vector3(0, 0.34, 0))
	piece(_cap, "shroom_cap")
	for side: float in [-1.0, 1.0]:
		var foot := pivot(root, Vector3(side * 0.24, 0.16, 0))
		piece(foot, "shroom_foot")
		_feet.append(foot)
		var hand := pivot(_body, Vector3(side * 0.4, 0.02, 0.05), Vector3(0.3, side * 0.7, 0))
		piece(hand, "shroom_arm")
		_hands.append(hand)


func _pose(_delta: float) -> void:
	var t := strike_phase()
	var pull := wind(t)
	var hit := blow(t)
	var puff := 1.0 if _attack and _attack.kind != AttackData.Kind.MELEE else 0.0
	var waddle := sin(_stride) * gait()
	_body.position = Vector3(0, 0.78 + absf(waddle) * 0.06 - 0.2 * pull + 0.14 * hit, 0.25 * hit * (1.0 - puff))
	_body.rotation = Vector3((-0.3 * pull + 0.6 * hit) * (1.0 - puff), 0, waddle * 0.16)
	_cap.scale = Vector3(1.0 + 0.22 * pull * puff - 0.1 * hit, 1.0 - 0.38 * pull * puff + 0.35 * hit * puff + 0.03 * sin(_clock * 2.4), 1.0 + 0.22 * pull * puff - 0.1 * hit)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_feet[i].position = Vector3(side * 0.24, 0.16 + maxf(waddle * side, 0.0) * 0.16, waddle * side * 0.2)
		_hands[i].rotation = Vector3(0.3 - 1.5 * pull + 0.7 * hit, side * (0.7 - 0.5 * hit), 0)
	settle(_body, 0.78, 1.4)
	for foot in _feet:
		foot.visible = _dead < 0.0
