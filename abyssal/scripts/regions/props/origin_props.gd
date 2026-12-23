class_name OriginProps
## 태초의 심연 소품: 금선이 그어진 검은 대리석, 떠 있는 고리, 갈라진 별.

const STONE := Color(0.12, 0.13, 0.2)
const PALE := Color(0.62, 0.62, 0.7)
const GOLD := Color(0.95, 0.76, 0.42)
const STAR := Color(1.0, 0.88, 0.6)
const DEEP := Color(0.35, 0.55, 1.0)
const ROSE := Color(0.85, 0.42, 1.0)


static func _g(color: Color, glow := 0.0) -> Color:
	return Color(color.r, color.g, color.b, glow)


static func _ring(b: RegionProps.Brush, center: Vector3, radius: float, thick: float, tilt: Basis, color: Color, sides := 14, gap := 0) -> void:
	for i in sides - gap:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		b.shaft(center + tilt * Vector3(cos(a0) * radius, 0, sin(a0) * radius), center + tilt * Vector3(cos(a1) * radius, 0, sin(a1) * radius), thick, thick, 4, color, color)


static func draw(b: RegionProps.Brush, piece: String) -> bool:
	match piece:
		"origin_edge":
			# 벽 대신 낮은 난간과 떠 있는 돌조각.
			b.box(Vector3(0, 0.22, 0.1), Vector3(3.98, 0.44, 0.62), _g(STONE.lightened(0.06)))
			b.box(Vector3(0, 0.46, 0.1), Vector3(3.98, 0.07, 0.72), _g(GOLD, 0.35))
			b.float_amount = 0.1
			for i in 3:
				var x := -1.3 + i * 1.3 + b.rng.randf_range(-0.3, 0.3)
				b.crystal(Vector3(x, b.rng.randf_range(0.9, 1.7), -0.2), Vector3(b.rng.randf_range(-0.2, 0.2), 1, 0), b.rng.randf_range(0.5, 1.1), b.rng.randf_range(0.14, 0.26), _g(STONE.lightened(0.1)), _g(DEEP.darkened(0.3), 0.6))
		"origin_wall":
			b.box(Vector3(0, 0.22, 0), Vector3(3.98, 0.44, 0.9), _g(STONE.lightened(0.06)))
			for side in [-1.4, 0.0, 1.4]:
				b.shaft(Vector3(side, 0.44, 0), Vector3(side, 3.1, 0), 0.24, 0.2, 6, _g(STONE.lightened(0.04)), _g(STONE.lightened(0.16)))
				b.shaft(Vector3(side, 3.1, 0), Vector3(side, 3.3, 0), 0.3, 0.3, 6, _g(GOLD, 0.4), _g(GOLD, 0.4))
				b.box(Vector3(side, 1.7, 0.22), Vector3(0.06, 1.7, 0.05), _g(DEEP, 1.6))
			b.box(Vector3(0, 3.5, 0), Vector3(3.98, 0.4, 0.66), _g(STONE.lightened(0.1)))
			_ring(b, Vector3(0, 3.5, 0.34), 0.34, 0.035, Basis(Vector3.RIGHT, PI * 0.5), _g(STAR, 2.0), 12)
		"origin_gate":
			for side in [-1.0, 1.0]:
				b.shaft(Vector3(side * 1.45, 0, 0), Vector3(side * 1.45, 3.1, 0), 0.42, 0.34, 6, _g(STONE), _g(STONE.lightened(0.14)))
				b.shaft(Vector3(side * 1.45, 1.4, 0), Vector3(side * 1.45, 1.5, 0), 0.46, 0.46, 6, _g(GOLD, 0.7), _g(GOLD, 0.7))
				b.crystal(Vector3(side * 1.45, 3.1, 0), Vector3.UP, 0.8, 0.24, _g(DEEP.darkened(0.2), 0.8), _g(STAR, 2.2))
			_ring(b, Vector3(0, 3.0, 0), 1.35, 0.07, Basis(Vector3.RIGHT, PI * 0.5), _g(STAR, 1.6), 16, 0)
		"origin_pillar":
			b.shaft(Vector3.ZERO, Vector3(0, 0.35, 0), 0.98, 0.84, 8, _g(STONE), _g(STONE.lightened(0.1)))
			b.shaft(Vector3(0, 0.35, 0), Vector3(0, 1.5, 0), 0.55, 0.5, 8, _g(STONE.lightened(0.04)), _g(STONE.lightened(0.12)))
			_ring(b, Vector3(0, 1.72, 0), 0.72, 0.05, Basis(Vector3.RIGHT, 0.25), _g(STAR, 2.2), 14)
			b.float_amount = 0.06
			b.shaft(Vector3(0, 1.95, 0), Vector3(0.03, 3.0, 0), 0.5, 0.46, 8, _g(STONE.lightened(0.05)), _g(STONE.lightened(0.14)), 0.3)
			b.crystal(Vector3(0, 3.2, 0), Vector3.UP, 0.9, 0.3, _g(DEEP.darkened(0.2), 0.6), _g(STAR, 1.8))
		"origin_lamp":
			b.float_amount = 0.08
			b.ball(Vector3(0, 0.7, 0.5), Vector3.ONE * 0.2, _g(STAR, 3.0), _g(STAR.lightened(0.3), 4.2), 8, 5)
			_ring(b, Vector3(0, 0.7, 0.5), 0.38, 0.03, Basis(Vector3.RIGHT, 0.6), _g(GOLD, 1.4), 12)
			_ring(b, Vector3(0, 0.7, 0.5), 0.46, 0.025, Basis(Vector3.BACK, 0.9), _g(DEEP, 1.8), 12)
		"rift_star":
			for dir: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
				b.shaft(dir * 0.05, dir * 0.62, 0.2, 0.0, 4, _g(STAR, 2.6), _g(ROSE, 2.2))
		"astrolabe":
			b.shaft(Vector3.ZERO, Vector3(0, 0.3, 0), 0.8, 0.66, 8, _g(STONE), _g(STONE.lightened(0.1)))
			b.shaft(Vector3(0, 0.3, 0), Vector3(0, 1.0, 0), 0.14, 0.1, 6, _g(GOLD.darkened(0.3)), _g(GOLD))
			b.float_amount = 0.05
			_ring(b, Vector3(0, 1.8, 0), 0.8, 0.05, Basis(Vector3.RIGHT, 0.5), _g(GOLD, 0.5))
			_ring(b, Vector3(0, 1.8, 0), 0.62, 0.045, Basis(Vector3.BACK, 1.1), _g(GOLD, 0.5))
			_ring(b, Vector3(0, 1.8, 0), 0.95, 0.04, Basis(Vector3.BACK, 0.3), _g(DEEP, 1.6))
			b.ball(Vector3(0, 1.8, 0), Vector3.ONE * 0.24, _g(STAR, 2.6), _g(STAR, 3.4), 8, 5)
		"broken_giant":
			# 반쯤 잠긴 거인의 얼굴.
			var tilt := Basis(Vector3.BACK, 0.35) * Basis(Vector3.RIGHT, -0.25)
			b.ball(Vector3(0, 0.75, 0), Vector3(0.85, 1.05, 0.8), _g(STONE.lightened(0.05)), _g(PALE.darkened(0.35)), 9, 6, tilt)
			b.box(Vector3(0, 0.75, 0) + tilt * Vector3(0, 0.05, 0.78), Vector3(0.2, 0.5, 0.24), _g(PALE.darkened(0.3)), tilt)
			for x in [-0.32, 0.32]:
				b.box(Vector3(0, 0.75, 0) + tilt * Vector3(x, 0.25, 0.7), Vector3(0.3, 0.09, 0.12), _g(DEEP, 2.0), tilt)
			b.box(Vector3(0, 0.75, 0) + tilt * Vector3(0.45, 0.6, 0.4), Vector3(0.05, 1.0, 0.5), _g(GOLD, 0.8), tilt * Basis(Vector3.BACK, 0.4))
		"star_shards":
			b.float_amount = 0.12
			for i in 5:
				b.crystal(Vector3(b.rng.randf_range(-0.7, 0.7), b.rng.randf_range(0.15, 0.6), b.rng.randf_range(-0.7, 0.7)), Vector3(b.rng.randf_range(-0.6, 0.6), 1, b.rng.randf_range(-0.6, 0.6)), b.rng.randf_range(0.2, 0.42), 0.07, _g(DEEP, 0.6), _g(STAR, 1.6))
		"origin_under":
			b.box(Vector3(0, -0.22, 0), Vector3(3.98, 0.42, 3.98), _g(STONE.lightened(0.06)))
			for i in 4:
				var x := b.rng.randf_range(-1.3, 1.3)
				var z := b.rng.randf_range(-1.3, 1.3)
				b.shaft(Vector3(x, -0.5, z), Vector3(x * 0.5, -b.rng.randf_range(2.0, 5.0), z * 0.5), b.rng.randf_range(0.7, 1.2), 0.04, 6, _g(STONE.lightened(0.05)), _g(DEEP.darkened(0.4), 0.35))
		"star_crown":
			for i in 7:
				var turn := lerpf(-1.9, 1.9, i / 6.0)
				var out := Vector3(sin(turn), 0, -cos(turn))
				b.shaft(out * 0.5 + Vector3.UP * 0.1, out * 0.95 + Vector3.UP * (1.15 - absf(turn) * 0.3), 0.09, 0.0, 4, _g(GOLD, 0.5), _g(STAR, 2.4))
			_ring(b, Vector3(0, 0.12, 0), 0.52, 0.05, Basis.IDENTITY, _g(GOLD, 0.8), 14)
		"star_shoulder":
			b.mound(0.26, 0.2, 6, _g(STONE.lightened(0.05)), _g(GOLD, 0.2), Vector3(0, 0.02, 0))
			for i in 3:
				b.crystal(Vector3(-0.12 + i * 0.12, 0.08, 0), Vector3(-0.5 + i * 0.5, 1, -0.2), 0.42 if i == 1 else 0.3, 0.08, _g(DEEP.darkened(0.3), 0.4), _g(STAR, 1.6))
		"star_halo":
			b.float_amount = 0.06
			_ring(b, Vector3.ZERO, 0.95, 0.045, Basis(Vector3.RIGHT, PI * 0.5), _g(STAR, 2.2), 18)
			for i in 9:
				var turn := TAU * i / 9.0
				var out := Vector3(cos(turn), sin(turn), 0)
				b.shaft(out * 1.0, out * (1.4 if i % 3 == 0 else 1.2), 0.06, 0.0, 4, _g(GOLD, 1.0), _g(STAR, 2.6))
		"star_blade":
			b.shaft(Vector3(0, -0.4, 0), Vector3(0, 0.12, 0), 0.045, 0.05, 6, _g(STONE), _g(GOLD, 0.2))
			b.box(Vector3(0, 0.16, 0), Vector3(0.62, 0.09, 0.13), _g(GOLD, 0.5))
			b.shaft(Vector3(0, 0.2, 0), Vector3(0, 1.75, 0), 0.13, 0.11, 4, _g(DEEP, 0.8), _g(STAR, 1.6))
			b.shaft(Vector3(0, 1.75, 0), Vector3(0, 2.15, 0), 0.11, 0.0, 4, _g(STAR, 1.6), _g(STAR, 2.8))
		"star_staff":
			b.shaft(Vector3(0, -0.9, 0), Vector3(0, 1.0, 0), 0.045, 0.05, 6, _g(STONE), _g(GOLD, 0.2))
			_ring(b, Vector3(0, 1.35, 0), 0.32, 0.04, Basis(Vector3.RIGHT, PI * 0.5), _g(GOLD, 0.8), 12)
			b.ball(Vector3(0, 1.35, 0), Vector3.ONE * 0.15, _g(STAR, 2.6), _g(STAR, 3.4), 6, 4)
		_:
			return false
	return true
