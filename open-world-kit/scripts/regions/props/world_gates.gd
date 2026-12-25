class_name WorldGates
## 세계에 놓인 던전 입구. 저마다 그 지역의 주인을 닮았다. 앞(+Z)으로 들어간다.

const STONE := WorldProps.STONE


static func _g(color: Color, glow := 0.0) -> Color:
	return Color(color.r, color.g, color.b, glow)


static func draw(b: RegionProps.Brush, piece: String) -> bool:
	match piece:
		"gate_crypt":
			# 언덕에 박힌 왕의 묘.
			b.mound(6.0, 3.4, 12, _g(Color(0.24, 0.26, 0.21)), _g(Color(0.33, 0.35, 0.28)), Vector3(0, -0.2, -5.2))
			b.box(Vector3(0, 2.1, -1.4), Vector3(6.4, 4.2, 3.0), _g(STONE.darkened(0.18)))
			b.box(Vector3(0, 1.5, 0.1), Vector3(2.4, 3.0, 0.4), _g(Color(0.03, 0.03, 0.05)))
			for x in [-2.6, -1.6, 1.6, 2.6]:
				b.shaft(Vector3(x, 0, 0.7), Vector3(x, 3.5, 0.7), 0.3, 0.25, 9, _g(STONE.darkened(0.08)), _g(STONE.lightened(0.05)))
				b.box(Vector3(x, 3.6, 0.7), Vector3(0.8, 0.24, 0.8), _g(STONE.lightened(0.08)))
				b.box(Vector3(x, 0.14, 0.7), Vector3(0.86, 0.28, 0.86), _g(STONE.darkened(0.12)))
			b.box(Vector3(0, 3.95, 0.4), Vector3(6.9, 0.5, 1.6), _g(STONE))
			var top := Vector3(0, 5.6, 0.9)
			for z in [1.1, 0.1]:
				var tone := _g(STONE.darkened(0.05 if z > 0.5 else 0.2))
				b.tri(Vector3(-3.5, 4.2, z), Vector3(top.x, top.y, z), Vector3(3.5, 4.2, z), tone, tone, tone)
			for side in [-1.0, 1.0]:
				b.box(Vector3(side * 1.75, 4.95, 0.3), Vector3(3.9, 0.22, 2.0), _g(STONE.lightened(0.06)), Basis(Vector3(0, 0, 1), -side * 0.382))
			# 박공의 왕관
			for i in 5:
				b.shaft(Vector3(-0.5 + i * 0.25, 4.55, 1.16), Vector3(-0.56 + i * 0.28, 4.95 + (0.12 if i % 2 == 0 else 0.0), 1.16), 0.08, 0.02, 4, _g(Color(0.75, 0.55, 0.25), 0.1), _g(Color(0.95, 0.75, 0.35), 0.3))
			for i in 4:
				b.box(Vector3(0, 0.05 - i * 0.01, 1.5 + i * 0.5), Vector3(5.6 + i * 0.5, 0.14, 0.6), _g(STONE.darkened(0.05 + 0.04 * i)))
			for x in [-3.4, 3.4]:
				b.shaft(Vector3(x, 0, 1.8), Vector3(x, 1.2, 1.8), 0.3, 0.24, 6, _g(STONE.darkened(0.2)), _g(STONE))
				b.shaft(Vector3(x, 1.2, 1.8), Vector3(x, 1.42, 1.8), 0.24, 0.46, 8, _g(Color(0.25, 0.24, 0.26)), _g(Color(0.3, 0.28, 0.3)))
				b.ball(Vector3(x, 1.66, 1.8), Vector3(0.26, 0.4, 0.26), _g(Color(0.3, 0.6, 1.0), 2.0), _g(Color(0.6, 0.85, 1.0), 3.2), 7, 5)
		"gate_frost":
			for side in [-1.0, 1.0]:
				for i in 7:
					var far := 2.0 + i * 0.75
					var tall := 6.4 - absf(i - 1.5) * 1.05
					b.crystal(Vector3(side * far, -0.4, -1.2 - i * 0.35), Vector3(-side * (0.42 - i * 0.05), 1, 0.05), tall, 0.95, _g(Color(0.24, 0.5, 0.82), 0.12), _g(Color(0.66, 0.88, 1.0), 0.4))
			b.box(Vector3(0, 1.9, -1.6), Vector3(3.4, 3.8, 0.4), _g(Color(0.04, 0.09, 0.18), 0.1))
			for x in [-1.55, 1.55]:
				b.box(Vector3(x, 1.9, -1.2), Vector3(0.6, 3.8, 0.9), _g(Color(0.42, 0.52, 0.66)))
			b.box(Vector3(0, 3.95, -1.2), Vector3(4.2, 0.6, 1.0), _g(Color(0.5, 0.6, 0.74)))
			b.box(Vector3(0, 4.3, -1.2), Vector3(4.3, 0.2, 1.1), _g(WorldProps.SNOW, 0.03))
			b.shaft(Vector3(0, 3.95, -0.7), Vector3(0, 3.95, -0.6), 0.34, 0.3, 6, _g(Color(0.6, 0.9, 1.0), 1.6), _g(Color(0.75, 0.95, 1.0), 2.4))
			for i in 8:
				var x := -1.4 + i * 0.4
				b.shaft(Vector3(x, 3.7, -0.8), Vector3(x, 3.7 - b.rng.randf_range(0.4, 1.3), -0.8), 0.1, 0.0, 5, _g(WorldProps.SNOW, 0.05), _g(Color(0.62, 0.86, 1.0), 0.5))
			for side in [-1.0, 1.0]:
				b.mound(1.6, 0.7, 9, _g(WorldProps.SNOW.darkened(0.12)), _g(WorldProps.SNOW, 0.03), Vector3(side * 3.6, 0, 0.7))
		"gate_sunken":
			var tone := Color(0.42, 0.53, 0.5)
			for side in [-1.0, 1.0]:
				for row in 7:
					b.box(Vector3(side * 2.6, 0.2 + row * 0.7, 0), Vector3(1.7 - row * 0.08, 0.68, 1.7), _g(tone.darkened(0.3 - row * 0.035)), Basis(Vector3.UP, b.rng.randf_range(-0.06, 0.06)))
				b.shaft(Vector3(side * 2.6, 4.9, 0), Vector3(side * 2.6, 5.4, 0), 0.9, 1.2, 8, _g(tone), _g(tone.lightened(0.08)))
				for i in 6:
					var turn := b.rng.randf() * TAU
					b.ball(Vector3(side * 2.6 + sin(turn) * 0.95, b.rng.randf_range(0.2, 1.8), cos(turn) * 0.95), Vector3.ONE * b.rng.randf_range(0.14, 0.3), _g(Color(0.7, 0.3, 0.34)), _g(Color(0.95, 0.55, 0.48), 0.25), 6, 4)
				b.blade(Vector3(side * 1.7, 4.8, 0.8), -2.2, 0.16, Vector3(0.1, 0, 0.2), _g(Color(0.08, 0.32, 0.25)), _g(Color(0.24, 0.7, 0.5), 0.3), 0.14)
			for i in 9:
				var a := PI * i / 8.0
				var at := Vector3(cos(a) * 2.3, 4.4 + sin(a) * 1.9, 0)
				b.box(at, Vector3(0.95, 0.8, 1.3), _g(tone.darkened(0.08 * (i % 2))), Basis(Vector3(0, 0, 1), a - PI * 0.5))
			b.box(Vector3(0, 6.5, 0.2), Vector3(1.0, 1.2, 1.5), _g(tone.lightened(0.1)))
			b.ball(Vector3(0, 6.5, 1.0), Vector3.ONE * 0.36, _g(Color(0.55, 1.0, 0.92), 1.8), _g(Color(0.75, 1.0, 0.96), 3.0), 8, 6)
			b.box(Vector3(0, 0.05, 0.6), Vector3(4.0, 0.2, 3.6), _g(tone.darkened(0.25)))
		"gate_void":
			# 부서진 고리가 허공에 떠 있다.
			for i in 14:
				var a := TAU * i / 14.0
				if i in [3, 4]:
					continue
				b.float_amount = 0.05 + 0.05 * (i % 3)
				b.box(Vector3(cos(a) * 2.9, 3.1 + sin(a) * 2.9, 0), Vector3(1.22, 0.86, 0.9), _g(Color(0.16, 0.12, 0.23)), Basis(Vector3(0, 0, 1), a - PI * 0.5))
				b.box(Vector3(cos(a) * 2.5, 3.1 + sin(a) * 2.5, 0), Vector3(0.9, 0.1, 0.5), _g(Color(0.68, 0.32, 1.0), 2.0), Basis(Vector3(0, 0, 1), a - PI * 0.5))
			b.float_amount = 0.16
			for i in 9:
				b.box(Vector3(b.rng.randf_range(-4.4, 4.4), b.rng.randf_range(0.8, 6.2), b.rng.randf_range(-1.6, -0.6)), Vector3.ONE * b.rng.randf_range(0.2, 0.6), _g(Color(0.2, 0.15, 0.28)), Basis.from_euler(Vector3(b.rng.randf() * TAU, b.rng.randf() * TAU, 0)))
			b.float_amount = 0.0
			for side in [-1.0, 1.0]:
				b.shaft(Vector3(side * 4.0, -0.2, 0.6), Vector3(side * 3.7, 3.2, 0.6), 0.55, 0.0, 4, _g(Color(0.14, 0.1, 0.2)), _g(Color(0.68, 0.32, 1.0), 1.2))
		"gate_ash":
			var brick := Color(0.45, 0.33, 0.27)
			b.box(Vector3(0, 2.2, -1.2), Vector3(8.4, 4.4, 2.2), _g(brick.darkened(0.3)))
			for i in 8:
				b.box(Vector3(-3.7 + i * 1.06, 4.7, -0.9), Vector3(0.6, 0.7, 1.5), _g(brick.darkened(0.22)))
			b.box(Vector3(0, 1.7, -0.02), Vector3(2.7, 3.4, 0.24), _g(Color(0.08, 0.03, 0.02), 0.0))
			for side in [-1.0, 1.0]:
				b.box(Vector3(side * 1.65, 1.8, 0.1), Vector3(0.7, 3.6, 0.7), _g(brick))
				b.shaft(Vector3(side * 3.6, 0, 0.5), Vector3(side * 3.6, 5.8, 0.5), 0.75, 0.58, 8, _g(brick.darkened(0.25)), _g(brick.darkened(0.05)))
				b.shaft(Vector3(side * 3.6, 5.8, 0.5), Vector3(side * 3.6, 6.3, 0.5), 0.58, 0.85, 8, _g(Color(0.3, 0.2, 0.17)), _g(Color(0.36, 0.24, 0.19)))
				b.mound(0.7, 0.4, 7, _g(Color(1.0, 0.42, 0.1), 2.0), _g(Color(1.0, 0.72, 0.28), 3.0), Vector3(side * 3.6, 6.22, 0.5))
				for y in [1.4, 2.8, 4.2]:
					b.shaft(Vector3(side * 3.6, y, 0.5), Vector3(side * 3.6, y + 0.14, 0.5), 0.76, 0.76, 8, _g(Color(0.72, 0.5, 0.26)), _g(Color(0.72, 0.5, 0.26)))
			# 문 위의 멈춘 태양
			b.shaft(Vector3(0, 5.2, -0.3), Vector3(0, 5.2, 0.1), 1.35, 1.25, 16, _g(Color(0.6, 0.4, 0.2)), _g(Color(0.75, 0.52, 0.27), 0.06))
			b.shaft(Vector3(0, 5.2, 0.1), Vector3(0, 5.2, 0.2), 0.8, 0.7, 14, _g(Color(1.0, 0.42, 0.1), 1.8), _g(Color(1.0, 0.72, 0.28), 2.6))
			for i in 12:
				var a := TAU * i / 12.0
				b.shaft(Vector3(cos(a) * 1.3, 5.2 + sin(a) * 1.3, -0.1), Vector3(cos(a) * 2.0, 5.2 + sin(a) * 2.0, -0.1), 0.17, 0.0, 4, _g(Color(0.72, 0.5, 0.26)), _g(Color(0.95, 0.7, 0.35), 0.2))
		"gate_grove":
			var root := Color(0.3, 0.24, 0.19)
			for side in [-1.0, 1.0]:
				for i in 3:
					var x := 2.1 + i * 0.9
					b.limb([Vector3(side * (x + 1.4), -0.3, 0.6 - i * 0.7), Vector3(side * (x + 0.5), 1.4, 0.2 - i * 0.5), Vector3(side * x, 3.2, -0.2), Vector3(side * x * 0.6, 4.7 + i * 0.4, -0.3), Vector3(-side * 0.5, 5.3 + i * 0.5, -0.3)] as Array[Vector3], [0.62, 0.52, 0.46, 0.38, 0.16] as Array[float], 7, _g(root.darkened(0.25)), _g(root.lightened(0.05)))
			b.box(Vector3(0, 1.8, -1.0), Vector3(3.8, 4.0, 0.3), _g(Color(0.05, 0.025, 0.04)))
			# 문을 두른 꽃잎과 이빨
			for i in 9:
				var a := PI * i / 8.0
				var way := Vector3(cos(a), sin(a), 0)
				var at := way * 2.0 + Vector3(0, 1.9, -0.6)
				b.shaft(at, at + way * 1.3 + Vector3(0, 0, 0.9), 0.55, 0.04, 5, _g(Color(0.5, 0.17, 0.27)), _g(Color(0.8, 0.36, 0.45), 0.15))
				b.shaft(at + Vector3(0, 0, 0.2), at - way * 0.6 + Vector3(0, 0, 0.35), 0.12, 0.0, 4, _g(Color(0.85, 0.8, 0.62)), _g(Color(0.95, 0.92, 0.75), 0.1))
			for i in 6:
				var x := b.rng.randf_range(-4.0, 4.0)
				b.ball(Vector3(x, b.rng.randf_range(0.4, 4.6), 0.4), Vector3.ONE * b.rng.randf_range(0.18, 0.34), _g(Color(0.5, 0.9, 0.35), 1.2), _g(Color(0.8, 1.0, 0.5), 2.4), 7, 5)
		"gate_origin":
			var pale := Color(0.55, 0.57, 0.7)
			for i in 6:
				b.shaft(Vector3(0, i * 0.12, 0), Vector3(0, i * 0.12 + 0.12, 0), 4.6 - i * 0.34, 4.5 - i * 0.34, 16, _g(pale.darkened(0.34 - i * 0.04)), _g(pale.darkened(0.3 - i * 0.04)))
			for i in 7:
				var a := PI + PI * i / 6.0
				var at := Vector3(cos(a) * 3.7, 0, sin(a) * 3.7)
				var tall := 3.2 + 2.2 * sin(PI * i / 6.0)
				b.shaft(at, at + Vector3(0, tall, 0), 0.4, 0.24, 6, _g(pale.darkened(0.2)), _g(pale.lightened(0.08)))
				b.float_amount = 0.12
				b.crystal(at + Vector3(0, tall + 0.7, 0), Vector3.UP, 0.7, 0.2, _g(Color(0.95, 0.8, 0.45), 1.2), _g(Color(1.0, 0.92, 0.7), 2.6))
				b.crystal(at + Vector3(0, tall + 0.7, 0), Vector3.DOWN, 0.4, 0.18, _g(Color(0.95, 0.8, 0.45), 1.2), _g(Color(1.0, 0.92, 0.7), 1.6))
				b.float_amount = 0.0
			b.float_amount = 0.08
			for i in 18:
				var a0 := TAU * i / 18.0
				var a1 := TAU * (i + 1) / 18.0
				b.shaft(Vector3(cos(a0) * 2.3, 3.6 + sin(a0) * 2.3, -0.8), Vector3(cos(a1) * 2.3, 3.6 + sin(a1) * 2.3, -0.8), 0.12, 0.12, 5, _g(Color(0.86, 0.7, 0.4), 0.5), _g(Color(0.95, 0.8, 0.5), 0.7))
		"gate_ink":
			var black := Color(0.1, 0.1, 0.11)
			var red := Color(0.6, 0.16, 0.13)
			for side in [-1.0, 1.0]:
				b.limb([Vector3(side * 2.7, -0.2, 0), Vector3(side * 2.55, 2.4, 0), Vector3(side * 2.45, 5.0, 0)] as Array[Vector3], [0.36, 0.27, 0.24] as Array[float], 8, _g(black), _g(black.lightened(0.08)))
				b.box(Vector3(side * 2.7, 0.3, 0), Vector3(0.95, 0.6, 0.95), _g(Color(0.4, 0.39, 0.37)))
			b.limb([Vector3(-4.2, 5.55, 0), Vector3(-2.2, 5.1, 0), Vector3(0, 4.95, 0), Vector3(2.2, 5.1, 0), Vector3(4.2, 5.55, 0)] as Array[Vector3], [0.22, 0.34, 0.36, 0.34, 0.2] as Array[float], 6, _g(black), _g(black.lightened(0.05)))
			b.box(Vector3(0, 4.0, 0), Vector3(5.9, 0.34, 0.34), _g(black.lightened(0.04)))
			# 그리다 만 족자
			b.box(Vector3(0, 2.3, -0.1), Vector3(3.0, 3.1, 0.06), _g(Color(0.85, 0.81, 0.72), 0.1))
			for i in 7:
				var p := Vector3(-1.1 + i * 0.32, 1.5 + b.rng.randf_range(0.0, 0.9), -0.04)
				b.shaft(p, p + Vector3(b.rng.randf_range(0.2, 0.6), b.rng.randf_range(-0.3, 0.5), 0), 0.12, 0.02, 4, _g(black), _g(black))
			b.box(Vector3(1.1, 1.1, -0.04), Vector3(0.36, 0.36, 0.04), _g(red, 0.15))
			for side in [-1.0, 1.0]:
				b.shaft(Vector3(side * 3.6, 5.3, 0), Vector3(side * 3.6, 4.6, 0), 0.02, 0.02, 3, _g(red), _g(red))
				b.shaft(Vector3(side * 3.6, 3.9, 0), Vector3(side * 3.6, 4.6, 0), 0.26, 0.26, 8, _g(Color(0.95, 0.85, 0.65), 1.5), _g(Color(1.0, 0.92, 0.75), 2.2))
		"gate_pit":
			for i in 16:
				var a := TAU * i / 16.0
				var out := Vector3(sin(a), 0, cos(a))
				if i in [0, 15, 1]:
					continue
				b.box(out * 4.6 + Vector3.UP * 0.35, Vector3(1.7, b.rng.randf_range(0.7, 1.5), 0.9), _g(Color(0.27, 0.26, 0.32).darkened(b.rng.randf() * 0.2)), Basis(Vector3.UP, a))
			b.shaft(Vector3(0, 0.03, 0), Vector3(0, 0.09, 0), 4.2, 4.2, 20, _g(Color(0.015, 0.012, 0.03)), _g(Color(0.015, 0.012, 0.03)))
			for i in 4:
				var a := TAU * i / 4.0 + PI * 0.25
				var out := Vector3(sin(a), 0, cos(a))
				b.shaft(out * 5.0, out * 4.4 + Vector3.UP * 4.6, 0.42, 0.2, 5, _g(Color(0.22, 0.2, 0.27)), _g(Color(0.3, 0.28, 0.36)))
				for k in 9:
					var t := k / 8.0
					var at := (out * 4.4 + Vector3.UP * 4.4).lerp(Vector3(0, 0.6, 0), t) + Vector3.DOWN * sin(t * PI) * 0.7
					b.box(at, Vector3(0.14, 0.34, 0.24), _g(Color(0.36, 0.35, 0.4)), Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 1.0) * Basis(Vector3.UP, PI * 0.5 * (k % 2)))
			for i in 6:
				var a := b.rng.randf() * TAU
				b.box(Vector3(sin(a), 0.03, cos(a)) * b.rng.randf_range(1.4, 3.6) + Vector3.UP * 0.1, Vector3(0.1, 0.03, 1.1), _g(Color(0.4, 0.5, 1.0), 1.2), Basis(Vector3.UP, a))
		_:
			return false
	return true
