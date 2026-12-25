class_name CampProps
## 등불 야영지의 물건: 절벽의 테, 뛰어내리는 널빤지, 낚시터. 앞은 +Z다.

const WOOD := Color(0.42, 0.31, 0.23)
const STONE := Color(0.4, 0.39, 0.44)
const ROPE := Color(0.62, 0.52, 0.34)
const WARM := Color(1.0, 0.72, 0.36)
const DEEP := Color(0.5, 0.52, 0.95)


static func _g(color: Color, glow := 0.0) -> Color:
	return Color(color.r, color.g, color.b, glow)


static func draw(b: RegionProps.Brush, piece: String) -> bool:
	match piece:
		"camp_edge":
			# 절벽 끝의 낮은 바위와 줄. 네 칸에 한 번꼴로 말뚝에 천 조각이 묶여 있다.
			for i in 6:
				var x := -1.75 + i * 0.7 + b.rng.randf_range(-0.12, 0.12)
				var wide := b.rng.randf_range(0.34, 0.62)
				b.ball(Vector3(x, 0.02, b.rng.randf_range(-0.16, 0.14)), Vector3(wide, b.rng.randf_range(0.2, 0.44), wide * 0.8), _g(STONE.darkened(0.42)), _g(STONE.darkened(0.12 + 0.12 * (i % 3))), 6, 4, Basis(Vector3.UP, b.rng.randf() * TAU))
			for x in [-1.3, 1.3]:
				b.shaft(Vector3(x, 0, 0.18), Vector3(x + 0.05, 1.02, 0.18), 0.065, 0.05, 5, _g(WOOD.darkened(0.3)), _g(WOOD))
			var last := Vector3(-2.0, 0.72, 0.18)
			for i in range(1, 9):
				var t := i / 8.0
				var at := Vector3(-2.0 + 4.0 * t, 0.72 + 0.14 * absf(sin(t * TAU)), 0.18)
				b.shaft(last, at, 0.022, 0.022, 4, _g(ROPE.darkened(0.2)), _g(ROPE.darkened(0.2)))
				last = at
			b.tri(Vector3(1.32, 0.96, 0.24), Vector3(1.5, 0.92, 0.26), Vector3(1.44, 0.5, 0.3), _g(Color(0.5, 0.26, 0.24)), _g(Color(0.5, 0.26, 0.24)), _g(Color(0.6, 0.34, 0.3)), 0.0, 0.0, 0.08)
		"camp_ground", "camp_path":
			# 밟혀 다져진 흙. 칸마다 안쪽 점만 흔들어 이웃과 빈틈없이 맞물린다.
			var tone := Color(0.4, 0.375, 0.35) if piece == "camp_ground" else Color(0.47, 0.43, 0.38)
			var spots := []
			for z in 6:
				for x in 6:
					var inner: bool = x > 0 and x < 5 and z > 0 and z < 5
					spots.append(Vector3(-2.0 + x * 0.8 + (b.rng.randf_range(-0.2, 0.2) if inner else 0.0), b.rng.randf_range(0.0, 0.06) if inner else 0.0, -2.0 + z * 0.8 + (b.rng.randf_range(-0.2, 0.2) if inner else 0.0)))
			for z in 5:
				for x in 5:
					var i := z * 6 + x
					var a := _g(tone.darkened(b.rng.randf() * 0.09))
					var c := _g(tone.darkened(b.rng.randf() * 0.09))
					b.tri(spots[i], spots[i + 1], spots[i + 7], a, a, a)
					b.tri(spots[i], spots[i + 7], spots[i + 6], c, c, c)
			for i in 7:
				var at := Vector3(b.rng.randf_range(-1.8, 1.8), 0.02, b.rng.randf_range(-1.8, 1.8))
				b.ball(at, Vector3(0.13, 0.07, 0.1) * b.rng.randf_range(0.6, 1.5), _g(STONE.darkened(0.3)), _g(STONE.darkened(0.05)), 5, 3)
		"camp_plank":
			# 심연 위로 뻗은 널빤지. +Z가 구덩이 쪽이다.
			for i in 5:
				b.box(Vector3(0, 0.13 + 0.012 * i, -0.9 + i * 0.78), Vector3(1.5 - 0.05 * i, 0.12, 0.7), _g(WOOD.lightened(0.05 + 0.05 * (i % 2))), Basis(Vector3.UP, b.rng.randf_range(-0.04, 0.04)))
			for x in [-0.52, 0.52]:
				b.box(Vector3(x, 0.04, 0.6), Vector3(0.14, 0.14, 4.0), _g(WOOD.darkened(0.25)))
			for x in [-1.02, 1.02]:
				b.shaft(Vector3(x, 0, -1.0), Vector3(x * 1.03, 1.75, -1.0), 0.09, 0.075, 6, _g(WOOD.darkened(0.3)), _g(WOOD))
				b.shaft(Vector3(x * 1.03, 1.62, -1.0), Vector3(x * 1.03, 1.62, -0.6), 0.045, 0.04, 5, _g(WOOD), _g(WOOD))
				_lamp(b, Vector3(x * 1.03, 1.18, -0.6), DEEP)
			# 앞선 이들이 남긴 신발 자국 대신 묶어 둔 매듭
			for i in 4:
				b.shaft(Vector3(-0.98 + 0.06 * i, 0.5 + 0.2 * i, -0.94), Vector3(-0.9 + 0.05 * i, 0.36 + 0.2 * i, -0.86), 0.03, 0.02, 4, _g(ROPE), _g([Color(0.6, 0.3, 0.28), Color(0.34, 0.45, 0.6), Color(0.62, 0.55, 0.36), Color(0.4, 0.52, 0.36)][i]))
		"camp_rod":
			# 구덩이로 드리운 낚싯대. +Z 쪽으로 뻗는다.
			b.shaft(Vector3(0, 0.0, 0), Vector3(0, 0.55, 0.1), 0.06, 0.05, 5, _g(WOOD.darkened(0.3)), _g(WOOD.darkened(0.1)))
			var last := Vector3(0, 0.5, 0.05)
			for i in range(1, 7):
				var t := i / 6.0
				var at := Vector3(0, 0.5 + 1.5 * t - 0.62 * t * t, 0.05 + 2.3 * t)
				b.shaft(last, at, 0.04 * (1.15 - t), 0.034 * (1.1 - t), 5, _g(WOOD.lightened(0.05)), _g(WOOD.lightened(0.16)))
				last = at
			b.shaft(last, last + Vector3(0, -3.4, 0.2), 0.012, 0.012, 3, _g(Color(0.8, 0.84, 0.95), 0.35), _g(Color(0.8, 0.84, 0.95), 0.6))
			b.ball(last + Vector3(0, -2.2, 0.13), Vector3(0.1, 0.13, 0.1), _g(Color(0.85, 0.3, 0.24), 0.3), _g(Color(0.95, 0.9, 0.82), 0.4), 6, 4)
		"camp_board":
			# 확률을 적어 둔 널빤지
			for x in [-0.72, 0.72]:
				b.shaft(Vector3(x, 0, 0), Vector3(x * 0.98, 1.75, 0), 0.07, 0.06, 5, _g(WOOD.darkened(0.3)), _g(WOOD))
			b.box(Vector3(0, 1.18, 0.05), Vector3(1.75, 0.95, 0.09), _g(WOOD.lightened(0.1)), Basis(Vector3(0, 0, 1), -0.03))
			for i in 5:
				b.box(Vector3(-0.34, 1.5 - i * 0.16, 0.11), Vector3(0.62 - 0.07 * (i % 3), 0.05, 0.015), _g(Color(0.86, 0.82, 0.7)), Basis(Vector3(0, 0, 1), -0.03))
				b.box(Vector3(0.44, 1.48 - i * 0.16, 0.11), Vector3(0.44 - 0.07 * i, 0.07, 0.015), _g([Color(0.62, 0.65, 0.7), Color(0.42, 0.78, 0.5), Color(0.4, 0.6, 0.92), Color(0.95, 0.65, 0.28), Color(0.92, 0.36, 0.5)][i], 0.35), Basis(Vector3(0, 0, 1), -0.03))
			b.shaft(Vector3(-0.98, 0, 0.36), Vector3(-0.98, 0.42, 0.36), 0.2, 0.25, 9, _g(WOOD.darkened(0.2)), _g(WOOD))
			b.shaft(Vector3(-0.98, 0.4, 0.36), Vector3(-0.98, 0.43, 0.36), 0.2, 0.2, 9, _g(Color(0.2, 0.22, 0.4), 0.3), _g(Color(0.34, 0.38, 0.75), 0.6))
		"camp_seat":
			# 불가에 놓인 통나무
			b.shaft(Vector3(-0.8, 0.24, 0), Vector3(0.8, 0.24, 0), 0.26, 0.24, 8, _g(WOOD.darkened(0.35)), _g(WOOD.darkened(0.2)))
			for x in [-0.81, 0.81]:
				b.shaft(Vector3(x, 0.24, 0), Vector3(x * 1.02, 0.24, 0), 0.2, 0.2, 8, _g(WOOD.lightened(0.2)), _g(WOOD.lightened(0.28)))
		"camp_line":
			# 기둥 사이에 늘어뜨린 등불들
			for x in [-2.6, 2.6]:
				b.shaft(Vector3(x, 0, 0), Vector3(x, 3.1, 0), 0.09, 0.07, 6, _g(WOOD.darkened(0.3)), _g(WOOD))
			var last := Vector3(-2.6, 2.95, 0)
			for i in range(1, 13):
				var t := i / 12.0
				var at := Vector3(-2.6 + 5.2 * t, 2.95 - 0.62 * sin(t * PI), 0)
				b.shaft(last, at, 0.02, 0.02, 3, _g(ROPE.darkened(0.35)), _g(ROPE.darkened(0.35)))
				if i % 3 == 0 and i < 12:
					_lamp(b, at + Vector3.DOWN * 0.42, WARM, 0.72)
				last = at
		"camp_fire":
			# 여럿이 둘러앉는 큰 불. 불꽃은 DungeonBuilder가 따로 얹는다.
			for i in 11:
				var turn := TAU * i / 11.0
				b.ball(Vector3(sin(turn) * 0.86, 0.1, cos(turn) * 0.86), Vector3(0.25, 0.2, 0.2) * b.rng.randf_range(0.8, 1.15), _g(STONE.darkened(0.35)), _g(STONE.lightened(0.05)), 6, 4, Basis(Vector3.UP, turn))
			b.shaft(Vector3(0, 0.02, 0), Vector3(0, 0.07, 0), 0.8, 0.7, 10, _g(Color(0.1, 0.07, 0.06)), _g(Color(0.5, 0.16, 0.05), 0.7))
			for i in 6:
				var turn := TAU * i / 6.0 + 0.3
				b.shaft(Vector3(sin(turn) * 0.62, 0.08, cos(turn) * 0.62), Vector3(sin(turn) * -0.06, 0.74, cos(turn) * -0.06), 0.11, 0.08, 6, _g(Color(0.24, 0.16, 0.12)), _g(Color(0.95, 0.34, 0.08), 1.3))
			b.ball(Vector3(0, 0.32, 0), Vector3(0.36, 0.3, 0.36), _g(Color(1.0, 0.36, 0.08), 1.6), _g(Color(1.0, 0.7, 0.3), 2.6), 8, 5)
		"camp_worn":
			# 사람이 오가며 닳은 자리: 불 둘레와, 불에서 갈라지는 길들. 야영지 한가운데를 0으로 놓고 그린다.
			var dust := Color(0.56, 0.49, 0.4)
			_patch(b, Vector3(7.2, 0.07, 7.2), 4.1, dust.lightened(0.04))
			for way: Array in [[Vector2(5.4, 5.4), Vector2(3.4, 3.4), 1.0], [Vector2(5.2, 8.6), Vector2(-1.4, 10.4), 0.8], [Vector2(-1.0, 10.2), Vector2(-8.6, 6.8), 0.7], [Vector2(8.6, 4.6), Vector2(9.6, -0.2), 0.8], [Vector2(9.6, 0.2), Vector2(10.4, -7.0), 0.75], [Vector2(9.2, -2.4), Vector2(5.0, -4.0), 0.7]]:
				_trail(b, way[0], way[1], way[2], dust)
			# 불가에 깐 자리들
			for mat: Array in [[Vector3(9.8, 0.09, 6.2), 0.35, Color(0.52, 0.24, 0.24)], [Vector3(6.0, 0.09, 9.9), 1.2, Color(0.26, 0.36, 0.5)], [Vector3(9.6, 0.09, 8.9), 0.78, Color(0.5, 0.4, 0.22)], [Vector3(8.4, 0.09, 4.5), 0.1, Color(0.3, 0.42, 0.34)], [Vector3(4.3, 0.09, 8.3), 1.45, Color(0.42, 0.3, 0.48)]]:
				var turned := Basis(Vector3.UP, mat[1])
				b.box(mat[0], Vector3(1.7, 0.04, 1.25), _g(mat[2]), turned)
				for x in [-0.72, 0.72]:
					b.box(mat[0] + turned * Vector3(x, 0.022, 0), Vector3(0.1, 0.01, 1.25), _g((mat[2] as Color).lightened(0.35)), turned)
				b.box(mat[0] + turned * Vector3(0, 0.022, 0), Vector3(0.42, 0.01, 0.42), _g((mat[2] as Color).lightened(0.25)), turned * Basis(Vector3.UP, PI * 0.25))
		"camp_cliff":
			# 카메라에서 보이는 두 면의 절벽. 야영지 한가운데를 0으로 놓고 그린다.
			for face: Array in [[Vector3(14, 0, 14), Vector3(14, 0, -10), Vector3.RIGHT], [Vector3(-10, 0, 14), Vector3(14, 0, 14), Vector3.BACK], [Vector3(10, 0, -10), Vector3(10, 0, -14), Vector3.RIGHT], [Vector3(-14, 0, 10), Vector3(-10, 0, 10), Vector3.BACK]]:
				_cliff(b, face[0], face[1], face[2])
		"camp_isle_a", "camp_isle_b", "camp_isle_c":
			# 심연에 떠 있는 바위 조각. 앞서 내려간 이들의 등불이 하나씩 남아 있다.
			var grit := Color(0.36, 0.34, 0.45)
			b.ball(Vector3(0, -0.5, 0), Vector3(1.7, 0.75, 1.3), _g(grit.darkened(0.4), 0.4), _g(grit.lightened(0.14), 0.4), 8, 5)
			b.shaft(Vector3(0.2, -3.0, 0.1), Vector3(0, -0.7, 0), 0.08, 1.15, 7, _g(grit.darkened(0.6), 0.5), _g(grit.darkened(0.2), 0.5))
			b.shaft(Vector3(-0.8, -2.0, 0.3), Vector3(-0.6, -0.6, 0.1), 0.05, 0.5, 5, _g(grit.darkened(0.6), 0.5), _g(grit.darkened(0.2), 0.5))
			if piece == "camp_isle_a":
				b.shaft(Vector3(0.3, 0.1, 0), Vector3(0.36, 1.5, 0), 0.07, 0.05, 5, _g(WOOD.darkened(0.3)), _g(WOOD))
				_lamp(b, Vector3(0.36, 1.5, 0), WARM, 1.2)
			elif piece == "camp_isle_b":
				for i in 4:
					b.crystal(Vector3(-0.5 + i * 0.4, 0.0, 0.2 - 0.2 * (i % 2)), Vector3(-0.3 + 0.2 * i, 1, 0.1), 0.6 + 0.3 * (i % 3), 0.14, _g(DEEP.darkened(0.3), 0.8), _g(DEEP.lightened(0.2), 1.6))
			else:
				# 부러진 다리의 한 도막
				for i in 4:
					b.box(Vector3(0, 0.26, -1.0 + i * 0.62), Vector3(1.5, 0.1, 0.5), _g(WOOD.darkened(0.12 * (i % 2))), Basis(Vector3(0, 0, 1), 0.05 * (i - 1.5)))
				b.shaft(Vector3(0.72, 0.1, 0.9), Vector3(0.78, 1.3, 0.95), 0.07, 0.06, 5, _g(WOOD.darkened(0.3)), _g(WOOD))
		"camp_tent_red":
			_tent(b, Color(0.56, 0.25, 0.24), Color(0.74, 0.66, 0.54))
		"camp_tent_blue":
			_tent(b, Color(0.27, 0.36, 0.52), Color(0.7, 0.69, 0.66))
		"camp_tent_moss":
			_tent(b, Color(0.33, 0.42, 0.32), Color(0.72, 0.66, 0.5))
		"camp_tent_gold":
			_tent(b, Color(0.62, 0.47, 0.25), Color(0.5, 0.3, 0.3))
		_:
			return false
	return true


## 줄무늬 천막. 앞자락이 걷혀 있고 안에 등불이 켜져 있다.
static func _tent(b: RegionProps.Brush, cloth: Color, stripe: Color) -> void:
	const HIGH := 2.25
	const WIDE := 1.45
	const LONG := 1.6
	const PARTS := 6
	for side: float in [-1.0, 1.0]:
		for i in PARTS:
			var z := -LONG + 2.0 * LONG * i / PARTS
			var next := z + 2.0 * LONG / PARTS
			var tone := cloth if i % 2 == 0 else stripe
			var top := _g(tone.lightened(0.05))
			var low := _g(tone.darkened(0.22))
			# 가운데가 조금 처진 두 폭
			var ridge := Vector3(0, HIGH, z)
			var ridge_next := Vector3(0, HIGH, next)
			var waist := Vector3(side * WIDE * 0.42, HIGH * 0.5, z)
			var waist_next := Vector3(side * WIDE * 0.42, HIGH * 0.5, next)
			var foot := Vector3(side * WIDE, 0.02, z)
			var foot_next := Vector3(side * WIDE, 0.02, next)
			for flip in 2:
				var quads := [[ridge, ridge_next, waist_next, waist, top, tone], [waist, waist_next, foot_next, foot, tone, low]]
				for q: Array in quads:
					var a: Color = _g(q[4]) if flip == 0 else _g((q[4] as Color).darkened(0.45))
					var c: Color = _g(q[5]) if flip == 0 else _g((q[5] as Color).darkened(0.45))
					if (side > 0.0) == (flip == 0):
						b.tri(q[0], q[1], q[2], a, a, c)
						b.tri(q[0], q[2], q[3], a, c, c)
					else:
						b.tri(q[2], q[1], q[0], c, a, a)
						b.tri(q[3], q[2], q[0], c, c, a)
		# 걷어 올린 앞자락
		b.tri(Vector3(0, HIGH, LONG), Vector3(side * WIDE * 0.42, HIGH * 0.5, LONG), Vector3(side * 0.3, HIGH * 0.55, LONG + 0.12), _g(stripe), _g(stripe.darkened(0.1)), _g(stripe))
		b.tri(Vector3(side * WIDE * 0.42, HIGH * 0.5, LONG), Vector3(side * WIDE, 0.02, LONG), Vector3(side * 0.62, HIGH * 0.42, LONG + 0.16), _g(stripe), _g(stripe.darkened(0.3)), _g(stripe.darkened(0.05)))
		# 당김줄과 말뚝
		for z: float in [-LONG, LONG]:
			b.shaft(Vector3(side * WIDE * 0.42, HIGH * 0.5, z), Vector3(side * (WIDE + 0.75), 0.05, z * 1.25), 0.014, 0.014, 3, _g(ROPE), _g(ROPE))
			b.shaft(Vector3(side * (WIDE + 0.75), 0, z * 1.25), Vector3(side * (WIDE + 0.82), 0.24, z * 1.27), 0.04, 0.03, 4, _g(WOOD.darkened(0.3)), _g(WOOD))
	for flip in 2:
		var back := _g(cloth.darkened(0.25))
		if flip == 0:
			b.tri(Vector3(-WIDE, 0.02, -LONG), Vector3(0, HIGH, -LONG), Vector3(WIDE, 0.02, -LONG), back, back, back)
		else:
			b.tri(Vector3(WIDE, 0.02, -LONG), Vector3(0, HIGH, -LONG), Vector3(-WIDE, 0.02, -LONG), back, back, back)
	for z: float in [-LONG, LONG]:
		b.shaft(Vector3(0, 0, z), Vector3(0, HIGH + 0.3, z), 0.055, 0.045, 5, _g(WOOD.darkened(0.25)), _g(WOOD))
	b.tri(Vector3(0, HIGH + 0.3, LONG), Vector3(0, HIGH + 0.02, LONG), Vector3(0.6, HIGH + 0.2, LONG), _g(cloth), _g(cloth), _g(cloth.lightened(0.15)), 0.0, 0.0, 0.1)
	b.tri(Vector3(0.6, HIGH + 0.2, LONG), Vector3(0, HIGH + 0.02, LONG), Vector3(0, HIGH + 0.3, LONG), _g(cloth.lightened(0.15)), _g(cloth), _g(cloth), 0.1, 0.0, 0.0)
	b.box(Vector3(0, 0.05, 0.1), Vector3(2.1, 0.07, 2.9), _g(cloth.darkened(0.35)))
	b.box(Vector3(-0.5, 0.16, -0.35), Vector3(0.75, 0.16, 1.7), _g(stripe.darkened(0.12)))
	b.ball(Vector3(-0.5, 0.3, -1.0), Vector3(0.3, 0.12, 0.18), _g(stripe.lightened(0.2)), _g(stripe.lightened(0.3)), 7, 4)
	_lamp(b, Vector3(0.1, 1.35, 0.7), WARM, 0.85)


## 가장자리가 들쭉날쭉한 닳은 땅.
static func _patch(b: RegionProps.Brush, at: Vector3, wide: float, tone: Color) -> void:
	const SIDES := 22
	var rim: Array[Vector3] = []
	for i in SIDES:
		rim.append(at + Vector3(wide * b.rng.randf_range(0.86, 1.08), 0, 0).rotated(Vector3.UP, TAU * i / SIDES))
	for i in SIDES:
		var a := _g(tone.darkened(b.rng.randf() * 0.07))
		b.tri(at, rim[i], rim[(i + 1) % SIDES], a, a, a)


static func _trail(b: RegionProps.Brush, from: Vector2, to: Vector2, wide: float, tone: Color) -> void:
	var parts := maxi(3, roundi(from.distance_to(to) / 1.1))
	var side := (to - from).normalized().orthogonal()
	var last: Array[Vector3] = []
	for i in parts + 1:
		var mid := from.lerp(to, float(i) / parts) + side * sin(float(i) / parts * PI) * 0.5
		var now: Array[Vector3] = []
		for way: float in [-1.0, 1.0]:
			var edge := mid + side * way * wide * b.rng.randf_range(0.7, 1.15) * (0.6 if i == parts else 1.0)
			now.append(Vector3(edge.x, 0.072, edge.y))
		if last:
			var a := _g(tone.darkened(b.rng.randf() * 0.08))
			for t: Array in [[last[0], last[1], now[1]], [last[0], now[1], now[0]]]:
				if (t[1] - t[0]).cross(t[2] - t[0]).y > 0.0:
					b.tri(t[0], t[2], t[1], a, a, a)
				else:
					b.tri(t[0], t[1], t[2], a, a, a)
		last = now


## 아래로 갈수록 어두워지는 바위 벽.
static func _cliff(b: RegionProps.Brush, from: Vector3, to: Vector3, out: Vector3) -> void:
	const DEPTHS: Array[float] = [0.0, -1.1, -3.0, -5.4, -9.0]
	const TONES: Array[float] = [0.0, 0.1, 0.42, 0.7, 0.93]
	var parts := roundi(from.distance_to(to) / 1.6)
	var grid := []
	for row in DEPTHS.size():
		var line: Array[Vector3] = []
		for i in parts + 1:
			var pull := 0.0 if row == 0 else b.rng.randf_range(-0.5, 0.55) - 0.32 * row
			var slip := 0.0 if row == 0 or i == 0 or i == parts else b.rng.randf_range(-0.35, 0.35)
			line.append(from.lerp(to, (i + slip) / parts) + out * pull + Vector3.UP * (DEPTHS[row] + (0.0 if row == 0 else b.rng.randf_range(-0.35, 0.35))))
		grid.append(line)
	# 달빛이 닿지 않는 옆면이라 스스로 조금 빛나게 그린다.
	var rock := Color(0.47, 0.44, 0.54)
	var dark := Color(0.07, 0.06, 0.16)
	for row in DEPTHS.size() - 1:
		for i in parts:
			var shade := b.rng.randf_range(0.0, 0.12)
			var a := _g(rock.lerp(dark, TONES[row]).darkened(shade * 2.4), 0.6)
			var c := _g(rock.lerp(dark, TONES[row + 1]).darkened(shade * 2.4), 0.6)
			for t: Array in [[grid[row][i], grid[row][i + 1], grid[row + 1][i + 1], a, a, c], [grid[row][i], grid[row + 1][i + 1], grid[row + 1][i], a, c, c]]:
				if (t[1] - t[0]).cross(t[2] - t[0]).dot(out) > 0.0:
					b.tri(t[0], t[2], t[1], t[3], t[5], t[4])
				else:
					b.tri(t[0], t[1], t[2], t[3], t[4], t[5])


static func _lamp(b: RegionProps.Brush, at: Vector3, color: Color, k := 1.0) -> void:
	b.shaft(at + Vector3.UP * 0.34 * k, at + Vector3.UP * 0.5 * k, 0.22 * k, 0.04, 6, _g(WOOD.darkened(0.45)), _g(WOOD.darkened(0.45)))
	b.shaft(at, at + Vector3.UP * 0.34 * k, 0.14 * k, 0.18 * k, 6, _g(color, 1.9), _g(color.lightened(0.2), 2.6))
	b.shaft(at + Vector3.DOWN * 0.06, at, 0.16 * k, 0.16 * k, 6, _g(WOOD.darkened(0.45)), _g(WOOD.darkened(0.45)))
