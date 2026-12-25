extends BlockBody
## 부식 담즙충: 몸을 물결치며 기고, 머리를 젖혀 산을 뱉는다.

const RINGS := 5

var _head: Node3D
var _rings: Array[Node3D] = []


func _build() -> void:
	_head = pivot(root)
	piece(_head, "slug_head")
	for i in RINGS:
		var ring := pivot(root)
		piece(ring, "slug_ring", Vector3.ZERO, 1.05 - absf(i - 1.3) * 0.16)
		_rings.append(ring)


func _pose(_delta: float) -> void:
	var t := strike_phase()
	var pull := wind(t)
	var hit := blow(t)
	var crawl := _stride * 0.8 + _clock * 1.2
	var sunk := (1.0 - _rise) * 1.4 + (minf(_dead * 1.4, 1.0) * 0.45 if _dead >= 0.0 else 0.0)
	_head.position = Vector3(0, 0.5 + 0.35 * pull + 0.05 * sin(_clock * 2.0) - sunk, 0.55 - 0.25 * pull + 0.3 * hit)
	_head.rotation.x = -0.5 * pull + 0.35 * hit
	for i in RINGS:
		var swell := 0.12 * maxf(sin(_clock * 6.0 - i * 1.1), 0.0) * pull
		_rings[i].position = Vector3(sin(crawl - i * 0.9) * 0.06, 0.4 + maxf(sin(crawl * 1.4 - i * 1.2), 0.0) * 0.13 * (0.3 + gait()) - sunk, 0.12 - i * 0.42 + 0.06 * sin(crawl - i))
		_rings[i].scale = Vector3.ONE * (1.0 + swell)
	root.rotation.z = smoothstep(0.0, 0.6, _dead) * 0.5 if _dead >= 0.0 else 0.0
