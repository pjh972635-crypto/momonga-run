class_name HomeProps
## 나의 터에 놓는 것: 화덕, 허수아비, 상, 진열대와 여덟 전리품. 앞은 +Z다.

const WOOD := Color(0.44, 0.31, 0.21)
const IRON := Color(0.36, 0.38, 0.44)
const STONE := Color(0.54, 0.53, 0.54)
const BRICK := Color(0.56, 0.31, 0.24)
const STRAW := Color(0.78, 0.62, 0.34)
const GOLD := Color(0.86, 0.66, 0.28)
## 진열대 윗면의 높이
const TOP := 0.92


static func _g(color: Color, glow := 0.0) -> Color:
	return Color(color.r, color.g, color.b, glow)


static func draw(b: RegionProps.Brush, piece: String) -> bool:
	match piece:
		"home_plot":
			# 아직 아무것도 없는 자리: 네 귀의 말뚝과 줄
			for x in [-0.8, 0.8]:
				for z in [-0.6, 0.6]:
					b.shaft(Vector3(x, 0, z), Vector3(x, 0.42, z), 0.05, 0.035, 5, _g(WOOD.darkened(0.2)), _g(WOOD))
			for z in [-0.6, 0.6]:
				b.shaft(Vector3(-0.8, 0.34, z), Vector3(0.8, 0.34, z), 0.014, 0.014, 4, _g(STRAW), _g(STRAW))
			for x in [-0.8, 0.8]:
				b.shaft(Vector3(x, 0.34, -0.6), Vector3(x, 0.34, 0.6), 0.014, 0.014, 4, _g(STRAW), _g(STRAW))
		"home_hearth":
			b.box(Vector3(0, 0.3, 0), Vector3(1.9, 0.6, 1.2), _g(STONE.darkened(0.18)))
			for i in 9:
				b.box(Vector3(-0.8 + (i % 5) * 0.4, 0.16 + 0.26 * (i / 5), 0.61), Vector3(0.34, 0.2, 0.05), _g(STONE.darkened(0.05 + 0.12 * (i % 3))))
			b.ball(Vector3(-0.3, 0.6, 0), Vector3(0.72, 0.66, 0.6), _g(BRICK.darkened(0.2)), _g(BRICK.lightened(0.12)), 10, 6)
			b.ball(Vector3(-0.3, 0.66, 0.42), Vector3(0.34, 0.32, 0.22), _g(Color(0.06, 0.04, 0.04)), _g(Color(0.12, 0.07, 0.05)), 9, 5)
			b.ball(Vector3(-0.3, 0.62, 0.5), Vector3(0.24, 0.15, 0.14), _g(Color(1.0, 0.4, 0.1), 2.0), _g(Color(1.0, 0.8, 0.4), 3.2), 7, 4)
			b.shaft(Vector3(-0.3, 1.1, -0.15), Vector3(-0.3, 1.95, -0.15), 0.18, 0.15, 7, _g(BRICK.darkened(0.25)), _g(BRICK))
			b.shaft(Vector3(-0.3, 1.95, -0.15), Vector3(-0.3, 2.05, -0.15), 0.22, 0.22, 7, _g(STONE.darkened(0.2)), _g(STONE.darkened(0.1)))
			b.shaft(Vector3(0.62, 0.6, 0.05), Vector3(0.62, 0.88, 0.05), 0.22, 0.25, 10, _g(IRON.darkened(0.3)), _g(IRON))
			b.shaft(Vector3(0.62, 0.88, 0.05), Vector3(0.62, 0.9, 0.05), 0.21, 0.21, 10, _g(Color(0.75, 0.5, 0.26)), _g(Color(0.86, 0.62, 0.34)))
			for i in 5:
				b.shaft(Vector3(1.18 + 0.13 * (i % 3), 0.1 + 0.16 * (i / 3), -0.4), Vector3(1.18 + 0.13 * (i % 3), 0.1 + 0.16 * (i / 3), 0.4), 0.075, 0.075, 6, _g(WOOD.darkened(0.15)), _g(WOOD.lightened(0.2)))
		"home_table":
			b.box(Vector3(0, 0.72, 0), Vector3(2.0, 0.09, 1.0), _g(WOOD.lightened(0.12)))
			for i in 4:
				b.box(Vector3(-0.75 + 0.5 * i, 0.77, 0), Vector3(0.46, 0.02, 0.98), _g(WOOD.lightened(0.18 + 0.05 * (i % 2))))
			for x in [-0.82, 0.82]:
				b.box(Vector3(x, 0.36, 0), Vector3(0.1, 0.72, 0.8), _g(WOOD.darkened(0.12)))
			for spec: Array in [[-0.55, -0.92], [0.55, -0.92], [-0.55, 0.92], [0.55, 0.92]]:
				b.shaft(Vector3(spec[0], 0.38, spec[1]), Vector3(spec[0], 0.46, spec[1]), 0.24, 0.25, 9, _g(WOOD), _g(WOOD.lightened(0.25)))
				for k in 3:
					var turn := TAU * k / 3.0
					b.shaft(Vector3(spec[0] + sin(turn) * 0.2, 0, spec[1] + cos(turn) * 0.2), Vector3(spec[0] + sin(turn) * 0.13, 0.39, spec[1] + cos(turn) * 0.13), 0.03, 0.03, 4, _g(WOOD.darkened(0.2)), _g(WOOD))
				b.shaft(Vector3(spec[0], 0.785, signf(spec[1]) * 0.3), Vector3(spec[0], 0.84, signf(spec[1]) * 0.3), 0.1, 0.15, 9, _g(Color(0.8, 0.77, 0.7)), _g(Color(0.95, 0.92, 0.84)))
			b.ball(Vector3(0, 0.86, 0), Vector3(0.24, 0.12, 0.15), _g(Color(0.62, 0.38, 0.18)), _g(Color(0.86, 0.6, 0.32)), 8, 5)
			b.shaft(Vector3(0.0, 0.78, -0.32), Vector3(0.0, 1.0, -0.32), 0.035, 0.03, 6, _g(Color(0.95, 0.92, 0.82)), _g(Color(0.98, 0.95, 0.86)))
			b.ball(Vector3(0, 1.06, -0.32), Vector3(0.035, 0.07, 0.035), _g(Color(1.0, 0.6, 0.2), 2.4), _g(Color(1.0, 0.9, 0.5), 3.6), 6, 4)
		"straw_man":
			b.shaft(Vector3.ZERO, Vector3(0, 1.9, 0), 0.08, 0.07, 6, _g(WOOD.darkened(0.25)), _g(WOOD))
			b.box(Vector3(0, 0.05, 0), Vector3(0.9, 0.1, 0.16), _g(WOOD.darkened(0.2)))
			b.box(Vector3(0, 0.05, 0), Vector3(0.16, 0.1, 0.9), _g(WOOD.darkened(0.2)))
			b.shaft(Vector3(-0.78, 1.36, 0), Vector3(0.78, 1.36, 0), 0.06, 0.06, 6, _g(WOOD), _g(WOOD))
			b.ball(Vector3(0, 1.08, 0), Vector3(0.36, 0.46, 0.28), _g(STRAW.darkened(0.25)), _g(STRAW), 9, 6)
			for y in [0.86, 1.06, 1.28]:
				b.shaft(Vector3(0, y, 0), Vector3(0, y + 0.05, 0), 0.37 - absf(y - 1.08) * 0.35, 0.37 - absf(y - 1.08) * 0.35, 10, _g(Color(0.5, 0.2, 0.16)), _g(Color(0.6, 0.26, 0.2)))
			for side in [-1.0, 1.0]:
				b.ball(Vector3(side * 0.6, 1.36, 0), Vector3(0.2, 0.13, 0.13), _g(STRAW.darkened(0.2)), _g(STRAW), 7, 4)
				for k in 5:
					b.blade(Vector3(side * 0.78, 1.36, 0), 0.2, 0.05, Vector3(side * 0.22, -0.18 + 0.09 * k, (k % 3 - 1) * 0.08), _g(STRAW), _g(STRAW.lightened(0.25)), 0.0)
			b.ball(Vector3(0, 1.74, 0), Vector3(0.24, 0.26, 0.23), _g(STRAW.darkened(0.15)), _g(STRAW.lightened(0.15)), 9, 6)
			b.shaft(Vector3(0, 1.86, 0), Vector3(0, 2.0, 0), 0.31, 0.12, 9, _g(IRON.darkened(0.1)), _g(IRON.lightened(0.3)))
			for x in [-0.09, 0.09]:
				b.box(Vector3(x, 1.76, 0.21), Vector3(0.06, 0.06, 0.04), _g(Color(0.1, 0.08, 0.08)))
			b.shaft(Vector3(0, 1.08, 0.27), Vector3(0, 1.08, 0.3), 0.17, 0.17, 10, _g(Color(0.92, 0.88, 0.78)), _g(Color(0.92, 0.88, 0.78)))
			b.shaft(Vector3(0, 1.08, 0.3), Vector3(0, 1.08, 0.32), 0.08, 0.08, 8, _g(Color(0.74, 0.2, 0.17)), _g(Color(0.74, 0.2, 0.17)))
		"trophy_stand":
			b.shaft(Vector3.ZERO, Vector3(0, 0.12, 0), 0.52, 0.48, 8, _g(STONE.darkened(0.3)), _g(STONE.darkened(0.12)))
			b.shaft(Vector3(0, 0.12, 0), Vector3(0, 0.78, 0), 0.32, 0.27, 8, _g(STONE.darkened(0.2)), _g(STONE))
			b.shaft(Vector3(0, 0.78, 0), Vector3(0, TOP - 0.02, 0), 0.42, 0.44, 8, _g(STONE), _g(STONE.lightened(0.12)))
		"trophy_crypt":
			# 묘지의 왕의 관
			b.ball(Vector3(0, TOP + 0.06, 0), Vector3(0.34, 0.1, 0.34), _g(Color(0.4, 0.12, 0.16)), _g(Color(0.55, 0.18, 0.22)), 10, 4)
			for i in 12:
				var turn := TAU * i / 12.0
				var out := Vector3(sin(turn), 0, cos(turn)) * 0.24
				b.box(Vector3(0, TOP + 0.2, 0) + out, Vector3(0.14, 0.12, 0.035), _g(GOLD.darkened(0.12)), Basis(Vector3.UP, turn))
				if i % 2 == 0:
					b.shaft(Vector3(0, TOP + 0.25, 0) + out, Vector3(0, TOP + 0.44, 0) + out * 1.12, 0.05, 0.012, 4, _g(GOLD), _g(GOLD.lightened(0.3)))
					b.ball(Vector3(0, TOP + 0.2, 0) + out * 1.1, Vector3.ONE * 0.032, _g(Color(0.4, 0.8, 0.95), 1.2), _g(Color(0.7, 0.95, 1.0), 1.6), 5, 3)
		"trophy_frost":
			# 얼어붙은 심장
			b.origin.y = TOP
			b.cluster(5, 0.2, Vector2(0.2, 0.42), Vector2(0.05, 0.09), _g(Color(0.45, 0.7, 0.9)), _g(Color(0.85, 0.96, 1.0), 0.5))
			b.origin.y = 0.0
			b.ball(Vector3(0, TOP + 0.34, 0), Vector3(0.17, 0.21, 0.15), _g(Color(0.3, 0.6, 0.95), 1.2), _g(Color(0.8, 0.95, 1.0), 2.0), 8, 6)
		"trophy_sunken":
			# 물의 창날과 산호
			b.shaft(Vector3(0, TOP, 0), Vector3(0, TOP + 0.5, 0), 0.035, 0.035, 6, _g(Color(0.2, 0.42, 0.42)), _g(Color(0.35, 0.6, 0.56)))
			b.shaft(Vector3(-0.2, TOP + 0.5, 0), Vector3(0.2, TOP + 0.5, 0), 0.04, 0.04, 5, _g(GOLD), _g(GOLD))
			for x in [-0.2, 0.0, 0.2]:
				b.crystal(Vector3(x, TOP + 0.5, 0), Vector3(x * 0.3, 1, 0), 0.38 if x == 0.0 else 0.28, 0.045, _g(Color(0.5, 0.85, 0.82)), _g(Color(0.85, 1.0, 0.95), 0.5))
			for i in 4:
				var root := Vector3(-0.22 + 0.15 * i, TOP, 0.14 - 0.08 * (i % 2))
				b.tube([root, root + Vector3(0.03, 0.12, 0.03), root + Vector3(-0.04 + 0.03 * i, 0.24, 0.05)], 0.04, 0.02, 5, _g(Color(0.85, 0.35, 0.36)), _g(Color(1.0, 0.62, 0.55)))
		"trophy_void":
			# 비스듬히 뜬 균열 조각
			b.crystal(Vector3(0.03, TOP + 0.16, 0), Vector3(0.25, 1, 0.1), 0.5, 0.15, _g(Color(0.16, 0.08, 0.3)), _g(Color(0.62, 0.35, 1.0), 1.2))
			b.crystal(Vector3(0.03, TOP + 0.18, 0), Vector3(-0.25, -1, -0.1), 0.16, 0.14, _g(Color(0.16, 0.08, 0.3)), _g(Color(0.5, 0.25, 0.9), 0.8))
			for i in 5:
				var turn := TAU * i / 5.0
				b.crystal(Vector3(sin(turn) * 0.3, TOP + 0.2 + 0.07 * (i % 3), cos(turn) * 0.3), Vector3(0.2, 1, 0), 0.12, 0.035, _g(Color(0.3, 0.15, 0.5)), _g(Color(0.8, 0.6, 1.0), 1.4))
		"trophy_ash":
			# 꺼지지 않는 태양 조각
			b.shaft(Vector3(0, TOP, 0), Vector3(0, TOP + 0.1, 0), 0.26, 0.32, 9, _g(IRON.darkened(0.35)), _g(IRON.darkened(0.1)))
			b.ball(Vector3(0, TOP + 0.3, 0), Vector3.ONE * 0.19, _g(Color(1.0, 0.35, 0.08), 1.8), _g(Color(1.0, 0.75, 0.3), 2.8), 9, 6)
			for i in 9:
				var turn := TAU * i / 9.0
				var out := Vector3(sin(turn), cos(turn), 0)
				b.shaft(Vector3(0, TOP + 0.3, 0) + out * 0.2, Vector3(0, TOP + 0.3, 0) + out * (0.36 if i % 2 else 0.3), 0.045, 0.006, 4, _g(Color(0.8, 0.42, 0.14)), _g(Color(1.0, 0.7, 0.3), 1.0))
		"trophy_grove":
			# 뛰는 씨앗
			for i in 6:
				var turn := TAU * i / 6.0
				b.tube([Vector3(sin(turn) * 0.34, TOP, cos(turn) * 0.34), Vector3(sin(turn) * 0.24, TOP + 0.14, cos(turn) * 0.24), Vector3(sin(turn + 0.5) * 0.14, TOP + 0.24, cos(turn + 0.5) * 0.14)], 0.045, 0.025, 5, _g(Color(0.3, 0.22, 0.14)), _g(Color(0.45, 0.55, 0.22)))
			b.ball(Vector3(0, TOP + 0.36, 0), Vector3(0.18, 0.23, 0.18), _g(Color(0.5, 0.15, 0.25), 0.4), _g(Color(0.7, 1.0, 0.35), 1.6), 9, 7)
			for side in [-1.0, 1.0]:
				b.blade(Vector3(0, TOP + 0.56, 0), 0.2, 0.12, Vector3(side * 0.22, 0, 0.03), _g(Color(0.3, 0.6, 0.2)), _g(Color(0.6, 0.95, 0.4)), 0.05)
		"trophy_origin":
			# 첫 별의 조각
			for i in 8:
				var turn := TAU * i / 8.0
				var out := Vector3(sin(turn), cos(turn), 0)
				b.crystal(Vector3(0, TOP + 0.4, 0), out, 0.36 if i % 2 == 0 else 0.2, 0.07, _g(Color(0.75, 0.7, 1.0), 0.8), _g(Color(1.0, 0.95, 0.8), 1.8))
			b.shaft(Vector3(0, TOP, 0), Vector3(0, TOP + 0.08, 0), 0.24, 0.16, 8, _g(Color(0.2, 0.2, 0.34)), _g(Color(0.35, 0.35, 0.55)))
		"trophy_ink":
			# 먹 묻은 큰 붓과 벼루
			b.box(Vector3(0, TOP + 0.05, 0), Vector3(0.62, 0.1, 0.4), _g(Color(0.12, 0.12, 0.14)))
			b.box(Vector3(-0.08, TOP + 0.105, 0), Vector3(0.36, 0.02, 0.28), _g(Color(0.02, 0.02, 0.03)))
			b.shaft(Vector3(0.22, TOP + 0.14, 0), Vector3(-0.12, TOP + 0.68, -0.05), 0.03, 0.035, 6, _g(Color(0.6, 0.16, 0.14)), _g(Color(0.8, 0.28, 0.2)))
			b.ball(Vector3(0.25, TOP + 0.14, 0), Vector3(0.06, 0.1, 0.06), _g(Color(0.03, 0.03, 0.04)), _g(Color(0.85, 0.83, 0.78)), 7, 5)
			b.shaft(Vector3(-0.13, TOP + 0.69, -0.05), Vector3(-0.14, TOP + 0.74, -0.05), 0.04, 0.02, 6, _g(GOLD), _g(GOLD))
		_:
			return false
	return true

