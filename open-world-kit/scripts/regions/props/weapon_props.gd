class_name WeaponProps
## 새 지역 무기의 모양. 이름은 w_지역_종류. 손잡이 축은 +Y, 날은 위로 뻗는다 (KayKit 무기 규격).

const DARK := Color(0.16, 0.13, 0.14)
## 지역 -> [금속, 장식, 빛, 빛의 세기]
const THEMES := {
	"ash": [Color(0.34, 0.27, 0.26), Color(0.86, 0.58, 0.28), Color(1.0, 0.5, 0.14), 2.0],
	"grove": [Color(0.34, 0.24, 0.19), Color(0.42, 0.68, 0.28), Color(0.95, 0.36, 0.62), 1.6],
	"ink": [Color(0.1, 0.1, 0.12), Color(0.66, 0.14, 0.11), Color(0.86, 0.83, 0.74), 0.7],
	"origin": [Color(0.2, 0.22, 0.36), Color(0.98, 0.8, 0.45), Color(0.55, 0.75, 1.0), 2.2],
}


static func _g(color: Color, glow := 0.0) -> Color:
	return Color(color.r, color.g, color.b, glow)


static func draw(b: RegionProps.Brush, piece: String) -> bool:
	if not piece.begins_with("w_"):
		return false
	var part := piece.split("_")
	var theme: Array = THEMES[part[1]]
	var metal := _g(theme[0])
	var trim := _g(theme[1], 0.1)
	var light := _g(theme[2], theme[3])
	var grip := _g(DARK)
	match part[2]:
		"sword": _blade(b, part[1], metal, trim, light, grip, 1.05, 0.13)
		"great": _blade(b, part[1], metal, trim, light, grip, 1.55, 0.2)
		"dagger": _blade(b, part[1], metal, trim, light, grip, 0.55, 0.09)
		"staff":
			b.shaft(Vector3(0, -0.75, 0), Vector3(0, 0.95, 0), 0.04, 0.05, 6, grip, metal)
			b.shaft(Vector3(0, 0.0, 0), Vector3(0, 0.12, 0), 0.065, 0.065, 6, trim, trim)
			match part[1]:
				"ash":
					for i in 8:
						var turn := TAU * i / 8.0
						b.shaft(Vector3(cos(turn) * 0.2, 1.25 + sin(turn) * 0.2, 0), Vector3(cos(turn) * 0.4, 1.25 + sin(turn) * 0.4, 0), 0.05, 0.0, 4, trim, light)
					b.shaft(Vector3(0, 1.25, -0.05), Vector3(0, 1.25, 0.05), 0.2, 0.2, 10, trim, trim)
					b.ball(Vector3(0, 1.25, 0), Vector3.ONE * 0.13, light, light, 7, 5)
				"grove":
					for side in [-1.0, 1.0]:
						b.limb([Vector3(0, 0.85, 0), Vector3(side * 0.26, 1.1, 0), Vector3(side * 0.22, 1.42, 0), Vector3(side * 0.02, 1.52, 0)] as Array[Vector3], [0.06, 0.055, 0.04, 0.0] as Array[float], 5, metal, trim)
					b.ball(Vector3(0, 1.22, 0), Vector3(0.14, 0.18, 0.14), light, light, 7, 5)
				"ink":
					b.shaft(Vector3(0, 0.95, 0), Vector3(0, 1.08, 0), 0.08, 0.1, 8, trim, trim)
					b.shaft(Vector3(0, 1.08, 0), Vector3(0, 1.26, 0), 0.1, 0.14, 9, light, light)
					b.shaft(Vector3(0, 1.26, 0), Vector3(0.05, 1.7, 0), 0.14, 0.0, 9, metal, metal)
				"origin":
					for i in 12:
						var a0 := TAU * i / 12.0
						var a1 := TAU * (i + 1) / 12.0
						b.shaft(Vector3(cos(a0), sin(a0), 0) * 0.3 + Vector3.UP * 1.28, Vector3(cos(a1), sin(a1), 0) * 0.3 + Vector3.UP * 1.28, 0.035, 0.035, 4, trim, trim)
						b.shaft(Vector3(0, cos(a0), sin(a0)) * 0.22 + Vector3.UP * 1.28, Vector3(0, cos(a1), sin(a1)) * 0.22 + Vector3.UP * 1.28, 0.025, 0.025, 4, light, light)
					b.crystal(Vector3(0, 1.12, 0), Vector3.UP, 0.34, 0.09, light, light)
		"mace":
			b.shaft(Vector3(0, -0.3, 0), Vector3(0, 0.72, 0), 0.045, 0.05, 6, grip, metal)
			b.shaft(Vector3(0, -0.36, 0), Vector3(0, -0.26, 0), 0.06, 0.075, 6, trim, trim)
			match part[1]:
				"ash":
					b.shaft(Vector3(0, 0.72, 0), Vector3(0, 1.22, 0), 0.2, 0.24, 8, metal, metal)
					for i in 4:
						var turn := Basis(Vector3.UP, TAU * i / 4.0)
						b.box(turn * Vector3(0, 0.97, 0.22), Vector3(0.12, 0.34, 0.08), light, turn)
					b.shaft(Vector3(0, 1.22, 0), Vector3(0, 1.3, 0), 0.26, 0.16, 8, trim, trim)
				"grove":
					b.ball(Vector3(0, 0.98, 0), Vector3(0.24, 0.28, 0.24), metal, trim, 7, 5)
					for i in 9:
						var out := Vector3(sin(i * 2.4), 0.5 - i * 0.12, cos(i * 2.4)).normalized()
						b.shaft(Vector3(0, 0.98, 0) + out * 0.2, Vector3(0, 0.98, 0) + out * 0.42, 0.05, 0.0, 4, metal, light)
				"ink":
					# 도장 모양의 철퇴
					b.box(Vector3(0, 1.0, 0), Vector3(0.36, 0.5, 0.36), metal)
					b.box(Vector3(0, 1.27, 0), Vector3(0.4, 0.07, 0.4), trim)
					b.box(Vector3(0, 0.76, 0), Vector3(0.42, 0.06, 0.42), trim)
					for side in [-1.0, 1.0]:
						b.box(Vector3(0, 1.0, side * 0.185), Vector3(0.05, 0.3, 0.02), light)
						b.box(Vector3(0, 1.04, side * 0.185), Vector3(0.22, 0.05, 0.02), light)
				"origin":
					b.ball(Vector3(0, 1.0, 0), Vector3.ONE * 0.17, light, light, 7, 5)
					for i in 6:
						var turn := Basis(Vector3.UP, TAU * i / 6.0)
						b.shaft(turn * Vector3(0, 0.72, 0.06), turn * Vector3(0, 1.0, 0.28), 0.045, 0.05, 4, trim, trim)
						b.shaft(turn * Vector3(0, 1.0, 0.28), turn * Vector3(0, 1.3, 0.04), 0.05, 0.02, 4, trim, light)
		"limbs":
			# 활 몸체에 덧대는 날개. 활은 Y로 길고 +Z가 바깥이다.
			for side in [-1.0, 1.0]:
				var tip := Vector3(0, side * 0.7, 0.02)
				match part[1]:
					"ash":
						b.shaft(tip, tip + Vector3(0, side * 0.3, 0.2), 0.055, 0.0, 4, trim, light)
						b.shaft(Vector3(0, side * 0.35, 0.18), Vector3(0, side * 0.5, 0.46), 0.05, 0.0, 4, trim, light)
					"grove":
						b.limb([tip, tip + Vector3(0, side * 0.2, 0.12), tip + Vector3(0, side * 0.22, 0.3)] as Array[Vector3], [0.05, 0.04, 0.0] as Array[float], 5, metal, trim)
						for i in 3:
							var at := Vector3(0, side * (0.2 + i * 0.18), 0.22 - i * 0.05)
							b.tri(at, at + Vector3(0.12, side * 0.1, 0.16), at + Vector3(0, side * 0.2, 0.06), trim, light, trim)
							b.tri(at, at + Vector3(-0.12, side * 0.1, 0.16), at + Vector3(0, side * 0.2, 0.06), trim, light, trim)
					"ink":
						b.limb([tip, tip + Vector3(0, side * 0.2, -0.04), tip + Vector3(0, side * 0.32, 0.12)] as Array[Vector3], [0.045, 0.035, 0.0] as Array[float], 5, metal, light)
						b.shaft(Vector3(0, side * 0.36, 0.18), Vector3(0, side * 0.46, 0.13), 0.06, 0.06, 6, trim, trim)
					"origin":
						b.crystal(tip, Vector3(0, side, 0.3), 0.36, 0.06, trim, light)
						b.crystal(Vector3(0, side * 0.3, 0.24), Vector3(0, side * 0.6, 1), 0.3, 0.05, trim, light)
			b.ball(Vector3(0, 0, 0.2), Vector3.ONE * 0.07, light, light, 6, 4)
		_:
			return false
	return true


static func _blade(b: RegionProps.Brush, theme: String, metal: Color, trim: Color, light: Color, grip: Color, length: float, wide: float) -> void:
	var hold := 0.16 + length * 0.12
	b.shaft(Vector3(0, -hold, 0), Vector3(0, 0.12, 0), 0.04, 0.045, 6, grip, grip)
	b.ball(Vector3(0, -hold - 0.03, 0), Vector3.ONE * 0.065, trim, trim, 6, 4)
	match theme:
		"ash":
			# 톱니처럼 갈라진 달군 칼. 가운데가 이글거린다.
			b.box(Vector3(0, 0.15, 0), Vector3(wide * 3.4, 0.09, 0.12), trim)
			var steps := 5
			for i in steps:
				var y0 := 0.18 + length * i / steps
				var y1 := 0.18 + length * (i + 1) / steps
				var w0 := wide * (1.15 - 0.1 * i)
				b.box(Vector3(0, (y0 + y1) * 0.5, 0), Vector3(w0 * 1.5, (y1 - y0) * 1.02, 0.055), metal)
				for side in [-1.0, 1.0]:
					b.tri(Vector3(side * w0 * 0.72, y0, 0), Vector3(side * w0 * 1.25, y1, 0), Vector3(side * w0 * 0.72, y1, 0), metal, trim, metal)
				b.box(Vector3(0, (y0 + y1) * 0.5, 0), Vector3(w0 * 0.34, (y1 - y0) * 0.8, 0.075), light)
			b.shaft(Vector3(0, 0.18 + length, 0), Vector3(0, 0.4 + length, 0), wide * 0.55, 0.0, 4, metal, light)
		"grove":
			# 뼈와 덩굴이 자란 굽은 칼.
			b.limb([Vector3(-wide * 1.7, 0.24, 0), Vector3(0, 0.12, 0), Vector3(wide * 1.7, 0.24, 0)] as Array[Vector3], [0.02, 0.06, 0.02] as Array[float], 5, trim, trim)
			var previous := Vector3(0, 0.16, 0)
			for i in range(1, 7):
				var a := i / 6.0
				var next := Vector3(wide * 1.6 * a * a, 0.16 + length * 1.1 * a, 0)
				var size := wide * (0.95 - a * 0.85)
				b.shaft(previous, next, size + wide * 0.14, size, 4, _g(Color(0.82, 0.76, 0.62)), _g(Color(0.95, 0.9, 0.76), 0.15))
				if i < 6:
					b.shaft(next, next + Vector3(-wide * 0.95, wide * 0.7, 0), 0.03, 0.0, 4, metal, light)
				previous = next
			b.limb([Vector3(0.05, 0.1, 0.05), Vector3(-0.04, 0.16 + length * 0.25, wide * 0.8), Vector3(0.1, 0.16 + length * 0.5, -wide * 0.6), Vector3(0.12, 0.16 + length * 0.7, wide * 0.3)] as Array[Vector3], [0.03, 0.03, 0.025, 0.0] as Array[float], 5, trim, trim)
		"ink":
			# 날이 하얗게 빈 먹칼.
			b.shaft(Vector3(0, 0.1, 0), Vector3(0, 0.15, 0), wide * 1.2, wide * 1.2, 8, trim, trim)
			var last := Vector3(0, 0.15, 0)
			for i in range(1, 8):
				var a := i / 7.0
				var next := Vector3(wide * 1.3 * a * a, 0.15 + length * 1.12 * a, 0)
				var was := wide * (1.0 - 0.5 * (a - 1.0 / 7.0))
				b.box((last + next) * 0.5, Vector3(was * 0.9, last.distance_to(next) * 1.03, 0.05), metal, Basis(Vector3.BACK, -atan2(next.x - last.x, next.y - last.y)))
				var tilt := Basis(Vector3.BACK, -atan2(next.x - last.x, next.y - last.y))
				b.box((last + next) * 0.5 + tilt * Vector3(was * 0.6, 0, 0), Vector3(was * 0.34, last.distance_to(next) * 1.03, 0.022), light, tilt)
				last = next
			b.shaft(Vector3(0, -hold, 0), Vector3(0.05, -hold - 0.28, 0.03), 0.028, 0.01, 5, trim, trim)
		_:
			# 별빛 두 갈래 칼날.
			b.crystal(Vector3(0, 0.12, 0), Vector3(1, 0.35, 0), wide * 2.2, 0.05, trim, trim)
			b.crystal(Vector3(0, 0.12, 0), Vector3(-1, 0.35, 0), wide * 2.2, 0.05, trim, trim)
			b.ball(Vector3(0, 0.16, 0), Vector3.ONE * 0.075, light, light, 6, 4)
			for side in [-1.0, 1.0]:
				b.shaft(Vector3(side * wide * 0.5, 0.2, 0), Vector3(side * wide * 0.62, 0.2 + length * 0.75, 0), wide * 0.42, wide * 0.36, 4, metal, trim)
				b.shaft(Vector3(side * wide * 0.62, 0.2 + length * 0.75, 0), Vector3(side * wide * 0.2, 0.28 + length, 0), wide * 0.36, 0.0, 4, trim, light)
			b.box(Vector3(0, 0.2 + length * 0.42, 0), Vector3(wide * 0.22, length * 0.8, 0.05), light)
