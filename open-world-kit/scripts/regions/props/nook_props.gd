class_name NookProps
## 다른 주인공들이 머무는 자리의 살림. 이름은 "nook_" + 직업. 뒤에 놓이고 앞은 +Z다.

const WOOD := Color(0.42, 0.29, 0.19)
const IRON := Color(0.36, 0.38, 0.44)
const STONE := Color(0.5, 0.49, 0.5)
const CLOTH := Color(0.62, 0.54, 0.42)
const BONE := Color(0.86, 0.82, 0.72)


static func _g(color: Color, glow := 0.0) -> Color:
	return Color(color.r, color.g, color.b, glow)


## 접은 이불 위의 베개. 머무는 자리라는 표시로 모두에게 있다.
static func _bedroll(b: RegionProps.Brush, at: Vector3, turn: float, tone: Color) -> void:
	var way := Basis(Vector3.UP, turn)
	b.box(at + Vector3(0, 0.06, 0), Vector3(0.8, 0.1, 1.8), _g(tone.darkened(0.25)), way)
	b.box(at + way * Vector3(0, 0.14, 0.25), Vector3(0.84, 0.08, 1.15), _g(tone), way)
	b.box(at + way * Vector3(0, 0.15, 0.82 - 1.5), Vector3(0.6, 0.14, 0.3), _g(CLOTH.lightened(0.25)), way)


static func _book(b: RegionProps.Brush, at: Vector3, turn: float, tone: Color) -> void:
	var way := Basis(Vector3.UP, turn)
	b.box(at, Vector3(0.5, 0.12, 0.36), _g(tone), way)
	b.box(at + way * Vector3(0.02, 0, 0), Vector3(0.48, 0.08, 0.37), _g(Color(0.9, 0.85, 0.72)), way)


static func draw(b: RegionProps.Brush, piece: String) -> bool:
	match piece:
		"nook_knight":
			_bedroll(b, Vector3(-1.1, 0, 0), 0.15, Color(0.24, 0.32, 0.55))
			# 투구를 건 십자 말뚝과 기대 둔 방패
			b.shaft(Vector3(0.7, 0, -0.2), Vector3(0.7, 1.55, -0.2), 0.07, 0.06, 6, _g(WOOD.darkened(0.2)), _g(WOOD))
			b.box(Vector3(0.7, 1.12, -0.2), Vector3(0.95, 0.09, 0.09), _g(WOOD))
			b.ball(Vector3(0.7, 1.62, -0.2), Vector3(0.23, 0.27, 0.25), _g(IRON), _g(IRON.lightened(0.35)), 9, 6)
			b.box(Vector3(0.7, 1.58, 0.03), Vector3(0.3, 0.05, 0.05), _g(Color(0.08, 0.08, 0.1)))
			b.blade(Vector3(0.7, 1.82, -0.24), 0.4, 0.2, Vector3(0, 0, -0.3), _g(Color(0.7, 0.2, 0.18)), _g(Color(0.85, 0.3, 0.22)), 0.0)
			var lean := Basis(Vector3(1, 0, 0), -0.3)
			b.box(Vector3(0.7, 0.52, 0.12), Vector3(0.72, 0.8, 0.07), _g(IRON.lightened(0.15)), lean)
			b.box(Vector3(0.7, 0.53, 0.165), Vector3(0.58, 0.66, 0.05), _g(Color(0.2, 0.3, 0.58)), lean)
			b.box(Vector3(0.7, 0.55, 0.2), Vector3(0.1, 0.5, 0.05), _g(Color(0.85, 0.7, 0.35)), lean)
			b.box(Vector3(0.7, 0.62, 0.2), Vector3(0.4, 0.1, 0.05), _g(Color(0.85, 0.7, 0.35)), lean)
		"nook_mage":
			_bedroll(b, Vector3(-1.15, 0, 0), -0.1, Color(0.4, 0.28, 0.58))
			var tones := [Color(0.5, 0.2, 0.22), Color(0.22, 0.32, 0.5), Color(0.28, 0.42, 0.3), Color(0.52, 0.38, 0.2)]
			for i in 6:
				_book(b, Vector3(0.6 + b.rng.randf_range(-0.06, 0.06), 0.07 + 0.125 * i, -0.1), b.rng.randf_range(-0.5, 0.5), tones[i % 4])
			for i in 3:
				_book(b, Vector3(1.25, 0.07 + 0.125 * i, 0.25), 0.8 + b.rng.randf_range(-0.4, 0.4), tones[(i + 2) % 4])
			b.box(Vector3(0.05, 0.05, 0.55), Vector3(0.7, 0.03, 0.44), _g(Color(0.92, 0.87, 0.74)), Basis(Vector3.UP, 0.4))
			b.shaft(Vector3(0.6, 0.8, -0.1), Vector3(0.6, 1.0, -0.1), 0.06, 0.05, 6, _g(BONE), _g(BONE))
			b.ball(Vector3(0.6, 1.09, -0.1), Vector3(0.05, 0.1, 0.05), _g(Color(0.7, 0.5, 1.0), 2.4), _g(Color(0.95, 0.88, 1.0), 3.6), 6, 4)
		"nook_rogue":
			b.box(Vector3(-0.55, 0.32, -0.2), Vector3(0.95, 0.64, 0.7), _g(WOOD))
			for y in [0.1, 0.54]:
				b.box(Vector3(-0.55, y, -0.2), Vector3(1.0, 0.08, 0.75), _g(WOOD.darkened(0.3)))
			b.box(Vector3(-0.4, 0.72, -0.15), Vector3(0.4, 0.16, 0.3), _g(Color(0.78, 0.8, 0.86)), Basis(Vector3.UP, 0.3))
			b.box(Vector3(-0.46, 0.88, -0.28), Vector3(0.4, 0.05, 0.3), _g(Color(0.7, 0.72, 0.8)), Basis(Vector3.UP, 0.3) * Basis(Vector3(1, 0, 0), -1.1))
			b.ball(Vector3(-0.4, 0.8, -0.15), Vector3(0.12, 0.05, 0.09), _g(Color(0.3, 1.0, 0.65), 2.2), _g(Color(0.6, 1.0, 0.8), 2.8), 7, 3)
			for i in 12:
				var at := Vector3(0.7 + b.rng.randf_range(-0.42, 0.42), 0.02, 0.1 + b.rng.randf_range(-0.35, 0.35))
				b.shaft(at, at + Vector3(0, 0.035, 0), 0.075, 0.075, 8, _g(Color(0.8, 0.6, 0.22)), _g(Color(1.0, 0.84, 0.4)))
			for i in 3:
				b.blade(Vector3(-0.95 + i * 0.12, 0.62, 0.2), 0.34, 0.07, Vector3(0, 0, 0.02), _g(IRON), _g(IRON.lightened(0.5)), 0.0)
		"nook_ranger":
			_bedroll(b, Vector3(-1.1, 0, 0.1), 0.2, Color(0.2, 0.44, 0.38))
			# 짚 과녁과 꽂힌 화살
			for side in [-0.35, 0.35]:
				b.shaft(Vector3(0.8 + side, 0, -0.35), Vector3(0.8 + side * 0.5, 1.6, -0.1), 0.05, 0.05, 5, _g(WOOD), _g(WOOD))
			var face := Basis(Vector3(1, 0, 0), PI * 0.5 - 0.2)
			for ring: Array in [[0.62, Color(0.8, 0.66, 0.4), 0.0], [0.42, Color(0.72, 0.24, 0.2), 0.05], [0.2, Color(0.92, 0.86, 0.7), 0.1]]:
				var out: Vector3 = face * Vector3(0, 1, 0)
				var mid: Vector3 = Vector3(0.8, 1.0, -0.1) + out * ring[2]
				b.shaft(mid, mid + out * 0.09, ring[0], ring[0], 14, _g(ring[1]), _g(ring[1]))
			for spot: Vector2 in [Vector2(0.06, 0.05), Vector2(-0.22, 0.16), Vector2(0.3, -0.2)]:
				var at := Vector3(0.8 + spot.x, 1.0 + spot.y, 0.1)
				b.shaft(at, at + Vector3(0.03, 0.08, 0.62), 0.018, 0.018, 4, _g(WOOD.lightened(0.3)), _g(WOOD.lightened(0.3)))
				b.box(at + Vector3(0.03, 0.08, 0.56), Vector3(0.11, 0.02, 0.16), _g(Color(0.85, 0.95, 0.92)))
		"nook_cleric":
			# 작은 제단: 덮개, 종, 초
			b.box(Vector3(0, 0.42, -0.2), Vector3(1.3, 0.84, 0.6), _g(STONE.lightened(0.15)))
			b.box(Vector3(0, 0.87, -0.2), Vector3(1.42, 0.08, 0.7), _g(Color(0.94, 0.91, 0.82)))
			b.box(Vector3(0, 0.62, 0.13), Vector3(0.5, 0.55, 0.04), _g(Color(0.94, 0.91, 0.82)))
			b.box(Vector3(0, 0.62, 0.155), Vector3(0.07, 0.34, 0.03), _g(Color(0.86, 0.68, 0.3)))
			b.box(Vector3(0, 0.68, 0.155), Vector3(0.24, 0.07, 0.03), _g(Color(0.86, 0.68, 0.3)))
			b.shaft(Vector3(0, 0.95, -0.2), Vector3(0, 1.22, -0.2), 0.2, 0.1, 10, _g(Color(0.72, 0.54, 0.22)), _g(Color(0.95, 0.78, 0.4)))
			b.ball(Vector3(0, 1.25, -0.2), Vector3(0.1, 0.07, 0.1), _g(Color(0.95, 0.78, 0.4)), _g(Color(1.0, 0.88, 0.55)), 8, 4)
			for spec: Array in [[-0.52, 0.3], [-0.36, 0.18], [0.42, 0.24], [0.56, 0.36]]:
				b.shaft(Vector3(spec[0], 0.91, -0.15), Vector3(spec[0], 0.91 + spec[1], -0.15), 0.055, 0.05, 6, _g(BONE), _g(BONE.lightened(0.2)))
				b.ball(Vector3(spec[0], 0.98 + spec[1], -0.15), Vector3(0.035, 0.075, 0.035), _g(Color(1.0, 0.6, 0.2), 2.4), _g(Color(1.0, 0.9, 0.55), 3.6), 6, 4)
			b.box(Vector3(0, 0.07, 0.75), Vector3(0.8, 0.14, 0.4), _g(Color(0.55, 0.2, 0.22)))
		"nook_berserker":
			_bedroll(b, Vector3(-1.2, 0, 0), 0.0, Color(0.5, 0.26, 0.18))
			# 꼬치에 꿴 고기와 통나무 의자
			for x in [0.05, 1.25]:
				for side in [-0.18, 0.18]:
					b.shaft(Vector3(x, 0, side), Vector3(x, 0.98, -side * 0.35), 0.04, 0.035, 5, _g(WOOD.darkened(0.25)), _g(WOOD))
			b.shaft(Vector3(-0.1, 0.86, 0), Vector3(1.4, 0.86, 0), 0.025, 0.025, 5, _g(IRON), _g(IRON))
			b.ball(Vector3(0.65, 0.86, 0), Vector3(0.36, 0.2, 0.2), _g(Color(0.5, 0.22, 0.12)), _g(Color(0.78, 0.42, 0.22)), 9, 6)
			b.ball(Vector3(1.04, 0.86, 0), Vector3(0.12, 0.06, 0.06), _g(BONE), _g(BONE), 6, 4)
			for i in 7:
				b.ball(Vector3(0.65 + b.rng.randf_range(-0.35, 0.35), 0.05, b.rng.randf_range(-0.2, 0.2)), Vector3(0.12, 0.08, 0.1), _g(Color(0.5, 0.12, 0.05), 1.0), _g(Color(1.0, 0.5, 0.15), 2.4), 6, 3)
			b.shaft(Vector3(0.65, 0, 0.95), Vector3(0.65, 0.42, 0.95), 0.32, 0.3, 10, _g(WOOD.darkened(0.3)), _g(WOOD.lightened(0.25)))
		"nook_abyssal":
			# 조개껍데기 요람과 물이 고인 대야
			for i in 9:
				var turn := lerpf(-1.25, 1.25, i / 8.0)
				b.shaft(Vector3(-0.5, 0.1, -0.1), Vector3(-0.5 + sin(turn) * 0.85, 0.35 + cos(turn) * 0.85, -0.42), 0.05, 0.15, 6, _g(Color(0.72, 0.5, 0.6)), _g(Color(0.98, 0.86, 0.86)))
			b.mound(0.72, 0.24, 12, _g(Color(0.9, 0.76, 0.76)), _g(Color(0.98, 0.9, 0.88)), Vector3(-0.5, 0, 0.15))
			b.ball(Vector3(-0.42, 0.36, 0.1), Vector3(0.14, 0.14, 0.14), _g(Color(0.8, 0.95, 1.0), 0.6), _g(Color(1.0, 1.0, 1.0), 1.2), 9, 6)
			b.shaft(Vector3(0.85, 0, 0.1), Vector3(0.85, 0.34, 0.1), 0.42, 0.55, 12, _g(STONE.darkened(0.2)), _g(STONE))
			b.shaft(Vector3(0.85, 0.345, 0.1), Vector3(0.85, 0.355, 0.1), 0.48, 0.48, 12, _g(Color(0.1, 0.6, 0.62), 1.0), _g(Color(0.25, 0.95, 0.9), 1.6))
			for i in 4:
				var root := Vector3(0.85 + sin(i * 1.7) * 0.25, 0.35, 0.1 + cos(i * 1.7) * 0.25)
				b.tube([root, root + Vector3(sin(i) * 0.12, 0.25, 0.05), root + Vector3(sin(i * 2.0) * 0.26, 0.42 + 0.06 * i, 0.12)], 0.06, 0.02, 6, _g(Color(0.12, 0.42, 0.46)), _g(Color(0.4, 0.95, 0.88), 0.8), 0.05)
			for i in 5:
				var at := Vector3(b.rng.randf_range(-1.2, 1.4), 0.04, b.rng.randf_range(0.6, 0.95))
				b.shaft(at, at + Vector3(0.05, 0.12, 0), 0.1, 0.0, 6, _g(Color(0.95, 0.75, 0.6)), _g(Color(1.0, 0.92, 0.82)))
		"nook_shade":
			# 등불 하나, 그림자 둘: 꽂아 둔 검은 깃발과 엎어 둔 투구
			b.shaft(Vector3(-0.7, 0, -0.2), Vector3(-0.7, 2.3, -0.2), 0.05, 0.04, 6, _g(IRON.darkened(0.4)), _g(IRON))
			b.shaft(Vector3(-0.72, 2.12, -0.2), Vector3(0.2, 2.12, -0.2), 0.03, 0.03, 5, _g(IRON), _g(IRON))
			for i in 4:
				b.box(Vector3(-0.26, 1.86 - i * 0.3, -0.2 + 0.03 * (i % 2)), Vector3(0.78 - i * 0.05, 0.31, 0.03), _g(Color(0.13, 0.1, 0.2).lightened(0.05 * (i % 2))))
			b.shaft(Vector3(-0.26, 1.62, -0.155), Vector3(-0.26, 1.62, -0.14), 0.2, 0.2, 12, _g(Color(0.7, 0.6, 0.95)), _g(Color(0.7, 0.6, 0.95)))
			b.shaft(Vector3(-0.17, 1.66, -0.145), Vector3(-0.17, 1.66, -0.125), 0.17, 0.17, 12, _g(Color(0.13, 0.1, 0.2)), _g(Color(0.13, 0.1, 0.2)))
			b.box(Vector3(0.75, 0.04, 0.1), Vector3(0.4, 0.08, 0.4), _g(IRON.darkened(0.3)))
			b.box(Vector3(0.75, 0.58, 0.1), Vector3(0.44, 0.07, 0.44), _g(IRON.darkened(0.3)))
			b.box(Vector3(0.75, 0.31, 0.1), Vector3(0.26, 0.44, 0.26), _g(Color(0.75, 0.6, 1.0), 2.0))
			for x in [-0.17, 0.17]:
				for z in [-0.17, 0.17]:
					b.shaft(Vector3(0.75 + x, 0.06, 0.1 + z), Vector3(0.75 + x, 0.57, 0.1 + z), 0.025, 0.025, 4, _g(IRON), _g(IRON))
			b.ball(Vector3(0.1, 0.12, 0.55), Vector3(0.24, 0.16, 0.24), _g(Color(0.12, 0.1, 0.16)), _g(Color(0.3, 0.26, 0.42)), 9, 5)
		"nook_warlock":
			# 끓는 솥과 말리는 약초
			for i in 3:
				var turn := TAU * i / 3.0
				b.shaft(Vector3(0.5 + sin(turn) * 0.62, 0, -0.1 + cos(turn) * 0.62), Vector3(0.5, 1.75, -0.1), 0.045, 0.035, 5, _g(WOOD.darkened(0.3)), _g(WOOD))
			b.shaft(Vector3(0.5, 0.85, -0.1), Vector3(0.5, 1.7, -0.1), 0.012, 0.012, 4, _g(IRON), _g(IRON))
			b.ball(Vector3(0.5, 0.55, -0.1), Vector3(0.42, 0.32, 0.42), _g(Color(0.1, 0.11, 0.12)), _g(Color(0.24, 0.26, 0.28)), 11, 6)
			b.shaft(Vector3(0.5, 0.78, -0.1), Vector3(0.5, 0.8, -0.1), 0.34, 0.34, 11, _g(Color(0.35, 0.8, 0.15), 1.4), _g(Color(0.7, 1.0, 0.35), 2.2))
			for i in 4:
				b.ball(Vector3(0.5 + sin(i * 2.3) * 0.18, 0.83 + 0.05 * (i % 2), -0.1 + cos(i * 2.3) * 0.18), Vector3.ONE * (0.05 + 0.02 * (i % 3)), _g(Color(0.6, 0.95, 0.3), 1.8), _g(Color(0.85, 1.0, 0.5), 2.6), 6, 4)
			for x in [-1.35, -0.35]:
				b.shaft(Vector3(x, 0, -0.3), Vector3(x, 1.35, -0.3), 0.04, 0.035, 5, _g(WOOD), _g(WOOD))
			b.shaft(Vector3(-1.4, 1.3, -0.3), Vector3(-0.3, 1.3, -0.3), 0.025, 0.025, 4, _g(WOOD), _g(WOOD))
			for i in 5:
				var root := Vector3(-1.22 + i * 0.19, 1.28, -0.3)
				for k in 3:
					b.blade(root, -0.42 - 0.05 * k, 0.09, Vector3((k - 1) * 0.1, 0, 0.05), _g(Color(0.3, 0.4, 0.16)), _g([Color(0.5, 0.68, 0.25), Color(0.7, 0.5, 0.75), Color(0.85, 0.7, 0.3)][i % 3]), 0.05)
		"nook_chainer":
			# 작은 화덕 위의 냄비, 의자 하나, 그릇 둘, 바닥으로 이어진 사슬
			b.box(Vector3(0.45, 0.24, -0.15), Vector3(0.9, 0.48, 0.7), _g(STONE.darkened(0.25)))
			b.box(Vector3(0.45, 0.22, 0.215), Vector3(0.4, 0.26, 0.04), _g(Color(1.0, 0.45, 0.12), 2.2))
			b.shaft(Vector3(0.45, 0.48, -0.15), Vector3(0.45, 0.82, -0.15), 0.3, 0.32, 11, _g(IRON.darkened(0.3)), _g(IRON))
			b.shaft(Vector3(0.45, 0.8, -0.15), Vector3(0.45, 0.815, -0.15), 0.28, 0.28, 11, _g(Color(0.86, 0.78, 0.6)), _g(Color(0.95, 0.88, 0.7)))
			b.shaft(Vector3(0.6, 0.8, -0.1), Vector3(0.82, 1.2, 0.0), 0.02, 0.025, 5, _g(WOOD), _g(WOOD.lightened(0.2)))
			b.shaft(Vector3(-0.55, 0.36, 0.1), Vector3(-0.55, 0.42, 0.1), 0.28, 0.28, 10, _g(WOOD), _g(WOOD.lightened(0.2)))
			for i in 3:
				var turn := TAU * i / 3.0
				b.shaft(Vector3(-0.55 + sin(turn) * 0.26, 0, 0.1 + cos(turn) * 0.26), Vector3(-0.55 + sin(turn) * 0.16, 0.37, 0.1 + cos(turn) * 0.16), 0.035, 0.035, 5, _g(WOOD.darkened(0.2)), _g(WOOD))
			for x in [0.1, 0.62]:
				b.shaft(Vector3(x, 0.0, 0.68), Vector3(x, 0.11, 0.68), 0.09, 0.17, 9, _g(BONE.darkened(0.2)), _g(BONE))
			for i in 9:
				var at := Vector3(-1.35 + i * 0.13, 0.05, 0.5 + sin(i * 0.9) * 0.12)
				b.box(at, Vector3(0.15, 0.05, 0.09) if i % 2 else Vector3(0.15, 0.09, 0.05), _g(IRON.lightened(0.1)), Basis(Vector3.UP, 0.3 * sin(i)))
			b.shaft(Vector3(-1.45, 0, 0.5), Vector3(-1.45, 0.02, 0.5), 0.24, 0.24, 10, _g(Color(0.04, 0.03, 0.05)), _g(Color(0.04, 0.03, 0.05)))
		_:
			return false
	return true
