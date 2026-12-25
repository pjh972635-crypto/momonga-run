class_name StoryProps
## 직업마다의 첫 무대에 놓이는 물건들.

const WOOD := Color(0.4, 0.29, 0.21)
const CHAR := Color(0.17, 0.14, 0.14)
const IRON := Color(0.36, 0.37, 0.41)
const STONE := Color(0.5, 0.5, 0.53)
const BRASS := Color(0.72, 0.54, 0.28)
const SPINES := [Color(0.55, 0.22, 0.2), Color(0.24, 0.35, 0.5), Color(0.55, 0.45, 0.22), Color(0.26, 0.4, 0.3)]


static func _g(color: Color, glow := 0.0) -> Color:
	return Color(color.r, color.g, color.b, glow)


static func draw(b: RegionProps.Brush, piece: String) -> bool:
	match piece:
		"bookcase", "bookcase_burnt":
			var burnt := piece == "bookcase_burnt"
			var wood := CHAR if burnt else WOOD
			b.box(Vector3(0, 1.35, -0.2), Vector3(2.4, 2.7, 0.08), _g(wood.darkened(0.2)))
			for x in [-1.2, 0.0, 1.2]:
				b.box(Vector3(x, 1.35, 0), Vector3(0.1, 2.7, 0.5), _g(wood))
			for row in 5:
				b.box(Vector3(0, 0.08 + row * 0.64, 0), Vector3(2.44, 0.08, 0.52), _g(wood.lightened(0.05)))
			for row in 4:
				for i in 12:
					if b.rng.randf() < (0.55 if burnt else 0.12):
						continue
					var tall := b.rng.randf_range(0.36, 0.54)
					var tone: Color = CHAR.lightened(0.05) if burnt and b.rng.randf() < 0.7 else SPINES[b.rng.randi() % 4]
					b.box(Vector3(-1.08 + i * 0.193 + (0.03 if i > 5 else 0.0), 0.12 + row * 0.64 + tall * 0.5, 0.03), Vector3(0.14, tall, 0.34), _g(tone), Basis(Vector3(0, 0, 1), b.rng.randf_range(-0.05, 0.05)))
			if burnt:
				for i in 5:
					b.crystal(Vector3(b.rng.randf_range(-1, 1), 0.02, b.rng.randf_range(0.2, 0.6)), Vector3.UP, 0.1, 0.07, _g(Color(0.8, 0.25, 0.08), 1.6), _g(Color(1.0, 0.5, 0.15), 2.2))
		"book_pile":
			for i in 9:
				b.box(Vector3(b.rng.randf_range(-0.5, 0.5), 0.07 + 0.11 * (i % 4), b.rng.randf_range(-0.4, 0.4)), Vector3(0.52, 0.11, 0.38), _g(SPINES[i % 4].darkened(b.rng.randf() * 0.4)), Basis(Vector3.UP, b.rng.randf() * TAU))
		"open_book":
			b.shaft(Vector3.ZERO, Vector3(0, 0.95, 0), 0.34, 0.2, 7, _g(STONE.darkened(0.2)), _g(STONE))
			for side in [-1.0, 1.0]:
				b.box(Vector3(side * 0.27, 1.05, 0), Vector3(0.54, 0.07, 0.72), _g(Color(0.95, 0.9, 0.78), 0.35), Basis.from_euler(Vector3(0.3, 0, side * 0.16)))
		"pyre":
			for i in 14:
				var turn := TAU * i / 14.0
				var out := Vector3(sin(turn), 0, cos(turn))
				b.shaft(out * 1.35 + Vector3.UP * 0.1, out * 0.25 + Vector3.UP * b.rng.randf_range(0.9, 1.3), 0.1, 0.08, 5, _g(WOOD.darkened(0.3)), _g(CHAR))
			b.shaft(Vector3.ZERO, Vector3(0, 3.3, 0), 0.17, 0.14, 7, _g(CHAR), _g(WOOD.darkened(0.2)))
			b.box(Vector3(0, 2.5, 0), Vector3(1.3, 0.14, 0.14), _g(CHAR))
			for i in 6:
				var turn := TAU * i / 6.0
				b.crystal(Vector3(sin(turn) * 0.8, 0.12, cos(turn) * 0.8), Vector3.UP, 0.16, 0.1, _g(Color(0.8, 0.22, 0.06), 1.4), _g(Color(1.0, 0.5, 0.15), 2.0))
			b.tube([Vector3(0.2, 1.7, 0.1), Vector3(0.5, 1.1, 0.4), Vector3(0.65, 0.5, 0.6)] as Array[Vector3], 0.035, 0.03, 4, _g(Color(0.7, 0.6, 0.42)), _g(Color(0.6, 0.5, 0.35)))
		"cell_bars":
			for x in [-1.5, 1.5]:
				b.box(Vector3(x, 1.5, 0), Vector3(0.24, 3.0, 0.3), _g(STONE.darkened(0.1)))
			b.box(Vector3(0, 2.95, 0), Vector3(3.24, 0.2, 0.3), _g(STONE.darkened(0.15)))
			for i in 9:
				b.shaft(Vector3(-1.2 + i * 0.3, 0, 0), Vector3(-1.2 + i * 0.3, 2.9, 0), 0.045, 0.045, 5, _g(IRON.darkened(0.2)), _g(IRON))
			for y in [0.9, 1.9]:
				b.box(Vector3(0, y, 0), Vector3(2.8, 0.09, 0.09), _g(IRON))
			b.box(Vector3(0.75, 1.25, 0.08), Vector3(0.28, 0.34, 0.14), _g(BRASS))
		"chain_post":
			b.shaft(Vector3.ZERO, Vector3(0, 0.3, 0), 0.7, 0.6, 8, _g(STONE.darkened(0.25)), _g(STONE.darkened(0.1)))
			b.shaft(Vector3(0, 0.3, 0), Vector3(0, 1.3, 0), 0.2, 0.16, 7, _g(IRON), _g(IRON.lightened(0.15)))
			for i in 16:
				var turn := i * 0.8
				b.box(Vector3(sin(turn) * 0.32, 0.4 + i * 0.045, cos(turn) * 0.32), Vector3(0.24, 0.07, 0.11), _g(IRON.lightened(0.1 * (i % 2))), Basis(Vector3.UP, turn))
			for i in 7:
				b.box(Vector3(0.5 + i * 0.26, 0.08, 0.1 * sin(i * 1.3)), Vector3(0.24, 0.07, 0.12), _g(IRON.lightened(0.1 * (i % 2))), Basis.from_euler(Vector3(0.6 * (i % 2), sin(i) * 0.4, 0)))
		"church_bell":
			for x in [-1.1, 1.1]:
				b.box(Vector3(x, 1.5, 0), Vector3(0.2, 3.0, 0.2), _g(WOOD))
				b.box(Vector3(x, 0.1, 0), Vector3(0.36, 0.2, 1.3), _g(WOOD.darkened(0.15)))
			b.box(Vector3(0, 3.0, 0), Vector3(2.7, 0.24, 0.26), _g(WOOD.lightened(0.08)))
			b.shaft(Vector3(0, 1.55, 0), Vector3(0, 1.95, 0), 0.82, 0.58, 12, _g(BRASS.darkened(0.2), 0.08), _g(BRASS, 0.1))
			b.shaft(Vector3(0, 1.95, 0), Vector3(0, 2.6, 0), 0.58, 0.4, 12, _g(BRASS, 0.1), _g(BRASS.lightened(0.15), 0.12))
			b.shaft(Vector3(0, 2.6, 0), Vector3(0, 2.78, 0), 0.4, 0.12, 12, _g(BRASS.lightened(0.15)), _g(BRASS.lightened(0.15)))
			b.shaft(Vector3(0, 1.3, 0), Vector3(0, 1.7, 0), 0.13, 0.08, 6, _g(IRON), _g(IRON))
			b.shaft(Vector3(0.95, 0.4, 0), Vector3(0.95, 2.9, 0), 0.03, 0.03, 4, _g(Color(0.7, 0.6, 0.42)), _g(Color(0.7, 0.6, 0.42)))
		"pew":
			b.box(Vector3(0, 0.5, 0), Vector3(2.6, 0.1, 0.5), _g(WOOD))
			b.box(Vector3(0, 0.95, -0.24), Vector3(2.6, 0.8, 0.08), _g(WOOD.lightened(0.06)))
			for x in [-1.25, 1.25]:
				b.box(Vector3(x, 0.6, -0.02), Vector3(0.1, 1.2, 0.56), _g(WOOD.darkened(0.15)))
		"ash_people":
			# 앉은 채 재로 굳은 관중.
			b.box(Vector3(0, 0.3, 0), Vector3(3.4, 0.6, 0.9), _g(STONE.darkened(0.3)))
			b.box(Vector3(0, 0.75, -0.75), Vector3(3.4, 1.5, 0.7), _g(STONE.darkened(0.36)))
			for i in 7:
				var spot := Vector3(-1.2 + i * 0.8, 0.6, 0.0) if i < 4 else Vector3(-0.8 + (i - 4) * 0.8, 1.5, -0.75)
				var tone := Color(0.46, 0.44, 0.44).darkened(b.rng.randf() * 0.2)
				b.ball(spot + Vector3(0, 0.34, 0), Vector3(0.25, 0.36, 0.21), _g(tone.darkened(0.2)), _g(tone), 7, 4)
				b.ball(spot + Vector3(0, 0.84, 0.05), Vector3(0.17, 0.19, 0.17), _g(tone), _g(tone.lightened(0.1)), 7, 4)
				if b.rng.randf() < 0.6:
					b.limb([spot + Vector3(0.2, 0.5, 0), spot + Vector3(0.36, 0.72, 0.16), spot + Vector3(0.26, 1.1, 0.2)] as Array[Vector3], [0.08, 0.07, 0.05] as Array[float], 5, _g(tone.darkened(0.1)), _g(tone))
		"broken_gate":
			for x in [-1.9, 1.9]:
				for row in 5:
					b.box(Vector3(x + b.rng.randf_range(-0.05, 0.05), 0.35 + row * 0.7, 0), Vector3(1.0, 0.68, 1.0), _g(STONE.darkened(b.rng.randf() * 0.18)))
			b.box(Vector3(-1.0, 1.3, 0.5), Vector3(0.22, 2.6, 1.3), _g(WOOD.darkened(0.1)), Basis.from_euler(Vector3(0, 0.5, 0.1)))
			b.box(Vector3(0.7, 0.14, 1.5), Vector3(1.4, 0.2, 2.6), _g(WOOD.darkened(0.2)), Basis(Vector3.UP, 0.4))
			for y in [0.8, 1.9]:
				b.box(Vector3(-1.0, y, 0.55), Vector3(0.28, 0.14, 1.34), _g(IRON), Basis.from_euler(Vector3(0, 0.5, 0.1)))
		"open_grave":
			b.box(Vector3(0, 0.05, 0), Vector3(1.3, 0.12, 2.3), _g(Color(0.07, 0.06, 0.07)))
			for side in [-1.0, 1.0]:
				b.mound(0.5, 0.42, 7, _g(Color(0.27, 0.23, 0.22)), _g(Color(0.36, 0.31, 0.29)), Vector3(side * 1.05, 0, side * 0.4))
			b.box(Vector3(0, 0.85, -1.35), Vector3(0.95, 1.6, 0.2), _g(STONE))
			b.box(Vector3(0.35, 0.16, 0.2), Vector3(0.12, 0.1, 1.2), _g(BRASS, 0.2), Basis(Vector3.UP, 0.35))
		"memento":
			# 살펴볼 것이 있음을 알리는 낮은 돌과 빛.
			b.shaft(Vector3.ZERO, Vector3(0, 0.3, 0), 0.62, 0.5, 8, _g(STONE.darkened(0.25)), _g(STONE))
			b.crystal(Vector3(0, 0.45, 0), Vector3.UP, 0.55, 0.13, _g(Color(0.9, 0.7, 0.35), 1.2), _g(Color(1.0, 0.86, 0.5), 2.0))
		"edge_snow":
			_stamp(b, "pine_snow", Vector3(-1.2, 0, -1.1), 0.95)
			_stamp(b, "pine_snow", Vector3(0.9, 0, -0.7), 0.8)
			_stamp(b, "pine", Vector3(0.1, 0, -2.6), 1.2)
			_stamp(b, "pine_snow", Vector3(1.9, 0, -2.2), 1.1)
			_stamp(b, "boulder_snow", Vector3(-0.2, 0, -0.2), 0.5)
		"edge_shore":
			_stamp(b, "boulder", Vector3(-1.2, 0, -0.5), 1.0)
			_stamp(b, "boulder", Vector3(1.0, 0, -0.9), 1.35)
			_stamp(b, "boulder_dark", Vector3(0.0, 0, -0.1), 0.6)
			_stamp(b, "tuft_dry", Vector3(-0.3, 0, 0.4), 1.2)
			_stamp(b, "bush", Vector3(2.0, 0, -0.2), 0.8)
		"edge_field":
			_stamp(b, "fence", Vector3(-0.1, 0, 0), 1.3)
			_stamp(b, "bush", Vector3(-1.3, 0, -0.9), 1.1)
			_stamp(b, "bush", Vector3(0.9, 0, -0.8), 0.9)
			_stamp(b, "oak", Vector3(0.6, 0, -2.4), 1.0)
		"edge_graves":
			_stamp(b, "fence", Vector3(0, 0, 0), 1.3)
			_stamp(b, "grave", Vector3(-1.2, 0, -1.0), 1.0)
			_stamp(b, "grave_cross", Vector3(0.6, 0, -1.2), 1.0)
			_stamp(b, "dead_tree", Vector3(1.8, 0, -2.0), 1.0)
		"edge_way":
			# 숲과 들에 난 길목. 돌기둥 둘이 마주 선다.
			for x in [-1.75, 1.75]:
				b.box(Vector3(x, 0.8, 0), Vector3(0.5, 1.6, 0.5), _g(STONE.darkened(0.12)))
				b.box(Vector3(x, 1.68, 0), Vector3(0.64, 0.18, 0.64), _g(STONE))
		"ground_snow", "ground_sand", "ground_soil", "ground_grave":
			var tone: Color = {"ground_snow": Color(0.72, 0.76, 0.82), "ground_sand": Color(0.58, 0.55, 0.47), "ground_soil": Color(0.36, 0.4, 0.29), "ground_grave": Color(0.36, 0.35, 0.39)}[piece]
			# 안쪽 점만 흔들어 이웃 칸과 빈틈없이 맞물린다.
			var spots := []
			for z in 5:
				for x in 5:
					var inner: bool = x > 0 and x < 4 and z > 0 and z < 4
					spots.append(Vector3(-2.0 + x + (b.rng.randf_range(-0.25, 0.25) if inner else 0.0), b.rng.randf_range(0.0, 0.09) if inner else 0.0, -2.0 + z + (b.rng.randf_range(-0.25, 0.25) if inner else 0.0)))
			for z in 4:
				for x in 4:
					var i := z * 5 + x
					var a := _g(tone.darkened(b.rng.randf() * 0.07))
					b.tri(spots[i], spots[i + 1], spots[i + 6], a, a, a)
					b.tri(spots[i], spots[i + 6], spots[i + 5], a, a, a)
		_:
			return false
	return true


## 세계의 조각을 옮기고 줄여 한 덩어리에 넣는다.
static func _stamp(b: RegionProps.Brush, piece: String, at: Vector3, size: float) -> void:
	b.origin = at
	b.size = size
	WorldProps.draw(b, piece)
	b.origin = Vector3.ZERO
	b.size = 1.0
