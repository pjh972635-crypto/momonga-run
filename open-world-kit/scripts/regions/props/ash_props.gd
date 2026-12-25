class_name AshProps
## 잿빛 태양의 황무지 소품: 무너진 고대 도시, 식은 용암, 멈춘 전쟁 기계.

const ASH := Color(0.42, 0.37, 0.35)
const CHAR := Color(0.13, 0.11, 0.11)
const BRICK := Color(0.52, 0.38, 0.3)
const BRASS := Color(0.72, 0.5, 0.26)
const RUST := Color(0.46, 0.25, 0.16)
const LAVA := Color(1.0, 0.42, 0.1)
const HOT := Color(1.0, 0.72, 0.28)


static func _g(color: Color, glow := 0.0) -> Color:
	return Color(color.r, color.g, color.b, glow)


## 그렸으면 true.
static func draw(b: RegionProps.Brush, piece: String) -> bool:
	match piece:
		"ruin_wall", "ruin_wall_low":
			# 벽돌이 층층이 쌓인 무너진 성벽. 높이가 들쭉날쭉하다.
			var top := 7 if piece == "ruin_wall" else 4
			for column in 5:
				var tall := top - b.rng.randi_range(0, 3 if column in [0, 4] else 2)
				for row in tall:
					var shade := b.rng.randf_range(-0.05, 0.05)
					var tone := _g(BRICK.darkened(0.3 - row * 0.03 + shade))
					var shift := 0.2 if row % 2 else -0.2
					b.box(Vector3(-1.6 + column * 0.8 + shift * 0.5, 0.27 + row * 0.54, b.rng.randf_range(-0.04, 0.04)), Vector3(0.78, 0.5, 0.86 - row * 0.03), tone, Basis(Vector3.UP, b.rng.randf_range(-0.03, 0.03)))
			b.box(Vector3(0, 0.12, 0), Vector3(4.02, 0.24, 1.06), _g(CHAR.lightened(0.12)))
			if piece == "ruin_wall":
				# 가운데 새긴 태양 문양이 아직 달아 있다.
				b.shaft(Vector3(0, 1.75, 0.4), Vector3(0, 1.75, 0.5), 0.44, 0.4, 10, _g(BRASS), _g(BRASS))
				b.shaft(Vector3(0, 1.75, 0.5), Vector3(0, 1.75, 0.54), 0.2, 0.16, 8, _g(LAVA, 1.6), _g(HOT, 2.2))
				for i in 8:
					var turn := TAU * i / 8.0
					b.shaft(Vector3(cos(turn) * 0.44, 1.75 + sin(turn) * 0.44, 0.45), Vector3(cos(turn) * 0.66, 1.75 + sin(turn) * 0.66, 0.45), 0.08, 0.0, 4, _g(BRASS), _g(BRASS))
		"ruin_gate":
			for side in [-1.0, 1.0]:
				for row in 6:
					b.box(Vector3(side * 1.5, 0.3 + row * 0.58, 0), Vector3(0.98 - row * 0.04, 0.55, 1.05), _g(BRICK.darkened(0.22 + 0.06 * (row % 2))), Basis(Vector3.UP, b.rng.randf_range(-0.04, 0.04)))
				b.shaft(Vector3(side * 1.5, 3.7, 0), Vector3(side * 1.5, 4.3, 0), 0.4, 0.0, 4, _g(BRASS.darkened(0.2)), _g(HOT, 0.8))
			b.box(Vector3(0, 3.55, 0), Vector3(3.9, 0.46, 0.9), _g(BRICK.darkened(0.12)))
			b.shaft(Vector3(0, 3.55, 0.42), Vector3(0, 3.55, 0.52), 0.32, 0.28, 10, _g(LAVA, 1.4), _g(HOT, 2.0))
		"ruin_pillar":
			b.shaft(Vector3.ZERO, Vector3(0, 0.4, 0), 0.95, 0.82, 8, _g(BRICK.darkened(0.35)), _g(BRICK.darkened(0.2)))
			var at := Vector3(0, 0.4, 0)
			for i in 4:
				var next := at + Vector3(b.rng.randf_range(-0.05, 0.05), 0.82, b.rng.randf_range(-0.05, 0.05))
				b.shaft(at, next, 0.62 - i * 0.02, 0.6 - i * 0.02, 10, _g(BRICK.darkened(0.25 + 0.08 * (i % 2))), _g(BRICK.darkened(0.12)), 0.1)
				b.shaft(next, next + Vector3.UP * 0.05, 0.66, 0.66, 10, _g(BRASS.darkened(0.25)), _g(BRASS.darkened(0.2)))
				at = next + Vector3.UP * 0.05
			# 부러진 꼭대기
			b.shaft(at, at + Vector3(0.12, 0.42, 0.05), 0.56, 0.3, 7, _g(BRICK.darkened(0.2)), _g(BRICK.darkened(0.05)))
		"monolith":
			# 그늘을 드리우는 돌기둥.
			b.shaft(Vector3.ZERO, Vector3(0, 0.3, 0), 1.05, 0.92, 6, _g(CHAR.lightened(0.1)), _g(BRICK.darkened(0.3)))
			b.shaft(Vector3(0, 0.3, 0), Vector3(0, 2.9, 0), 0.8, 0.62, 6, _g(BRICK.darkened(0.35)), _g(BRICK.darkened(0.15)), 0.12)
			b.shaft(Vector3(0, 2.9, 0), Vector3(0.08, 3.4, 0), 0.62, 0.12, 6, _g(BRICK.darkened(0.15)), _g(BRICK))
			for i in 6:
				var turn := Basis(Vector3.UP, TAU * i / 6.0)
				b.box(turn * Vector3(0, 1.55, 0.66), Vector3(0.12, 1.2, 0.08), _g(Color(0.35, 0.65, 1.0), 1.5), turn)
		"ash_lamp":
			b.shaft(Vector3(0, -0.1, 0.02), Vector3(0, 0.1, 0.42), 0.07, 0.07, 5, _g(CHAR), _g(CHAR))
			b.shaft(Vector3(0, 0.05, 0.45), Vector3(0, 0.32, 0.45), 0.14, 0.32, 7, _g(BRASS.darkened(0.3)), _g(BRASS))
			b.mound(0.28, 0.3, 7, _g(LAVA, 2.4), _g(HOT, 4.0), Vector3(0, 0.3, 0.45))
		"ash_dune":
			b.mound(1.35, 0.5, 9, _g(ASH.darkened(0.25)), _g(ASH.lightened(0.1)))
			b.mound(0.8, 0.3, 7, _g(ASH.darkened(0.25)), _g(ASH.lightened(0.06)), Vector3(0.95, 0, 0.55))
		"ash_drift":
			b.mound(0.95, 0.14, 8, _g(ASH.darkened(0.2)), _g(ASH))
		"cinder_rocks":
			for i in 6:
				var spot := Vector3(b.rng.randf_range(-0.75, 0.75), 0.08, b.rng.randf_range(-0.75, 0.75))
				b.ball(spot, Vector3.ONE * b.rng.randf_range(0.12, 0.28), _g(CHAR), _g(CHAR.lightened(0.18)), 6, 4)
			b.ball(Vector3(0.15, 0.06, 0.1), Vector3(0.16, 0.1, 0.16), _g(LAVA, 1.4), _g(HOT, 1.8), 6, 4)
		"magma_rock":
			b.ball(Vector3(0, 0.55, 0), Vector3(0.95, 0.8, 0.85), _g(CHAR), _g(CHAR.lightened(0.15)), 7, 5)
			b.ball(Vector3(0.6, 0.3, 0.55), Vector3(0.5, 0.42, 0.45), _g(CHAR), _g(CHAR.lightened(0.1)), 6, 4)
			for i in 5:
				var turn := TAU * i / 5.0 + 0.3
				b.box(Vector3(sin(turn) * 0.78, 0.5 + 0.12 * (i % 2), cos(turn) * 0.7), Vector3(0.09, 0.5, 0.09), _g(LAVA, 2.4), Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, 0.5))
		"war_wreck":
			# 반쯤 묻힌 전쟁 기계: 톱니, 갈비뼈 같은 골조, 꺼져 가는 눈.
			b.mound(1.2, 0.35, 9, _g(ASH.darkened(0.25)), _g(ASH))
			b.ball(Vector3(0, 0.7, 0), Vector3(0.7, 0.62, 0.6), _g(RUST.darkened(0.3)), _g(BRASS.darkened(0.15)), 8, 5)
			b.shaft(Vector3(0, 0.78, 0.5), Vector3(0, 0.8, 0.66), 0.2, 0.17, 8, _g(CHAR), _g(LAVA, 1.8))
			for side in [-1.0, 1.0]:
				b.limb([Vector3(side * 0.55, 0.7, 0), Vector3(side * 1.1, 1.05, 0.2), Vector3(side * 1.35, 0.35, 0.6)] as Array[Vector3], [0.14, 0.12, 0.07] as Array[float], 5, _g(RUST), _g(BRASS.darkened(0.3)))
			for i in 8:
				var turn := TAU * i / 8.0
				b.box(Vector3(cos(turn) * 0.5 - 0.7, 0.55 + sin(turn) * 0.5, -0.45), Vector3(0.16, 0.16, 0.14), _g(BRASS.darkened(0.25)), Basis(Vector3.BACK, turn))
			b.shaft(Vector3(-0.7, 0.55, -0.52), Vector3(-0.7, 0.55, -0.38), 0.46, 0.46, 10, _g(RUST), _g(RUST.lightened(0.1)))
		"fallen_column":
			var tilt := Vector3(0.95, 0.28, 0.35)
			b.shaft(-tilt + Vector3.UP * 0.4, tilt + Vector3.UP * 0.4, 0.42, 0.4, 9, _g(BRICK.darkened(0.3)), _g(BRICK.darkened(0.1)))
			b.box(-tilt * 1.25 + Vector3.UP * 0.35, Vector3(0.4, 0.95, 0.95), _g(BRICK.darkened(0.2)), Basis(Vector3.UP, -0.35))
		"broken_tablet":
			b.box(Vector3(0, 0.75, 0), Vector3(1.0, 1.4, 0.24), _g(BRICK.darkened(0.2)), Basis(Vector3.RIGHT, -0.12))
			b.box(Vector3(0.3, 1.5, -0.1), Vector3(0.5, 0.34, 0.24), _g(BRICK.darkened(0.12)), Basis(Vector3.BACK, 0.35))
			for i in 4:
				b.box(Vector3(-0.05 + 0.08 * (i % 2), 0.45 + i * 0.22, 0.14 - i * 0.02), Vector3(0.6 - 0.1 * (i % 3), 0.05, 0.05), _g(LAVA, 1.2), Basis(Vector3.RIGHT, -0.12))
		"sun_banner":
			b.shaft(Vector3(-0.95, 3.3, 0.55), Vector3(0.95, 3.3, 0.55), 0.05, 0.05, 5, _g(BRASS), _g(BRASS))
			for i in 6:
				var x := -0.75 + i * 0.3
				b.blade(Vector3(x, 3.28, 0.58), -b.rng.randf_range(1.2, 2.3), 0.16, Vector3(0.02, 0, 0.1), _g(Color(0.5, 0.14, 0.08)), _g(Color(0.85, 0.36, 0.12), 0.25), 0.06)
		"sun_seal":
			b.box(Vector3(0, 1.5, 0), Vector3(2.5, 3.0, 0.7), _g(BRICK.darkened(0.25)))
			b.shaft(Vector3(0, 1.6, 0.3), Vector3(0, 1.6, 0.46), 0.8, 0.74, 12, _g(BRASS.darkened(0.2)), _g(BRASS))
			for i in 5:
				b.box(Vector3(-0.9 + i * 0.45, 1.2 + 0.5 * (i % 3), 0.37), Vector3(0.06, 1.0, 0.05), _g(LAVA, 1.6), Basis(Vector3.BACK, 0.5 - i * 0.3))
		"ember_crown":
			for i in 9:
				var turn := TAU * i / 9.0
				var out := Vector3(sin(turn), 0, cos(turn))
				b.shaft(out * 0.44, out * (0.62 if i % 3 else 0.72) + Vector3.UP * (0.34 if i % 3 else 0.62), 0.09, 0.0, 4, _g(BRASS), _g(HOT, 1.8))
			b.shaft(Vector3(0, -0.05, 0), Vector3(0, 0.1, 0), 0.48, 0.48, 9, _g(BRASS.darkened(0.2)), _g(BRASS))
		"ember_shoulder":
			b.mound(0.26, 0.22, 7, _g(RUST), _g(BRASS), Vector3(0, 0.02, 0))
			for i in 3:
				b.shaft(Vector3(-0.12 + i * 0.12, 0.1, 0), Vector3(-0.22 + i * 0.22, 0.5 - absf(i - 1) * 0.14, -0.05), 0.07, 0.0, 4, _g(BRASS), _g(LAVA, 1.2))
		"sun_blade":
			b.shaft(Vector3(0, -0.32, 0), Vector3(0, 0.12, 0), 0.045, 0.05, 6, _g(CHAR), _g(CHAR))
			b.box(Vector3(0, 0.15, 0), Vector3(0.42, 0.09, 0.12), _g(BRASS))
			var previous := Vector3(0, 0.18, 0)
			for i in range(1, 6):
				var a := i / 5.0
				var next := Vector3(0, 0.18 + a * 1.2, 0.34 * a * a)
				b.shaft(previous, next, 0.1 * (1.15 - a * 0.7), 0.1 * (1.0 - a * 0.85), 4, _g(LAVA, 0.6 + a), _g(HOT, 0.8 + a * 1.2))
				previous = next
		_:
			return false
	return true
