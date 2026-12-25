class_name ArsenalProps
## 무기 세트. 이름은 a_세트_종류: 여덟 세트가 저마다 다른 머리 장식과 날 모양을 갖는다.
## 손잡이 축은 +Y, 날과 머리는 위로 뻗는다.

const GRIP := Color(0.17, 0.13, 0.13)
## 세트 -> [금속, 장식, 빛, 빛의 세기]
const SETS := {
	"base": [Color(0.5, 0.54, 0.62), Color(0.78, 0.6, 0.32), Color(0.75, 0.85, 1.0), 0.5],
	"bone": [Color(0.8, 0.76, 0.64), Color(0.52, 0.42, 0.34), Color(0.55, 0.95, 0.55), 1.2],
	"frost": [Color(0.42, 0.6, 0.82), Color(0.86, 0.95, 1.0), Color(0.5, 0.88, 1.0), 1.5],
	"sunken": [Color(0.2, 0.44, 0.44), Color(0.95, 0.6, 0.5), Color(0.5, 1.0, 0.88), 1.5],
	"void": [Color(0.24, 0.16, 0.42), Color(0.55, 0.4, 0.85), Color(0.86, 0.36, 1.0), 2.0],
	"ash": [Color(0.32, 0.25, 0.24), Color(0.84, 0.55, 0.26), Color(1.0, 0.48, 0.12), 2.0],
	"grove": [Color(0.32, 0.24, 0.17), Color(0.42, 0.68, 0.28), Color(0.95, 0.36, 0.62), 1.6],
	"ink": [Color(0.1, 0.1, 0.12), Color(0.66, 0.14, 0.11), Color(0.86, 0.83, 0.74), 0.7],
	"origin": [Color(0.18, 0.2, 0.34), Color(0.98, 0.8, 0.45), Color(0.55, 0.75, 1.0), 2.2],
}

## 보스 시련에 쓰는 물건의 색
const TRIAL := [Color(0.4, 0.42, 0.52), Color(0.9, 0.74, 0.42), Color(0.55, 0.85, 1.0), 1.8]


static func _g(color: Color, glow := 0.0) -> Color:
	return Color(color.r, color.g, color.b, glow)


static func draw(b: RegionProps.Brush, piece: String) -> bool:
	if not piece.begins_with("a_"):
		return false
	var part := piece.split("_")
	var kit: Array = SETS.get(part[1], TRIAL)
	var metal := _g(kit[0])
	var trim := _g(kit[1], 0.08)
	var light := _g(kit[2], kit[3])
	match part[2]:
		"scepter": _scepter(b, part[1], metal, trim, light)
		"reaver": _reaver(b, part[1], metal, trim, light)
		"tome": _tome(b, part[1], metal, trim, light)
		"hook": _hook(b, part[1], metal, trim, light)
		"lashes":
			# 떠 있는 눈을 두르는 가시와 아래로 늘어진 촉수
			for i in 14:
				var turn := TAU * i / 14.0
				var out := Vector3(cos(turn), sin(turn), 0)
				b.shaft(out * 0.5 - Vector3(0, 0, 0.06), out * (0.86 if i % 2 == 0 else 0.7) - Vector3(0, 0, 0.2), 0.07, 0.0, 4, metal, light)
			for i in 5:
				var x := (i - 2) * 0.17
				b.limb([Vector3(x, -0.42, -0.1), Vector3(x * 1.5, -0.8, 0.05), Vector3(x * 1.2, -1.1 - 0.1 * (i % 2), -0.06), Vector3(x * 1.7, -1.4, 0.06)] as Array[Vector3], [0.06, 0.05, 0.03, 0.0] as Array[float], 5, metal, trim)
		"wisp":
			# 꼬리를 끄는 해골 불. 앞이 +Y
			b.ball(Vector3(0, 0.08, 0), Vector3(0.17, 0.19, 0.17), metal, metal, 7, 5)
			for x in [-0.07, 0.07]:
				b.ball(Vector3(x, 0.2, 0.09), Vector3.ONE * 0.05, light, light, 5, 3)
			b.shaft(Vector3(0, 0.02, 0), Vector3(0, -0.75, 0), 0.19, 0.0, 6, light, trim)
			for i in 3:
				var turn := TAU * i / 3.0
				b.shaft(Vector3(cos(turn) * 0.13, 0.0, sin(turn) * 0.13), Vector3(cos(turn + 0.7) * 0.24, -0.45, sin(turn + 0.7) * 0.24), 0.07, 0.0, 4, light, light)
		"mark":
			# 머리 위를 도는 세 해골
			for i in 3:
				var turn := TAU * i / 3.0
				var at := Vector3(cos(turn), 0, sin(turn)) * 0.34
				b.ball(at, Vector3.ONE * 0.1, metal, light, 6, 4)
				b.box(at - Vector3(0, 0.09, 0), Vector3(0.1, 0.06, 0.1), metal)
				b.shaft(at + Vector3(0, 0.07, 0), at + Vector3(0, 0.3, 0), 0.07, 0.0, 5, light, light)
		"bead":
			b.ball(Vector3.ZERO, Vector3(0.05, 0.13, 0.05), light, light, 5, 4)
		"demon":
			var hide := _g(Color(0.42, 0.1, 0.09))
			var dark := _g(Color(0.2, 0.05, 0.07))
			var fire := _g(Color(1.0, 0.6, 0.15), 2.2)
			b.ball(Vector3(0, 0, 0), Vector3(0.24, 0.3, 0.2), hide, hide.lightened(0.15), 8, 6)
			b.ball(Vector3(0, 0.42, 0.06), Vector3(0.24, 0.21, 0.22), hide, hide.lightened(0.2), 8, 6)
			for side in [-1.0, 1.0]:
				b.limb([Vector3(side * 0.13, 0.56, 0.04), Vector3(side * 0.3, 0.72, 0.02), Vector3(side * 0.28, 0.95, 0.1)] as Array[Vector3], [0.07, 0.05, 0.0] as Array[float], 6, dark, _g(Color(0.7, 0.55, 0.4)))
				b.box(Vector3(side * 0.1, 0.46, 0.265), Vector3(0.1, 0.05, 0.04), fire, Basis(Vector3.BACK, side * 0.45))
				b.shaft(Vector3(side * 0.07, 0.36, 0.25), Vector3(side * 0.07, 0.25, 0.28), 0.025, 0.0, 4, _g(Color.WHITE), _g(Color.WHITE))
				b.limb([Vector3(side * 0.22, 0.12, 0.04), Vector3(side * 0.4, -0.06, 0.14), Vector3(side * 0.32, -0.14, 0.36)] as Array[Vector3], [0.075, 0.06, 0.05] as Array[float], 6, hide, dark)
				for k in 3:
					b.shaft(Vector3(side * 0.32 + (k - 1) * 0.045, -0.14, 0.38), Vector3(side * 0.3 + (k - 1) * 0.06, -0.2, 0.52), 0.022, 0.0, 4, dark, fire)
				b.limb([Vector3(side * 0.11, -0.22, 0), Vector3(side * 0.15, -0.42, 0.1), Vector3(side * 0.13, -0.58, -0.04)] as Array[Vector3], [0.08, 0.06, 0.03] as Array[float], 6, hide, dark)
			b.limb([Vector3(0, -0.2, -0.14), Vector3(0, -0.45, -0.34), Vector3(0.1, -0.5, -0.62), Vector3(0.05, -0.3, -0.8)] as Array[Vector3], [0.06, 0.045, 0.03, 0.02] as Array[float], 5, hide, dark)
			b.crystal(Vector3(0.05, -0.3, -0.8), Vector3(0, 1, -0.4), 0.2, 0.06, dark, fire)
			b.ball(Vector3(0, 0.02, 0.17), Vector3(0.09, 0.11, 0.05), fire, fire, 6, 4)
		"wing":
			var skin := _g(Color(0.5, 0.12, 0.08))
			var bone := _g(Color(0.2, 0.05, 0.07))
			var tips: Array[Vector3] = [Vector3(0.75, 0.5, -0.1), Vector3(0.98, 0.12, -0.14), Vector3(0.8, -0.24, -0.1), Vector3(0.42, -0.4, -0.04)]
			b.limb([Vector3.ZERO, Vector3(0.4, 0.36, -0.05), tips[0]] as Array[Vector3], [0.05, 0.04, 0.0] as Array[float], 5, bone, bone)
			for i in 3:
				b.tri(Vector3(0.05, 0, 0), tips[i], tips[i + 1], skin, skin.lightened(0.15), skin.lightened(0.15))
				b.tri(Vector3(0.05, 0, -0.01), tips[i + 1], tips[i], skin, skin.lightened(0.15), skin.lightened(0.15))
				b.shaft(Vector3(0.05, 0, 0), tips[i + 1], 0.03, 0.0, 4, bone, bone)
		"link":
			for k in 6:
				b.shaft(Vector3(cos(TAU * k / 6.0) * 0.062, sin(TAU * k / 6.0) * 0.155, 0), Vector3(cos(TAU * (k + 1) / 6.0) * 0.062, sin(TAU * (k + 1) / 6.0) * 0.155, 0), 0.026, 0.026, 4, metal.lightened(0.3), metal.lightened(0.3))
		"shackle":
			# 몸을 두른 굵은 사슬 고리
			for i in 14:
				var turn := TAU * i / 14.0
				var at := Vector3(cos(turn), 0.12 * sin(turn * 2.0), sin(turn)) * 0.62
				var tilt := Basis(Vector3.UP, -turn) * Basis(Vector3.BACK, 0.0 if i % 2 == 0 else PI * 0.5)
				for k in 6:
					b.shaft(at + tilt * Vector3(sin(TAU * k / 6.0) * 0.05, cos(TAU * k / 6.0) * 0.07, 0).rotated(Vector3.UP, 0) + Vector3.ZERO, at + tilt * Vector3(sin(TAU * (k + 1) / 6.0) * 0.05, cos(TAU * (k + 1) / 6.0) * 0.07, 0), 0.03, 0.03, 4, trim, trim)
		"harpoon":
			b.shaft(Vector3(0, -0.7, 0), Vector3(0, 0.45, 0), 0.035, 0.04, 6, metal, metal.lightened(0.3))
			b.crystal(Vector3(0, 0.35, 0), Vector3.UP, 0.55, 0.11, metal.lightened(0.2), light)
			for i in 3:
				var turn := TAU * i / 3.0
				b.shaft(Vector3(0, 0.55, 0), Vector3(cos(turn) * 0.26, 0.28, sin(turn) * 0.26), 0.05, 0.0, 4, metal.lightened(0.3), light)
		"ward":
			# 시련의 수호석. 층층이 깎인 돌에 문양이 빛난다.
			var stone := _g(Color(0.24, 0.23, 0.3))
			b.shaft(Vector3(0, 0, 0), Vector3(0, 0.3, 0), 0.8, 0.62, 6, stone.darkened(0.3), stone)
			b.crystal(Vector3(0, 0.25, 0), Vector3.UP, 2.5, 0.52, stone, light)
			for i in 6:
				var turn := TAU * i / 6.0
				var out := Vector3(cos(turn), 0, sin(turn))
				b.crystal(out * 0.6 + Vector3.UP * 0.15, (Vector3.UP * 1.6 + out).normalized(), 0.7 + 0.25 * (i % 2), 0.13, stone, light)
				b.box(out * 0.47 + Vector3.UP * 1.3, Vector3(0.05, 0.6, 0.16), light, Basis(Vector3.UP, -turn))
			for i in 10:
				var a := TAU * i / 10.0
				b.shaft(Vector3(cos(a) * 0.95, 1.9, sin(a) * 0.95), Vector3(cos(a + 0.5) * 0.95, 1.95, sin(a + 0.5) * 0.95), 0.04, 0.04, 4, trim, light)
		"orb":
			b.ball(Vector3.ZERO, Vector3.ONE * 0.3, light, light, 10, 7)
			for k in 3:
				var tilt := Basis(Vector3.RIGHT, k * 1.05) * Basis(Vector3.BACK, k * 0.7)
				for i in 14:
					var a := TAU * i / 14.0
					var c := TAU * (i + 1) / 14.0
					b.shaft(tilt * Vector3(cos(a), 0, sin(a)) * 0.5, tilt * Vector3(cos(c), 0, sin(c)) * 0.5, 0.022, 0.022, 4, trim, trim)
		"anchor":
			b.crystal(Vector3(0, 0.0, 0), Vector3.UP, 1.5, 0.22, _g(Color(0.2, 0.18, 0.26)), light)
			for i in 4:
				var turn := TAU * i / 4.0
				var out := Vector3(cos(turn), 0, sin(turn))
				b.limb([Vector3.UP * 0.6, out * 0.45 + Vector3.UP * 0.5, out * 0.62] as Array[Vector3], [0.09, 0.07, 0.0] as Array[float], 5, metal, light)
			b.ball(Vector3(0, 1.05, 0), Vector3.ONE * 0.16, light, light, 7, 5)
		"sun":
			var gold := _g(Color(1.0, 0.72, 0.25), 1.6)
			b.ball(Vector3.ZERO, Vector3(0.24, 0.24, 0.1), gold, gold, 10, 6)
			for i in 8:
				var out := Vector3(cos(TAU * i / 8.0), sin(TAU * i / 8.0), 0)
				b.shaft(out * 0.3, out * 0.55, 0.07, 0.0, 4, gold, gold)
		"moon":
			var pale := _g(Color(0.45, 0.65, 1.0), 1.6)
			var points: Array[Vector3] = []
			for i in 9:
				var a := lerpf(-2.2, 2.2, i / 8.0)
				points.append(Vector3(-cos(a) * 0.36, sin(a) * 0.4, 0))
			b.limb(points, [0.0, 0.07, 0.12, 0.15, 0.17, 0.15, 0.12, 0.07, 0.0] as Array[float], 6, pale, pale)
		"stars":
			for i in 5:
				var a := TAU * i / 5.0
				var at := Vector3(cos(a), 0.06 * sin(a * 2.0), sin(a)) * 0.55
				for k in 3:
					var way := Vector3.UP.rotated(Vector3.RIGHT.rotated(Vector3.UP, a), PI * k / 3.0)
					b.shaft(at - way * 0.14, at, 0.0, 0.035, 4, light, light)
					b.shaft(at, at + way * 0.14, 0.035, 0.0, 4, light, light)
		"halo", "brokenhalo":
			# 진짜의 고리는 이어져 있고, 가짜는 세 군데가 끊겨 붉다.
			var whole := part[2] == "halo"
			var shine := _g(Color(1.0, 0.86, 0.45), 1.8) if whole else _g(Color(1.0, 0.4, 0.35), 1.6)
			for i in 24:
				if not whole and i % 8 >= 5:
					continue
				var a := TAU * i / 24.0
				var c := TAU * (i + 1) / 24.0
				b.shaft(Vector3(cos(a), 0, sin(a)) * 0.95, Vector3(cos(c), 0, sin(c)) * 0.95, 0.09, 0.09, 5, shine, shine)
			if whole:
				for i in 8:
					var out := Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0))
					b.crystal(out, out, 0.3, 0.07, shine, shine)
		"glint":
			# 맞받아칠 틈을 알리는 푸른 고리와 별빛
			var blue := _g(Color(0.35, 0.7, 1.0), 2.0)
			for i in 20:
				var a := TAU * i / 20.0
				var c := TAU * (i + 1) / 20.0
				b.shaft(Vector3(cos(a), 0, sin(a)), Vector3(cos(c), 0, sin(c)), 0.05, 0.05, 4, blue, blue)
			for i in 4:
				var out := Vector3(cos(TAU * i / 4.0), 0, sin(TAU * i / 4.0))
				b.crystal(out * 0.75, out, 0.6, 0.09, blue, _g(Color.WHITE, 2.0))
		"stake":
			b.shaft(Vector3(0, -0.4, 0), Vector3(0, 1.35, 0), 0.1, 0.19, 6, metal, metal.lightened(0.15))
			b.shaft(Vector3(0, 1.35, 0), Vector3(0, 1.55, 0), 0.3, 0.27, 8, metal, trim)
			for y in [0.45, 0.95]:
				b.shaft(Vector3(0, y, 0), Vector3(0, y + 0.1, 0), 0.23, 0.23, 8, trim, trim)
			for i in 4:
				var turn := TAU * i / 4.0
				b.limb([Vector3(cos(turn) * 0.2, 1.0, sin(turn) * 0.2), Vector3(cos(turn) * 0.42, 1.1, sin(turn) * 0.42), Vector3(cos(turn) * 0.5, 0.85, sin(turn) * 0.5)] as Array[Vector3], [0.05, 0.045, 0.0] as Array[float], 5, metal, light)
		"lance":
			# 물줄기를 꼬아 만든 창. 앞이 +Y
			b.crystal(Vector3(0, -0.5, 0), Vector3.UP, 1.7, 0.13, metal.lightened(0.2), light)
			for i in 3:
				var points: Array[Vector3] = []
				for k in 6:
					var turn := TAU * (i / 3.0 + k * 0.16)
					points.append(Vector3(cos(turn), 0, sin(turn)) * lerpf(0.34, 0.06, k / 5.0) + Vector3.UP * (-0.8 + k * 0.32))
				b.limb(points, [0.02, 0.05, 0.06, 0.055, 0.04, 0.0] as Array[float], 5, light, light)
		"drop":
			b.ball(Vector3(0, 0.08, 0), Vector3(0.17, 0.2, 0.17), light, light, 8, 6)
			b.shaft(Vector3(0, 0.02, 0), Vector3(0, -0.55, 0), 0.15, 0.0, 7, light, metal)
			for i in 3:
				var turn := TAU * i / 3.0
				var out := Vector3(cos(turn), 0, sin(turn))
				b.limb([out * 0.16, out * 0.3 + Vector3.DOWN * 0.16, out * 0.22 + Vector3.DOWN * 0.42] as Array[Vector3], [0.045, 0.035, 0.0] as Array[float], 5, trim, light)
		"mail":
			for i in 7:
				var turn := TAU * i / 7.0
				var at := Vector3(cos(turn) * 0.95, 0.75 + 0.35 * (i % 3), sin(turn) * 0.95)
				b.crystal(at, Vector3(0, 1, 0), 0.34, 0.085, metal, light)
				b.crystal(at, Vector3(0, -1, 0), 0.22, 0.085, metal, metal)
	return true


## 세트를 알아보게 하는 머리 장식. 모든 무기가 함께 쓴다.
static func crest(b: RegionProps.Brush, kit: String, at: Vector3, s: float, metal: Color, trim: Color, light: Color) -> void:
	match kit:
		"base":
			b.crystal(at - Vector3.UP * 0.12 * s, Vector3.UP, 0.3 * s, 0.1 * s, light, light)
		"bone":
			b.ball(at, Vector3(0.13, 0.14, 0.14) * s, metal, metal, 7, 5)
			b.box(at + Vector3(0, -0.13, 0.05) * s, Vector3(0.15, 0.09, 0.12) * s, metal)
			for x in [-0.055, 0.055]:
				b.ball(at + Vector3(x, 0.0, 0.12) * s, Vector3.ONE * 0.036 * s, light, light, 5, 3)
		"frost":
			for i in 5:
				var turn := TAU * i / 5.0
				b.crystal(at - Vector3.UP * 0.1 * s, Vector3(cos(turn) * 0.7, 1.0, sin(turn) * 0.7), 0.3 * s, 0.055 * s, trim, light)
			b.crystal(at - Vector3.UP * 0.12 * s, Vector3.UP, 0.42 * s, 0.075 * s, light, trim)
		"sunken":
			b.ball(at, Vector3.ONE * 0.12 * s, light, light, 8, 6)
			for side in [-1.0, 1.0]:
				b.limb([at + Vector3(side * 0.05, -0.16, 0) * s, at + Vector3(side * 0.2, -0.02, 0) * s, at + Vector3(side * 0.17, 0.18, 0) * s, at + Vector3(side * 0.26, 0.3, 0) * s] as Array[Vector3], [0.05 * s, 0.045 * s, 0.03 * s, 0.0] as Array[float], 5, trim, trim)
		"void":
			b.float_amount = 0.03
			b.crystal(at - Vector3.UP * 0.18 * s, Vector3(0.1, 1, 0), 0.38 * s, 0.09 * s, metal, light)
			for i in 4:
				var turn := TAU * i / 4.0 + 0.4
				b.crystal(at + Vector3(cos(turn) * 0.22, -0.08 + 0.05 * i, sin(turn) * 0.22) * s, Vector3(cos(turn), 1.4, sin(turn)), 0.18 * s, 0.04 * s, light, light)
			b.float_amount = 0.0
		"ash":
			b.ball(at, Vector3.ONE * 0.11 * s, light, light, 7, 5)
			for i in 8:
				var turn := TAU * i / 8.0
				var way := Vector3(cos(turn), sin(turn), 0)
				b.shaft(at + way * 0.14 * s, at + way * (0.32 if i % 2 == 0 else 0.23) * s, 0.04 * s, 0.0, 4, trim, light)
		"grove":
			b.ball(at, Vector3(0.09, 0.12, 0.09) * s, light, light, 6, 4)
			for i in 6:
				var turn := TAU * i / 6.0
				var way := Vector3(cos(turn), 0.5, sin(turn))
				b.tri(at + way.rotated(Vector3.UP, 0.5) * 0.08 * s, at + way * 0.28 * s, at + way.rotated(Vector3.UP, -0.5) * 0.08 * s, trim, light, trim)
				b.tri(at + way.rotated(Vector3.UP, -0.5) * 0.08 * s, at + way * 0.28 * s, at + way.rotated(Vector3.UP, 0.5) * 0.08 * s, trim, light, trim)
		"ink":
			# 먹을 머금은 붓끝
			b.shaft(at - Vector3.UP * 0.16 * s, at - Vector3.UP * 0.08 * s, 0.07 * s, 0.1 * s, 8, trim, trim)
			b.shaft(at - Vector3.UP * 0.08 * s, at + Vector3.UP * 0.06 * s, 0.1 * s, 0.13 * s, 9, light, light)
			b.shaft(at + Vector3.UP * 0.06 * s, at + Vector3(0.05, 0.36, 0) * s, 0.13 * s, 0.0, 9, metal, metal)
		"origin":
			for ring in 2:
				var turn := Basis(Vector3(1, 0, 0), PI * 0.5) if ring == 0 else Basis(Vector3(0.3, 0, 1).normalized(), 1.1)
				for i in 12:
					b.shaft(at + turn * Vector3(cos(TAU * i / 12.0), 0, sin(TAU * i / 12.0)) * (0.25 - ring * 0.07) * s, at + turn * Vector3(cos(TAU * (i + 1) / 12.0), 0, sin(TAU * (i + 1) / 12.0)) * (0.25 - ring * 0.07) * s, 0.024 * s, 0.024 * s, 4, trim, trim)
			b.crystal(at - Vector3.UP * 0.12 * s, Vector3.UP, 0.27 * s, 0.075 * s, light, light)


## 심연술사: 세 갈래 촉수가 장식을 움켜쥔 지팡이.
static func _scepter(b: RegionProps.Brush, kit: String, metal: Color, trim: Color, light: Color) -> void:
	b.limb([Vector3(0, -0.75, 0), Vector3(0.03, -0.3, 0.01), Vector3(-0.02, 0.2, 0), Vector3(0, 0.82, 0)] as Array[Vector3], [0.028, 0.045, 0.042, 0.055] as Array[float], 6, _g(GRIP), metal)
	for y in [-0.08, 0.1]:
		b.shaft(Vector3(0, y, 0), Vector3(0, y + 0.04, 0), 0.062, 0.062, 7, trim, trim)
	for i in 3:
		var turn := Basis(Vector3.UP, TAU * i / 3.0)
		var points: Array[Vector3] = []
		for p: Vector3 in [Vector3(0, 0.74, 0.02), Vector3(0, 0.88, 0.17), Vector3(0.05, 1.08, 0.25), Vector3(0.08, 1.3, 0.19), Vector3(0.02, 1.44, 0.05)]:
			points.append(turn * p)
		b.limb(points, [0.055, 0.052, 0.042, 0.028, 0.0] as Array[float], 6, metal, trim)
		b.ball(turn * Vector3(0.04, 1.06, 0.2), Vector3.ONE * 0.026, light, light, 5, 3)
	crest(b, kit, Vector3(0, 1.12, 0), 0.92, metal, trim, light)


## 그림자기사: 한쪽 날이 초승달처럼 굽은 대검.
static func _reaver(b: RegionProps.Brush, kit: String, metal: Color, trim: Color, light: Color) -> void:
	b.shaft(Vector3(0, -0.42, 0), Vector3(0, 0.12, 0), 0.036, 0.042, 6, _g(GRIP), _g(GRIP.lightened(0.12)))
	b.ball(Vector3(0, -0.46, 0), Vector3.ONE * 0.065, trim, light, 6, 4)
	for side in [-1.0, 1.0]:
		b.limb([Vector3(0, 0.12, 0), Vector3(side * 0.17, 0.15, 0), Vector3(side * 0.27, 0.27 if side > 0 else 0.05, 0)] as Array[Vector3], [0.055, 0.042, 0.0] as Array[float], 5, trim, trim)
	# 칼등은 곧고 칼날은 배가 부르다가 끝에서 되감긴다.
	var spine := [Vector2(-0.05, 0.16), Vector2(-0.08, 0.5), Vector2(-0.09, 0.9), Vector2(-0.04, 1.3), Vector2(0.1, 1.62), Vector2(0.3, 1.78)]
	var edge := [Vector2(0.1, 0.16), Vector2(0.17, 0.5), Vector2(0.23, 0.9), Vector2(0.27, 1.22), Vector2(0.29, 1.5), Vector2(0.3, 1.78)]
	var shine := light if kit != "base" else _g(metal.lightened(0.45), 0.0)
	for i in 5:
		for z in [-1.0, 1.0]:
			var a := Vector3(spine[i].x, spine[i].y, z * 0.035)
			var c := Vector3(spine[i + 1].x, spine[i + 1].y, z * 0.035 * (1.0 if i < 4 else 0.0))
			var e := Vector3(edge[i].x, edge[i].y, 0)
			var f := Vector3(edge[i + 1].x, edge[i + 1].y, 0)
			var m := a.lerp(e, 0.72) + Vector3(0, 0, z * 0.006)
			var n := c.lerp(f, 0.72)
			for face: Array in [[a, m, n, metal, metal], [a, n, c, metal, metal], [m, e, f, shine, shine], [m, f, n, shine, shine]]:
				if z > 0:
					b.tri(face[0], face[2], face[1], face[3], face[4], face[3])
				else:
					b.tri(face[0], face[1], face[2], face[3], face[3], face[4])
		b.tri(Vector3(spine[i].x, spine[i].y, -0.035), Vector3(spine[i + 1].x, spine[i + 1].y, 0.035), Vector3(spine[i].x, spine[i].y, 0.035), metal, metal, metal)
		b.tri(Vector3(spine[i].x, spine[i].y, -0.035), Vector3(spine[i + 1].x, spine[i + 1].y, -0.035), Vector3(spine[i + 1].x, spine[i + 1].y, 0.035), metal, metal, metal)
	match kit:
		"bone":
			for i in 5:
				b.shaft(Vector3(-0.07, 0.36 + i * 0.22, 0), Vector3(-0.2, 0.44 + i * 0.22, 0), 0.035, 0.0, 4, metal, metal)
		"frost":
			for i in 4:
				b.crystal(Vector3(-0.07, 0.4 + i * 0.26, 0), Vector3(-1, 0.8, 0), 0.24 - i * 0.03, 0.045, trim, light)
		"sunken":
			for i in 5:
				b.ball(Vector3(-0.1, 0.36 + i * 0.2, 0), Vector3(0.05, 0.06, 0.05) * (1.2 - i * 0.12), trim, trim, 5, 3)
		"void":
			b.float_amount = 0.03
			for i in 4:
				b.crystal(Vector3(-0.22 - 0.03 * (i % 2), 0.45 + i * 0.27, 0), Vector3(0.2, 1, 0), 0.2, 0.04, light, light)
			b.float_amount = 0.0
		"ash":
			for i in 4:
				b.box(Vector3(0.05, 0.4 + i * 0.26, 0), Vector3(0.14, 0.03, 0.085), light, Basis(Vector3.BACK, 0.5 - 0.35 * (i % 2)))
		"grove":
			b.limb([Vector3(-0.05, 0.14, 0.05), Vector3(0.12, 0.5, 0.05), Vector3(-0.1, 0.86, 0.05), Vector3(0.14, 1.2, 0.05), Vector3(0.05, 1.5, 0.04)] as Array[Vector3], [0.035, 0.032, 0.028, 0.02, 0.0] as Array[float], 5, trim, light)
		"ink":
			for i in 3:
				b.limb([Vector3(-0.02, 0.4 + i * 0.4, 0.045), Vector3(0.09, 0.48 + i * 0.4, 0.05), Vector3(0.02, 0.6 + i * 0.4, 0.045)] as Array[Vector3], [0.012, 0.035, 0.0] as Array[float], 4, light, light)
		"origin":
			for i in 5:
				b.crystal(Vector3(0.04 + i * 0.012, 0.36 + i * 0.24, 0), Vector3.UP, 0.13, 0.05, trim, light)
	crest(b, kit, Vector3(0, 0.2, 0), 0.42, metal, trim, light)


## 흑마법사: 펼친 채 떠 있는 금서와 손목 사슬.
static func _tome(b: RegionProps.Brush, kit: String, metal: Color, trim: Color, light: Color) -> void:
	var page := _g(Color(0.86, 0.8, 0.66), 0.0)
	b.shaft(Vector3(0, -0.1, 0), Vector3(0, 0.16, 0), 0.03, 0.045, 6, _g(GRIP), trim)
	for side in [-1.0, 1.0]:
		var turn := Basis(Vector3.BACK, side * -0.32)
		b.box(Vector3(side * 0.2, 0.27, 0), Vector3(0.4, 0.045, 0.52), metal, turn)
		b.box(Vector3(side * 0.19, 0.305, 0), Vector3(0.35, 0.05, 0.46), page, turn)
		for z in [-0.23, 0.23]:
			b.box(Vector3(side * 0.37, 0.325, z), Vector3(0.09, 0.06, 0.09), trim, turn)
		for i in 4:
			b.box(Vector3(side * 0.19, 0.335, -0.14 + i * 0.095), Vector3(0.24 - 0.04 * (i % 2), 0.012, 0.022), light, turn)
	b.box(Vector3(0, 0.235, 0), Vector3(0.07, 0.07, 0.54), trim)
	b.float_amount = 0.05
	crest(b, kit, Vector3(0, 0.66, 0), 0.85, metal, trim, light)
	b.float_amount = 0.0


## 사슬잡이: 사슬 끝에 달아 던지는 갈고리 낫.
static func _hook(b: RegionProps.Brush, kit: String, metal: Color, trim: Color, light: Color) -> void:
	b.shaft(Vector3(0, -0.34, 0), Vector3(0, 0.4, 0), 0.034, 0.04, 6, _g(GRIP), metal)
	b.shaft(Vector3(0, 0.36, 0), Vector3(0, 0.52, 0), 0.075, 0.06, 6, trim, trim)
	var points: Array[Vector3] = []
	for i in 9:
		var a := lerpf(-0.2, 3.5, i / 8.0)
		points.append(Vector3(0.3 - cos(a) * 0.3, 0.5 + sin(a) * 0.34, 0))
	b.limb(points, [0.06, 0.068, 0.066, 0.06, 0.054, 0.046, 0.036, 0.022, 0.0] as Array[float], 5, metal, light if kit != "base" else _g(metal.lightened(0.4)))
	b.shaft(Vector3(-0.02, 0.56, 0), Vector3(-0.26, 0.66, 0), 0.055, 0.0, 4, metal, trim)
	# 자루 끝에서 늘어진 사슬 고리
	for i in 5:
		var at := Vector3(0.03 * sin(i * 1.7), -0.4 - i * 0.1, 0.02 * cos(i * 2.1))
		var turn := Basis(Vector3.UP, PI * 0.5 * (i % 2))
		for k in 6:
			b.shaft(at + turn * Vector3(cos(TAU * k / 6.0) * 0.036, sin(TAU * k / 6.0) * 0.062, 0), at + turn * Vector3(cos(TAU * (k + 1) / 6.0) * 0.036, sin(TAU * (k + 1) / 6.0) * 0.062, 0), 0.014, 0.014, 4, trim, trim)
	crest(b, kit, Vector3(0, 0.5, 0), 0.45, metal, trim, light)
