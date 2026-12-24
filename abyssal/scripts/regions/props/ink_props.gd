class_name InkProps
## 먹빛 여백 소품: 병풍, 담장, 등롱, 소나무, 벼루, 삿갓. 색은 먹과 한지, 낙관의 붉은색 셋뿐이다.

const INK := Color(0.085, 0.085, 0.105)
const WASH := Color(0.25, 0.26, 0.29)
const MIST := Color(0.5, 0.5, 0.5)
const PAPER := Color(0.76, 0.72, 0.63)
const SEAL := Color(0.66, 0.13, 0.1)
const WOOD := Color(0.16, 0.12, 0.11)


static func _g(color: Color, glow := 0.0) -> Color:
	return Color(color.r, color.g, color.b, glow)


## 앞뒤로 보이는 납작한 조각. 그림을 그릴 때 쓴다.
static func _flat(b: RegionProps.Brush, points: Array[Vector3], low: Color, high: Color) -> void:
	for i in range(1, points.size() - 1):
		b.tri(points[0], points[i], points[i + 1], low, high, high)
		b.tri(points[0], points[i + 1], points[i], low, high, high)


static func draw(b: RegionProps.Brush, piece: String) -> bool:
	match piece:
		"ink_screen":
			# 지그재그로 선 여덟 폭 병풍에 산이 겹쳐 있다.
			b.box(Vector3(0, 0.1, 0), Vector3(3.98, 0.2, 0.7), _g(INK))
			for i in 4:
				var turn := Basis(Vector3.UP, 0.22 if i % 2 else -0.22)
				var mid := Vector3(-1.5 + i, 1.65, 0.0)
				b.box(mid, Vector3(1.0, 2.9, 0.07), _g(WOOD), turn)
				b.box(mid + turn * Vector3(0, 0, 0.045), Vector3(0.88, 2.7, 0.03), _g(PAPER), turn)
				var face := mid + turn * Vector3(0, 0, 0.065)
				for layer in 3:
					var tone := [MIST, WASH, INK][layer] as Color
					var foot := -1.33
					var peak := 0.75 - layer * 0.62 + b.rng.randf_range(-0.22, 0.22)
					var x := b.rng.randf_range(-0.2, 0.2)
					var lift := layer * 0.004
					_flat(b, [face + turn * Vector3(-0.44, foot, lift), face + turn * Vector3(-0.44, peak - b.rng.randf_range(0.5, 0.9), lift), face + turn * Vector3(x, peak, lift), face + turn * Vector3(0.44, peak - b.rng.randf_range(0.4, 0.9), lift), face + turn * Vector3(0.44, foot, lift)] as Array[Vector3], _g(tone.lerp(PAPER, 0.45)), _g(tone))
				if i == 2:
					# 낙관
					b.box(face + turn * Vector3(0.28, -1.12, 0.012), Vector3(0.16, 0.16, 0.02), _g(SEAL, 0.25), turn)
				if i == 1:
					for k in 10:
						var a := TAU * k / 10.0
						var c := TAU * (k + 1) / 10.0
						_flat(b, [face + turn * Vector3(0.1, 0.95, 0.006), face + turn * Vector3(0.1 + sin(a) * 0.2, 0.95 + cos(a) * 0.2, 0.006), face + turn * Vector3(0.1 + sin(c) * 0.2, 0.95 + cos(c) * 0.2, 0.006)] as Array[Vector3], _g(SEAL, 0.5), _g(SEAL, 0.5))
			b.box(Vector3(0, 3.14, 0), Vector3(3.98, 0.08, 0.3), _g(INK))
		"ink_fence":
			# 기와를 얹은 낮은 담장.
			b.box(Vector3(0, 0.25, 0), Vector3(3.98, 0.5, 0.66), _g(WASH.darkened(0.3)))
			b.box(Vector3(0, 1.0, 0), Vector3(3.98, 1.05, 0.5), _g(PAPER.darkened(0.12)))
			for x in [-1.99, 0.0, 1.99]:
				b.box(Vector3(x, 0.95, 0), Vector3(0.14, 1.4, 0.58), _g(WOOD))
			for side in [-1.0, 1.0]:
				b.box(Vector3(0, 1.72, side * 0.24), Vector3(3.98, 0.09, 0.62), _g(INK.lightened(0.05)), Basis(Vector3.RIGHT, side * 0.5))
			for i in 9:
				var x := -1.78 + i * 0.445
				for side in [-1.0, 1.0]:
					b.shaft(Vector3(x, 1.9, side * 0.05), Vector3(x, 1.63, side * 0.54), 0.075, 0.085, 5, _g(INK.lightened(0.1)), _g(INK.lightened(0.14)))
			b.shaft(Vector3(-1.99, 1.95, 0), Vector3(1.99, 1.95, 0), 0.11, 0.11, 6, _g(INK), _g(INK))
		"ink_gate":
			# 홍살문
			for side in [-1.0, 1.0]:
				b.shaft(Vector3(side * 1.5, 0, 0), Vector3(side * 1.5, 0.45, 0), 0.32, 0.26, 8, _g(WASH.darkened(0.3)), _g(WASH))
				b.shaft(Vector3(side * 1.5, 0.4, 0), Vector3(side * 1.5, 3.9, 0), 0.2, 0.17, 8, _g(SEAL.darkened(0.35)), _g(SEAL, 0.12))
			for y in [3.0, 3.55]:
				b.box(Vector3(0, y, 0), Vector3(3.9, 0.13, 0.16), _g(SEAL, 0.1))
			for i in 11:
				var x := -1.3 + i * 0.26
				b.shaft(Vector3(x, 2.95, 0), Vector3(x, 4.0 + (0.28 if i == 5 else 0.0), 0), 0.03, 0.022, 4, _g(SEAL.darkened(0.2)), _g(SEAL, 0.15))
				b.shaft(Vector3(x, 4.0 + (0.28 if i == 5 else 0.0), 0), Vector3(x, 4.22 + (0.28 if i == 5 else 0.0), 0), 0.05, 0.0, 4, _g(INK), _g(INK))
		"ink_pillar":
			b.shaft(Vector3.ZERO, Vector3(0, 0.3, 0), 0.92, 0.78, 8, _g(WASH.darkened(0.35)), _g(WASH.darkened(0.1)))
			b.shaft(Vector3(0, 0.3, 0), Vector3(0, 3.7, 0), 0.5, 0.44, 10, _g(INK), _g(INK.lightened(0.08)))
			# 기둥을 감은 글 두루마리
			for i in 14:
				var a := i * 0.52
				var c := (i + 1) * 0.52
				var y0 := 0.9 + i * 0.13
				var p := Vector3(sin(a) * 0.51, y0, cos(a) * 0.51)
				var q := Vector3(sin(c) * 0.5, y0 + 0.13, cos(c) * 0.5)
				_flat(b, [p, q, q + Vector3.UP * 0.42, p + Vector3.UP * 0.42] as Array[Vector3], _g(PAPER.darkened(0.08)), _g(PAPER))
				if i % 2:
					b.box((p + q) * 0.5 * Vector3(1.03, 1, 1.03) + Vector3.UP * 0.2, Vector3(0.05, 0.26, 0.05), _g(INK))
			b.box(Vector3(0, 3.75, 0), Vector3(1.25, 0.14, 1.25), _g(SEAL.darkened(0.25)))
			b.box(Vector3(0, 3.9, 0), Vector3(1.0, 0.2, 1.0), _g(WOOD))
		"ink_lamp":
			# 처마 끝에 매단 등롱
			b.shaft(Vector3(0, 0.85, 0.0), Vector3(0, 1.2, 0.5), 0.04, 0.035, 5, _g(WOOD), _g(WOOD))
			b.shaft(Vector3(0, 1.2, 0.5), Vector3(0, 1.0, 0.5), 0.012, 0.012, 4, _g(INK), _g(INK))
			b.shaft(Vector3(0, 0.98, 0.5), Vector3(0, 1.04, 0.5), 0.2, 0.1, 8, _g(INK), _g(INK))
			b.shaft(Vector3(0, 0.72, 0.5), Vector3(0, 0.98, 0.5), 0.27, 0.19, 8, _g(Color(0.95, 0.78, 0.55), 1.3), _g(Color(0.9, 0.6, 0.4), 0.9))
			b.shaft(Vector3(0, 0.46, 0.5), Vector3(0, 0.72, 0.5), 0.17, 0.27, 8, _g(Color(0.9, 0.55, 0.36), 0.8), _g(Color(0.95, 0.78, 0.55), 1.3))
			b.shaft(Vector3(0, 0.4, 0.5), Vector3(0, 0.46, 0.5), 0.1, 0.18, 8, _g(INK), _g(INK))
			b.shaft(Vector3(0, 0.05, 0.5), Vector3(0, 0.4, 0.5), 0.035, 0.012, 5, _g(SEAL, 0.2), _g(SEAL, 0.2), 0.0, 0.05, 0.0)
		"ink_pine":
			# 비틀린 소나무. 솔잎은 겹쳐 번진 먹 자국이다.
			var trunk: Array[Vector3] = [Vector3.ZERO, Vector3(0.22, 0.7, 0.08), Vector3(-0.12, 1.4, -0.05), Vector3(0.26, 2.1, 0.05), Vector3(0.05, 2.7, 0.0)]
			b.limb(trunk, [0.26, 0.2, 0.16, 0.12, 0.06] as Array[float], 7, _g(INK), _g(WASH.darkened(0.2)))
			var pads := [[trunk[2], Vector3(-0.85, 1.62, 0.2), 0.62], [trunk[3], Vector3(0.95, 2.25, -0.15), 0.66], [trunk[3], Vector3(-0.35, 2.5, -0.5), 0.5], [trunk[4], Vector3(0.05, 2.95, 0.05), 0.72], [trunk[2], Vector3(0.5, 1.7, 0.62), 0.45]]
			for pad: Array in pads:
				b.shaft(pad[0], pad[1], 0.07, 0.035, 5, _g(INK), _g(INK))
				for k in 3:
					var way := Vector3(b.rng.randf_range(-0.3, 0.3), 0.06 * k, b.rng.randf_range(-0.3, 0.3))
					b.ball(pad[1] + way, Vector3(pad[2] * (1.0 - 0.2 * k), 0.13, pad[2] * (0.85 - 0.15 * k)), _g(INK), _g(WASH.lerp(MIST, 0.2 * k)), 9, 3)
			b.mound(0.55, 0.16, 8, _g(INK), _g(WASH.darkened(0.2)))
		"ink_stone":
			# 벼루와 꽂힌 붓
			b.box(Vector3(0, 0.16, 0), Vector3(1.5, 0.32, 1.05), _g(INK.lightened(0.04)))
			for side in [-1.0, 1.0]:
				b.box(Vector3(side * 0.7, 0.38, 0), Vector3(0.1, 0.12, 1.05), _g(INK.lightened(0.1)))
				b.box(Vector3(0, 0.38, side * 0.48), Vector3(1.5, 0.12, 0.09), _g(INK.lightened(0.1)))
			b.box(Vector3(-0.1, 0.335, 0), Vector3(1.0, 0.03, 0.75), _g(Color(0.02, 0.02, 0.03)))
			var lean := Vector3(0.28, 1.0, 0.1).normalized()
			b.shaft(Vector3(-0.2, 0.3, 0), Vector3(-0.2, 0.3, 0) + lean * 0.5, 0.03, 0.12, 8, _g(INK), _g(PAPER.darkened(0.25)))
			b.shaft(Vector3(-0.2, 0.3, 0) + lean * 0.5, Vector3(-0.2, 0.3, 0) + lean * 2.0, 0.08, 0.06, 7, _g(WOOD.lightened(0.2)), _g(SEAL.darkened(0.1)))
			b.box(Vector3(0.95, 0.12, 0.35), Vector3(0.3, 0.24, 0.3), _g(SEAL, 0.1), Basis(Vector3.UP, 0.5))
		"ink_scrolls":
			for i in 3:
				var turn := Basis(Vector3.UP, b.rng.randf() * TAU)
				var at := Vector3(b.rng.randf_range(-0.35, 0.35), 0.08 + 0.13 * (i / 2), b.rng.randf_range(-0.35, 0.35))
				b.shaft(at - turn.x * 0.34, at + turn.x * 0.34, 0.085, 0.085, 7, _g(PAPER.darkened(0.2)), _g(PAPER))
				b.shaft(at - turn.x * 0.42, at + turn.x * 0.42, 0.03, 0.03, 5, _g(INK), _g(INK))
				b.shaft(at - turn.x * 0.04, at + turn.x * 0.04, 0.092, 0.092, 7, _g(SEAL), _g(SEAL))
		"ink_blot":
			# 바닥에 떨어진 먹 얼룩
			for i in 4:
				var at := Vector3(b.rng.randf_range(-0.6, 0.6), 0.025 + i * 0.004, b.rng.randf_range(-0.6, 0.6)) * (1.0 if i else 0.0) + Vector3.UP * 0.02
				var size := 0.55 if i == 0 else b.rng.randf_range(0.08, 0.2)
				var ring: Array[Vector3] = [at]
				for k in 13:
					ring.append(at + Vector3(sin(TAU * k / 12.0), 0, cos(TAU * k / 12.0)) * size * (b.rng.randf_range(0.75, 1.15) if k < 12 else 1.0))
				ring[13] = ring[1]
				_flat(b, ring, _g(INK), _g(INK.lerp(WASH, 0.35)))
		"ink_scroll":
			# 벽에 건 족자
			b.shaft(Vector3(-0.55, 3.0, 0.56), Vector3(0.55, 3.0, 0.56), 0.05, 0.05, 6, _g(WOOD), _g(WOOD))
			b.box(Vector3(0, 1.95, 0.56), Vector3(0.96, 2.05, 0.03), _g(PAPER))
			b.shaft(Vector3(-0.55, 0.92, 0.56), Vector3(0.55, 0.92, 0.56), 0.06, 0.06, 6, _g(WOOD), _g(WOOD))
			b.limb([Vector3(-0.28, 2.65, 0.585), Vector3(0.15, 2.5, 0.585), Vector3(-0.1, 2.05, 0.585), Vector3(0.24, 1.75, 0.585), Vector3(-0.2, 1.4, 0.585)] as Array[Vector3], [0.03, 0.085, 0.05, 0.09, 0.0] as Array[float], 4, _g(INK), _g(INK))
			b.box(Vector3(0.3, 1.2, 0.585), Vector3(0.14, 0.14, 0.02), _g(SEAL, 0.25))
		"ink_post":
			b.box(Vector3(0, 0.15, 0), Vector3(0.6, 0.3, 0.6), _g(WASH.darkened(0.3)))
			b.shaft(Vector3(0, 0.3, 0), Vector3(0, 3.6, 0), 0.2, 0.18, 8, _g(WOOD), _g(WOOD.lightened(0.05)))
			b.box(Vector3(0, 3.65, 0), Vector3(0.6, 0.12, 0.6), _g(INK))
		"ink_hat":
			# 갓. 넓은 챙과 높은 모자, 붉은 끈.
			b.shaft(Vector3(0, 0.0, 0), Vector3(0, 0.06, 0), 0.98, 0.5, 18, _g(INK), _g(INK.lightened(0.12)))
			b.shaft(Vector3(0, 0.04, 0), Vector3(0, 0.5, 0), 0.42, 0.34, 12, _g(INK), _g(INK.lightened(0.06)))
			b.shaft(Vector3(0, 0.07, 0), Vector3(0, 0.12, 0), 0.435, 0.43, 12, _g(SEAL, 0.2), _g(SEAL, 0.2))
			for side in [-1.0, 1.0]:
				b.limb([Vector3(side * 0.44, 0.02, 0.08), Vector3(side * 0.43, -0.4, 0.14), Vector3(side * 0.16, -0.72, 0.3), Vector3(side * 0.08, -1.1, 0.4)] as Array[Vector3], [0.016, 0.02, 0.022, 0.012] as Array[float], 4, _g(SEAL, 0.15), _g(SEAL, 0.15))
		"ink_satgat":
			# 삿갓. 얼굴이 그늘에 잠긴다.
			b.shaft(Vector3(0, -0.12, 0), Vector3(0, 0.42, 0), 1.02, 0.05, 16, _g(WASH.darkened(0.2)), _g(PAPER.darkened(0.35)))
			for i in 16:
				var out := Vector3(sin(TAU * i / 16.0), 0, cos(TAU * i / 16.0))
				b.shaft(out * 1.03 + Vector3.UP * -0.12, out * 0.05 + Vector3.UP * 0.44, 0.018, 0.012, 4, _g(INK), _g(INK))
			b.shaft(Vector3(0, 0.4, 0), Vector3(0, 0.52, 0), 0.07, 0.0, 6, _g(SEAL, 0.2), _g(SEAL, 0.2))
		"ink_shoulder":
			# 겹쳐 늘어진 짚 도롱이
			for row in 3:
				for i in 7:
					var a := (i - 3) * 0.42
					var out := Vector3(sin(a), 0, cos(a)) * (0.12 + row * 0.05)
					var top := out + Vector3(0, 0.12 - row * 0.09, 0)
					var tip := top + Vector3(sin(a) * 0.17, -0.2, cos(a) * 0.17)
					var side := Vector3(cos(a), 0, -sin(a)) * 0.065
					_flat(b, [top - side, top + side, tip] as Array[Vector3], _g(INK.lightened(0.05 * row)), _g(WASH.darkened(0.25 - 0.1 * row)))
		"ink_mask":
			# 웃는 탈
			b.ball(Vector3.ZERO, Vector3(0.36, 0.42, 0.13), _g(PAPER.darkened(0.1)), _g(PAPER.lightened(0.1)), 10, 6)
			for side in [-1.0, 1.0]:
				b.limb([Vector3(side * 0.07, 0.09, 0.13), Vector3(side * 0.17, 0.14, 0.125), Vector3(side * 0.26, 0.06, 0.1)] as Array[Vector3], [0.012, 0.028, 0.008] as Array[float], 4, _g(INK), _g(INK))
				b.ball(Vector3(side * 0.2, -0.08, 0.115), Vector3(0.05, 0.05, 0.02), _g(SEAL, 0.2), _g(SEAL, 0.2), 6, 3)
			b.limb([Vector3(-0.16, -0.16, 0.11), Vector3(0, -0.23, 0.12), Vector3(0.16, -0.16, 0.11)] as Array[Vector3], [0.01, 0.03, 0.01] as Array[float], 4, _g(SEAL), _g(SEAL))
		"ink_seal":
			b.box(Vector3.ZERO, Vector3(0.3, 0.3, 0.05), _g(SEAL, 0.25))
			for x: float in [-0.07, 0.07]:
				b.box(Vector3(x, 0, 0.03), Vector3(0.03, 0.2, 0.02), _g(PAPER))
			for y: float in [-0.1, 0.0, 0.1]:
				b.box(Vector3(0, y, 0.03), Vector3(0.17, 0.028, 0.02), _g(PAPER))
		"ink_scroll_back":
			# 등에 멘 두루마리 통
			var lean := Basis(Vector3.BACK, 0.7)
			for i in 2:
				var at := Vector3(0, i * 0.16, -0.05 * i)
				b.shaft(at + lean * Vector3(0, -0.55, 0), at + lean * Vector3(0, 0.55, 0), 0.09, 0.09, 8, _g(PAPER.darkened(0.2)), _g(PAPER))
				b.shaft(at + lean * Vector3(0, -0.64, 0), at + lean * Vector3(0, 0.64, 0), 0.035, 0.035, 6, _g(INK), _g(INK))
				b.shaft(at + lean * Vector3(0, -0.05, 0), at + lean * Vector3(0, 0.05, 0), 0.097, 0.097, 8, _g(SEAL), _g(SEAL))
		"ink_robe":
			# 발목까지 갈라진 자락
			for i in 9:
				var a := TAU * i / 9.0 + 0.35
				var out := Vector3(sin(a), 0, cos(a))
				var side := Vector3(cos(a), 0, -sin(a))
				var drop := b.rng.randf_range(0.62, 0.8)
				_flat(b, [out * 0.34 + Vector3.UP * 0.12 - side * 0.13, out * 0.34 + Vector3.UP * 0.12 + side * 0.13, out * 0.5 - Vector3.UP * drop + side * 0.17, out * 0.52 - Vector3.UP * (drop + 0.1), out * 0.5 - Vector3.UP * drop - side * 0.17] as Array[Vector3], _g(INK.lightened(0.04)), _g(WASH.darkened(0.35)))
			for i in 12:
				var a := TAU * i / 12.0
				var c := TAU * (i + 1) / 12.0
				b.shaft(Vector3(sin(a), 0, cos(a)) * 0.36 + Vector3.UP * 0.12, Vector3(sin(c), 0, cos(c)) * 0.36 + Vector3.UP * 0.12, 0.05, 0.05, 5, _g(SEAL, 0.12), _g(SEAL, 0.12))
		"ink_shield":
			# 세 폭으로 접은 병풍
			for i in 3:
				var turn := Basis(Vector3.UP, [0.4, 0.0, -0.4][i])
				var mid := Vector3([-0.42, 0.0, 0.42][i], 0.0, [0.02, 0.12, 0.02][i])
				b.box(mid, Vector3(0.44, 1.35, 0.06), _g(WOOD), turn)
				b.box(mid + turn * Vector3(0, 0, 0.035), Vector3(0.36, 1.23, 0.02), _g(PAPER), turn)
				var face := mid + turn * Vector3(0, 0, 0.052)
				_flat(b, [face + turn * Vector3(-0.18, -0.6, 0), face + turn * Vector3(-0.18, -0.25, 0), face + turn * Vector3(-0.04, 0.12 + 0.12 * i, 0), face + turn * Vector3(0.18, -0.2, 0), face + turn * Vector3(0.18, -0.6, 0)] as Array[Vector3], _g(WASH), _g(INK))
			b.box(Vector3(0.12, -0.45, 0.185), Vector3(0.1, 0.1, 0.02), _g(SEAL, 0.25))
		"ink_blade":
			# 휘어진 환도. 날에서 먹이 떨어진다.
			b.shaft(Vector3(0, -0.36, 0), Vector3(0, 0.08, 0), 0.04, 0.045, 6, _g(INK), _g(WOOD))
			b.shaft(Vector3(0, 0.08, 0), Vector3(0, 0.12, 0), 0.13, 0.13, 8, _g(SEAL, 0.15), _g(SEAL, 0.15))
			var last := Vector3(0, 0.12, 0)
			for i in range(1, 9):
				var t := i / 8.0
				var next := Vector3(0.26 * t * t, 0.12 + 1.85 * t, 0)
				var was := 0.085 * (1.0 - 0.45 * (i - 1) / 8.0)
				b.box((last + next) * 0.5, Vector3(was * 1.1, last.distance_to(next) * 1.02, 0.045), _g(INK), Basis(Vector3.BACK, -atan2(next.x - last.x, next.y - last.y)))
				var tilt := Basis(Vector3.BACK, -atan2(next.x - last.x, next.y - last.y))
				b.box((last + next) * 0.5 + tilt * Vector3(was * 0.72, 0, 0), Vector3(was * 0.36, last.distance_to(next) * 1.02, 0.02), _g(PAPER, 0.45), tilt)
				last = next
			b.shaft(Vector3(0, -0.36, 0), Vector3(0.06, -0.72, 0.03), 0.03, 0.012, 5, _g(SEAL, 0.15), _g(SEAL, 0.15), 0.0, 0.0, 0.05)
		"ink_brush":
			# 키만 한 붓
			b.shaft(Vector3(0, -0.95, 0), Vector3(0, 0.85, 0), 0.045, 0.055, 7, _g(WOOD.lightened(0.15)), _g(WOOD.lightened(0.3)))
			b.shaft(Vector3(0, 0.85, 0), Vector3(0, 1.0, 0), 0.085, 0.1, 8, _g(SEAL, 0.12), _g(SEAL, 0.12))
			b.shaft(Vector3(0, 1.0, 0), Vector3(0, 1.22, 0), 0.1, 0.15, 9, _g(PAPER), _g(PAPER.darkened(0.2)))
			b.shaft(Vector3(0, 1.22, 0), Vector3(0.05, 1.68, 0), 0.15, 0.0, 9, _g(WASH), _g(INK))
		_:
			return false
	return true
