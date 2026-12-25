class_name BodyProps
## 직접 만든 몬스터 몸의 조각. 이름은 b_종류_부위.
## 다리와 팔 조각은 원점에서 +Z로 뻗는다.

const CHITIN := Color(0.24, 0.17, 0.16)
const SHELL := Color(0.45, 0.32, 0.26)
const LAVA := Color(1.0, 0.42, 0.1)
const HOT := Color(1.0, 0.74, 0.3)
const BRASS := Color(0.74, 0.52, 0.27)
const IRON := Color(0.27, 0.25, 0.27)
const RUST := Color(0.5, 0.28, 0.17)
const SAND := Color(0.6, 0.48, 0.38)
const FLESH := Color(0.62, 0.27, 0.33)
const PALE := Color(0.88, 0.76, 0.66)
const MOSS := Color(0.24, 0.42, 0.18)
const LEAF := Color(0.4, 0.68, 0.26)
const BARK := Color(0.28, 0.2, 0.17)
const SPORE := Color(0.72, 1.0, 0.32)
const PETAL := Color(0.92, 0.3, 0.56)
const STONE := Color(0.13, 0.14, 0.22)
const GOLD := Color(0.95, 0.76, 0.42)
const STAR := Color(1.0, 0.88, 0.6)
const DEEP := Color(0.35, 0.55, 1.0)
const ROSE := Color(0.85, 0.42, 1.0)


static func _g(color: Color, glow := 0.0) -> Color:
	return Color(color.r, color.g, color.b, glow)


static func _leg(b: RegionProps.Brush, length: float, r0: float, r1: float, low: Color, high: Color) -> void:
	b.ball(Vector3.ZERO, Vector3.ONE * r0 * 1.15, low, low, 6, 4)
	b.shaft(Vector3.ZERO, Vector3(0, 0, length), r0, r1, 6, low, high)


static func draw(b: RegionProps.Brush, piece: String) -> bool:
	if not piece.begins_with("b_"):
		return false
	match piece.trim_prefix("b_"):
		# --- 전갈 ---
		"scorp_body":
			b.ball(Vector3(0, 0, 0.1), Vector3(0.52, 0.27, 0.62), _g(CHITIN), _g(SHELL), 9, 5)
			for i in 4:
				b.ball(Vector3(0, 0.05, -0.3 - i * 0.2), Vector3(0.44 - i * 0.06, 0.24 - i * 0.02, 0.18), _g(CHITIN), _g(SHELL.darkened(0.1 * (i % 2))), 8, 4)
			b.box(Vector3(0, 0.22, 0.1), Vector3(0.1, 0.05, 0.8), _g(LAVA, 1.6))
			for x in [-0.14, 0.14]:
				b.ball(Vector3(x, 0.13, 0.62), Vector3.ONE * 0.07, _g(LAVA, 2.6), _g(HOT, 3.2), 6, 4)
		"scorp_tail":
			b.ball(Vector3(0, 0, -0.17), Vector3(0.17, 0.16, 0.22), _g(CHITIN), _g(SHELL), 7, 4)
			b.shaft(Vector3(0, 0.1, -0.12), Vector3(0, 0.32, -0.2), 0.05, 0.0, 4, _g(SHELL), _g(LAVA, 0.8))
		"scorp_sting":
			b.ball(Vector3(0, 0, -0.12), Vector3(0.2, 0.2, 0.24), _g(CHITIN), _g(LAVA, 1.4), 7, 5)
			b.shaft(Vector3(0, -0.05, -0.28), Vector3(0, -0.42, -0.45), 0.1, 0.0, 5, _g(SHELL), _g(HOT, 2.4))
		"scorp_claw":
			_leg(b, 0.45, 0.1, 0.09, _g(CHITIN), _g(SHELL))
			b.ball(Vector3(0, 0, 0.68), Vector3(0.24, 0.16, 0.3), _g(CHITIN), _g(SHELL), 8, 5)
			b.shaft(Vector3(0.13, 0, 0.85), Vector3(0.05, 0, 1.3), 0.11, 0.0, 5, _g(SHELL), _g(PALE))
			b.shaft(Vector3(-0.14, 0, 0.85), Vector3(-0.07, 0, 1.24), 0.09, 0.0, 5, _g(SHELL), _g(PALE))
		"bug_upper": _leg(b, 0.55, 0.075, 0.055, _g(CHITIN), _g(SHELL))
		"bug_lower": _leg(b, 0.72, 0.055, 0.0, _g(SHELL), _g(CHITIN))
		# --- 불씨 벌레 ---
		"beetle_body":
			b.ball(Vector3(0, 0, -0.06), Vector3(0.46, 0.4, 0.55), _g(CHITIN), _g(CHITIN.lightened(0.12)), 9, 6)
			b.ball(Vector3(0, -0.04, 0.5), Vector3(0.22, 0.18, 0.18), _g(CHITIN), _g(SHELL), 7, 4)
			for i in 6:
				var side := -1.0 if i % 2 else 1.0
				b.box(Vector3(side * (0.18 + 0.08 * (i / 2 % 2)), 0.26, -0.3 + 0.24 * (i / 2)), Vector3(0.08, 0.2, 0.2), _g(LAVA, 2.8), Basis(Vector3.BACK, -side * 0.6))
			b.box(Vector3(0, 0.36, -0.06), Vector3(0.06, 0.08, 0.86), _g(HOT, 3.0))
			for x in [-0.1, 0.1]:
				b.shaft(Vector3(x, 0.05, 0.62), Vector3(x * 2.4, 0.2, 0.95), 0.03, 0.0, 4, _g(SHELL), _g(HOT, 1.2))
		# --- 전쟁 기계 병사 ---
		"auto_chest":
			b.ball(Vector3(0, 0.25, 0), Vector3(0.52, 0.5, 0.42), _g(IRON), _g(BRASS.darkened(0.1)), 8, 5)
			b.shaft(Vector3(0, 0.26, 0.34), Vector3(0, 0.26, 0.48), 0.2, 0.15, 8, _g(BRASS), _g(LAVA, 2.6))
			for x in [-0.28, 0.28]:
				b.shaft(Vector3(x, 0.5, -0.32), Vector3(x * 1.1, 0.98, -0.4), 0.09, 0.11, 6, _g(IRON), _g(RUST))
			b.box(Vector3(0, -0.15, 0), Vector3(0.5, 0.2, 0.4), _g(IRON.darkened(0.2)))
		"auto_head":
			b.shaft(Vector3(0, 0, 0), Vector3(0, 0.3, 0.02), 0.2, 0.26, 8, _g(BRASS.darkened(0.2)), _g(BRASS))
			b.shaft(Vector3(0, 0.3, 0.02), Vector3(0, 0.46, 0), 0.26, 0.08, 8, _g(BRASS), _g(BRASS.lightened(0.1)))
			b.box(Vector3(0, 0.17, 0.22), Vector3(0.34, 0.09, 0.08), _g(LAVA, 3.0))
		"auto_arm":
			_leg(b, 0.42, 0.13, 0.11, _g(IRON), _g(BRASS.darkened(0.2)))
			b.shaft(Vector3(0, 0, 0.42), Vector3(0, 0, 0.8), 0.15, 0.17, 7, _g(RUST), _g(BRASS))
		"auto_hammer":
			b.shaft(Vector3(0, 0, 0.74), Vector3(0, 0, 0.98), 0.12, 0.12, 6, _g(IRON), _g(IRON))
			b.box(Vector3(0, 0, 1.14), Vector3(0.62, 0.46, 0.4), _g(BRASS.darkened(0.15)))
			b.box(Vector3(0, 0, 1.35), Vector3(0.5, 0.36, 0.08), _g(LAVA, 1.8))
		"auto_shield":
			b.box(Vector3(0, 0.05, 0.86), Vector3(1.05, 1.5, 0.12), _g(IRON.lightened(0.05)))
			b.box(Vector3(0, 0.05, 0.94), Vector3(0.82, 1.22, 0.06), _g(BRASS.darkened(0.2)))
			b.shaft(Vector3(0, 0.1, 0.94), Vector3(0, 0.1, 1.06), 0.28, 0.2, 8, _g(BRASS), _g(LAVA, 1.4))
			for i in 8:
				var turn := TAU * i / 8.0
				b.box(Vector3(cos(turn) * 0.36, 0.1 + sin(turn) * 0.36, 0.99), Vector3(0.05, 0.16, 0.04), _g(BRASS), Basis(Vector3.BACK, turn - PI * 0.5))
		"auto_leg":
			b.shaft(Vector3.ZERO, Vector3(0, -0.36, 0.04), 0.14, 0.11, 6, _g(IRON), _g(BRASS.darkened(0.2)))
			b.shaft(Vector3(0, -0.36, 0.04), Vector3(0, -0.72, -0.02), 0.13, 0.16, 6, _g(BRASS.darkened(0.2)), _g(RUST))
			b.box(Vector3(0, -0.76, 0.08), Vector3(0.28, 0.12, 0.46), _g(IRON))
		# --- 포격 보행기 ---
		"walker_body":
			b.shaft(Vector3(0, -0.22, 0), Vector3(0, 0.1, 0), 0.52, 0.72, 8, _g(IRON), _g(BRASS.darkened(0.25)))
			b.shaft(Vector3(0, 0.1, 0), Vector3(0, 0.34, 0), 0.72, 0.42, 8, _g(BRASS.darkened(0.25)), _g(BRASS.darkened(0.05)))
			for i in 8:
				var turn := TAU * i / 8.0
				b.ball(Vector3(sin(turn) * 0.62, 0.12, cos(turn) * 0.62), Vector3.ONE * 0.07, _g(BRASS), _g(BRASS), 5, 3)
			b.box(Vector3(0, 0.02, 0.62), Vector3(0.34, 0.12, 0.16), _g(LAVA, 2.8))
		"walker_barrel":
			b.ball(Vector3.ZERO, Vector3.ONE * 0.32, _g(IRON), _g(RUST), 8, 5)
			b.shaft(Vector3.ZERO, Vector3(0, 0, 1.0), 0.24, 0.27, 9, _g(IRON), _g(BRASS))
			b.shaft(Vector3(0, 0, 1.0), Vector3(0, 0, 1.1), 0.34, 0.34, 9, _g(BRASS), _g(BRASS))
			b.shaft(Vector3(0, 0, 1.08), Vector3(0, 0, 1.14), 0.2, 0.2, 8, _g(LAVA, 2.4), _g(HOT, 3.0))
		"mech_upper": _leg(b, 0.7, 0.13, 0.1, _g(IRON), _g(BRASS.darkened(0.2)))
		"mech_lower":
			_leg(b, 0.95, 0.12, 0.05, _g(BRASS.darkened(0.2)), _g(IRON))
			b.shaft(Vector3(0, -0.06, 0.3), Vector3(0, -0.06, 0.62), 0.05, 0.05, 5, _g(LAVA, 1.2), _g(LAVA, 1.2))
		# --- 모래 벌레 ---
		"worm_ring":
			b.shaft(Vector3(0, -0.3, 0), Vector3(0, 0.02, 0), 0.62, 0.72, 11, _g(SAND.darkened(0.35)), _g(SAND))
			b.shaft(Vector3(0, 0.02, 0), Vector3(0, 0.32, 0), 0.72, 0.6, 11, _g(SAND), _g(SAND.darkened(0.3)))
			for i in 7:
				var turn := TAU * i / 7.0
				var out := Vector3(sin(turn), 0, cos(turn))
				b.shaft(out * 0.62 + Vector3.UP * 0.04, out * 0.98 + Vector3.UP * 0.3, 0.12, 0.0, 4, _g(SHELL), _g(PALE.darkened(0.1)))
		"worm_head":
			b.shaft(Vector3(0, -0.3, 0), Vector3(0, 0.45, 0), 0.6, 0.86, 11, _g(SAND.darkened(0.3)), _g(SHELL))
			b.shaft(Vector3(0, 0.42, 0), Vector3(0, 0.2, 0), 0.78, 0.3, 11, _g(FLESH.darkened(0.2)), _g(LAVA, 1.6))
			for i in 11:
				var turn := TAU * i / 11.0
				var out := Vector3(sin(turn), 0, cos(turn))
				b.shaft(out * 0.74 + Vector3.UP * 0.4, out * 0.42 + Vector3.UP * 0.86, 0.1, 0.0, 4, _g(PALE.darkened(0.2)), _g(PALE))
		"worm_jaw":
			b.limb([Vector3(0, 0, 0), Vector3(0, 0.45, 0.22), Vector3(0, 0.95, 0.02)] as Array[Vector3], [0.26, 0.2, 0.0] as Array[float], 5, _g(SHELL), _g(PALE))
			b.limb([Vector3(0, 0.1, -0.06), Vector3(0, 0.5, 0.1), Vector3(0, 0.8, 0.0)] as Array[Vector3], [0.14, 0.1, 0.0] as Array[float], 4, _g(FLESH), _g(LAVA, 1.0))
		# --- 태양의 폭군 ---
		"sun_torso":
			b.shaft(Vector3(0, -0.5, 0), Vector3(0, 0.15, 0), 0.32, 0.72, 10, _g(IRON), _g(BRASS.darkened(0.3)))
			b.shaft(Vector3(0, 0.15, 0), Vector3(0, 0.75, 0), 0.72, 0.82, 10, _g(BRASS.darkened(0.3)), _g(BRASS))
			b.shaft(Vector3(0, 0.75, 0), Vector3(0, 1.0, 0), 0.82, 0.4, 10, _g(BRASS), _g(IRON))
			for i in 5:
				var turn := -0.9 + i * 0.45
				b.box(Vector3(sin(turn) * 0.76, 0.42, cos(turn) * 0.76), Vector3(0.1, 0.62, 0.12), _g(IRON.darkened(0.2)), Basis(Vector3.UP, turn))
		"sun_core":
			b.ball(Vector3.ZERO, Vector3.ONE * 0.42, _g(LAVA, 3.4), _g(HOT, 4.6), 10, 7)
		"sun_skirt":
			for i in 9:
				var turn := Basis(Vector3.UP, TAU * i / 9.0)
				b.tri(turn * Vector3(-0.3, 0, 0.6), turn * Vector3(0.3, 0, 0.6), turn * Vector3(0, -1.15, 0.95), _g(BRASS.darkened(0.2)), _g(RUST), _g(LAVA, 0.9))
				b.tri(turn * Vector3(0.3, 0, 0.6), turn * Vector3(-0.3, 0, 0.6), turn * Vector3(0, -1.15, 0.95), _g(IRON), _g(IRON), _g(LAVA, 0.6))
		"sun_halo":
			for i in 24:
				var a0 := TAU * i / 24.0
				var a1 := TAU * (i + 1) / 24.0
				b.shaft(Vector3(cos(a0), sin(a0), 0) * 1.35, Vector3(cos(a1), sin(a1), 0) * 1.35, 0.09, 0.09, 4, _g(BRASS), _g(BRASS))
			for i in 12:
				var turn := TAU * i / 12.0
				var out := Vector3(cos(turn), sin(turn), 0)
				b.shaft(out * 1.42, out * (2.15 if i % 2 == 0 else 1.8), 0.14, 0.0, 4, _g(BRASS), _g(HOT, 2.0))
		"sun_head":
			b.ball(Vector3(0, 0.25, 0), Vector3(0.34, 0.42, 0.34), _g(BRASS.darkened(0.25)), _g(BRASS.lightened(0.05)), 9, 6)
			for x in [-0.14, 0.14]:
				b.box(Vector3(x, 0.3, 0.3), Vector3(0.16, 0.07, 0.08), _g(HOT, 4.0), Basis(Vector3.BACK, -x * 2.0))
			b.box(Vector3(0, 0.12, 0.31), Vector3(0.05, 0.3, 0.08), _g(IRON))
			for i in 5:
				var x := -0.3 + i * 0.15
				b.shaft(Vector3(x, 0.52 - absf(x) * 0.5, 0), Vector3(x * 1.7, 1.05 - absf(x) * 0.9, -0.05), 0.07, 0.0, 4, _g(BRASS), _g(HOT, 1.4))
		"sun_arm":
			b.ball(Vector3.ZERO, Vector3.ONE * 0.34, _g(BRASS.darkened(0.2)), _g(BRASS), 8, 5)
			b.shaft(Vector3(0, 0, 0.1), Vector3(0, 0, 0.95), 0.2, 0.18, 7, _g(IRON), _g(RUST))
			b.box(Vector3(0.2, 0, 0.5), Vector3(0.06, 0.1, 0.6), _g(LAVA, 1.8))
		"sun_fist":
			b.shaft(Vector3.ZERO, Vector3(0, 0, 0.75), 0.26, 0.46, 8, _g(RUST), _g(BRASS))
			b.box(Vector3(0, 0, 1.0), Vector3(0.86, 0.6, 0.6), _g(BRASS.darkened(0.12)))
			for i in 4:
				b.box(Vector3(-0.32 + i * 0.21, -0.02, 1.4), Vector3(0.18, 0.44, 0.34), _g(IRON.lightened(0.04)))
			b.box(Vector3(0, 0.32, 1.0), Vector3(0.6, 0.08, 0.4), _g(LAVA, 2.2))
		# --- 버섯 ---
		"shroom_body":
			b.limb([Vector3(0, -0.45, 0), Vector3(0, -0.1, 0.03), Vector3(0, 0.35, 0)] as Array[Vector3], [0.42, 0.46, 0.34] as Array[float], 9, _g(PALE.darkened(0.4)), _g(PALE.darkened(0.1)))
			for x in [-0.16, 0.16]:
				b.ball(Vector3(x, 0.08, 0.4), Vector3(0.07, 0.1, 0.05), _g(SPORE, 3.0), _g(SPORE, 3.4), 6, 4)
			b.box(Vector3(0, -0.14, 0.42), Vector3(0.22, 0.05, 0.06), _g(BARK.darkened(0.4)))
		"shroom_cap":
			b.shaft(Vector3(0, -0.06, 0), Vector3(0, 0.1, 0), 0.5, 0.95, 11, _g(SPORE.darkened(0.35), 0.9), _g(Color(0.5, 0.18, 0.34)))
			b.shaft(Vector3(0, 0.1, 0), Vector3(0, 0.46, 0), 0.95, 0.58, 11, _g(Color(0.5, 0.18, 0.34)), _g(Color(0.7, 0.26, 0.42)))
			b.shaft(Vector3(0, 0.46, 0), Vector3(0, 0.64, 0), 0.58, 0.0, 11, _g(Color(0.7, 0.26, 0.42)), _g(Color(0.82, 0.38, 0.5)))
			for i in 8:
				var turn := TAU * i / 8.0 + 0.3 * (i % 3)
				var away := 0.42 if i % 2 else 0.72
				b.ball(Vector3(sin(turn) * away, 0.52 - away * 0.3, cos(turn) * away), Vector3.ONE * (0.12 if i % 2 else 0.09), _g(PALE, 0.3), _g(SPORE, 1.4), 6, 4)
		"shroom_foot":
			b.ball(Vector3(0, -0.06, 0.06), Vector3(0.19, 0.15, 0.27), _g(PALE.darkened(0.5)), _g(PALE.darkened(0.3)), 7, 4)
		"shroom_arm":
			b.limb([Vector3.ZERO, Vector3(0, -0.12, 0.3), Vector3(0, 0.02, 0.58)] as Array[Vector3], [0.11, 0.1, 0.14] as Array[float], 6, _g(PALE.darkened(0.35)), _g(PALE.darkened(0.1)))
		# --- 덩굴 ---
		"vine_base":
			b.mound(0.95, 0.4, 9, _g(BARK.darkened(0.3)), _g(MOSS.darkened(0.2)))
			for i in 7:
				var turn := TAU * i / 7.0
				b.blade(Vector3(sin(turn) * 0.3, 0.1, cos(turn) * 0.3), 0.45, 0.2, Vector3(sin(turn), 0, cos(turn)) * 0.95, _g(MOSS.darkened(0.2)), _g(LEAF, 0.15), 0.06)
		"vine_link":
			b.shaft(Vector3.ZERO, Vector3(0, 0.5, 0), 0.15, 0.13, 6, _g(MOSS.darkened(0.25)), _g(MOSS))
			b.ball(Vector3(0, 0.5, 0), Vector3.ONE * 0.15, _g(MOSS), _g(MOSS.lightened(0.05)), 6, 4)
			b.shaft(Vector3(0.1, 0.25, 0), Vector3(0.34, 0.38, 0), 0.05, 0.0, 4, _g(BARK), _g(PALE))
			b.shaft(Vector3(-0.1, 0.1, 0.05), Vector3(-0.32, 0.22, 0.1), 0.05, 0.0, 4, _g(BARK), _g(PALE))
		"maw_half":
			# 위턱. 아래턱은 뒤집어 쓴다.
			b.ball(Vector3(0, 0.12, 0.34), Vector3(0.42, 0.26, 0.56), _g(PETAL.darkened(0.35)), _g(LEAF.darkened(0.15)), 9, 5)
			for i in 7:
				var turn := lerpf(-1.25, 1.25, i / 6.0)
				b.shaft(Vector3(sin(turn) * 0.38, 0.02, 0.34 + cos(turn) * 0.5), Vector3(sin(turn) * 0.38, -0.2, 0.36 + cos(turn) * 0.52), 0.05, 0.0, 4, _g(PALE), _g(PALE.lightened(0.1)))
			for x in [-0.2, 0.0, 0.2]:
				b.ball(Vector3(x, 0.34, 0.3), Vector3.ONE * 0.08, _g(SPORE, 1.2), _g(SPORE, 2.0), 6, 4)
		# --- 사마귀 ---
		"mantis_body":
			b.ball(Vector3(0, 0, -0.45), Vector3(0.24, 0.24, 0.62), _g(MOSS.darkened(0.2)), _g(LEAF.darkened(0.1)), 8, 6)
			b.limb([Vector3(0, 0.02, 0), Vector3(0, 0.35, 0.22), Vector3(0, 0.78, 0.36)] as Array[Vector3], [0.2, 0.15, 0.13] as Array[float], 7, _g(MOSS), _g(LEAF))
			for side in [-1.0, 1.0]:
				b.blade(Vector3(side * 0.12, 0.12, -0.05), 0.12, 0.17, Vector3(side * 0.18, 0, -1.25), _g(PETAL.darkened(0.2), 0.3), _g(PETAL, 0.9), 0.03)
		"mantis_head":
			b.ball(Vector3(0, 0.08, 0.08), Vector3(0.24, 0.15, 0.16), _g(MOSS), _g(LEAF), 7, 4)
			for side in [-1.0, 1.0]:
				b.ball(Vector3(side * 0.2, 0.14, 0.12), Vector3(0.1, 0.12, 0.1), _g(PETAL, 2.0), _g(PETAL, 3.0), 6, 4)
				b.shaft(Vector3(side * 0.07, 0.2, 0.1), Vector3(side * 0.3, 0.62, 0.35), 0.02, 0.0, 4, _g(MOSS), _g(LEAF))
		"mantis_arm":
			_leg(b, 0.5, 0.075, 0.06, _g(MOSS), _g(LEAF))
		"mantis_scythe":
			var previous := Vector3.ZERO
			for i in range(1, 6):
				var a := i / 5.0
				var next := Vector3(0, -0.32 * a * a, 1.05 * a)
				b.shaft(previous, next, 0.1 * (1.0 - a * 0.7), 0.1 * (1.0 - a), 4, _g(LEAF), _g(PALE, 0.3))
				b.shaft(next, next + Vector3(0, -0.16, 0.03), 0.03, 0.0, 4, _g(PALE), _g(PALE))
				previous = next
		"leaf_upper": _leg(b, 0.62, 0.06, 0.045, _g(MOSS), _g(LEAF))
		"leaf_lower": _leg(b, 0.95, 0.045, 0.0, _g(LEAF), _g(MOSS))
		# --- 담즙충 ---
		"slug_head":
			b.ball(Vector3(0, 0, 0.05), Vector3(0.36, 0.32, 0.42), _g(FLESH.darkened(0.35)), _g(PALE.darkened(0.2)), 9, 5)
			b.shaft(Vector3(0, -0.04, 0.38), Vector3(0, -0.04, 0.6), 0.2, 0.24, 8, _g(FLESH), _g(SPORE, 1.6))
			for side in [-1.0, 1.0]:
				b.limb([Vector3(side * 0.16, 0.2, 0.15), Vector3(side * 0.26, 0.52, 0.28)] as Array[Vector3], [0.05, 0.04] as Array[float], 5, _g(FLESH), _g(FLESH))
				b.ball(Vector3(side * 0.26, 0.56, 0.28), Vector3.ONE * 0.09, _g(SPORE, 2.4), _g(SPORE, 3.0), 6, 4)
		"slug_ring":
			b.ball(Vector3.ZERO, Vector3(0.44, 0.4, 0.36), _g(FLESH.darkened(0.45)), _g(FLESH.lightened(0.05)), 9, 5)
			b.ball(Vector3(0, 0.26, -0.02), Vector3(0.24, 0.24, 0.22), _g(SPORE.darkened(0.2), 0.7), _g(SPORE, 1.3), 7, 4)
		# --- 기생 유충 ---
		"larva_body":
			b.ball(Vector3(0, 0, -0.1), Vector3(0.22, 0.18, 0.38), _g(FLESH.darkened(0.3)), _g(PALE.darkened(0.1)), 7, 5)
			b.ball(Vector3(0, 0.03, 0.25), Vector3(0.18, 0.15, 0.18), _g(FLESH), _g(FLESH.lightened(0.15)), 7, 4)
			for side in [-1.0, 1.0]:
				b.shaft(Vector3(side * 0.1, 0, 0.36), Vector3(side * 0.03, -0.05, 0.62), 0.04, 0.0, 4, _g(PALE), _g(PALE))
				b.ball(Vector3(side * 0.09, 0.12, 0.34), Vector3.ONE * 0.045, _g(SPORE, 2.6), _g(SPORE, 3.2), 5, 4)
		"worm_upper": _leg(b, 0.55, 0.06, 0.045, _g(FLESH.darkened(0.3)), _g(FLESH))
		"worm_lower": _leg(b, 0.75, 0.045, 0.0, _g(FLESH), _g(PALE))
		# --- 알주머니 운반체 ---
		"brood_body":
			b.ball(Vector3(0, 0, 0.35), Vector3(0.46, 0.34, 0.5), _g(FLESH.darkened(0.45)), _g(FLESH.darkened(0.1)), 9, 5)
			for i in 6:
				var turn := lerpf(-1.0, 1.0, i / 5.0)
				b.ball(Vector3(sin(turn) * 0.32, 0.14, 0.35 + cos(turn) * 0.46), Vector3.ONE * (0.09 if i in [2, 3] else 0.06), _g(SPORE, 2.8), _g(SPORE, 3.4), 6, 4)
			for side in [-1.0, 1.0]:
				b.limb([Vector3(side * 0.2, -0.05, 0.75), Vector3(side * 0.32, -0.1, 1.05), Vector3(side * 0.08, -0.22, 1.3)] as Array[Vector3], [0.11, 0.09, 0.0] as Array[float], 5, _g(FLESH.darkened(0.3)), _g(PALE))
		"brood_sac":
			b.ball(Vector3(0, 0.25, -0.75), Vector3(0.82, 0.76, 0.95), _g(FLESH.darkened(0.45)), _g(PALE.darkened(0.15), 0.1), 10, 7)
			for i in 11:
				var turn := TAU * i / 5.0 + i * 0.5
				var high := 0.15 + 0.08 * i
				var wide := sqrt(maxf(1.0 - pow((high - 0.25) / 0.8, 2.0), 0.0))
				b.ball(Vector3(sin(turn) * 0.74 * wide, high, -0.75 + cos(turn) * 0.85 * wide), Vector3.ONE * 0.17, _g(SPORE, 0.9), _g(SPORE, 1.7), 6, 4)
		"brood_upper": _leg(b, 1.0, 0.13, 0.1, _g(FLESH.darkened(0.45)), _g(FLESH.darkened(0.15)))
		"brood_lower": _leg(b, 1.5, 0.1, 0.0, _g(FLESH.darkened(0.15)), _g(BARK))
		# --- 만개한 어머니 ---
		"bloom_stalk":
			b.limb([Vector3(0, 0, 0), Vector3(0.12, 0.9, -0.1), Vector3(0, 1.8, 0)] as Array[Vector3], [0.72, 0.48, 0.42] as Array[float], 9, _g(BARK.darkened(0.2)), _g(MOSS))
			for i in 6:
				var turn := TAU * i / 6.0
				var out := Vector3(sin(turn), 0, cos(turn))
				b.limb([out * 0.3 + Vector3.UP * 0.7, out * 1.0 + Vector3.UP * 0.5, out * 1.9] as Array[Vector3], [0.24, 0.2, 0.04] as Array[float], 6, _g(BARK), _g(BARK.darkened(0.2)))
		"bloom_petal":
			# 안쪽이 빛나는 두꺼운 꽃잎. +Z로 뻗는다.
			var rows := [[0.0, 0.16], [0.45, 0.42], [1.0, 0.5], [1.5, 0.3], [1.85, 0.0]]
			for i in rows.size() - 1:
				var z0: float = rows[i][0]
				var z1: float = rows[i + 1][0]
				var w0: float = rows[i][1]
				var w1: float = rows[i + 1][1]
				var y0 := 0.32 * sin(z0 * 1.1)
				var y1 := 0.32 * sin(z1 * 1.1)
				for side in [-1.0, 1.0]:
					b.tri(Vector3(0, y0, z0), Vector3(side * w0, y0 + 0.14, z0), Vector3(side * w1, y1 + 0.14, z1), _g(PETAL, 0.7), _g(PETAL.darkened(0.25), 0.15), _g(PETAL.darkened(0.2), 0.15))
					b.tri(Vector3(0, y0, z0), Vector3(side * w1, y1 + 0.14, z1), Vector3(0, y1, z1), _g(PETAL, 0.7), _g(PETAL.darkened(0.2), 0.15), _g(PETAL.lightened(0.15), 0.8))
		"bloom_heart":
			b.ball(Vector3(0, 0.3, 0), Vector3(0.62, 0.62, 0.62), _g(PETAL.darkened(0.4)), _g(SPORE, 1.2), 10, 6)
			b.ball(Vector3(0, 0.42, 0.34), Vector3(0.34, 0.4, 0.34), _g(PALE.darkened(0.1)), _g(PALE.lightened(0.05)), 8, 6)
			for x in [-0.13, 0.13]:
				b.ball(Vector3(x, 0.48, 0.63), Vector3(0.07, 0.05, 0.05), _g(SPORE, 3.4), _g(SPORE, 4.0), 6, 4)
			b.box(Vector3(0, 0.26, 0.64), Vector3(0.16, 0.05, 0.05), _g(FLESH.darkened(0.5)))
			for i in 9:
				var turn := lerpf(-2.0, 2.0, i / 8.0)
				b.limb([Vector3(sin(turn) * 0.4, 0.75, -cos(turn) * 0.3), Vector3(sin(turn) * 0.75, 1.2, -cos(turn) * 0.4), Vector3(sin(turn) * 0.95, 1.5, -cos(turn) * 0.2)] as Array[Vector3], [0.05, 0.04, 0.03] as Array[float], 4, _g(LEAF), _g(PETAL))
				b.ball(Vector3(sin(turn) * 0.95, 1.52, -cos(turn) * 0.2), Vector3.ONE * 0.1, _g(SPORE, 2.2), _g(SPORE, 3.0), 6, 4)
		"bloom_vine":
			b.shaft(Vector3.ZERO, Vector3(0, 0, 0.72), 0.17, 0.14, 6, _g(MOSS.darkened(0.2)), _g(MOSS))
			b.ball(Vector3(0, 0, 0.72), Vector3.ONE * 0.16, _g(MOSS), _g(LEAF.darkened(0.1)), 6, 4)
			for i in 3:
				var out := Vector3(cos(i * 2.1), sin(i * 2.1), 0)
				b.shaft(out * 0.12 + Vector3(0, 0, 0.2 + i * 0.18), out * 0.42 + Vector3(0, 0, 0.3 + i * 0.18), 0.05, 0.0, 4, _g(BARK), _g(PALE))
		"bloom_tip":
			b.ball(Vector3(0, 0, 0.3), Vector3(0.24, 0.2, 0.42), _g(MOSS), _g(PETAL, 0.5), 8, 5)
			b.shaft(Vector3(0, 0, 0.6), Vector3(0, -0.05, 1.15), 0.14, 0.0, 5, _g(PALE), _g(PALE.lightened(0.1), 0.3))
		# --- 기생왕 ---
		"para_torso":
			b.limb([Vector3(0, -0.2, 0), Vector3(0, 0.35, 0.1), Vector3(0, 0.95, 0.0)] as Array[Vector3], [0.34, 0.5, 0.42] as Array[float], 9, _g(FLESH.darkened(0.45)), _g(FLESH))
			for i in 5:
				var y := 0.0 + i * 0.2
				for side in [-1.0, 1.0]:
					b.limb([Vector3(side * 0.12, y, 0.42), Vector3(side * 0.42, y + 0.06, 0.34), Vector3(side * 0.54, y + 0.02, -0.02)] as Array[Vector3], [0.05, 0.055, 0.03] as Array[float], 4, _g(PALE), _g(PALE.darkened(0.2)))
			b.ball(Vector3(0, 0.45, 0.36), Vector3(0.22, 0.28, 0.16), _g(SPORE, 2.2), _g(SPORE, 3.0), 8, 5)
		"para_ring":
			b.ball(Vector3.ZERO, Vector3(0.5, 0.36, 0.42), _g(FLESH.darkened(0.5)), _g(FLESH.darkened(0.05)), 9, 5)
			b.shaft(Vector3(0, 0.22, -0.05), Vector3(0, 0.72, -0.3), 0.13, 0.0, 5, _g(PALE.darkened(0.15)), _g(PALE))
		"para_head":
			b.ball(Vector3(0, 0.2, 0), Vector3(0.34, 0.36, 0.4), _g(FLESH.darkened(0.35)), _g(PALE.darkened(0.05)), 9, 6)
			for i in 4:
				var turn := TAU * i / 4.0 + PI * 0.25
				b.limb([Vector3(cos(turn) * 0.16, 0.12 + sin(turn) * 0.16, 0.32), Vector3(cos(turn) * 0.36, 0.12 + sin(turn) * 0.34, 0.62), Vector3(cos(turn) * 0.08, 0.12 + sin(turn) * 0.08, 0.85)] as Array[Vector3], [0.09, 0.08, 0.0] as Array[float], 5, _g(FLESH), _g(PALE))
			b.ball(Vector3(0, 0.12, 0.36), Vector3.ONE * 0.13, _g(SPORE, 2.0), _g(SPORE, 2.6), 6, 4)
			for side in [-1.0, 1.0]:
				for j in 3:
					b.ball(Vector3(side * (0.18 + j * 0.05), 0.36 - j * 0.06, 0.27 - j * 0.12), Vector3.ONE * (0.08 - j * 0.015), _g(PETAL, 3.0), _g(PETAL, 3.6), 6, 4)
				b.limb([Vector3(side * 0.2, 0.45, -0.05), Vector3(side * 0.5, 0.9, -0.2), Vector3(side * 0.35, 1.35, -0.1)] as Array[Vector3], [0.11, 0.08, 0.0] as Array[float], 5, _g(FLESH.darkened(0.3)), _g(PALE))
		"para_arm": _leg(b, 0.95, 0.17, 0.12, _g(FLESH.darkened(0.4)), _g(FLESH))
		"para_scythe":
			_leg(b, 0.3, 0.14, 0.13, _g(FLESH), _g(PALE.darkened(0.2)))
			var previous := Vector3(0, 0, 0.3)
			for i in range(1, 7):
				var a := i / 6.0
				var next := Vector3(0, -0.6 * a * a, 0.3 + 1.6 * a)
				b.shaft(previous, next, 0.17 * (1.05 - a * 0.7), 0.17 * (1.0 - a), 4, _g(PALE.darkened(0.15)), _g(PALE.lightened(0.05), 0.25))
				previous = next
		"para_upper": _leg(b, 0.8, 0.11, 0.08, _g(FLESH.darkened(0.45)), _g(FLESH.darkened(0.1)))
		"para_lower": _leg(b, 1.25, 0.085, 0.0, _g(FLESH.darkened(0.1)), _g(PALE.darkened(0.1)))
		# --- 심연의 눈 ---
		"eye_ball":
			b.ball(Vector3.ZERO, Vector3.ONE * 0.62, _g(STONE.lightened(0.08)), _g(STONE.lightened(0.22)), 11, 7)
			b.ball(Vector3(0, 0, 0.26), Vector3(0.48, 0.48, 0.42), _g(PALE, 0.25), _g(PALE.lightened(0.1), 0.35), 11, 6)
			b.shaft(Vector3(0, 0, 0.62), Vector3(0, 0, 0.71), 0.28, 0.24, 10, _g(DEEP, 1.8), _g(DEEP, 2.6))
			b.shaft(Vector3(0, 0, 0.7), Vector3(0, 0, 0.74), 0.12, 0.1, 6, _g(Color(0.02, 0.02, 0.05)), _g(Color(0.02, 0.02, 0.05)))
		"eye_lid":
			b.ball(Vector3.ZERO, Vector3(0.68, 0.68, 0.7), _g(STONE), _g(GOLD.darkened(0.3), 0.1), 10, 5)
		"eye_ring":
			for i in 14:
				var a0 := TAU * i / 14.0
				var a1 := TAU * (i + 0.72) / 14.0
				b.shaft(Vector3(cos(a0), 0, sin(a0)) * 1.02, Vector3(cos(a1), 0, sin(a1)) * 1.02, 0.055, 0.055, 4, _g(GOLD, 0.9), _g(GOLD, 0.9))
			for i in 4:
				b.crystal(Vector3(cos(i * PI * 0.5), 0, sin(i * PI * 0.5)) * 1.02, Vector3.UP, 0.3, 0.07, _g(DEEP, 1.0), _g(STAR, 2.4))
		"eye_tail":
			b.limb([Vector3.ZERO, Vector3(0, -0.4, -0.1), Vector3(0, -0.8, 0.04), Vector3(0, -1.15, -0.05)] as Array[Vector3], [0.09, 0.07, 0.05, 0.0] as Array[float], 5, _g(STONE.lightened(0.1)), _g(DEEP, 1.6))
		# --- 시원의 짐승 ---
		"beast_body":
			b.ball(Vector3(0, 0.1, 0.35), Vector3(0.52, 0.55, 0.62), _g(STONE), _g(STONE.lightened(0.16)), 9, 6)
			b.ball(Vector3(0, 0.0, -0.45), Vector3(0.38, 0.4, 0.62), _g(STONE), _g(STONE.lightened(0.1)), 8, 5)
			for i in 6:
				b.crystal(Vector3(0, 0.5 - i * 0.05, 0.62 - i * 0.26), Vector3(0, 1, -0.55), 0.72 - i * 0.07, 0.12, _g(DEEP.darkened(0.2), 0.8), _g(STAR, 1.8))
			for side in [-1.0, 1.0]:
				b.box(Vector3(side * 0.47, 0.12, 0.35), Vector3(0.06, 0.12, 0.7), _g(ROSE, 2.0), Basis(Vector3.UP, side * 0.1))
		"beast_head":
			b.ball(Vector3(0, 0.05, 0.1), Vector3(0.34, 0.3, 0.38), _g(STONE), _g(STONE.lightened(0.16)), 8, 5)
			b.box(Vector3(0, 0.0, 0.48), Vector3(0.3, 0.2, 0.42), _g(STONE.lightened(0.08)))
			for side in [-1.0, 1.0]:
				b.box(Vector3(side * 0.2, 0.17, 0.34), Vector3(0.14, 0.06, 0.1), _g(STAR, 3.6), Basis(Vector3.UP, side * 0.4))
				b.limb([Vector3(side * 0.24, 0.22, 0), Vector3(side * 0.62, 0.5, 0.05), Vector3(side * 0.66, 0.72, 0.5)] as Array[Vector3], [0.11, 0.09, 0.0] as Array[float], 5, _g(GOLD.darkened(0.4)), _g(GOLD, 0.6))
		"beast_jaw":
			b.box(Vector3(0, -0.04, 0.2), Vector3(0.26, 0.1, 0.42), _g(STONE))
			for side in [-1.0, 1.0]:
				b.shaft(Vector3(side * 0.1, 0.0, 0.36), Vector3(side * 0.1, 0.17, 0.38), 0.04, 0.0, 4, _g(PALE), _g(PALE))
		"beast_leg":
			b.limb([Vector3.ZERO, Vector3(0, -0.34, 0.08), Vector3(0, -0.72, -0.04)] as Array[Vector3], [0.19, 0.14, 0.1] as Array[float], 6, _g(STONE.lightened(0.05)), _g(STONE.lightened(0.14)))
			b.box(Vector3(0, -0.77, 0.06), Vector3(0.24, 0.13, 0.34), _g(STONE.lightened(0.05)))
			for x in [-0.08, 0.0, 0.08]:
				b.shaft(Vector3(x, -0.78, 0.2), Vector3(x, -0.83, 0.36), 0.035, 0.0, 4, _g(STAR, 0.8), _g(STAR, 1.6))
		"beast_tail":
			b.limb([Vector3.ZERO, Vector3(0, 0.1, -0.5), Vector3(0, 0.4, -0.95), Vector3(0, 0.85, -1.15)] as Array[Vector3], [0.15, 0.11, 0.07, 0.0] as Array[float], 5, _g(STONE.lightened(0.05)), _g(STAR, 1.8))
		# --- 뒤엉킨 것 ---
		"mass_core":
			b.ball(Vector3.ZERO, Vector3(0.95, 0.85, 0.9), _g(STONE.lightened(0.02)), _g(STONE.lightened(0.14)), 10, 7)
			for i in 14:
				var y := 1.0 - 2.0 * (i + 0.5) / 14.0
				var turn := i * 2.4
				var wide := sqrt(1.0 - y * y)
				var out := Vector3(sin(turn) * wide, y, cos(turn) * wide)
				var tone: Color = [LAVA, Color(0.5, 0.85, 1.0), SPORE, ROSE][i % 4]
				b.crystal(out * 0.8, out, 0.5, 0.15, _g(STONE.lightened(0.1)), _g(tone, 1.8))
			b.ball(Vector3(0, 0.1, 0.72), Vector3(0.34, 0.34, 0.26), _g(PALE, 0.3), _g(PALE, 0.4), 9, 5)
			b.shaft(Vector3(0, 0.1, 0.93), Vector3(0, 0.1, 1.0), 0.15, 0.12, 8, _g(ROSE, 2.8), _g(STAR, 3.4))
		"mass_arm_fire", "mass_arm_ice", "mass_arm_root":
			var tone: Color = {"mass_arm_fire": LAVA, "mass_arm_ice": Color(0.5, 0.85, 1.0), "mass_arm_root": SPORE}[piece.trim_prefix("b_")]
			b.limb([Vector3.ZERO, Vector3(0, 0.25, 0.55), Vector3(0, 0.0, 1.15)] as Array[Vector3], [0.24, 0.19, 0.17] as Array[float], 6, _g(STONE.lightened(0.05)), _g(STONE.lightened(0.16)))
			b.ball(Vector3(0, -0.02, 1.32), Vector3(0.32, 0.3, 0.34), _g(STONE.lightened(0.1)), _g(tone, 0.9), 8, 5)
			for i in 4:
				var x := -0.24 + i * 0.16
				b.crystal(Vector3(x, -0.05, 1.5), Vector3(x * 1.2, -0.15, 1), 0.5, 0.08, _g(tone.darkened(0.3), 0.6), _g(tone, 2.2))
		# --- 첫 목소리 ---
		"voice_torso":
			b.limb([Vector3(0, -0.7, 0), Vector3(0, 0.0, 0.05), Vector3(0, 0.75, 0)] as Array[Vector3], [0.16, 0.42, 0.62] as Array[float], 10, _g(STONE), _g(STONE.lightened(0.14)))
			b.shaft(Vector3(0, 0.75, 0), Vector3(0, 0.95, 0), 0.72, 0.4, 10, _g(GOLD.darkened(0.2), 0.15), _g(GOLD, 0.25))
			for i in 5:
				b.box(Vector3(0, -0.1 + i * 0.18, 0.42 + i * 0.03), Vector3(0.12 + i * 0.11, 0.05, 0.07), _g(STAR, 2.2))
			b.ball(Vector3(0, 0.45, 0.46), Vector3(0.18, 0.24, 0.16), _g(ROSE, 3.0), _g(STAR, 4.0), 8, 5)
		"voice_robe":
			for i in 11:
				var turn := Basis(Vector3.UP, TAU * i / 11.0)
				var tall := 1.5 + 0.5 * (i % 3)
				b.tri(turn * Vector3(-0.2, 0, 0.4), turn * Vector3(0.2, 0, 0.4), turn * Vector3(0.05, -tall, 0.85), _g(STONE.lightened(0.05)), _g(STONE.lightened(0.12)), _g(DEEP, 1.2))
				b.tri(turn * Vector3(0.2, 0, 0.4), turn * Vector3(-0.2, 0, 0.4), turn * Vector3(0.05, -tall, 0.85), _g(STONE), _g(STONE), _g(DEEP.darkened(0.3), 0.8))
		"voice_mask":
			b.ball(Vector3(0, 0.3, 0), Vector3(0.36, 0.5, 0.32), _g(PALE.darkened(0.15)), _g(PALE.lightened(0.1)), 10, 7)
			for side in [-1.0, 1.0]:
				b.box(Vector3(side * 0.15, 0.36, 0.28), Vector3(0.18, 0.06, 0.1), _g(DEEP, 4.0), Basis(Vector3.BACK, side * 0.25))
			b.box(Vector3(0.04, 0.42, 0.29), Vector3(0.03, 0.72, 0.08), _g(STAR, 2.6), Basis(Vector3.BACK, 0.2))
			b.box(Vector3(0, 0.08, 0.29), Vector3(0.12, 0.04, 0.06), _g(STONE))
		"voice_hand":
			b.ball(Vector3(0, 0, 0.1), Vector3(0.3, 0.16, 0.32), _g(STONE.lightened(0.05)), _g(GOLD.darkened(0.15), 0.15), 8, 5)
			for i in 4:
				var x := -0.22 + i * 0.147
				b.limb([Vector3(x, 0, 0.35), Vector3(x * 1.2, 0.06, 0.65), Vector3(x * 1.25, -0.06, 0.98)] as Array[Vector3], [0.075, 0.06, 0.0] as Array[float], 5, _g(STONE.lightened(0.1)), _g(STAR, 1.0))
			b.limb([Vector3(0.24, 0, 0.1), Vector3(0.45, 0.02, 0.32), Vector3(0.42, 0, 0.58)] as Array[Vector3], [0.08, 0.06, 0.0] as Array[float], 5, _g(STONE.lightened(0.1)), _g(STAR, 1.0))
			b.shaft(Vector3(0, 0, -0.32), Vector3(0, 0, -0.12), 0.3, 0.24, 8, _g(GOLD, 0.5), _g(GOLD, 0.5))
		_:
			return false
	return true
