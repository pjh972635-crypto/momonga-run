extends BlockBody
## 채찍 덩굴: 뿌리박힌 채 긴 줄기 끝의 입으로 낚아챈다.

const LINKS := 6

var _links: Array[Node3D] = []
var _upper: Node3D
var _lower: Node3D


func _build() -> void:
	piece(root, "vine_base")
	var at := pivot(root, Vector3(0, 0.25, 0))
	for i in LINKS:
		var link := pivot(at, Vector3(0, 0.5 if i else 0.0, 0))
		piece(link, "vine_link", Vector3.ZERO, 1.15 - i * 0.05)
		_links.append(link)
		at = link
	var neck := pivot(at, Vector3(0, 0.5, 0))
	_upper = pivot(neck)
	piece(_upper, "maw_half")
	_lower = pivot(neck)
	piece(_lower, "maw_half", Vector3.ZERO, 0.92, Vector3(0, 0, PI))


func _pose(_delta: float) -> void:
	var t := strike_phase()
	var pull := wind(t)
	var hit := blow(t)
	for i in LINKS:
		# 가만히 있을 때는 S자로 굽고, 때릴 때 곧게 뻗는다.
		var bend: float = [0.15, 0.55, 0.35, -0.5, -0.65, -0.35][i]
		bend = lerpf(bend, bend * 1.35 - 0.12, pull)
		bend = lerpf(bend, [1.25, 0.12, 0.05, 0.02, 0.0, 0.0][i], hit)
		_links[i].rotation = Vector3(bend + sin(_clock * 1.9 - i * 0.7) * 0.05, 0, sin(_clock * 1.4 - i * 0.6) * 0.09 * (1.0 - hit))
	if _spin and t >= 0.0:
		root.rotation.y = smoothstep(0.75, 1.35, t) * TAU
	else:
		root.rotation.y = 0.0
	var gape := 0.18 + 0.1 * sin(_clock * 2.6) + 0.6 * maxf(pull, roar()) - 0.2 * hit
	# 입은 늘 앞을 본다.
	var lean := 0.0
	for link in _links:
		lean += link.rotation.x
	_upper.rotation.x = -lean - gape
	_lower.rotation.x = -lean + gape
	var depth := 1.0 - _rise
	if _dead >= 0.0:
		depth = minf(_dead * 1.2, 1.0)
	root.position.y = -3.6 * root.scale.y * depth
