class_name GroveProps
## 심연의 생체수림 소품: 뿌리, 버섯, 살덩이, 덩굴.

const BARK := Color(0.26, 0.19, 0.17)
const MOSS := Color(0.24, 0.4, 0.17)
const LEAF := Color(0.33, 0.5, 0.27)
const FLESH := Color(0.62, 0.27, 0.33)
const PALE := Color(0.86, 0.72, 0.62)
const SPORE := Color(0.66, 0.84, 0.44)
const PETAL := Color(0.92, 0.32, 0.58)


static func _g(color: Color, glow := 0.0) -> Color:
	return Color(color.r, color.g, color.b, glow)


static func draw(b: RegionProps.Brush, piece: String) -> bool:
	match piece:
		"grove_floor", "grove_floor_flesh":
			# 이끼와 살이 뒤엉킨 울퉁불퉁한 땅.
			var living := piece == "grove_floor_flesh"
			var low := _g(FLESH.darkened(0.55)) if living else _g(Color(0.12, 0.14, 0.09))
			var high := _g(FLESH.darkened(0.3)) if living else _g(Color(0.2, 0.25, 0.13))
			b.box(Vector3(0, -0.12, 0), Vector3(4.0, 0.22, 4.0), low)
			for i in 9:
				var spot := Vector3(-1.35 + 1.35 * (i % 3) + b.rng.randf_range(-0.3, 0.3), -0.05, -1.35 + 1.35 * (i / 3) + b.rng.randf_range(-0.3, 0.3))
				b.mound(b.rng.randf_range(0.6, 0.95), b.rng.randf_range(0.07, 0.11), 7, low, high.lightened(b.rng.randf_range(0.0, 0.08)), spot)
			for i in 2:
				var turn := b.rng.randf() * TAU
				var dir := Vector3(sin(turn), 0, cos(turn))
				b.limb([-dir * 1.8 + Vector3.UP * 0.0, dir.cross(Vector3.UP) * 0.4 + Vector3.UP * 0.03, dir * 1.8] as Array[Vector3], [0.08, 0.11, 0.05] as Array[float], 5, _g(BARK), _g(FLESH.darkened(0.4) if living else BARK.lightened(0.08)))
		"root_wall", "root_wall_eye":
			for i in 7:
				var x := -1.8 + i * 0.6
				var sway := b.rng.randf_range(-0.35, 0.35)
				b.limb([Vector3(x, 0, b.rng.randf_range(-0.2, 0.2)), Vector3(x + sway, 1.3, b.rng.randf_range(-0.1, 0.25)), Vector3(x - sway * 0.6, 2.7, 0.1), Vector3(x + sway * 0.4, b.rng.randf_range(3.6, 4.4), -0.1)] as Array[Vector3], [0.46, 0.38, 0.32, 0.12] as Array[float], 6, _g(BARK.darkened(0.25)), _g(BARK.lightened(0.05 + 0.1 * b.rng.randf())))
			for i in 4:
				b.ball(Vector3(b.rng.randf_range(-1.6, 1.6), b.rng.randf_range(0.4, 3.0), 0.42), Vector3(0.22, 0.12, 0.2), _g(MOSS.darkened(0.2)), _g(LEAF.darkened(0.1), 0.05), 6, 4)
			if piece == "root_wall_eye":
				# 벽에 박힌 눈. 지켜보고 있다.
				b.ball(Vector3(0.1, 2.05, 0.42), Vector3(0.46, 0.4, 0.26), _g(FLESH.darkened(0.2)), _g(FLESH), 8, 5)
				b.ball(Vector3(0.1, 2.05, 0.58), Vector3(0.28, 0.25, 0.18), _g(PALE, 0.2), _g(PALE, 0.3), 8, 5)
				b.shaft(Vector3(0.1, 2.05, 0.72), Vector3(0.1, 2.05, 0.78), 0.12, 0.08, 6, _g(SPORE, 2.4), _g(SPORE, 3.0))
		"root_arch":
			for side in [-1.0, 1.0]:
				b.limb([Vector3(side * 1.7, 0, 0), Vector3(side * 1.55, 1.5, 0.05), Vector3(side * 1.35, 2.7, 0), Vector3(side * 0.6, 3.55, 0), Vector3(-side * 0.3, 3.8, 0.05)] as Array[Vector3], [0.62, 0.45, 0.4, 0.3, 0.12] as Array[float], 7, _g(BARK.darkened(0.2)), _g(BARK.lightened(0.1)))
				b.limb([Vector3(side * 1.95, 0, 0.3), Vector3(side * 1.5, 1.9, 0.4), Vector3(side * 1.75, 3.2, 0.2)] as Array[Vector3], [0.24, 0.17, 0.05] as Array[float], 5, _g(FLESH.darkened(0.45)), _g(FLESH.darkened(0.15), 0.1))
			for i in 5:
				b.blade(Vector3(-0.9 + i * 0.45, 3.6 - 0.12 * absf(i - 2), 0.15), -b.rng.randf_range(0.4, 0.9), 0.07, Vector3(0, 0, 0.1), _g(MOSS), _g(LEAF, 0.4), 0.08)
		"root_knot":
			for i in 5:
				var turn := TAU * i / 5.0
				var out := Vector3(sin(turn), 0, cos(turn))
				b.limb([out * 0.75, out * 0.4 + Vector3.UP * 1.0, out.rotated(Vector3.UP, 1.2) * 0.35 + Vector3.UP * 2.3, out * 0.15 + Vector3.UP * 3.9] as Array[Vector3], [0.26, 0.3, 0.24, 0.08] as Array[float], 5, _g(BARK.darkened(0.25)), _g(BARK.lightened(0.08)))
		"giant_mushroom":
			b.limb([Vector3(0.1, 0, 0), Vector3(-0.08, 1.1, 0.05), Vector3(0.05, 2.5, 0)] as Array[Vector3], [0.52, 0.34, 0.4] as Array[float], 9, _g(PALE.darkened(0.45)), _g(PALE.darkened(0.15)))
			b.shaft(Vector3(0.05, 2.35, 0), Vector3(0.05, 2.6, 0), 1.0, 1.45, 11, _g(SPORE.darkened(0.3), 0.9), _g(Color(0.38, 0.24, 0.33)))
			b.shaft(Vector3(0.05, 2.6, 0), Vector3(0.05, 3.15, 0), 1.45, 0.85, 11, _g(Color(0.38, 0.23, 0.32)), _g(Color(0.52, 0.31, 0.41)))
			b.shaft(Vector3(0.05, 3.15, 0), Vector3(0.05, 3.4, 0), 0.85, 0.0, 11, _g(Color(0.52, 0.31, 0.41)), _g(Color(0.64, 0.41, 0.48)))
			for i in 7:
				var turn := b.rng.randf() * TAU
				var away := b.rng.randf_range(0.5, 1.15)
				b.ball(Vector3(sin(turn) * away, 3.2 - away * 0.35, cos(turn) * away), Vector3.ONE * b.rng.randf_range(0.1, 0.18), _g(SPORE, 1.0), _g(SPORE, 1.6), 6, 4)
		"mushrooms":
			for i in 5:
				var at := Vector3(b.rng.randf_range(-0.6, 0.6), 0, b.rng.randf_range(-0.6, 0.6))
				var tall := b.rng.randf_range(0.2, 0.6)
				b.shaft(at, at + Vector3.UP * tall, 0.06, 0.05, 5, _g(PALE.darkened(0.3)), _g(PALE))
				b.shaft(at + Vector3.UP * tall * 0.9, at + Vector3.UP * (tall * 0.9 + 0.17), 0.2, 0.0, 7, _g(SPORE.darkened(0.2), 0.9), _g(Color(0.55, 0.85, 0.35), 0.4))
		"fern":
			for i in 8:
				var turn := TAU * i / 8.0 + b.rng.randf() * 0.3
				b.blade(Vector3.ZERO, b.rng.randf_range(0.35, 0.75), 0.09, Vector3(sin(turn), 0, cos(turn)) * b.rng.randf_range(0.5, 0.9), _g(MOSS.darkened(0.3)), _g(LEAF, 0.25), 0.1)
		"flesh_mound":
			b.mound(1.35, 0.7, 10, _g(FLESH.darkened(0.55)), _g(FLESH.darkened(0.3)))
			b.ball(Vector3(0, 1.0, 0), Vector3(1.12, 1.15, 1.08), _g(FLESH.darkened(0.45)), _g(FLESH), 9, 6)
			for i in 6:
				var turn := TAU * i / 6.0
				var out := Vector3(sin(turn), 0, cos(turn))
				b.limb([out * 1.25, out * 1.15 + Vector3.UP * 0.9, out * 0.6 + Vector3.UP * 1.95, Vector3(0, 2.2, 0)] as Array[Vector3], [0.13, 0.1, 0.08, 0.04] as Array[float], 5, _g(BARK), _g(PALE.darkened(0.25)))
			b.ball(Vector3(0.2, 1.5, 0.85), Vector3(0.25, 0.22, 0.2), _g(PETAL, 0.8), _g(PETAL, 1.4), 7, 4)
		"flesh_bulb":
			b.mound(0.9, 0.25, 8, _g(FLESH.darkened(0.55)), _g(FLESH.darkened(0.35)))
			b.ball(Vector3(0, 0.75, 0), Vector3(0.62, 0.72, 0.6), _g(FLESH.darkened(0.35)), _g(PETAL, 0.35), 8, 6)
			b.ball(Vector3(0.65, 0.4, 0.3), Vector3(0.36, 0.42, 0.36), _g(FLESH.darkened(0.35)), _g(PETAL, 0.45), 7, 5)
			for i in 5:
				var turn := TAU * i / 5.0
				b.limb([Vector3(sin(turn) * 0.8, 0, cos(turn) * 0.8), Vector3(sin(turn) * 0.66, 0.6, cos(turn) * 0.66), Vector3(sin(turn) * 0.3, 1.35, cos(turn) * 0.3)] as Array[Vector3], [0.1, 0.08, 0.02] as Array[float], 5, _g(BARK), _g(MOSS))
		"spore_pod":
			b.mound(0.6, 0.16, 7, _g(BARK.darkened(0.2)), _g(MOSS.darkened(0.2)))
			b.ball(Vector3(0, 0.62, 0), Vector3(0.5, 0.56, 0.5), _g(MOSS), _g(SPORE, 1.0), 8, 5)
			for i in 6:
				var turn := TAU * i / 6.0
				var out := Vector3(sin(turn), 0, cos(turn))
				b.limb([out * 0.4 + Vector3.UP * 0.1, out * 0.55 + Vector3.UP * 0.6, out * 0.24 + Vector3.UP * 1.2] as Array[Vector3], [0.09, 0.07, 0.0] as Array[float], 4, _g(BARK), _g(LEAF))
			for i in 5:
				var turn := TAU * i / 5.0 + 0.4
				b.ball(Vector3(sin(turn) * 0.42, 0.75, cos(turn) * 0.42), Vector3.ONE * 0.1, _g(SPORE, 2.2), _g(SPORE, 3.0), 5, 4)
		"thorn_vine":
			b.limb([Vector3(-0.2, 0, -1.0), Vector3(0.25, 0.75, -0.3), Vector3(-0.2, 1.05, 0.35), Vector3(0.1, 0.1, 1.05)] as Array[Vector3], [0.22, 0.27, 0.22, 0.14] as Array[float], 6, _g(BARK), _g(MOSS))
			for i in 9:
				var z := -0.9 + i * 0.22
				var out := Vector3(b.rng.randf_range(-1, 1), b.rng.randf_range(0.4, 1.0), 0).normalized()
				b.shaft(Vector3(0.1 * sin(i * 1.7), 0.55 + 0.4 * sin((z + 1.0) * 1.5), z), Vector3(0.1 * sin(i * 1.7), 0.55 + 0.4 * sin((z + 1.0) * 1.5), z) + out * 0.5, 0.08, 0.0, 4, _g(BARK), _g(PALE, 0.15))
		"vine_wall":
			for i in 9:
				var x := -1.2 + i * 0.3
				b.limb([Vector3(x, 0, b.rng.randf_range(-0.2, 0.2)), Vector3(x + b.rng.randf_range(-0.5, 0.5), 1.1, 0.2), Vector3(x + b.rng.randf_range(-0.5, 0.5), 2.1, -0.1), Vector3(x * 0.8, 3.1, 0)] as Array[Vector3], [0.17, 0.15, 0.13, 0.08] as Array[float], 5, _g(MOSS.darkened(0.3)), _g(LEAF.darkened(0.15)))
			for i in 5:
				b.ball(Vector3(b.rng.randf_range(-1.0, 1.0), b.rng.randf_range(0.6, 2.6), 0.25), Vector3(0.17, 0.17, 0.12), _g(PETAL, 0.7), _g(PETAL, 1.4), 6, 4)
		"glow_bulb":
			b.limb([Vector3(0, 0.75, 0.05), Vector3(0, 0.95, 0.35), Vector3(0, 0.72, 0.55)] as Array[Vector3], [0.09, 0.07, 0.04] as Array[float], 5, _g(BARK), _g(MOSS))
			b.ball(Vector3(0, 0.45, 0.56), Vector3(0.24, 0.32, 0.24), _g(SPORE, 3.2), _g(SPORE.lightened(0.3), 4.0), 7, 5)
			for i in 4:
				var turn := TAU * i / 4.0
				b.tri(Vector3(0, 0.82, 0.56), Vector3(sin(turn) * 0.34, 0.52, 0.56 + cos(turn) * 0.34), Vector3(sin(turn + 0.9) * 0.3, 0.6, 0.56 + cos(turn + 0.9) * 0.3), _g(LEAF), _g(LEAF.darkened(0.2)), _g(LEAF.darkened(0.2)))
		"hanging_vines":
			for i in 8:
				var x := -1.5 + i * 0.43
				b.blade(Vector3(x, 3.9, 0.5), -b.rng.randf_range(0.9, 2.6), 0.1, Vector3(0.05, 0, 0.14), _g(MOSS.darkened(0.3)), _g(LEAF, 0.35), 0.1)
				if i % 3 == 1:
					b.ball(Vector3(x, 1.9, 0.68), Vector3(0.12, 0.16, 0.12), _g(PETAL, 1.2), _g(PETAL, 2.0), 6, 4)
		"egg":
			b.ball(Vector3(0, 0.5, 0), Vector3(0.42, 0.55, 0.42), _g(FLESH.darkened(0.3)), _g(PALE, 0.35), 8, 6)
			b.ball(Vector3(0, 0.5, 0.2), Vector3(0.24, 0.32, 0.26), _g(SPORE, 1.4), _g(SPORE, 2.0), 6, 4)
			for i in 5:
				var turn := TAU * i / 5.0
				b.limb([Vector3(sin(turn) * 0.62, 0, cos(turn) * 0.62), Vector3(sin(turn) * 0.42, 0.3, cos(turn) * 0.42), Vector3(sin(turn) * 0.3, 0.8, cos(turn) * 0.3)] as Array[Vector3], [0.07, 0.05, 0.0] as Array[float], 4, _g(FLESH.darkened(0.4)), _g(FLESH))
		"wood_shoulder":
			b.mound(0.26, 0.2, 7, _g(BARK), _g(MOSS), Vector3(0, 0.02, 0))
			for i in 5:
				b.shaft(Vector3(b.rng.randf_range(-0.12, 0.12), 0.08, b.rng.randf_range(-0.12, 0.12)), Vector3(b.rng.randf_range(-0.4, 0.4), b.rng.randf_range(0.35, 0.65), b.rng.randf_range(-0.3, 0.2)), 0.06, 0.0, 4, _g(BARK), _g(PALE, 0.1))
		"antlers":
			for side in [-1.0, 1.0]:
				b.limb([Vector3(side * 0.18, 0, 0), Vector3(side * 0.5, 0.42, -0.06), Vector3(side * 0.55, 0.95, 0.05), Vector3(side * 0.85, 1.35, 0)] as Array[Vector3], [0.09, 0.08, 0.06, 0.0] as Array[float], 5, _g(BARK), _g(PALE))
				b.shaft(Vector3(side * 0.52, 0.55, 0), Vector3(side * 0.95, 0.8, 0.12), 0.05, 0.0, 4, _g(BARK), _g(PALE))
				b.shaft(Vector3(side * 0.56, 0.95, 0.05), Vector3(side * 0.3, 1.4, 0.1), 0.05, 0.0, 4, _g(BARK), _g(PALE))
				b.ball(Vector3(side * 0.85, 1.35, 0), Vector3.ONE * 0.09, _g(SPORE, 1.8), _g(SPORE, 2.4), 5, 4)
		"parasite_mask":
			# 숙주의 머리와 등에 달라붙은 기생체.
			b.ball(Vector3(0, 0.45, -0.18), Vector3(0.42, 0.34, 0.46), _g(FLESH.darkened(0.3)), _g(FLESH.lightened(0.1)), 8, 5)
			for i in 6:
				var side := -1.0 if i % 2 else 1.0
				var z := 0.15 - 0.22 * (i / 2)
				b.limb([Vector3(side * 0.3, 0.42, z), Vector3(side * 0.62, 0.5, z + 0.08), Vector3(side * 0.52, 0.02, z + 0.22)] as Array[Vector3], [0.06, 0.05, 0.0] as Array[float], 4, _g(FLESH.darkened(0.3)), _g(PALE))
			for x in [-0.14, 0.0, 0.14]:
				b.ball(Vector3(x, 0.52, 0.24), Vector3.ONE * 0.07, _g(SPORE, 2.6), _g(SPORE, 3.2), 5, 4)
		"back_bloom":
			for i in 7:
				var turn := Basis(Vector3.BACK, TAU * i / 7.0)
				b.tri(turn * Vector3(-0.12, 0.12, 0), turn * Vector3(0.12, 0.12, 0), turn * Vector3(0, 0.72, -0.16), _g(PETAL, 0.9), _g(PETAL, 0.9), _g(PETAL.lightened(0.2), 0.4))
				b.tri(turn * Vector3(-0.16, 0.3, -0.02), turn * Vector3(0.16, 0.3, -0.02), turn * Vector3(0, 0.12, 0.02), _g(PETAL.darkened(0.2), 0.3), _g(PETAL.darkened(0.2), 0.3), _g(PETAL, 0.9))
			b.ball(Vector3(0, 0, 0.02), Vector3(0.15, 0.15, 0.1), _g(SPORE, 2.0), _g(SPORE, 2.6), 7, 4)
			for side in [-1.0, 1.0]:
				b.limb([Vector3(0, -0.05, 0), Vector3(side * 0.4, -0.3, -0.06), Vector3(side * 0.62, -0.05, -0.12), Vector3(side * 0.5, 0.2, -0.1)] as Array[Vector3], [0.05, 0.045, 0.03, 0.0] as Array[float], 5, _g(BARK), _g(LEAF, 0.2))
		"thorn_club":
			b.shaft(Vector3(0, -0.4, 0), Vector3(0, 0.6, 0), 0.07, 0.09, 6, _g(BARK), _g(BARK))
			b.ball(Vector3(0, 1.1, 0), Vector3(0.3, 0.62, 0.3), _g(BARK), _g(MOSS), 7, 5)
			for i in 10:
				var turn := TAU * i / 5.0 + i * 0.3
				b.shaft(Vector3(sin(turn) * 0.2, 0.7 + i * 0.09, cos(turn) * 0.2), Vector3(sin(turn) * 0.62, 0.85 + i * 0.09, cos(turn) * 0.62), 0.07, 0.0, 4, _g(BARK), _g(PALE, 0.2))
		_:
			return false
	return true
