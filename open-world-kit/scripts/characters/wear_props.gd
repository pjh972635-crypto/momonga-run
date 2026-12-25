class_name WearProps
## 몸에 걸치는 장식을 코드로 만든다. 뼈의 +Y가 바깥(몸에서 멀어지는 쪽)을 향한다.
## 색은 부를 때 정하므로 같은 모양을 재질만 바꿔 여러 장비가 쓴다.

const STEEL := Color(0.62, 0.66, 0.72)
const GOLD := Color(0.95, 0.72, 0.3)
const LEATHER := Color(0.45, 0.28, 0.18)
const BONE := Color(0.86, 0.82, 0.7)

static var _cache: Dictionary[String, ArrayMesh] = {}


static func node(piece: String, base: Color, trim: Color, glow := 0.0, scale := 1.0) -> MeshInstance3D:
	if piece.begins_with(RegionProps.PREFIX):
		return RegionProps.node(piece, scale)
	if piece.begins_with(SetProps.PREFIX):
		var made := MeshInstance3D.new()
		made.mesh = SetProps.mesh(piece)
		made.material_override = RegionProps.material(0.45)
		made.scale = Vector3.ONE * scale
		return made
	var key := "%s|%s|%s|%s" % [piece, base.to_html(), trim.to_html(), glow]
	if not _cache.has(key):
		var brush := RegionProps.Brush.new(hash(piece))
		_draw(brush, piece, Color(base, 0.0), Color(trim, glow))
		_cache[key] = brush.finish()
	var instance := MeshInstance3D.new()
	instance.mesh = _cache[key]
	instance.material_override = RegionProps.material(0.45)
	instance.scale = Vector3.ONE * scale
	return instance


static func _draw(b: RegionProps.Brush, piece: String, base: Color, trim: Color) -> void:
	match piece:
		"pauldron":
			b.mound(0.25, 0.19, 8, base.darkened(0.15), base, Vector3(0, -0.02, 0))
			_ring(b, Vector3(0, 0.0, 0), 0.25, 0.035, 8, trim)
		"pauldron_heavy":
			b.mound(0.31, 0.26, 8, base.darkened(0.15), base, Vector3(0, -0.02, 0))
			b.mound(0.24, 0.2, 8, base, base.lightened(0.12), Vector3(0, 0.08, 0))
			_ring(b, Vector3(0, 0.0, 0), 0.31, 0.045, 8, trim)
			b.crystal(Vector3(0, 0.24, 0), Vector3.UP, 0.16, 0.05, trim, trim)
		"fur":
			for i in 11:
				var angle := TAU * i / 11.0
				var out := Vector3(sin(angle), 0, cos(angle))
				b.shaft(out * 0.13 + Vector3.UP * 0.05, out * 0.37 + Vector3.UP * b.rng.randf_range(-0.08, 0.06), 0.13, 0.0, 4, base, base.lightened(0.18))
			b.mound(0.25, 0.17, 8, base, base.lightened(0.1))
		"skull":
			b.box(Vector3(0, 0.2, 0.02), Vector3(0.26, 0.2, 0.27), base)
			b.box(Vector3(0, 0.1, 0.1), Vector3(0.18, 0.1, 0.14), base.darkened(0.1))
			for x in [-0.065, 0.065]:
				b.box(Vector3(x, 0.19, 0.155), Vector3(0.07, 0.07, 0.03), trim)
		"leaves":
			for i in 8:
				var angle := TAU * i / 8.0
				var out := Vector3(sin(angle), 0, cos(angle))
				var tint := base if i % 2 == 0 else trim
				b.tri(out.rotated(Vector3.UP, 0.4) * 0.12 + Vector3.UP * 0.14, out * 0.4, out.rotated(Vector3.UP, -0.4) * 0.12 + Vector3.UP * 0.14, tint, tint.lightened(0.2), tint)
			b.mound(0.17, 0.17, 6, base, trim)
		"bracer":
			b.shaft(Vector3(0, 0.02, 0), Vector3(0, 0.24, 0), 0.19, 0.16, 8, base, base.lightened(0.08))
			_ring(b, Vector3(0, 0.03, 0), 0.19, 0.03, 8, trim)
		"greave":
			# 종아리뼈는 아래를 향한다. y가 클수록 발 쪽이다.
			b.shaft(Vector3(0, 0.03, 0.02), Vector3(0, 0.19, 0.03), 0.145, 0.17, 8, base.lightened(0.08), base.darkened(0.12))
			_ring(b, Vector3(0, 0.03, 0.02), 0.145, 0.022, 8, trim)
			b.crystal(Vector3(0, 0.08, 0.17), Vector3.UP, 0.1, 0.04, trim, trim)
		"quiver":
			b.shaft(Vector3(-0.26, -0.32, -0.42), Vector3(0.3, 0.18, -0.5), 0.1, 0.135, 8, base.darkened(0.2), base)
			b.shaft(Vector3(0.26, 0.145, -0.495), Vector3(0.33, 0.21, -0.505), 0.15, 0.15, 8, trim, trim)
			for i in 5:
				var foot := Vector3(0.26 + (i % 3) * 0.05, 0.2 - (i % 3) * 0.05, -0.55 + (i % 2) * 0.09)
				var tip := foot + Vector3(0.3 + i * 0.012, 0.25 - (i % 2) * 0.05, -0.02)
				b.shaft(foot, tip, 0.014, 0.014, 4, LEATHER, LEATHER)
				b.tri(tip + Vector3(-0.09, 0.02, 0), tip + Vector3(0.05, 0.1, 0), tip + Vector3(0.0, -0.1, 0), trim, trim, trim)
				b.tri(tip + Vector3(-0.05, 0, -0.07), tip + Vector3(0.05, 0.04, 0), tip + Vector3(-0.05, 0, 0.07), trim, trim, trim)
		"sheaths":
			for side in [-1.0, 1.0]:
				b.shaft(Vector3(side * 0.3, -0.26, -0.33), Vector3(side * -0.24, 0.32, -0.37), 0.035, 0.06, 5, base, base.lightened(0.1))
				b.shaft(Vector3(side * -0.24, 0.32, -0.37), Vector3(side * -0.36, 0.45, -0.38), 0.03, 0.036, 5, LEATHER, LEATHER)
				b.crystal(Vector3(side * -0.36, 0.45, -0.38), Vector3(side * -0.6, 0.7, 0), 0.07, 0.045, trim, trim)
		"sunburst":
			for i in 16:
				var a := TAU * i / 16.0
				var c := TAU * (i + 1) / 16.0
				var mid := Vector3(0, 0.62, -0.42)
				var out := Vector3(sin(a), cos(a), 0)
				b.shaft(mid + out * 0.44, mid + Vector3(sin(c), cos(c), 0) * 0.44, 0.028, 0.028, 5, base, base)
				if i % 2 == 0:
					b.shaft(mid + out * 0.47, mid + out * (0.72 if i % 4 == 0 else 0.6), 0.035, 0.0, 4, trim, trim)
		"mantle":
			for i in 6:
				var x := -0.34 + i * 0.136
				var top_a := Vector3(x * 0.8, 0.36, -0.27)
				var top_b := Vector3((x + 0.136) * 0.8, 0.36, -0.27)
				var low_a := Vector3(x * 1.25, -0.34, -0.46 - 0.05 * (i % 2))
				var low_b := Vector3((x + 0.136) * 1.25, -0.34, -0.46 - 0.05 * ((i + 1) % 2))
				b.tri(top_a, low_a, top_b, base, base.darkened(0.3), base)
				b.tri(top_b, low_a, low_b, base, base.darkened(0.3), base.darkened(0.3))
				b.shaft(low_a, low_b, 0.022, 0.022, 4, trim, trim)
			b.shaft(Vector3(-0.3, 0.36, -0.26), Vector3(0.3, 0.36, -0.26), 0.035, 0.035, 5, trim, trim)
		"fangs":
			for i in 9:
				var angle := lerpf(-1.25, 1.25, i / 8.0)
				var out := Vector3(sin(angle), 0, cos(angle))
				b.shaft(out * 0.33 + Vector3.UP * 0.3, out * 0.4 + Vector3.UP * (0.08 if i % 2 == 0 else 0.15), 0.045, 0.0, 4, base, base.lightened(0.15))
			_ring(b, Vector3(0, 0.31, 0), 0.32, 0.03, 10, trim)
		"tome":
			b.float_amount = 0.07
			var turn := Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, 0.35)
			b.box(Vector3(-0.62, 0.42, -0.34), Vector3(0.36, 0.44, 0.11), base, turn)
			b.box(Vector3(-0.62, 0.42, -0.34), Vector3(0.33, 0.47, 0.07), BONE, turn)
			b.box(Vector3(-0.62, 0.42, -0.34), Vector3(0.13, 0.13, 0.14), trim, turn * Basis(Vector3.BACK, PI * 0.25))
		"amulet":
			b.shaft(Vector3(-0.17, 0.33, 0.24), Vector3(0, 0.17, 0.33), 0.014, 0.014, 4, GOLD, GOLD)
			b.shaft(Vector3(0.17, 0.33, 0.24), Vector3(0, 0.17, 0.33), 0.014, 0.014, 4, GOLD, GOLD)
			b.crystal(Vector3(0, 0.17, 0.345), Vector3.DOWN, 0.13, 0.055, trim, trim)
			b.crystal(Vector3(0, 0.17, 0.345), Vector3.UP, 0.05, 0.055, trim, trim)
		"charm":
			b.float_amount = 0.05
			b.crystal(Vector3(0.6, 0.42, -0.12), Vector3.UP, 0.12, 0.06, trim, trim)
			b.crystal(Vector3(0.6, 0.42, -0.12), Vector3.DOWN, 0.09, 0.06, trim, trim)
			_ring(b, Vector3(0.6, 0.42, -0.12), 0.115, 0.012, 12, GOLD)
		"scarf":
			for x in [-0.09, 0.09]:
				b.blade(Vector3(x, 0.36, -0.3), -0.85 - absf(x), 0.11, Vector3(x * 0.8, 0, -0.34), base, base.darkened(0.25), 0.11)
			_ring(b, Vector3(0, 0.36, 0), 0.3, 0.075, 9, base)
		"stole":
			for x in [-0.16, 0.16]:
				b.box(Vector3(x, 0.12, 0.3), Vector3(0.12, 0.62, 0.04), base)
				b.box(Vector3(x, -0.12, 0.325), Vector3(0.12, 0.05, 0.03), trim)
				b.box(Vector3(x, 0.12, 0.325), Vector3(0.035, 0.13, 0.02), trim)
				b.box(Vector3(x, 0.14, 0.325), Vector3(0.09, 0.035, 0.02), trim)
		"elements":
			b.float_amount = 0.09
			for i in 3:
				var angle := TAU * i / 3.0 + 0.5
				var tone: Color = [Color(1.0, 0.42, 0.14, 1.6), Color(0.45, 0.8, 1.0, 1.5), Color(1.0, 0.86, 0.32, 1.6)][i]
				var at := Vector3(sin(angle), 0.1, cos(angle)) * 0.82
				b.crystal(at, Vector3.UP, 0.2, 0.075, tone, tone)
				b.crystal(at, Vector3.DOWN, 0.15, 0.075, tone, tone)
		"circlet":
			_ring(b, Vector3.ZERO, 0.475, 0.034, 14, base)
			b.crystal(Vector3(0, -0.02, 0.475), Vector3.UP, 0.2, 0.07, trim, trim)
		"crown_gold":
			_ring(b, Vector3.ZERO, 0.42, 0.06, 12, base)
			for i in 8:
				var angle := TAU * i / 8.0
				var out := Vector3(sin(angle), 0, cos(angle))
				b.shaft(out * 0.42, out * 0.48 + Vector3.UP * (0.3 if i % 2 == 0 else 0.18), 0.08, 0.0, 4, base, base.lightened(0.2))
				if i % 2 == 0:
					b.crystal(out * 0.45 - Vector3.UP * 0.05, Vector3.UP, 0.12, 0.05, trim, trim)
		"horns":
			for side in [-1.0, 1.0]:
				var points: Array[Vector3] = [Vector3(side * 0.4, 0, 0), Vector3(side * 0.66, 0.1, 0.02), Vector3(side * 0.78, 0.34, 0.08), Vector3(side * 0.7, 0.58, 0.2)]
				b.tube(points, 0.13, 0.015, 6, base, trim)
		"antlers":
			for side in [-1.0, 1.0]:
				var points: Array[Vector3] = [Vector3(side * 0.24, 0, 0), Vector3(side * 0.42, 0.28, -0.05), Vector3(side * 0.58, 0.62, -0.1)]
				b.tube(points, 0.07, 0.03, 5, base, trim)
				b.shaft(Vector3(side * 0.42, 0.28, -0.05), Vector3(side * 0.36, 0.6, 0.1), 0.045, 0.0, 5, base, trim)
				b.shaft(Vector3(side * 0.5, 0.45, -0.07), Vector3(side * 0.8, 0.55, 0.0), 0.04, 0.0, 5, base, trim)
		"halo":
			_ring(b, Vector3(0, 0.25, -0.1), 0.46, 0.04, 18, trim)
			for i in 8:
				var angle := TAU * i / 8.0
				var out := Vector3(sin(angle), 0, cos(angle))
				b.shaft(out * 0.5 + Vector3(0, 0.25, -0.1), out * 0.66 + Vector3(0, 0.25, -0.1), 0.045, 0.0, 4, trim, trim)
		"plume":
			# 앞에서 뒤로 넘어가는 깃 다섯 가닥.
			for i in 5:
				var foot := Vector3(0, 0.02 - i * 0.02, 0.2 - i * 0.11)
				var bend := foot + Vector3(0, 0.24 - i * 0.015, -0.06)
				b.shaft(foot, bend, 0.05, 0.085, 5, base, base)
				b.shaft(bend, bend + Vector3(0, 0.08 - i * 0.03, -0.17), 0.085, 0.0, 5, base, trim)
		"wings":
			for side in [-1.0, 1.0]:
				for i in 5:
					var root := Vector3(side * 0.12, 0.32 - i * 0.05, -0.3)
					var tip := Vector3(side * (1.15 - i * 0.14), 0.85 - i * 0.32, -0.62 - i * 0.03)
					b.tri(root, tip, root + Vector3(side * 0.1, -0.24, -0.02), base, trim, base)
		"banner":
			b.shaft(Vector3(0.0, -0.1, -0.36), Vector3(0.0, 1.55, -0.42), 0.035, 0.03, 5, LEATHER, LEATHER)
			b.shaft(Vector3(-0.34, 1.45, -0.42), Vector3(0.34, 1.45, -0.42), 0.03, 0.03, 5, trim, trim)
			b.box(Vector3(0, 1.08, -0.43), Vector3(0.58, 0.72, 0.03), base)
			b.box(Vector3(0, 1.1, -0.43), Vector3(0.24, 0.24, 0.05), trim, Basis(Vector3.BACK, PI * 0.25))
		"tentacles":
			# 등에서 돋아 어깨 너머로 휘어 오르는 촉수 넷
			for side in [-1.0, 1.0]:
				for i in 2:
					var w := 0.55 + i * 0.28
					var h := 0.95 - i * 0.55
					var points: Array[Vector3] = [Vector3(side * 0.12, 0.1 - i * 0.16, -0.32), Vector3(side * w * 0.6, h * 0.35, -0.62), Vector3(side * w, h * 0.7, -0.55), Vector3(side * (w + 0.06), h, -0.32), Vector3(side * (w - 0.1), h + 0.13, -0.2)]
					b.limb(points, [0.09, 0.078, 0.058, 0.036, 0.0] as Array[float], 6, base, base.lightened(0.2))
					for k in 3:
						b.ball(points[k + 1].lerp(points[k + 2], 0.3) + Vector3(0, 0, 0.055), Vector3.ONE * (0.034 - k * 0.006), trim, trim, 5, 3)
		"lantern":
			# 이마에서 늘어진 초롱
			b.float_amount = 0.03
			b.limb([Vector3(0.5, 0.5, -0.3), Vector3(0.62, 0.86, -0.16), Vector3(0.66, 0.92, 0.1), Vector3(0.66, 0.74, 0.2)] as Array[Vector3], [0.03, 0.024, 0.02, 0.014] as Array[float], 5, base, base)
			b.ball(Vector3(0.66, 0.62, 0.2), Vector3(0.09, 0.11, 0.09), trim, trim, 7, 5)
		"eclipse_ring":
			var mid := Vector3(0, 0.66, -0.74)
			for i in 22:
				var a := TAU * i / 22.0
				var c := TAU * (i + 1) / 22.0
				# 한쪽이 두꺼운 초승달 고리
				var thick := 0.022 + 0.055 * pow(0.5 - 0.5 * cos(a + 0.7), 1.5)
				b.shaft(mid + Vector3(sin(a), cos(a), 0) * 0.5, mid + Vector3(sin(c), cos(c), 0) * 0.5, thick, thick, 5, trim, trim)
			for i in 7:
				var a := -1.5 + i * 0.5
				b.shaft(mid + Vector3(sin(a), cos(a), 0) * 0.55, mid + Vector3(sin(a), cos(a), 0) * (0.86 - 0.12 * (i % 2)), 0.045, 0.0, 4, base, trim)
		"shade_eyes":
			for side in [-1.0, 1.0]:
				b.box(Vector3(side * 0.19, 0.47, 0.6), Vector3(0.19, 0.062, 0.06), base, Basis(Vector3.BACK, side * 0.32) * Basis(Vector3.UP, side * 0.3))
		"soul_jars":
			# 등에 진 틀에 매단 혼불 항아리 셋
			b.shaft(Vector3(-0.42, 0.72, -0.4), Vector3(0.42, 0.72, -0.4), 0.035, 0.035, 5, base, base)
			b.shaft(Vector3(0, -0.2, -0.36), Vector3(0, 0.95, -0.42), 0.04, 0.03, 5, base, base)
			for i in 3:
				var at := Vector3((i - 1) * 0.36, 0.44 - 0.12 * (1 - absi(i - 1)), -0.46)
				b.shaft(at + Vector3.UP * 0.16, Vector3(at.x, 0.72, -0.4), 0.012, 0.012, 4, base, base)
				b.ball(at, Vector3(0.12, 0.14, 0.12), trim, trim, 7, 5)
				b.shaft(at + Vector3.UP * 0.11, at + Vector3.UP * 0.18, 0.08, 0.07, 6, base, base)
				b.shaft(at - Vector3.UP * 0.17, at - Vector3.UP * 0.1, 0.05, 0.09, 6, base, base)
			b.crystal(Vector3(0, 0.95, -0.42), Vector3.UP, 0.3, 0.07, trim, trim)
		"skull_fire":
			for side in [-1.0, 1.0]:
				b.ball(Vector3(side * 0.2, 0.44, 0.585), Vector3(0.075, 0.075, 0.05), base, base, 7, 5)
		"anchor":
			# 등에 멘 닻
			var turn := Basis(Vector3.BACK, 0.42)
			var mid := Vector3(0, 0.3, -0.5)
			b.shaft(mid + turn * Vector3(0, -0.62, 0), mid + turn * Vector3(0, 0.66, 0), 0.06, 0.05, 6, base, base.lightened(0.15))
			b.shaft(mid + turn * Vector3(-0.28, 0.42, 0), mid + turn * Vector3(0.28, 0.42, 0), 0.045, 0.045, 6, base, base)
			for side in [-1.0, 1.0]:
				var points: Array[Vector3] = []
				for p: Vector3 in [Vector3(0, -0.62, 0), Vector3(side * 0.3, -0.52, 0), Vector3(side * 0.5, -0.26, 0), Vector3(side * 0.55, -0.02, 0)]:
					points.append(mid + turn * p)
				b.limb(points, [0.075, 0.065, 0.055, 0.0] as Array[float], 6, base, trim)
				b.shaft(mid + turn * Vector3(side * 0.36, -0.2, 0), mid + turn * Vector3(side * 0.52, -0.2, 0), 0.0, 0.09, 4, trim, base)
			for i in 10:
				var a := TAU * i / 10.0
				var c := TAU * (i + 1) / 10.0
				b.shaft(mid + turn * (Vector3(0, 0.78, 0) + Vector3(cos(a), sin(a), 0) * 0.13), mid + turn * (Vector3(0, 0.78, 0) + Vector3(cos(c), sin(c), 0) * 0.13), 0.034, 0.034, 5, trim, trim)
		"hip_chain":
			# 허리 옆으로 늘어져 흔들리는 사슬 두 줄
			b.float_amount = 0.02
			for k in 2:
				for i in 7:
					var t := i / 6.0
					var at := Vector3(-0.42 - 0.12 * sin(PI * t) - k * 0.05, -0.28 - 0.34 * sin(PI * t) - k * 0.09, lerpf(0.26, -0.3, t))
					var spin := Basis(Vector3.RIGHT, lerpf(-0.8, 0.8, t)) * Basis(Vector3.FORWARD, PI * 0.5 * (i % 2))
					for j in 6:
						b.shaft(at + spin * Vector3(0, sin(TAU * j / 6.0) * 0.032, cos(TAU * j / 6.0) * 0.066), at + spin * Vector3(0, sin(TAU * (j + 1) / 6.0) * 0.032, cos(TAU * (j + 1) / 6.0) * 0.066), 0.015, 0.015, 4, base, base)


static func _ring(b: RegionProps.Brush, center: Vector3, radius: float, thick: float, sides: int, color: Color) -> void:
	for i in sides:
		var a := TAU * i / sides
		var c := TAU * (i + 1) / sides
		b.shaft(center + Vector3(sin(a), 0, cos(a)) * radius, center + Vector3(sin(c), 0, cos(c)) * radius, thick, thick, 5, color, color)
