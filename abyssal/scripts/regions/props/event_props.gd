class_name EventProps
## 사건방에 놓이는 것들. 이름은 "event_" + 사건. 뒤에 놓이고 앞은 +Z다. 사람은 EventScene이 세운다.

const STONE := Color(0.42, 0.42, 0.47)
const WOOD := Color(0.4, 0.27, 0.18)
const IRON := Color(0.34, 0.36, 0.42)
const GOLD := Color(0.86, 0.66, 0.3)
const PAPER := Color(0.9, 0.86, 0.74)
const BONE := Color(0.86, 0.82, 0.72)


static func _g(color: Color, glow := 0.0) -> Color:
	return Color(color.r, color.g, color.b, glow)


static func _candle(b: RegionProps.Brush, at: Vector3, tall := 0.2, flame := Color(1.0, 0.72, 0.35)) -> void:
	b.shaft(at, at + Vector3(0, tall, 0), 0.055, 0.045, 6, _g(BONE), _g(BONE.lightened(0.1)))
	b.ball(at + Vector3(0, tall + 0.08, 0), Vector3(0.04, 0.09, 0.04), _g(flame, 2.2), _g(flame.lightened(0.5), 3.2), 6, 4)


static func _coins(b: RegionProps.Brush, mid: Vector3, spread: float, count: int) -> void:
	for i in count:
		var at := mid + Vector3(b.rng.randf_range(-spread, spread), 0.0, b.rng.randf_range(-spread, spread))
		b.shaft(at, at + Vector3(0, 0.03, 0), 0.07, 0.07, 7, _g(GOLD.darkened(0.2)), _g(GOLD.lightened(0.2), 0.1))


static func _chain(b: RegionProps.Brush, from: Vector3, to: Vector3) -> void:
	var count := maxi(3, int(from.distance_to(to) / 0.16))
	for i in count:
		var t := (i + 0.5) / count
		var at := from.lerp(to, t) - Vector3(0, sin(t * PI) * 0.12, 0)
		b.box(at, Vector3(0.05, 0.05, 0.15) if i % 2 else Vector3(0.1, 0.04, 0.13), _g(IRON.lightened(0.15 if i % 2 else 0.0)), Basis.looking_at((to - from).normalized(), Vector3.RIGHT if absf((to - from).normalized().y) > 0.9 else Vector3.UP))


static func draw(b: RegionProps.Brush, piece: String) -> bool:
	match piece:
		"event_prisoner":
			for side in [-1.0, 1.0]:
				b.shaft(Vector3(side * 1.15, 0, -0.35), Vector3(side * 1.05, 2.3, -0.35), 0.2, 0.15, 6, _g(STONE.darkened(0.2)), _g(STONE))
				b.box(Vector3(side * 1.05, 2.36, -0.35), Vector3(0.44, 0.16, 0.44), _g(STONE.lightened(0.08)))
				_chain(b, Vector3(side * 1.0, 1.95, -0.3), Vector3(side * 0.34, 0.95, 0.05))
				_chain(b, Vector3(side * 1.0, 0.25, -0.2), Vector3(side * 0.25, 0.12, 0.45))
			b.box(Vector3(0.75, 0.05, 0.75), Vector3(0.4, 0.05, 0.3), _g(WOOD), Basis(Vector3.UP, 0.4))
		"event_merchant":
			b.box(Vector3(-0.95, 0.04, 0.35), Vector3(1.7, 0.05, 1.2), _g(Color(0.5, 0.2, 0.2)))
			b.box(Vector3(-0.95, 0.06, 0.35), Vector3(1.4, 0.05, 0.9), _g(Color(0.68, 0.52, 0.3)))
			for i in 3:
				var at := Vector3(-1.4 + i * 0.42, 0.08, 0.45)
				b.ball(at + Vector3(0, 0.14, 0), Vector3(0.12, 0.14, 0.12), _g([Color(0.8, 0.2, 0.25), Color(0.25, 0.5, 0.9), Color(0.35, 0.75, 0.4)][i], 0.5), _g([Color(1.0, 0.45, 0.45), Color(0.5, 0.75, 1.0), Color(0.6, 1.0, 0.6)][i], 0.8), 7, 4)
				b.shaft(at + Vector3(0, 0.26, 0), at + Vector3(0, 0.36, 0), 0.045, 0.045, 5, _g(WOOD), _g(WOOD.lightened(0.2)))
			b.blade(Vector3(-1.2, 0.1, 0.05), 0.02, 0.7, Vector3(0.7, 0, 0), _g(IRON), _g(IRON.lightened(0.4)), 0.0)
			b.box(Vector3(1.05, 0.35, -0.2), Vector3(0.85, 0.7, 0.7), _g(WOOD))
			b.box(Vector3(1.05, 0.74, -0.2), Vector3(0.95, 0.1, 0.8), _g(WOOD.lightened(0.1)))
			b.box(Vector3(1.05, 0.35, 0.17), Vector3(0.14, 0.2, 0.05), _g(GOLD))
			b.mound(0.36, 0.42, 8, _g(Color(0.5, 0.42, 0.3)), _g(Color(0.6, 0.5, 0.36)), Vector3(1.05, 0.79, -0.2))
			b.shaft(Vector3(1.6, 0, 0.35), Vector3(1.6, 1.5, 0.35), 0.05, 0.04, 5, _g(WOOD.darkened(0.2)), _g(WOOD))
			b.box(Vector3(1.6, 1.32, 0.35), Vector3(0.22, 0.28, 0.22), _g(Color(1.0, 0.72, 0.35), 2.0))
			b.box(Vector3(1.6, 1.5, 0.35), Vector3(0.3, 0.07, 0.3), _g(IRON.darkened(0.3)))
		"event_gambler":
			b.shaft(Vector3(0, 0, 0.75), Vector3(0, 0.62, 0.75), 0.42, 0.36, 9, _g(WOOD.darkened(0.15)), _g(WOOD))
			b.shaft(Vector3(0, 0.6, 0.75), Vector3(0, 0.68, 0.75), 0.72, 0.72, 12, _g(Color(0.16, 0.34, 0.24)), _g(Color(0.2, 0.42, 0.3)))
			for i in 2:
				var at := Vector3(-0.12 + i * 0.3, 0.77, 0.85 - i * 0.2)
				b.box(at, Vector3(0.17, 0.17, 0.17), _g(PAPER, 0.15), Basis(Vector3.UP, 0.5 + i))
				b.box(at + Vector3(0, 0.09, 0), Vector3(0.05, 0.012, 0.05), _g(Color(0.6, 0.1, 0.12)), Basis(Vector3.UP, 0.5 + i))
			_coins(b, Vector3(-0.36, 0.69, 0.6), 0.16, 7)
			_coins(b, Vector3(0.9, 0.02, 1.0), 0.35, 9)
			_candle(b, Vector3(0.4, 0.68, 0.5), 0.18)
			for i in 3:
				b.ball(Vector3(-1.1 + i * 0.28, 0.13, 0.2 + i * 0.12), Vector3(0.14, 0.14, 0.15), _g(BONE.darkened(0.15)), _g(BONE), 7, 5)
		"event_blood_altar":
			b.box(Vector3(0, 0.18, 0), Vector3(2.2, 0.36, 1.5), _g(STONE.darkened(0.4)))
			b.box(Vector3(0, 0.6, 0), Vector3(1.6, 0.5, 0.95), _g(Color(0.26, 0.2, 0.22)))
			b.box(Vector3(0, 0.9, 0), Vector3(1.95, 0.14, 1.25), _g(Color(0.33, 0.27, 0.29)))
			b.box(Vector3(0, 0.98, 0), Vector3(1.4, 0.03, 0.75), _g(Color(0.5, 0.03, 0.05), 0.7))
			for x in [-0.5, 0.05, 0.45]:
				b.box(Vector3(x, 0.6, 0.63), Vector3(0.07, 0.62 - absf(x) * 0.4, 0.03), _g(Color(0.6, 0.04, 0.06), 0.6))
			for side in [-1.0, 1.0]:
				b.limb([Vector3(side * 0.95, 0.3, -0.5), Vector3(side * 1.25, 1.2, -0.55), Vector3(side * 0.95, 1.95, -0.3), Vector3(side * 0.6, 2.2, 0.0)] as Array[Vector3], [0.16, 0.13, 0.08, 0.02] as Array[float], 6, _g(BONE.darkened(0.45)), _g(BONE.darkened(0.1)))
				_candle(b, Vector3(side * 0.82, 0.97, 0.4), 0.16, Color(1.0, 0.35, 0.25))
		"event_pact":
			b.shaft(Vector3.ZERO, Vector3(0, 0.3, 0), 0.95, 0.85, 8, _g(STONE.darkened(0.3)), _g(STONE.darkened(0.1)))
			b.shaft(Vector3(0, 0.3, 0), Vector3(0, 1.3, 0), 0.55, 0.42, 7, _g(STONE.darkened(0.15)), _g(STONE))
			b.box(Vector3(0, 1.95, 0), Vector3(1.15, 1.35, 0.95), _g(STONE))
			b.box(Vector3(0, 2.68, -0.03), Vector3(1.3, 0.2, 1.05), _g(STONE.lightened(0.08)))
			b.box(Vector3(0, 2.33, 0.5), Vector3(0.95, 0.14, 0.14), _g(STONE.darkened(0.15)))
			for side in [-1.0, 1.0]:
				b.box(Vector3(side * 0.27, 2.14, 0.49), Vector3(0.2, 0.1, 0.05), _g(Color(0.65, 0.35, 1.0), 2.4))
				b.shaft(Vector3(side * 0.62, 1.1, 0.0), Vector3(side * 0.75, 0.75, 0.65), 0.17, 0.12, 6, _g(STONE.darkened(0.1)), _g(STONE))
			b.box(Vector3(0, 1.95, 0.53), Vector3(0.2, 0.36, 0.14), _g(STONE.lightened(0.05)))
			b.box(Vector3(0, 1.56, 0.47), Vector3(0.62, 0.22, 0.06), _g(Color(0.05, 0.03, 0.08)))
			b.box(Vector3(0, 1.56, 0.49), Vector3(0.5, 0.06, 0.04), _g(Color(0.6, 0.3, 1.0), 1.6))
		"event_frozen_traveler":
			var pale := Color(0.55, 0.78, 0.95)
			for i in 9:
				var turn := TAU * i / 9.0
				var out := Vector3(sin(turn), 0, cos(turn))
				var front := out.z > 0.3
				b.crystal(out * (0.95 if front else 0.75) - Vector3(0, 0.1, 0), Vector3.UP + out * 0.25, b.rng.randf_range(0.5, 0.8) if front else b.rng.randf_range(1.7, 2.5), 0.24 if front else 0.36, _g(pale.darkened(0.35), 0.05), _g(pale.lightened(0.35), 0.35))
			b.shaft(Vector3(0, -0.02, 0), Vector3(0, 0.12, 0), 1.35, 1.1, 10, _g(pale.darkened(0.2)), _g(pale.lightened(0.2), 0.1))
		"event_hot_spring":
			for i in 13:
				var turn := TAU * i / 13.0
				b.ball(Vector3(sin(turn) * 1.55, 0.12, cos(turn) * 1.2), Vector3(b.rng.randf_range(0.25, 0.38), b.rng.randf_range(0.2, 0.34), 0.3), _g(STONE.darkened(0.25)), _g(Color(0.75, 0.82, 0.88)), 7, 4)
			b.shaft(Vector3(0, 0, 0), Vector3(0, 0.12, 0), 1.35, 1.35, 16, _g(Color(0.2, 0.55, 0.6), 0.4), _g(Color(0.4, 0.8, 0.82), 0.55))
			for i in 5:
				b.ball(Vector3(b.rng.randf_range(-0.8, 0.8), 0.14, b.rng.randf_range(-0.6, 0.6)), Vector3(0.12, 0.05, 0.12), _g(Color(0.75, 0.95, 0.95), 0.6), _g(Color(0.9, 1.0, 1.0), 0.8), 7, 3)
			b.box(Vector3(1.75, 0.3, 0.3), Vector3(0.5, 0.1, 0.4), _g(WOOD))
			b.shaft(Vector3(1.75, 0.35, 0.3), Vector3(1.75, 0.62, 0.3), 0.15, 0.18, 8, _g(WOOD.lightened(0.1)), _g(WOOD.lightened(0.2)))
		"event_drowned_king_table":
			b.box(Vector3(0, 0.82, 0.1), Vector3(3.0, 0.1, 1.15), _g(Color(0.22, 0.34, 0.36)))
			b.box(Vector3(0, 0.86, 0.1), Vector3(3.02, 0.06, 0.5), _g(Color(0.5, 0.14, 0.2)))
			for x in [-1.3, 1.3]:
				for z in [-0.3, 0.5]:
					b.shaft(Vector3(x, 0, z), Vector3(x, 0.8, z), 0.09, 0.07, 6, _g(WOOD.darkened(0.4)), _g(WOOD.darkened(0.2)))
			for i in 4:
				var at := Vector3(-1.15 + i * 0.76, 0.9, 0.42)
				b.shaft(at, at + Vector3(0, 0.03, 0), 0.19, 0.21, 10, _g(Color(0.7, 0.74, 0.78)), _g(Color(0.86, 0.9, 0.94), 0.1))
				if i != 2:
					b.ball(at + Vector3(0, 0.08, 0), Vector3(0.12, 0.08, 0.1), _g(Color(0.55, 0.3, 0.18)), _g(Color(0.8, 0.5, 0.28)), 6, 4)
			for x in [-0.7, 0.75]:
				b.shaft(Vector3(x, 0.88, 0.05), Vector3(x, 1.1, 0.05), 0.03, 0.03, 5, _g(GOLD), _g(GOLD))
				b.shaft(Vector3(x, 1.1, 0.05), Vector3(x, 1.24, 0.05), 0.05, 0.11, 7, _g(GOLD), _g(GOLD.lightened(0.2)))
			for x in [-0.2, 0.0, 0.2]:
				_candle(b, Vector3(x, 0.88, 0.0), 0.26 - absf(x) * 0.4, Color(0.6, 1.0, 0.85))
			b.box(Vector3(0, 0.55, -0.95), Vector3(0.95, 0.14, 0.7), _g(Color(0.24, 0.36, 0.38)))
			b.box(Vector3(0, 1.3, -1.25), Vector3(1.0, 1.7, 0.16), _g(Color(0.2, 0.3, 0.33)))
			for i in 3:
				b.crystal(Vector3(-0.35 + i * 0.35, 2.1, -1.25), Vector3.UP, 0.5 if i == 1 else 0.32, 0.1, _g(GOLD), _g(GOLD.lightened(0.25), 0.2))
		"event_siren_shell":
			var pearl := Color(0.86, 0.6, 0.66)
			for i in 9:
				var fan := lerpf(-1.05, 1.05, i / 8.0)
				var tip := Vector3(sin(fan) * 1.25, 0.35 + cos(fan) * 1.55, -0.75)
				b.shaft(Vector3(sin(fan) * 0.15, 0.3, -0.2), tip, 0.08, 0.21, 5, _g(pearl.darkened(0.25)), _g(pearl.lightened(0.25), 0.12))
				b.shaft(Vector3(sin(fan) * 0.15, 0.2, -0.15), Vector3(sin(fan) * 1.3, 0.16, 0.2 + cos(fan) * 0.75), 0.08, 0.2, 5, _g(pearl.darkened(0.35)), _g(pearl))
			b.ball(Vector3(0, 0.55, 0.2), Vector3(0.3, 0.3, 0.3), _g(Color(0.75, 0.95, 0.95), 1.0), _g(Color(1.0, 1.0, 1.0), 1.6), 10, 7)
			b.cluster(4, 1.6, Vector2(0.3, 0.7), Vector2(0.06, 0.1), _g(Color(0.6, 0.2, 0.3)), _g(Color(1.0, 0.5, 0.45), 0.3))
		"event_falling_star":
			b.mound(1.3, 0.22, 11, _g(Color(0.16, 0.12, 0.24)), _g(Color(0.3, 0.2, 0.46)))
			var star := Vector3(0, 1.55, 0)
			for way: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3(1, 0.1, 0), Vector3(-1, 0.1, 0), Vector3(0, 0.1, 1), Vector3(0, 0.1, -1)]:
				b.crystal(star, way, 0.75 if absf(way.y) > 0.5 else 0.55, 0.17, _g(Color(0.8, 0.65, 1.0), 1.2), _g(Color(1.0, 0.95, 0.85), 2.2))
			for i in 5:
				b.crystal(star + Vector3(-0.4 - i * 0.28, 0.5 + i * 0.34, -0.3 - i * 0.2), Vector3(-1, 1.2, -0.7), 0.42 - i * 0.05, 0.08 - i * 0.01, _g(Color(0.6, 0.4, 1.0), 0.9), _g(Color(0.9, 0.8, 1.0), 1.6))
		"event_mirror_self", "event_origin_mirror":
			var origin := piece == "event_origin_mirror"
			var tone := Color(0.8, 0.68, 0.38) if origin else Color(0.3, 0.2, 0.42)
			for i in 12:
				var from := PI * 2.0 * i / 12.0
				var to := PI * 2.0 * (i + 1) / 12.0
				b.shaft(Vector3(sin(from) * 0.95, 1.5 + cos(from) * 1.35, -0.4), Vector3(sin(to) * 0.95, 1.5 + cos(to) * 1.35, -0.4), 0.1, 0.1, 5, _g(tone), _g(tone.lightened(0.2), 0.15))
			b.box(Vector3(0, 0.12, -0.4), Vector3(1.5, 0.24, 0.6), _g(tone.darkened(0.25)))
			for i in 12:
				var turn := PI * 2.0 * i / 12.0
				var next := PI * 2.0 * (i + 1) / 12.0
				var dim := _g(Color(0.2, 0.26, 0.55), 0.35) if origin else _g(Color(0.16, 0.08, 0.3), 0.4)
				b.tri(Vector3(0, 1.5, -0.45), Vector3(sin(turn) * 0.9, 1.5 + cos(turn) * 1.3, -0.45), Vector3(sin(next) * 0.9, 1.5 + cos(next) * 1.3, -0.45), _g(Color(0.4, 0.5, 0.9), 0.7) if origin else _g(Color(0.45, 0.25, 0.8), 0.7), dim, dim)
			if origin:
				for i in 7:
					var row := 2.3 - i * 0.26
					if i != 3:
						b.box(Vector3(b.rng.randf_range(-0.1, 0.1), row, -0.38), Vector3(b.rng.randf_range(0.4, 0.95), 0.05, 0.03), _g(Color(1.0, 0.86, 0.5), 1.6))
				b.box(Vector3(0, 2.3 - 3 * 0.26, -0.38), Vector3(0.9, 0.015, 0.03), _g(Color(1.0, 1.0, 1.0), 2.0))
			else:
				for i in 6:
					b.crystal(Vector3(b.rng.randf_range(-1.4, 1.4), 0.0, b.rng.randf_range(-0.5, 0.2)), Vector3(b.rng.randf_range(-0.4, 0.4), 1, 0), b.rng.randf_range(0.4, 0.9), 0.1, _g(Color(0.25, 0.1, 0.4)), _g(Color(0.7, 0.4, 1.0), 0.9))
		"event_ash_machine":
			var hull := Color(0.32, 0.25, 0.22)
			for side in [-1.0, 1.0]:
				b.box(Vector3(side * 0.55, 0.28, 0.25), Vector3(0.42, 0.4, 1.3), _g(hull))
				b.shaft(Vector3(side * 0.55, 0.4, 0.75), Vector3(side * 0.5, 1.0, 0.1), 0.25, 0.22, 7, _g(hull.lightened(0.05)), _g(hull))
				b.ball(Vector3(side * 1.0, 1.95, 0.0), Vector3(0.4, 0.38, 0.4), _g(hull), _g(hull.lightened(0.2)), 8, 5)
				b.shaft(Vector3(side * 1.1, 1.85, 0.05), Vector3(side * 0.95, 0.75, 0.6), 0.2, 0.17, 6, _g(hull), _g(hull.lightened(0.1)))
			b.box(Vector3(0, 1.55, 0), Vector3(1.4, 1.1, 0.9), _g(hull.lightened(0.04)))
			b.ball(Vector3(0, 1.55, 0.45), Vector3(0.27, 0.27, 0.12), _g(Color(1.0, 0.4, 0.1), 2.0), _g(Color(1.0, 0.7, 0.3), 2.8), 9, 5)
			for i in 4:
				b.box(Vector3(-0.2 + i * 0.13, 1.55, 0.56), Vector3(0.03, 0.56, 0.04), _g(IRON.darkened(0.3)))
			b.box(Vector3(0, 2.28, 0.2), Vector3(0.62, 0.42, 0.55), _g(hull.lightened(0.1)), Basis(Vector3.RIGHT, 0.35))
			b.box(Vector3(0, 2.2, 0.5), Vector3(0.42, 0.06, 0.05), _g(Color(0.35, 0.12, 0.05), 0.3), Basis(Vector3.RIGHT, 0.35))
			b.shaft(Vector3(1.45, 0.0, 0.7), Vector3(1.45, 2.7, 0.55), 0.06, 0.06, 6, _g(IRON), _g(IRON))
			b.crystal(Vector3(1.45, 2.7, 0.55), Vector3.UP, 0.6, 0.14, _g(IRON.lightened(0.1)), _g(IRON.lightened(0.4)))
		"event_ash_sundial":
			var sand := Color(0.6, 0.46, 0.32)
			b.shaft(Vector3.ZERO, Vector3(0, 0.3, 0), 1.45, 1.35, 12, _g(sand.darkened(0.35)), _g(sand.darkened(0.15)))
			b.shaft(Vector3(0, 0.3, 0), Vector3(0, 0.5, 0), 1.15, 1.1, 12, _g(sand.darkened(0.1)), _g(sand.lightened(0.05)))
			for i in 12:
				var turn := TAU * i / 12.0
				b.box(Vector3(sin(turn) * 0.92, 0.52, cos(turn) * 0.92), Vector3(0.07, 0.04, 0.24 if i % 3 == 0 else 0.13), _g(Color(1.0, 0.6, 0.25), 1.2 if i % 3 == 0 else 0.4), Basis(Vector3.UP, turn))
			b.tri(Vector3(0, 0.5, 0.6), Vector3(0, 1.7, -0.55), Vector3(0, 0.5, -0.55), _g(GOLD, 0.2), _g(Color(1.0, 0.75, 0.4), 0.9), _g(GOLD))
			b.tri(Vector3(0.05, 0.5, 0.6), Vector3(0.05, 0.5, -0.55), Vector3(0.05, 1.7, -0.55), _g(GOLD, 0.2), _g(GOLD), _g(Color(1.0, 0.75, 0.4), 0.9))
			b.shaft(Vector3(0.02, 0.5, -0.55), Vector3(0.02, 1.75, -0.55), 0.06, 0.05, 5, _g(GOLD), _g(GOLD.lightened(0.2), 0.3))
		"event_grove_host":
			b.limb([Vector3(-1.4, 0, -0.6), Vector3(-0.9, 1.6, -0.7), Vector3(0.0, 2.5, -0.6), Vector3(0.9, 1.7, -0.7), Vector3(1.4, 0, -0.5)] as Array[Vector3], [0.32, 0.26, 0.2, 0.25, 0.32] as Array[float], 7, _g(Color(0.22, 0.17, 0.12)), _g(Color(0.28, 0.24, 0.14)))
			for side in [-1.0, 1.0]:
				b.limb([Vector3(side * 0.95, 1.4, -0.65), Vector3(side * 0.7, 1.25, -0.2), Vector3(side * 0.35, 1.0, 0.05)] as Array[Vector3], [0.09, 0.07, 0.04] as Array[float], 5, _g(Color(0.35, 0.14, 0.16)), _g(Color(0.6, 0.22, 0.24)))
				b.limb([Vector3(side * 1.2, 0.2, -0.3), Vector3(side * 0.8, 0.15, 0.3), Vector3(side * 0.3, 0.2, 0.35)] as Array[Vector3], [0.11, 0.08, 0.04] as Array[float], 5, _g(Color(0.35, 0.14, 0.16)), _g(Color(0.6, 0.22, 0.24)))
			for i in 7:
				b.ball(Vector3(b.rng.randf_range(-1.3, 1.3), b.rng.randf_range(0.2, 2.2), -0.5), Vector3.ONE * b.rng.randf_range(0.07, 0.15), _g(Color(0.5, 0.75, 0.2), 0.8), _g(Color(0.85, 1.0, 0.45), 1.4), 6, 4)
		"event_grove_pool":
			for i in 11:
				var turn := TAU * i / 11.0
				b.ball(Vector3(sin(turn) * 1.5, 0.08, cos(turn) * 1.2), Vector3(0.36, b.rng.randf_range(0.16, 0.28), 0.3), _g(Color(0.2, 0.26, 0.12)), _g(Color(0.36, 0.46, 0.2)), 7, 4)
			b.shaft(Vector3.ZERO, Vector3(0, 0.1, 0), 1.35, 1.35, 16, _g(Color(0.32, 0.05, 0.08), 0.4), _g(Color(0.5, 0.1, 0.13), 0.5))
			b.ball(Vector3(0, 0.75, 0), Vector3(0.52, 0.62, 0.45), _g(Color(0.5, 0.08, 0.12), 0.3), _g(Color(0.85, 0.25, 0.28), 0.7), 9, 7)
			b.ball(Vector3(0.26, 0.98, 0.05), Vector3(0.32, 0.34, 0.32), _g(Color(0.55, 0.1, 0.14), 0.3), _g(Color(0.9, 0.32, 0.32), 0.7), 8, 5)
			for limb: Array in [[Vector3(-0.15, 1.2, 0), Vector3(-0.5, 1.7, -0.2), Vector3(-1.1, 1.8, -0.6)], [Vector3(0.2, 1.25, 0), Vector3(0.3, 1.8, -0.1), Vector3(0.75, 2.2, -0.5)], [Vector3(0, 0.3, 0), Vector3(0.6, 0.12, 0.5), Vector3(1.2, 0.15, 0.7)], [Vector3(0, 0.3, 0), Vector3(-0.6, 0.12, 0.4), Vector3(-1.2, 0.15, 0.6)]]:
				var line: Array[Vector3] = []
				line.assign(limb)
				b.limb(line, [0.14, 0.1, 0.05] as Array[float], 6, _g(Color(0.45, 0.1, 0.13)), _g(Color(0.35, 0.14, 0.12)))
		"event_origin_scale":
			var marble := Color(0.6, 0.62, 0.72)
			# 바닥에서 솟은 거인의 팔. 손가락 사이로 저울대가 지난다.
			b.shaft(Vector3(0, 0, -0.4), Vector3(0, 1.9, -0.3), 0.55, 0.36, 8, _g(marble.darkened(0.3)), _g(marble))
			b.shaft(Vector3(0, 1.3, -0.33), Vector3(0, 1.45, -0.32), 0.48, 0.48, 9, _g(GOLD.darkened(0.1)), _g(GOLD, 0.2))
			b.box(Vector3(0, 2.15, -0.28), Vector3(0.85, 0.55, 0.42), _g(marble.lightened(0.06)))
			for i in 4:
				b.box(Vector3(-0.32 + i * 0.21, 2.45, -0.05), Vector3(0.17, 0.3, 0.42), _g(marble.lightened(0.1)))
			b.shaft(Vector3(-1.35, 2.72, -0.05), Vector3(1.35, 2.4, -0.05), 0.06, 0.06, 6, _g(GOLD), _g(GOLD.lightened(0.2), 0.2))
			for side: Array in [[-1.3, 2.7, 1.45], [1.3, 2.4, 1.05]]:
				for i in 3:
					var turn := TAU * i / 3.0
					b.shaft(Vector3(side[0] + sin(turn) * 0.42, side[2], cos(turn) * 0.42), Vector3(side[0], side[1], -0.05), 0.015, 0.015, 3, _g(GOLD), _g(GOLD))
				b.shaft(Vector3(side[0], side[2] - 0.12, 0), Vector3(side[0], side[2], 0), 0.2, 0.46, 10, _g(GOLD.darkened(0.2)), _g(GOLD.lightened(0.1), 0.15))
			b.mound(0.34, 0.3, 7, _g(Color(0.24, 0.3, 0.2)), _g(Color(0.4, 0.5, 0.3)), Vector3(1.3, 1.05, 0))
			b.crystal(Vector3(1.3, 1.3, 0), Vector3.UP, 0.3, 0.06, _g(Color(0.6, 0.7, 1.0), 0.8), _g(Color(0.9, 0.95, 1.0), 1.4))
		"event_ink_portrait":
			for side in [-1.0, 1.0]:
				b.shaft(Vector3(side * 0.95, 0, -0.4), Vector3(side * 0.95, 2.9, -0.4), 0.08, 0.08, 6, _g(Color(0.12, 0.1, 0.1)), _g(Color(0.18, 0.15, 0.14)))
			b.box(Vector3(0, 2.86, -0.4), Vector3(2.3, 0.12, 0.14), _g(Color(0.5, 0.1, 0.1)))
			b.box(Vector3(0, 1.55, -0.36), Vector3(1.35, 2.3, 0.04), _g(Color(0.35, 0.12, 0.13)))
			b.box(Vector3(0, 1.6, -0.33), Vector3(1.12, 1.9, 0.04), _g(PAPER, 0.18))
			b.shaft(Vector3(-0.78, 0.38, -0.34), Vector3(0.78, 0.38, -0.34), 0.07, 0.07, 7, _g(WOOD), _g(WOOD))
			var ink := Color(0.07, 0.06, 0.08)
			b.ball(Vector3(0, 1.95, -0.3), Vector3(0.27, 0.33, 0.02), _g(PAPER.darkened(0.12), 0.1), _g(PAPER, 0.1), 12, 5)
			b.ball(Vector3(0, 2.14, -0.295), Vector3(0.31, 0.2, 0.02), _g(ink), _g(ink), 10, 4)
			for side in [-1.0, 1.0]:
				b.box(Vector3(side * 0.1, 1.94, -0.27), Vector3(0.12, 0.035, 0.02), _g(PAPER.darkened(0.35)))
				b.box(Vector3(side * 0.28, 1.35, -0.3), Vector3(0.09, 0.65, 0.02), _g(ink), Basis(Vector3.BACK, side * 0.25))
			b.box(Vector3(0, 1.35, -0.3), Vector3(0.42, 0.6, 0.02), _g(ink.lightened(0.12)))
			b.box(Vector3(0.38, 0.85, -0.3), Vector3(0.16, 0.16, 0.02), _g(Color(0.75, 0.12, 0.1), 0.3))
			b.box(Vector3(1.2, 0.35, 0.2), Vector3(0.6, 0.08, 0.45), _g(WOOD.darkened(0.3)))
			b.shaft(Vector3(1.2, 0.0, 0.2), Vector3(1.2, 0.35, 0.2), 0.12, 0.1, 6, _g(WOOD.darkened(0.4)), _g(WOOD.darkened(0.3)))
			b.shaft(Vector3(1.05, 0.42, 0.25), Vector3(1.4, 0.46, 0.1), 0.03, 0.02, 5, _g(ink), _g(WOOD.lightened(0.2)))
		"event_ink_seller":
			b.box(Vector3(0, 0.42, 0.75), Vector3(1.9, 0.1, 0.75), _g(Color(0.2, 0.13, 0.1)))
			for x in [-0.8, 0.8]:
				b.box(Vector3(x, 0.2, 0.75), Vector3(0.1, 0.4, 0.65), _g(Color(0.16, 0.1, 0.08)))
			b.box(Vector3(-0.35, 0.52, 0.8), Vector3(0.5, 0.1, 0.36), _g(Color(0.12, 0.12, 0.14)))
			b.box(Vector3(-0.35, 0.575, 0.8), Vector3(0.36, 0.02, 0.24), _g(Color(0.02, 0.02, 0.03)))
			b.box(Vector3(0.4, 0.485, 0.78), Vector3(0.7, 0.02, 0.5), _g(PAPER, 0.12), Basis(Vector3.UP, 0.15))
			b.box(Vector3(0.38, 0.5, 0.75), Vector3(0.07, 0.02, 0.34), _g(Color(0.07, 0.06, 0.08)), Basis(Vector3.UP, 0.35))
			b.shaft(Vector3(1.35, 0, 0.1), Vector3(1.35, 1.9, 0.1), 0.05, 0.05, 5, _g(Color(0.14, 0.1, 0.09)), _g(Color(0.2, 0.14, 0.12)))
			b.ball(Vector3(1.35, 1.6, 0.25), Vector3(0.24, 0.3, 0.24), _g(Color(0.95, 0.55, 0.3), 1.3), _g(Color(1.0, 0.85, 0.6), 1.8), 9, 6)
			b.box(Vector3(-1.35, 0.8, -0.2), Vector3(0.7, 1.6, 0.45), _g(Color(0.18, 0.12, 0.1)))
			for i in 6:
				b.shaft(Vector3(-1.58 + (i % 3) * 0.22, 0.35 + int(i / 3.0) * 0.6, 0.05), Vector3(-1.58 + (i % 3) * 0.22, 0.7 + int(i / 3.0) * 0.6, 0.05), 0.07, 0.07, 7, _g(PAPER.darkened(0.1)), _g(PAPER))
		_:
			return false
	return true
