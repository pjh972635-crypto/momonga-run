class_name TerraceProps
## 2층의 가장자리와 계단 어귀. 지역마다 다른 재료로 만든다.
## 가장자리는 X로 4m, +Z가 낭떠러지 바깥이다. 뛰어내릴 수 있도록 낮게 둔다.

const STONE := Color(0.42, 0.42, 0.52)
const IRON := Color(0.2, 0.2, 0.25)
const BRASS := Color(0.8, 0.58, 0.26)
const BONE := Color(0.82, 0.78, 0.66)
const BARK := Color(0.3, 0.22, 0.15)
const MOSS := Color(0.42, 0.62, 0.2)
const EMBER := Color(1.0, 0.42, 0.1)
const GOLD := Color(1.0, 0.82, 0.42)
const NIGHT := Color(0.2, 0.22, 0.38)


## 디딤돌: 챌판, 윗면, 밟는 코의 색. 코의 알파는 빛나는 정도.
const STEPS := {
	"crypt": [Color(0.3, 0.29, 0.36), Color(0.5, 0.48, 0.56), Color(0.74, 0.68, 0.62, 0.0)],
	"frost": [Color(0.3, 0.4, 0.55), Color(0.62, 0.74, 0.88), Color(0.9, 0.97, 1.0, 0.15)],
	"sunken": [Color(0.16, 0.34, 0.34), Color(0.36, 0.6, 0.55), Color(0.85, 0.8, 0.6, 0.05)],
	"void": [Color(0.13, 0.11, 0.17), Color(0.33, 0.29, 0.4), Color(0.66, 0.5, 0.8, 0.45)],
	"ash": [Color(0.2, 0.16, 0.15), Color(0.42, 0.35, 0.32), Color(1.0, 0.5, 0.18, 0.45)],
	"grove": [Color(0.2, 0.15, 0.1), Color(0.42, 0.33, 0.2), Color(0.48, 0.56, 0.36, 0.04)],
	"ink": [Color(0.12, 0.12, 0.13), Color(0.62, 0.59, 0.52), Color(0.6, 0.13, 0.1, 0.1)],
	"origin": [Color(0.14, 0.145, 0.19), Color(0.36, 0.37, 0.45), Color(0.84, 0.73, 0.48, 0.3)],
}


## 계단 한 단. 윗면이 y=0, -Z가 밟는 코다. 폭 4m, 깊이 0.6m, 높이 0.3m.
static func _step(b: RegionProps.Brush, tones: Array) -> void:
	b.box(Vector3(0, -0.17, 0.03), Vector3(4.0, 0.3, 0.58), _g(tones[0]))
	# 돌 석 장을 조금씩 어긋나게 얹는다.
	var from := -2.0
	for wide: float in [1.25, 1.55, 1.2]:
		var tone: Color = tones[1]
		b.box(Vector3(from + wide * 0.5, -0.035, 0.0), Vector3(wide - 0.05, 0.07, 0.62), _g(tone.lightened(b.rng.randf_range(0.0, 0.09))))
		from += wide
	var lip: Color = tones[2]
	b.box(Vector3(0, -0.03, -0.29), Vector3(3.96, 0.075, 0.07), lip)


static func _g(color: Color, amount := 0.0) -> Color:
	return Color(color.r, color.g, color.b, amount)


## 그렸으면 true.
static func draw(b: RegionProps.Brush, piece: String) -> bool:
	if piece.begins_with("step_"):
		_step(b, STEPS[piece.trim_prefix("step_")])
		return true
	match piece:
		"ledge_crypt":
			b.box(Vector3(0, 0.07, -0.12), Vector3(4.0, 0.16, 0.34), _g(STONE.lightened(0.12)))
			for x in [-1.6, -0.55, 0.55, 1.6]:
				b.box(Vector3(x, 0.26, -0.12), Vector3(0.2, 0.26, 0.2), _g(STONE))
				b.shaft(Vector3(x, 0.39, -0.12), Vector3(x, 0.56, -0.12), 0.1, 0.0, 4, _g(BONE), _g(BONE.lightened(0.2)))
			_chain(b, [-1.6, -0.55, 0.55, 1.6], 0.4, 0.16, IRON.lightened(0.15))
		"ledge_frost":
			b.box(Vector3(0, 0.06, -0.12), Vector3(4.0, 0.14, 0.36), _g(RegionProps.SNOW, 0.05))
			for i in 9:
				var x := -1.8 + i * 0.45 + b.rng.randf_range(-0.12, 0.12)
				var long := b.rng.randf_range(0.35, 1.05)
				b.shaft(Vector3(x, 0.05, 0.08), Vector3(x, 0.05 - long, 0.12), 0.11, 0.0, 5, _g(RegionProps.ICE, 0.35), _g(RegionProps.ICE.lightened(0.3), 0.6))
			for x in [-1.75, 1.7]:
				b.crystal(Vector3(x, 0.05, -0.15), Vector3(0.12, 1, 0.1), 0.55, 0.13, _g(RegionProps.ICE_DEEP, 0.2), _g(RegionProps.ICE, 0.6))
		"ledge_sunken":
			b.box(Vector3(0, 0.07, -0.12), Vector3(4.0, 0.16, 0.36), _g(RegionProps.SAND))
			for i in 7:
				var x := -1.75 + i * 0.58
				b.ball(Vector3(x, 0.17, -0.1), Vector3(0.16, 0.12, 0.16), _g(Color(0.85, 0.42, 0.4)), _g(Color(1.0, 0.68, 0.55), 0.12), 6, 3)
			for i in 6:
				var x := -1.7 + i * 0.66 + b.rng.randf_range(-0.15, 0.15)
				b.shaft(Vector3(x, 0.08, 0.1), Vector3(x + 0.08, -b.rng.randf_range(0.5, 1.2), 0.16), 0.07, 0.02, 4, _g(Color(0.12, 0.42, 0.32)), _g(Color(0.25, 0.75, 0.5), 0.2), 0.0, 0.0, 0.07)
		"ledge_void":
			for i in 8:
				var x := -1.75 + i * 0.5
				b.box(Vector3(x, 0.05, -0.12), Vector3(0.44, 0.13 + b.rng.randf_range(0.0, 0.08), 0.34), _g(RegionProps.VOID.lightened(0.12)), Basis(Vector3.UP, b.rng.randf_range(-0.12, 0.12)))
			b.box(Vector3(0, 0.0, 0.07), Vector3(4.0, 0.05, 0.05), _g(RegionProps.RIFT, 1.0))
			b.float_amount = 0.08
			for i in 5:
				b.crystal(Vector3(-1.6 + i * 0.8, -b.rng.randf_range(0.5, 1.3), 0.28), Vector3(b.rng.randf_range(-0.4, 0.4), 1, 0.2), 0.34, 0.09, _g(RegionProps.VOID, 0.1), _g(RegionProps.RIFT, 0.8))
			b.float_amount = 0.0
		"ledge_ash":
			b.box(Vector3(0, 0.05, -0.12), Vector3(4.0, 0.13, 0.36), _g(Color(0.24, 0.21, 0.2)))
			for x in [-1.85, -0.62, 0.62, 1.85]:
				b.shaft(Vector3(x, 0.1, -0.12), Vector3(x, 0.6, -0.12 + b.rng.randf_range(-0.06, 0.06)), 0.07, 0.05, 5, _g(IRON), _g(EMBER, 0.35))
			b.shaft(Vector3(-1.85, 0.46, -0.12), Vector3(0.62, 0.42, -0.12), 0.04, 0.04, 4, _g(IRON), _g(IRON.lightened(0.1)))
			b.shaft(Vector3(0.62, 0.42, -0.12), Vector3(1.5, 0.14, 0.12), 0.04, 0.03, 4, _g(IRON), _g(EMBER, 0.5))
			for i in 5:
				b.box(Vector3(-1.5 + i * 0.75, -b.rng.randf_range(0.2, 1.3), 0.05), Vector3(0.3, 0.035, 0.05), _g(EMBER, 1.0), Basis(Vector3.BACK, b.rng.randf_range(-0.9, 0.9)))
		"ledge_grove":
			for i in 3:
				var y := 0.08 + 0.05 * i
				b.shaft(Vector3(-2.0, y, -0.2 + 0.12 * i), Vector3(2.0, y + b.rng.randf_range(-0.05, 0.05), -0.2 + 0.12 * i), 0.12, 0.1, 6, _g(BARK), _g(BARK.lightened(0.12)), 0.8)
			for i in 7:
				var x := -1.8 + i * 0.6 + b.rng.randf_range(-0.15, 0.15)
				var long := b.rng.randf_range(0.6, 1.6)
				b.shaft(Vector3(x, 0.1, 0.05), Vector3(x + b.rng.randf_range(-0.25, 0.25), 0.1 - long, 0.2), 0.08, 0.02, 5, _g(BARK), _g(MOSS), 0.4, 0.0, 0.03)
				if i % 2 == 0:
					b.ball(Vector3(x, 0.2, -0.1), Vector3(0.15, 0.1, 0.15), _g(MOSS.darkened(0.2)), _g(Color(0.7, 1.0, 0.4), 0.5), 6, 3)
		"ledge_ink":
			# 기와를 얹은 단 끝
			b.box(Vector3(0, 0.05, -0.1), Vector3(4.0, 0.12, 0.42), _g(InkProps.INK))
			for i in 9:
				var x := -1.78 + i * 0.445
				b.shaft(Vector3(x, 0.15, -0.26), Vector3(x, 0.07, 0.17), 0.075, 0.09, 5, _g(InkProps.INK.lightened(0.05)), _g(InkProps.INK.lightened(0.14)))
			b.box(Vector3(0, -0.32, 0.03), Vector3(4.0, 0.05, 0.05), _g(InkProps.SEAL))
		"post_ink":
			b.box(Vector3(0, 0.12, 0), Vector3(0.42, 0.24, 0.42), _g(InkProps.WASH.darkened(0.3)))
			b.shaft(Vector3(0, 0.24, 0), Vector3(0, 0.8, 0), 0.09, 0.08, 6, _g(InkProps.WOOD), _g(InkProps.WOOD))
			b.box(Vector3(0, 0.98, 0), Vector3(0.3, 0.34, 0.3), _g(Color(0.95, 0.75, 0.5), 0.9))
			for x in [-0.15, 0.15]:
				for z in [-0.15, 0.15]:
					b.box(Vector3(x, 0.98, z), Vector3(0.05, 0.38, 0.05), _g(InkProps.INK))
			b.shaft(Vector3(0, 1.16, 0), Vector3(0, 1.36, 0), 0.34, 0.03, 4, _g(InkProps.INK), _g(InkProps.INK))
		"ledge_origin":
			b.box(Vector3(0, 0.06, -0.12), Vector3(4.0, 0.14, 0.36), _g(NIGHT))
			b.box(Vector3(0, 0.13, 0.03), Vector3(4.0, 0.03, 0.05), _g(GOLD, 0.9))
			b.box(Vector3(0, -0.55, 0.05), Vector3(4.0, 0.03, 0.04), _g(GOLD, 0.7))
			b.float_amount = 0.05
			for x in [-1.5, 0.0, 1.5]:
				b.crystal(Vector3(x, 0.34, -0.12), Vector3.UP, 0.3, 0.09, _g(GOLD, 0.5), _g(GOLD.lightened(0.3), 1.0))
				b.shaft(Vector3(x, 0.34, -0.12), Vector3(x, 0.2, -0.12), 0.08, 0.0, 6, _g(GOLD, 0.5), _g(GOLD, 0.9))
			b.float_amount = 0.0
		"post_crypt":
			b.box(Vector3(0, 0.2, 0), Vector3(0.5, 0.4, 0.5), _g(STONE.lightened(0.08)))
			b.shaft(Vector3(0, 0.4, 0), Vector3(0, 1.0, 0), 0.17, 0.13, 6, _g(STONE), _g(STONE.lightened(0.12)))
			b.ball(Vector3(0, 1.18, 0), Vector3(0.2, 0.22, 0.22), _g(BONE.darkened(0.15)), _g(BONE), 7, 4)
			for x in [-0.08, 0.08]:
				b.ball(Vector3(x, 1.18, -0.19), Vector3(0.05, 0.055, 0.04), _g(Color(1.0, 0.5, 0.15), 1.0), _g(Color(1.0, 0.7, 0.3), 1.0), 5, 3)
		"post_frost":
			b.box(Vector3(0, 0.18, 0), Vector3(0.46, 0.36, 0.46), _g(RegionProps.SLATE.lightened(0.1)))
			b.cluster(4, 0.16, Vector2(0.6, 0.95), Vector2(0.12, 0.17), _g(RegionProps.ICE_DEEP, 0.3), _g(RegionProps.ICE, 0.85))
		"post_sunken":
			b.shaft(Vector3.ZERO, Vector3(0, 0.7, 0), 0.27, 0.18, 7, _g(RegionProps.REEF), _g(RegionProps.REEF.lightened(0.15)), 0.5)
			b.ball(Vector3(0, 0.86, 0), Vector3(0.3, 0.14, 0.3), _g(Color(0.75, 0.6, 0.55)), _g(Color(1.0, 0.85, 0.78)), 8, 3)
			b.ball(Vector3(0, 1.04, 0), Vector3(0.15, 0.15, 0.15), _g(Color(0.6, 1.0, 0.95), 0.9), _g(Color(0.85, 1.0, 1.0), 1.0), 7, 4)
		"post_void":
			b.shaft(Vector3.ZERO, Vector3(0, 0.55, 0), 0.26, 0.12, 5, _g(RegionProps.VOID.lightened(0.1)), _g(RegionProps.VOID.lightened(0.2)), 0.4)
			b.float_amount = 0.1
			b.crystal(Vector3(0, 0.75, 0), Vector3(0.1, 1, 0), 0.62, 0.16, _g(RegionProps.RIFT, 0.6), _g(RegionProps.RIFT.lightened(0.2), 1.0))
			b.float_amount = 0.0
		"post_ash":
			b.box(Vector3(0, 0.16, 0), Vector3(0.5, 0.32, 0.5), _g(Color(0.26, 0.22, 0.21)))
			b.shaft(Vector3(0, 0.32, 0), Vector3(0, 0.8, 0), 0.1, 0.26, 7, _g(IRON), _g(IRON.lightened(0.12)))
			b.mound(0.25, 0.2, 6, _g(EMBER, 0.9), _g(Color(1.0, 0.8, 0.35), 1.0), Vector3(0, 0.8, 0))
		"post_grove":
			b.shaft(Vector3.ZERO, Vector3(0.05, 0.75, 0), 0.24, 0.1, 6, _g(BARK), _g(BARK.lightened(0.15)), 0.9)
			b.ball(Vector3(0.05, 0.82, 0), Vector3(0.36, 0.2, 0.36), _g(Color(0.34, 0.52, 0.3), 0.15), _g(Color(0.72, 0.84, 0.52), 0.45), 8, 4)
		"post_origin":
			b.shaft(Vector3.ZERO, Vector3(0, 0.6, 0), 0.24, 0.16, 6, _g(NIGHT), _g(NIGHT.lightened(0.15)))
			b.shaft(Vector3(0, 0.6, 0), Vector3(0, 0.66, 0), 0.24, 0.24, 6, _g(GOLD, 0.8), _g(GOLD, 0.8))
			b.float_amount = 0.07
			b.ball(Vector3(0, 1.02, 0), Vector3(0.17, 0.17, 0.17), _g(GOLD, 0.9), _g(Color(1.0, 0.95, 0.8), 1.0), 8, 5)
			b.float_amount = 0.0
		_:
			return false
	return true


## 말뚝 사이에 늘어진 사슬.
static func _chain(b: RegionProps.Brush, posts: Array, height: float, sag: float, color: Color) -> void:
	for i in posts.size() - 1:
		var points: Array[Vector3] = []
		for k in 7:
			var t := k / 6.0
			points.append(Vector3(lerpf(posts[i], posts[i + 1], t), height - sag * 4.0 * t * (1.0 - t), -0.12))
		b.tube(points, 0.028, 0.028, 4, _g(color), _g(color))
