extends BlockBody
## 모래 벌레: 땅에서 상반신을 세우고 덮친다. 파고들면 자취만 남는다.

const LINKS := 7

var _links: Array[Node3D] = []
var _jaws: Array[Node3D] = []


func _build() -> void:
	var at := pivot(root)
	for i in LINKS:
		var link := pivot(at, Vector3(0, 0.56 if i else 0.0, 0))
		piece(link, "worm_ring" if i < LINKS - 1 else "worm_head", Vector3.ZERO, 1.0 - i * 0.045)
		_links.append(link)
		at = link
	for i in 4:
		var turn := pivot(at, Vector3(0, 0.3, 0), Vector3(0, TAU * i / 4.0 + PI * 0.25, 0))
		var jaw := pivot(turn, Vector3(0, 0, 0.62))
		piece(jaw, "worm_jaw")
		_jaws.append(jaw)


func _pose(_delta: float) -> void:
	var t := strike_phase()
	var pull := wind(t)
	var hit := blow(t)
	var spit := 1.0 if _attack and _attack.kind == AttackData.Kind.PROJECTILE else 0.0
	for i in LINKS:
		var share := float(i) / LINKS
		_links[i].rotation = Vector3(0.1 + 0.13 * share + sin(_clock * 1.8 - i * 0.6) * 0.05 - pull * 0.16 + hit * (0.34 - 0.1 * spit) * share * 1.6, 0, sin(_clock * 1.3 - i * 0.5) * 0.06 + sin(_stride - i * 0.7) * 0.09 * gait())
	var gape := 0.25 + 0.75 * maxf(pull, roar()) - 0.45 * hit + 0.05 * sin(_clock * 4.0)
	for jaw in _jaws:
		jaw.rotation.x = gape
	root.rotation.y = smoothstep(0.75, 1.35, t) * TAU if _spin and t >= 0.0 else 0.0
	var depth := 1.0 - smoothstep(0.0, 1.0, _rise)
	if _dead >= 0.0:
		depth = minf(_dead * 0.9, 1.0)
	root.position.y = -4.2 * root.scale.y * depth - 0.25
