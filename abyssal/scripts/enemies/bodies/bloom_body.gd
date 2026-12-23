extends BlockBody
## 만개한 어머니: 뿌리내린 거대한 꽃. 꽃잎을 닫아 힘을 모으고 덩굴 팔로 때린다.

const ARMS := 4
const LINKS := 6

var _stalk: Node3D
var _flower: Node3D
var _petals: Array[Node3D] = []
var _heart: Node3D
var _arms: Array[Array] = []


func _build() -> void:
	_stalk = pivot(root)
	piece(_stalk, "bloom_stalk")
	_flower = pivot(_stalk, Vector3(0, 1.75, 0))
	_heart = pivot(_flower)
	piece(_heart, "bloom_heart")
	for i in 11:
		var inner := i >= 6
		var turn := TAU * i / 6.0 if not inner else TAU * i / 5.0 + 0.3
		var base := pivot(_flower, Vector3(0, 0.02 if not inner else 0.12, 0), Vector3(0, turn, 0))
		var petal := pivot(base, Vector3(0, 0, 0.3))
		piece(petal, "bloom_petal", Vector3.ZERO, 1.0 if not inner else 0.7)
		petal.set_meta(&"inner", inner)
		_petals.append(petal)
	for i in ARMS:
		var side := -1.0 if i % 2 == 0 else 1.0
		var at := pivot(_stalk, Vector3(side * 0.45, 1.1 - 0.4 * (i / 2), 0.1))
		var chain: Array[Node3D] = []
		for j in LINKS:
			var link := pivot(at, Vector3(0, 0, 0.72 if j else 0.0))
			piece(link, "bloom_vine" if j < LINKS - 1 else "bloom_tip", Vector3.ZERO, 1.0 - j * 0.07 if j < LINKS - 1 else 0.9)
			chain.append(link)
			at = link
		_arms.append(chain)


func _pose(_delta: float) -> void:
	var t := strike_phase()
	var pull := wind(t)
	var hit := blow(t)
	var cast := 1.0 if _attack and _attack.kind != AttackData.Kind.MELEE else 0.0
	var close := pull * cast
	for petal in _petals:
		var inner: bool = petal.get_meta(&"inner")
		petal.rotation.x = (-0.75 if inner else -0.12) - 0.95 * close + 0.3 * hit * cast + 0.05 * sin(_clock * 1.6 + petal.get_parent().rotation.y * 2.0) + roar() * 0.25 + (0.9 * smoothstep(0.0, 1.0, _dead) if _dead >= 0.0 else 0.0)
	_heart.rotation.x = 0.1 + 0.2 * hit
	_heart.scale = Vector3.ONE * (1.0 + 0.05 * sin(_clock * 2.4))
	_stalk.rotation = Vector3(-0.1 * pull + 0.2 * hit, 0, sin(_clock * 0.9) * 0.05)
	for i in ARMS:
		var side := -1.0 if i % 2 == 0 else 1.0
		var strong := (1.0 - cast) * (1.0 if i < 2 else 0.35)
		for j in LINKS:
			var link: Node3D = _arms[i][j]
			var wave := sin(_clock * 1.7 - j * 0.7 + i * 1.6) * 0.14
			if j == 0:
				link.rotation = Vector3(-0.35 - 0.95 * pull * strong + 0.75 * hit * strong - 0.4 * close, side * (0.95 - 0.35 * pull * strong - 0.8 * hit * strong), 0)
			else:
				link.rotation = Vector3(0.12 + wave - 0.3 * pull * strong + 0.08 * hit * strong, side * (-0.12 + wave * 0.6) * (1.0 - hit * strong), 0)
	if _spin and t >= 0.0:
		_stalk.rotation.y = smoothstep(0.75, 1.35, t) * TAU
	var depth := 1.0 - smoothstep(0.0, 1.0, _rise)
	if _dead >= 0.0:
		_stalk.rotation.x += smoothstep(0.2, 1.4, _dead) * 0.9
		depth = smoothstep(0.9, 2.0, _dead) * 0.5
	root.position.y = -4.5 * root.scale.y * depth
