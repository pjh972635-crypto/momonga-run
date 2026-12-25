class_name RegionProps
## 지역 소품을 코드로 만든다. 이름이 gen_으로 시작하는 조각은 모두 여기서 나온다.
## 꼭짓점 색의 알파는 빛나는 정도, UV2.x는 흔들림, UV2.y는 떠다님.

const PREFIX := "gen_"

const ICE := Color(0.62, 0.86, 1.0)
const ICE_DEEP := Color(0.24, 0.5, 0.82)
const SNOW := Color(0.9, 0.95, 1.0)
const SLATE := Color(0.3, 0.36, 0.46)
const REEF := Color(0.2, 0.34, 0.36)
const SAND := Color(0.5, 0.53, 0.46)
const VOID := Color(0.13, 0.1, 0.19)
const RIFT := Color(0.68, 0.32, 1.0)

static var _cache: Dictionary[String, ArrayMesh] = {}


static func is_generated(piece: String) -> bool:
	return piece.begins_with(PREFIX)


static func mesh(piece: String) -> ArrayMesh:
	if not _cache.has(piece):
		var brush := Brush.new(hash(piece))
		_draw(brush, piece.trim_prefix(PREFIX))
		_cache[piece] = brush.finish()
	return _cache[piece]


## 낱개로 놓을 때 쓰는 노드. 던전 묶음과 달리 직접 움직이거나 부술 수 있다.
static func node(piece: String, scale := 1.0, roughness := 0.4) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh(piece)
	instance.material_override = material(roughness)
	instance.scale = Vector3.ONE * scale
	return instance


## 세계의 볕 아래 놓는 노드. 던전의 어둠에 맞춘 빛깔을 밝힌다.
static func outdoor(piece: String, scale := 1.0) -> MeshInstance3D:
	var instance := node(piece, scale, 0.75)
	(instance.material_override as ShaderMaterial).set_shader_parameter(&"enchant", Vector3(1.55, 1.5, 1.45))
	return instance


## whole: 카메라 앞에 있어도 지우지 않는다. 플레이어의 소환물에 쓴다.
static func material(roughness := 0.4, whole := false) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/region_prop.gdshader")
	paint.set_shader_parameter(&"roughness", roughness)
	paint.set_shader_parameter(&"whole", whole)
	return paint


class Brush:
	var tool := SurfaceTool.new()
	var rng := RandomNumberGenerator.new()
	var sway := 0.0
	var float_amount := 0.0
	## 다른 조각을 옮겨 그려 한 덩어리로 묶을 때 쓴다.
	var origin := Vector3.ZERO
	var size := 1.0

	func _init(shape_seed: int) -> void:
		rng.seed = shape_seed
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_smooth_group(-1)

	func finish() -> ArrayMesh:
		tool.generate_normals()
		return tool.commit()

	func tri(a: Vector3, b: Vector3, c: Vector3, color_a: Color, color_b: Color, color_c: Color, sway_a := 0.0, sway_b := 0.0, sway_c := 0.0) -> void:
		for corner: Array in [[a, color_a, sway_a], [b, color_b, sway_b], [c, color_c, sway_c]]:
			tool.set_color(corner[1])
			tool.set_uv2(Vector2(corner[2], float_amount))
			tool.add_vertex(corner[0] * size + origin)

	## 각기둥/원뿔. low와 high는 양 끝 중심, 반지름이 0이면 뾰족하다.
	func shaft(low: Vector3, high: Vector3, r_low: float, r_high: float, sides: int, color_low: Color, color_high: Color, twist := 0.0, sway_low := 0.0, sway_high := 0.0) -> void:
		var axis := (high - low).normalized()
		var side := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.FORWARD).normalized()
		var other := axis.cross(side)
		for i in sides:
			var a0 := TAU * i / sides
			var a1 := TAU * (i + 1) / sides
			var l0 := low + (side * cos(a0) + other * sin(a0)) * r_low
			var l1 := low + (side * cos(a1) + other * sin(a1)) * r_low
			var h0 := high + (side * cos(a0 + twist) + other * sin(a0 + twist)) * r_high
			var h1 := high + (side * cos(a1 + twist) + other * sin(a1 + twist)) * r_high
			if r_low > 0.001:
				tri(l0, l1, h1 if r_high > 0.001 else high, color_low, color_low, color_high, sway_low, sway_low, sway_high)
				tri(low, l1, l0, color_low, color_low, color_low, sway_low, sway_low, sway_low)
			if r_high > 0.001:
				tri(l0 if r_low > 0.001 else low, h1, h0, color_low, color_high, color_high, sway_low, sway_high, sway_high)
				tri(high, h0, h1, color_high, color_high, color_high, sway_high, sway_high, sway_high)

	## 밑동이 살짝 좁은 수정 하나.
	func crystal(base: Vector3, direction: Vector3, length: float, radius: float, color_low: Color, color_high: Color) -> void:
		var dir := direction.normalized()
		var waist := base + dir * length * 0.72
		var spin := rng.randf() * 0.6
		shaft(base, waist, radius * 0.72, radius, 6, color_low, color_high, spin)
		shaft(waist, base + dir * length, radius, 0.0, 6, color_high, color_high.lightened(0.25))

	func cluster(count: int, spread: float, length: Vector2, radius: Vector2, color_low: Color, color_high: Color) -> void:
		for i in count:
			var angle := TAU * i / count + rng.randf_range(-0.35, 0.35)
			var lean := rng.randf_range(0.25, 0.75) if i > 0 else 0.08
			var out := Vector3(sin(angle), 0, cos(angle))
			crystal(out * spread * (0.0 if i == 0 else rng.randf_range(0.5, 1.0)), Vector3.UP + out * lean, rng.randf_range(length.x, length.y) * (1.25 if i == 0 else 0.8), rng.randf_range(radius.x, radius.y), color_low, color_high)

	func box(center: Vector3, size: Vector3, color: Color, turn := Basis.IDENTITY) -> void:
		var h := size * 0.5
		var corners: Array[Vector3] = []
		for z in [-1, 1]:
			for y in [-1, 1]:
				for x in [-1, 1]:
					corners.append(center + turn * (Vector3(x, y, z) * h))
		for face: Array in [[0, 1, 3, 2], [5, 4, 6, 7], [4, 0, 2, 6], [1, 5, 7, 3], [2, 3, 7, 6], [4, 5, 1, 0]]:
			tri(corners[face[0]], corners[face[1]], corners[face[2]], color, color, color)
			tri(corners[face[0]], corners[face[2]], corners[face[3]], color, color, color)

	## 낮은 다각형 타원체. 살아 있는 몸을 만들 때 쓴다.
	func ball(center: Vector3, radii: Vector3, color_low: Color, color_high: Color, sides := 8, rings := 5, turn := Basis.IDENTITY) -> void:
		var rows := []
		for j in rings + 1:
			var v := PI * j / rings
			var row: Array[Vector3] = []
			for i in sides:
				var u := TAU * (i + 0.5 * (j % 2)) / sides
				row.append(center + turn * (Vector3(sin(v) * sin(u), -cos(v), sin(v) * cos(u)) * radii))
			rows.append(row)
		for j in rings:
			var c0 := color_low.lerp(color_high, float(j) / rings)
			var c1 := color_low.lerp(color_high, float(j + 1) / rings)
			for i in sides:
				var n := (i + 1) % sides
				if j % 2 == 0:
					tri(rows[j][i], rows[j + 1][i], rows[j][n], c0, c1, c0)
					tri(rows[j][n], rows[j + 1][i], rows[j + 1][n], c0, c1, c1)
				else:
					tri(rows[j][i], rows[j + 1][i], rows[j + 1][n], c0, c1, c1)
					tri(rows[j][i], rows[j + 1][n], rows[j][n], c0, c1, c0)

	## 꺾이며 이어지는 관: 다리, 촉수, 뿌리.
	func limb(points: Array[Vector3], radii: Array[float], sides: int, color_low: Color, color_high: Color) -> void:
		for i in points.size() - 1:
			var a := float(i) / maxi(points.size() - 1, 1)
			var b := float(i + 1) / maxi(points.size() - 1, 1)
			shaft(points[i], points[i + 1], radii[i], radii[i + 1], sides, color_low.lerp(color_high, a), color_low.lerp(color_high, b))

	## 낮고 울퉁불퉁한 더미.
	func mound(radius: float, height: float, sides: int, color: Color, top: Color, center := Vector3.ZERO) -> void:
		var ring: Array[Vector3] = []
		var mid: Array[Vector3] = []
		for i in sides:
			var angle := TAU * i / sides
			var out := Vector3(sin(angle), 0, cos(angle))
			ring.append(center + out * radius * rng.randf_range(0.82, 1.1))
			mid.append(center + out * radius * rng.randf_range(0.42, 0.62) + Vector3.UP * height * rng.randf_range(0.68, 0.92))
		var peak := center + Vector3(rng.randf_range(-0.1, 0.1) * radius, height, rng.randf_range(-0.1, 0.1) * radius)
		for i in sides:
			var j := (i + 1) % sides
			tri(ring[i], mid[j], ring[j], color, top, color)
			tri(ring[i], mid[i], mid[j], color, top, top)
			tri(mid[i], peak, mid[j], top, top, top)

	## 휘어지는 관. points를 따라 반지름이 줄어든다.
	func tube(points: Array[Vector3], r_low: float, r_high: float, sides: int, color_low: Color, color_high: Color, sway_top := 0.0) -> void:
		var last := points.size() - 1
		for i in last:
			var a := float(i) / last
			var b := float(i + 1) / last
			shaft(points[i], points[i + 1], lerpf(r_low, r_high, a), lerpf(r_low, r_high, b), sides, color_low.lerp(color_high, a), color_low.lerp(color_high, b), 0.0, sway_top * a * a, sway_top * b * b)

	func blade(base: Vector3, height: float, width: float, bend: Vector3, color_low: Color, color_high: Color, sway_top: float) -> void:
		var side := bend.cross(Vector3.UP).normalized() * width
		if side.length() < 0.01:
			side = Vector3.RIGHT * width
		var previous := [base - side, base + side]
		for i in range(1, 6):
			var t := i / 5.0
			var spot := base + Vector3.UP * height * t + bend * t * t + side.normalized() * sin(t * 7.0) * width * 0.7
			var half := side * (1.0 - t * 0.85)
			var next := [spot - half, spot + half]
			var c0 := color_low.lerp(color_high, t - 0.2)
			var c1 := color_low.lerp(color_high, t)
			tri(previous[0], next[1], previous[1], c0, c1, c0, sway_top * (t - 0.2), sway_top * t, sway_top * (t - 0.2))
			tri(previous[0], next[0], next[1], c0, c1, c1, sway_top * (t - 0.2), sway_top * t, sway_top * t)
			previous = next


static func _glow(color: Color, amount: float) -> Color:
	return Color(color.r, color.g, color.b, amount)


static func _draw(b: Brush, piece: String) -> void:
	match piece:
		"grave_candles":
			for i in 5:
				var at := Vector3(sin(i * 2.4) * (0.1 + 0.09 * i), 0, cos(i * 2.4) * (0.1 + 0.09 * i))
				var tall := 0.12 + 0.07 * ((i * 3) % 5)
				b.mound(0.13, 0.03, 7, _glow(Color(0.62, 0.55, 0.42), 0.0), _glow(Color(0.7, 0.63, 0.5), 0.0), at)
				b.shaft(at, at + Vector3.UP * tall, 0.055, 0.048, 7, _glow(Color(0.72, 0.65, 0.52), 0.0), _glow(Color(0.95, 0.78, 0.5), 0.35))
				b.shaft(at + Vector3.UP * tall, at + Vector3.UP * (tall + 0.13), 0.03, 0.0, 5, _glow(Color(1.0, 0.7, 0.3), 3.0), _glow(Color(1.0, 0.85, 0.5), 3.0))
		"bone_heap":
			var bone := Color(0.72, 0.68, 0.58)
			for i in 7:
				var turn := i * 0.9 + 0.3
				var along := Vector3(cos(turn), 0.12, sin(turn)) * (0.2 + 0.03 * i)
				var middle := Vector3(sin(i * 1.7) * 0.22, 0.05 + 0.03 * (i % 3), cos(i * 2.1) * 0.2)
				b.shaft(middle - along, middle + along, 0.03, 0.03, 5, _glow(bone.darkened(0.2), 0.0), _glow(bone, 0.0))
				for tip: Vector3 in [middle - along, middle + along]:
					b.ball(tip, Vector3.ONE * 0.05, _glow(bone.darkened(0.15), 0.0), _glow(bone, 0.0), 5, 3)
			b.ball(Vector3(0.05, 0.2, 0.02), Vector3(0.13, 0.13, 0.15), _glow(bone.darkened(0.1), 0.0), _glow(bone.lightened(0.15), 0.0), 8, 5)
			b.box(Vector3(0.05, 0.11, 0.1), Vector3(0.12, 0.07, 0.1), _glow(bone.darkened(0.12), 0.0))
			for x in [0.0, 0.1]:
				b.ball(Vector3(x, 0.2, 0.15), Vector3(0.032, 0.035, 0.025), _glow(Color(0.05, 0.04, 0.05), 0.0), _glow(Color(0.05, 0.04, 0.05), 0.0), 5, 3)
		# --- 얼어붙은 망각 ---
		"ice_crystal":
			b.cluster(6, 0.45, Vector2(0.9, 1.5), Vector2(0.16, 0.26), _glow(ICE_DEEP, 0.15), _glow(ICE, 0.5))
			b.mound(0.85, 0.22, 8, _glow(SNOW, 0.0), _glow(SNOW, 0.05))
		"ice_crystal_large":
			b.cluster(8, 0.7, Vector2(1.8, 2.9), Vector2(0.28, 0.44), _glow(ICE_DEEP, 0.2), _glow(ICE, 0.6))
			b.mound(1.35, 0.3, 9, _glow(SNOW, 0.0), _glow(SNOW, 0.05))
		"ice_shards":
			for i in 5:
				b.crystal(Vector3(b.rng.randf_range(-0.6, 0.6), 0, b.rng.randf_range(-0.6, 0.6)), Vector3(b.rng.randf_range(-0.5, 0.5), 1, b.rng.randf_range(-0.5, 0.5)), b.rng.randf_range(0.2, 0.5), 0.08, _glow(ICE_DEEP, 0.1), _glow(ICE, 0.45))
		"snow_pile":
			b.mound(1.2, 0.62, 9, _glow(SNOW.darkened(0.15), 0.0), _glow(SNOW, 0.04))
			b.mound(0.62, 0.36, 7, _glow(SNOW.darkened(0.15), 0.0), _glow(SNOW, 0.04), Vector3(0.85, 0, 0.5))
		"snow_drift":
			b.mound(0.9, 0.16, 8, _glow(SNOW.darkened(0.12), 0.0), _glow(SNOW, 0.03))
		"ice_pillar":
			b.shaft(Vector3.ZERO, Vector3(0, 0.5, 0), 0.95, 0.72, 8, _glow(SLATE, 0.0), _glow(SLATE, 0.0))
			b.shaft(Vector3(0, 0.5, 0), Vector3(0, 3.5, 0), 0.55, 0.5, 8, _glow(SLATE, 0.0), _glow(SLATE.lightened(0.1), 0.0))
			b.shaft(Vector3(0, 3.5, 0), Vector3(0, 4.0, 0), 0.72, 0.9, 8, _glow(SLATE, 0.0), _glow(SNOW, 0.0))
			# 아래쪽을 삼킨 얼음
			for i in 5:
				var angle := TAU * i / 5.0
				var out := Vector3(sin(angle), 0, cos(angle))
				b.crystal(out * 0.6, Vector3.UP + out * 0.16, b.rng.randf_range(1.2, 2.3), 0.34, _glow(ICE_DEEP, 0.12), _glow(ICE, 0.4))
		"icicles":
			for i in 7:
				var x := -1.5 + i * 0.5 + b.rng.randf_range(-0.1, 0.1)
				var length := b.rng.randf_range(0.5, 1.6)
				b.shaft(Vector3(x, 3.75, 0.55), Vector3(x, 3.75 - length, 0.6), 0.14, 0.0, 5, _glow(SNOW, 0.05), _glow(ICE, 0.45))
			b.box(Vector3(0, 3.85, 0.5), Vector3(3.6, 0.3, 0.42), _glow(SNOW, 0.0))
		"ice_lamp":
			b.shaft(Vector3(0, 0, 0.02), Vector3(0, 0.12, 0.42), 0.07, 0.09, 5, _glow(SLATE, 0.0), _glow(SLATE, 0.0))
			b.crystal(Vector3(0, 0.05, 0.42), Vector3.UP, 0.85, 0.17, _glow(ICE, 1.6), _glow(ICE.lightened(0.3), 3.2))
			for x in [-0.2, 0.2]:
				b.crystal(Vector3(x, 0.05, 0.36), Vector3(x * 1.6, 1, 0.1), 0.45, 0.09, _glow(ICE, 1.0), _glow(ICE, 2.2))
		"ice_wall":
			for i in 7:
				b.crystal(Vector3(-1.35 + i * 0.45, 0, b.rng.randf_range(-0.12, 0.12)), Vector3(b.rng.randf_range(-0.12, 0.12), 1, b.rng.randf_range(-0.1, 0.1)), b.rng.randf_range(1.9, 3.0), 0.36, _glow(ICE_DEEP, 0.18), _glow(ICE, 0.45))
		"brazier":
			for i in 3:
				var angle := TAU * i / 3.0
				b.shaft(Vector3(sin(angle), 0, cos(angle)) * 0.5, Vector3(sin(angle), 0, cos(angle)) * 0.25 + Vector3.UP * 0.8, 0.06, 0.06, 5, _glow(Color(0.2, 0.2, 0.24), 0.0), _glow(Color(0.25, 0.25, 0.3), 0.0))
			b.shaft(Vector3(0, 0.72, 0), Vector3(0, 1.02, 0), 0.28, 0.58, 8, _glow(Color(0.22, 0.2, 0.22), 0.0), _glow(Color(0.34, 0.28, 0.24), 0.0))
			b.mound(0.5, 0.16, 7, _glow(Color(0.9, 0.3, 0.08), 1.2), _glow(Color(1.0, 0.6, 0.2), 2.6), Vector3(0, 0.98, 0))
		"frozen_statue":
			_statue(b, _glow(SLATE.lightened(0.15), 0.0))
			for i in 4:
				var angle := TAU * i / 4.0 + 0.4
				b.crystal(Vector3(sin(angle), 0, cos(angle)) * 0.55, Vector3(sin(angle) * 0.1, 1, cos(angle) * 0.1), b.rng.randf_range(1.0, 1.9), 0.3, _glow(ICE_DEEP, 0.1), _glow(ICE, 0.35))
		# --- 침몰한 왕국 ---
		"coral":
			_coral(b, Vector3.ZERO, Vector3.UP, 0.95, 0.15, 3, _glow(Color(0.75, 0.25, 0.36), 0.08), _glow(Color(1.0, 0.55, 0.5), 0.5))
			b.mound(0.7, 0.24, 8, _glow(REEF, 0.0), _glow(REEF.lightened(0.1), 0.0))
		"coral_tube":
			for i in 8:
				var out := Vector3(b.rng.randf_range(-0.5, 0.5), 0, b.rng.randf_range(-0.5, 0.5))
				var height := b.rng.randf_range(0.5, 1.5)
				b.shaft(out, out * 1.25 + Vector3.UP * height, 0.1, 0.19, 7, _glow(Color(0.16, 0.36, 0.5), 0.05), _glow(Color(0.35, 0.85, 0.85), 0.5))
			b.mound(0.85, 0.2, 8, _glow(REEF, 0.0), _glow(REEF.lightened(0.1), 0.0))
		"seaweed":
			for i in 7:
				var angle := TAU * i / 7.0 + b.rng.randf() * 0.5
				var out := Vector3(sin(angle), 0, cos(angle))
				b.blade(out * b.rng.randf_range(0.05, 0.35), b.rng.randf_range(1.3, 2.6), 0.1, out * 0.4, _glow(Color(0.05, 0.3, 0.25), 0.05), _glow(Color(0.3, 1.0, 0.75), 0.9), 0.28)
		"sea_grass":
			for i in 9:
				var spot := Vector3(b.rng.randf_range(-0.7, 0.7), 0, b.rng.randf_range(-0.7, 0.7))
				b.blade(spot, b.rng.randf_range(0.25, 0.65), 0.05, Vector3(b.rng.randf_range(-0.2, 0.2), 0, b.rng.randf_range(-0.2, 0.2)), _glow(Color(0.05, 0.26, 0.24), 0.0), _glow(Color(0.25, 0.8, 0.65), 0.5), 0.1)
		"sunken_pillar":
			var stone := _glow(Color(0.42, 0.52, 0.5), 0.0)
			b.shaft(Vector3.ZERO, Vector3(0, 0.35, 0), 0.95, 0.85, 10, stone, stone)
			b.shaft(Vector3(0, 0.35, 0), Vector3(0, 3.4, 0), 0.62, 0.54, 10, stone.darkened(0.25), stone)
			b.shaft(Vector3(0, 3.4, 0), Vector3(0, 3.95, 0), 0.6, 0.95, 10, stone, stone.lightened(0.1))
			for i in 12:
				var angle := b.rng.randf() * TAU
				var out := Vector3(sin(angle), 0, cos(angle))
				b.shaft(out * 0.55 + Vector3.UP * b.rng.randf_range(0.4, 2.2), out * 0.72 + Vector3.UP * b.rng.randf_range(0.4, 2.2), 0.13, 0.05, 6, _glow(SAND, 0.0), _glow(Color(0.7, 0.75, 0.65), 0.0))
		"sunken_statue":
			_statue(b, _glow(Color(0.4, 0.52, 0.48), 0.0))
			for i in 4:
				var out := Vector3(b.rng.randf_range(-0.5, 0.5), b.rng.randf_range(0.6, 1.5), 0.35)
				b.blade(out, -0.6, 0.06, Vector3(0, 0, 0.1), _glow(Color(0.1, 0.4, 0.3), 0.1), _glow(Color(0.3, 0.9, 0.7), 0.4), 0.05)
		"statue_head":
			var stone := _glow(Color(0.42, 0.52, 0.48), 0.0)
			var tilt := Basis(Vector3(0, 0, 1), 0.5) * Basis(Vector3.RIGHT, -0.3)
			b.box(Vector3(0, 0.55, 0), Vector3(1.0, 1.15, 0.95), stone, tilt)
			b.box(Vector3(0, 0.55, 0) + tilt * Vector3(0, -0.05, 0.52), Vector3(0.2, 0.42, 0.2), stone.lightened(0.1), tilt)
			b.box(Vector3(0, 0.55, 0) + tilt * Vector3(0, 0.22, 0.48), Vector3(0.86, 0.14, 0.14), stone.darkened(0.15), tilt)
			b.box(Vector3(0, 0.55, 0) + tilt * Vector3(0, 0.62, 0), Vector3(1.12, 0.2, 1.06), stone.lightened(0.12), tilt)
		"amphora":
			for spot: Array in [[Vector3.ZERO, 1.0], [Vector3(0.62, 0, 0.3), 0.75]]:
				var clay := _glow(Color(0.5, 0.42, 0.33), 0.0)
				var at: Vector3 = spot[0]
				var k: float = spot[1]
				b.shaft(at, at + Vector3.UP * 0.45 * k, 0.16 * k, 0.4 * k, 9, clay.darkened(0.2), clay)
				b.shaft(at + Vector3.UP * 0.45 * k, at + Vector3.UP * 0.95 * k, 0.4 * k, 0.14 * k, 9, clay, clay)
				b.shaft(at + Vector3.UP * 0.95 * k, at + Vector3.UP * 1.15 * k, 0.14 * k, 0.2 * k, 9, clay, clay.lightened(0.1))
		"pearl_lamp":
			b.shaft(Vector3(0, 0.1, 0.02), Vector3(0, 0.2, 0.4), 0.08, 0.06, 5, _glow(REEF, 0.0), _glow(REEF, 0.0))
			for side in [-1.0, 1.0]:
				b.shaft(Vector3(0, 0.45, 0.42), Vector3(0, 0.45 + side * 0.16, 0.42), 0.42, 0.24, 8, _glow(Color(0.62, 0.6, 0.55), 0.0), _glow(Color(0.8, 0.74, 0.66), 0.0))
			b.shaft(Vector3(0, 0.3, 0.6), Vector3(0, 0.5, 0.6), 0.1, 0.22, 8, _glow(Color(0.6, 1.0, 0.92), 3.0), _glow(Color(0.7, 1.0, 0.95), 4.0))
			b.shaft(Vector3(0, 0.5, 0.6), Vector3(0, 0.7, 0.6), 0.22, 0.1, 8, _glow(Color(0.7, 1.0, 0.95), 4.0), _glow(Color(0.6, 1.0, 0.92), 3.0))
		"kelp_curtain":
			for i in 9:
				var x := -1.6 + i * 0.4
				b.blade(Vector3(x, 3.9, 0.56), -b.rng.randf_range(1.0, 2.8), 0.11, Vector3(0.06, 0, 0.12), _glow(Color(0.06, 0.3, 0.24), 0.05), _glow(Color(0.2, 0.75, 0.55), 0.5), 0.1)
		"valve":
			var iron := _glow(Color(0.35, 0.42, 0.44), 0.0)
			b.shaft(Vector3.ZERO, Vector3(0, 0.8, 0), 0.42, 0.3, 8, iron.darkened(0.3), iron)
			for i in 10:
				var a0 := TAU * i / 10.0
				var a1 := TAU * (i + 1) / 10.0
				b.shaft(Vector3(cos(a0) * 0.6, 1.0, sin(a0) * 0.6), Vector3(cos(a1) * 0.6, 1.0, sin(a1) * 0.6), 0.09, 0.09, 5, _glow(Color(0.8, 0.56, 0.24), 0.1), _glow(Color(0.8, 0.56, 0.24), 0.1))
			for i in 2:
				var dir := Vector3(cos(i * PI * 0.5), 0, sin(i * PI * 0.5)) * 0.58
				b.shaft(Vector3(0, 1.0, 0) - dir, Vector3(0, 1.0, 0) + dir, 0.06, 0.06, 5, iron, iron)
		"vent":
			for i in 6:
				var angle := TAU * i / 6.0
				var out := Vector3(sin(angle), 0, cos(angle))
				b.box(out * 0.62 + Vector3.UP * 0.12, Vector3(0.5, 0.26, 0.3), _glow(Color(0.38, 0.46, 0.46), 0.0), Basis(Vector3.UP, angle))
			b.shaft(Vector3(0, 0.02, 0), Vector3(0, 0.08, 0), 0.5, 0.5, 8, _glow(Color(0.2, 0.75, 0.85), 1.0), _glow(Color(0.3, 0.9, 1.0), 1.4))
		# --- 공허의 경계 ---
		"void_crystal":
			b.float_amount = 0.12
			for i in 5:
				var angle := TAU * i / 5.0
				var at := Vector3(sin(angle), 0, cos(angle)) * (0.0 if i == 0 else 0.55) + Vector3.UP * b.rng.randf_range(0.5, 1.0)
				var length := b.rng.randf_range(0.7, 1.5)
				b.crystal(at, Vector3(sin(angle) * 0.3, 1, cos(angle) * 0.3), length, 0.2, _glow(VOID, 0.3), _glow(RIFT, 1.3))
				b.crystal(at, Vector3(sin(angle) * 0.3, -1, cos(angle) * 0.3), length * 0.45, 0.17, _glow(VOID, 0.3), _glow(RIFT, 0.6))
		"obelisk":
			var dark := _glow(VOID, 0.0)
			b.shaft(Vector3.ZERO, Vector3(0, 0.3, 0), 0.85, 0.75, 4, dark, dark.lightened(0.08))
			b.shaft(Vector3(0, 0.3, 0), Vector3(0, 3.0, 0), 0.6, 0.38, 4, dark, dark.lightened(0.1))
			b.shaft(Vector3(0, 3.0, 0), Vector3(0, 3.6, 0), 0.38, 0.0, 4, _glow(RIFT, 0.6), _glow(RIFT, 2.0))
			for i in 4:
				var turn := Basis(Vector3.UP, PI * 0.5 * i + PI * 0.25)
				for y in [0.8, 1.4, 2.0]:
					b.box(turn * Vector3(0, y, 0.41 - y * 0.045), Vector3(0.16, 0.3, 0.06), _glow(RIFT, 2.2), turn)
		"void_pillar":
			var dark := _glow(VOID.lightened(0.06), 0.0)
			b.shaft(Vector3.ZERO, Vector3(0, 1.1, 0), 0.85, 0.66, 6, dark, dark)
			b.shaft(Vector3(0, 1.1, 0), Vector3(0, 1.22, 0), 0.6, 0.6, 6, _glow(RIFT, 1.8), _glow(RIFT, 1.8))
			b.float_amount = 0.08
			b.shaft(Vector3(0.06, 1.5, 0), Vector3(0.1, 2.5, 0.04), 0.62, 0.58, 6, dark, dark.lightened(0.05), 0.3)
			b.shaft(Vector3(-0.1, 2.85, 0.05), Vector3(-0.14, 3.7, 0), 0.6, 0.72, 6, dark, dark.lightened(0.05), -0.2)
		"void_lamp":
			b.float_amount = 0.1
			b.crystal(Vector3(0, 0.6, 0.5), Vector3.UP, 0.6, 0.2, _glow(RIFT, 2.4), _glow(RIFT.lightened(0.3), 3.6))
			b.crystal(Vector3(0, 0.6, 0.5), Vector3.DOWN, 0.6, 0.2, _glow(RIFT, 2.4), _glow(RIFT.lightened(0.3), 3.0))
		"void_shards":
			b.float_amount = 0.1
			for i in 5:
				b.box(Vector3(b.rng.randf_range(-0.7, 0.7), b.rng.randf_range(0.15, 0.7), b.rng.randf_range(-0.7, 0.7)), Vector3.ONE * b.rng.randf_range(0.08, 0.2), _glow(VOID.lightened(0.3), 0.2), Basis.from_euler(Vector3(b.rng.randf() * TAU, b.rng.randf() * TAU, 0)))
		"under_rock":
			for i in 5:
				var x := b.rng.randf_range(-1.4, 1.4)
				var z := b.rng.randf_range(-1.4, 1.4)
				b.shaft(Vector3(x, -0.6, z), Vector3(x * 0.6, -b.rng.randf_range(1.6, 4.4), z * 0.6), b.rng.randf_range(0.8, 1.3), 0.05, 6, _glow(VOID.lightened(0.1), 0.0), _glow(RIFT.darkened(0.3), 0.25))
			b.box(Vector3(0, -0.22, 0), Vector3(3.98, 0.42, 3.98), _glow(VOID.lightened(0.12), 0.0))
		"void_edge":
			var dark := _glow(VOID.lightened(0.14), 0.0)
			for i in 4:
				if b.rng.randf() < 0.75:
					b.box(Vector3(-1.5 + i, b.rng.randf_range(0.1, 0.22), 0.1), Vector3(b.rng.randf_range(0.7, 0.98), b.rng.randf_range(0.3, 0.6), 0.55), dark, Basis(Vector3.UP, b.rng.randf_range(-0.15, 0.15)))
			b.box(Vector3(0, 0.03, 0.38), Vector3(3.96, 0.05, 0.07), _glow(RIFT, 1.6))
		"void_gate":
			var dark := _glow(VOID.lightened(0.08), 0.0)
			for side in [-1.0, 1.0]:
				b.shaft(Vector3(side * 1.45, 0, 0), Vector3(side * 1.35, 2.6, 0), 0.42, 0.3, 4, dark, dark.lightened(0.08))
				b.shaft(Vector3(side * 1.35, 2.6, 0), Vector3(side * 1.1, 3.3, 0), 0.3, 0.0, 4, _glow(RIFT, 0.5), _glow(RIFT, 1.8))
				b.box(Vector3(side * 1.42, 1.3, 0.4), Vector3(0.12, 0.8, 0.06), _glow(RIFT, 2.0))
				b.box(Vector3(side * 1.42, 1.3, -0.4), Vector3(0.12, 0.8, 0.06), _glow(RIFT, 2.0))
		"void_island":
			b.mound(3.0, 0.9, 9, _glow(VOID.lightened(0.05), 0.0), _glow(VOID.lightened(0.16), 0.0))
			b.shaft(Vector3(0, 0.1, 0), Vector3(0.4, -5.0, 0.2), 2.9, 0.1, 9, _glow(VOID, 0.0), _glow(RIFT, 0.4))
			b.crystal(Vector3(1.0, 0.5, 0.3), Vector3(0.2, 1, 0), 2.2, 0.4, _glow(VOID, 0.2), _glow(RIFT, 1.2))
		"spear_trident", "spear_void":
			var tip := _glow(Color(0.95, 0.75, 0.4), 0.15) if piece == "spear_trident" else _glow(RIFT, 1.5)
			var wood := _glow(Color(0.2, 0.32, 0.34), 0.0) if piece == "spear_trident" else _glow(VOID, 0.0)
			b.shaft(Vector3(0, -0.9, 0), Vector3(0, 1.1, 0), 0.05, 0.05, 6, wood, wood)
			b.box(Vector3(0, 1.12, 0), Vector3(0.52, 0.09, 0.09), tip)
			for x in [-0.24, 0.0, 0.24]:
				b.shaft(Vector3(x, 1.1, 0), Vector3(x, 1.75 if x == 0.0 else 1.55, 0), 0.06, 0.0, 4, tip, tip.lightened(0.2))
		"ice_club":
			b.shaft(Vector3(0, -0.4, 0), Vector3(0, 0.7, 0), 0.07, 0.09, 6, _glow(SLATE, 0.0), _glow(SLATE, 0.0))
			b.crystal(Vector3(0, 0.5, 0), Vector3.UP, 1.5, 0.3, _glow(ICE_DEEP, 0.2), _glow(ICE, 0.55))
			for i in 6:
				var angle := TAU * i / 6.0
				b.crystal(Vector3(0, 0.75 + 0.1 * i, 0), Vector3(sin(angle), 0.6, cos(angle)), 0.6, 0.12, _glow(ICE_DEEP, 0.2), _glow(ICE, 0.55))
		"void_scythe":
			b.shaft(Vector3(0, -1.0, 0), Vector3(0, 1.5, 0), 0.05, 0.05, 6, _glow(VOID, 0.0), _glow(VOID.lightened(0.1), 0.0))
			var previous := Vector3(0, 1.4, 0)
			for i in range(1, 7):
				var a := i / 6.0
				var next := Vector3(0, 1.4 + 0.25 * sin(a * PI) - a * a * 0.7, 1.45 * a)
				b.shaft(previous, next, 0.13 * (1.0 - a + 0.16), 0.13 * (1.0 - a), 4, _glow(RIFT, 0.8 + a), _glow(RIFT, 1.2 + a))
				previous = next
		"ice_crown", "coral_crown", "void_crown", "bone_crown":
			var tones: Array = {"ice_crown": [ICE_DEEP, ICE, 0.7], "coral_crown": [Color(0.75, 0.25, 0.36), Color(1.0, 0.6, 0.5), 0.4], "void_crown": [VOID, RIFT, 1.6], "bone_crown": [Color(0.6, 0.38, 0.1), Color(0.98, 0.75, 0.3), 0.25]}[piece]
			for i in 9:
				var angle := TAU * i / 9.0
				var out := Vector3(sin(angle), 0, cos(angle))
				b.crystal(out * 0.42, Vector3.UP + out * 0.22, 0.62 if i % 3 == 0 else 0.36, 0.09, _glow(tones[0], tones[2] * 0.4), _glow(tones[1], tones[2]))
			b.shaft(Vector3(0, -0.04, 0), Vector3(0, 0.1, 0), 0.47, 0.47, 9, _glow(tones[0], 0.1), _glow(tones[0], 0.1))
		"ice_shoulder", "coral_shoulder", "void_shoulder", "stone_shoulder":
			var tones: Array = {"ice_shoulder": [ICE_DEEP, ICE, 0.5], "coral_shoulder": [Color(0.7, 0.25, 0.35), Color(1.0, 0.55, 0.5), 0.35], "void_shoulder": [VOID, RIFT, 1.3], "stone_shoulder": [Color(0.4, 0.5, 0.47), Color(0.55, 0.66, 0.6), 0.0]}[piece]
			b.mound(0.24, 0.2, 7, _glow(tones[0], 0.0), _glow(tones[0].lightened(0.1), 0.0), Vector3(0, 0.02, 0))
			for i in 4:
				b.crystal(Vector3(b.rng.randf_range(-0.12, 0.12), 0.08, b.rng.randf_range(-0.12, 0.12)), Vector3(b.rng.randf_range(-0.5, 0.5), 1, b.rng.randf_range(-0.5, 0.5)), b.rng.randf_range(0.25, 0.5), 0.075, _glow(tones[0], tones[2] * 0.3), _glow(tones[1], tones[2]))
		"fins":
			for i in 4:
				var z := -0.12 - i * 0.13
				b.tri(Vector3(0, 0.72 - i * 0.18, z), Vector3(0, 1.1 - i * 0.25, z - 0.32), Vector3(0, 0.48 - i * 0.18, z - 0.06), _glow(Color(0.1, 0.35, 0.38), 0.1), _glow(Color(0.35, 0.95, 0.85), 0.8), _glow(Color(0.1, 0.35, 0.38), 0.1))
		"orbit_shards":
			b.float_amount = 0.12
			for i in 6:
				var angle := TAU * i / 6.0
				b.crystal(Vector3(sin(angle), 0.0, cos(angle)) * 1.05, Vector3.UP, 0.42, 0.1, _glow(VOID, 0.6), _glow(RIFT, 1.8))
				b.crystal(Vector3(sin(angle), 0.0, cos(angle)) * 1.05, Vector3.DOWN, 0.3, 0.1, _glow(VOID, 0.6), _glow(RIFT, 1.2))
		_ when CardProps.draw(b, piece) or CampProps.draw(b, piece) or HeroProps.draw(b, piece) or DraftProps.draw(b, piece) or EventProps.draw(b, piece) or HomeProps.draw(b, piece) or NookProps.draw(b, piece) or StoryProps.draw(b, piece) or TerraceProps.draw(b, piece) or WorldProps.draw(b, piece) or InkProps.draw(b, piece) or ArsenalProps.draw(b, piece) or AshProps.draw(b, piece) or GroveProps.draw(b, piece) or OriginProps.draw(b, piece) or BodyProps.draw(b, piece) or WeaponProps.draw(b, piece):
			pass
		_ when piece.begins_with("golem_"):
			_golem(b, piece.trim_prefix("golem_"))
		_:
			push_error("모르는 지역 소품: %s" % piece)
			b.box(Vector3.UP * 0.5, Vector3.ONE, Color.MAGENTA)


## 바위 거인의 몸 조각. 뼈의 +Y가 뼈 방향이다. 이름은 "재질_부위".
static func _golem(b: Brush, piece: String) -> void:
	var words := piece.split("_")
	var tones: Array = {
		"ice": [_glow(Color(0.42, 0.58, 0.76), 0.06), _glow(Color(0.85, 0.94, 1.0), 0.05), _glow(ICE, 1.6)],
		"stone": [_glow(Color(0.36, 0.45, 0.42), 0.0), _glow(Color(0.52, 0.6, 0.52), 0.0), _glow(Color(0.4, 1.0, 0.85), 2.4)],
		"ember": [_glow(Color(0.2, 0.17, 0.17), 0.0), _glow(Color(0.42, 0.3, 0.24), 0.0), _glow(Color(1.0, 0.45, 0.12), 3.0)],
		"wood": [_glow(Color(0.24, 0.19, 0.14), 0.0), _glow(Color(0.3, 0.42, 0.18), 0.0), _glow(Color(0.7, 1.0, 0.3), 1.8)],
		"origin": [_glow(Color(0.1, 0.11, 0.18), 0.0), _glow(Color(0.72, 0.66, 0.5), 0.0), _glow(Color(1.0, 0.85, 0.5), 2.4)],
		"void": [_glow(Color(0.17, 0.12, 0.25), 0.0), _glow(Color(0.28, 0.2, 0.4), 0.05), _glow(RIFT, 2.6)],
	}[words[0]]
	var body: Color = tones[0]
	var cap: Color = tones[1]
	var core: Color = tones[2]
	match words[1]:
		"chest":
			b.box(Vector3(0, 0.18, 0), Vector3(1.02, 0.62, 0.72), body, Basis(Vector3.RIGHT, 0.1))
			b.box(Vector3(0, 0.44, -0.06), Vector3(1.22, 0.3, 0.8), cap, Basis(Vector3.RIGHT, 0.14))
			b.shaft(Vector3(0, 0.12, 0.3), Vector3(0, 0.12, 0.44), 0.2, 0.13, 6, core, core)
			for x in [-0.42, 0.0, 0.42]:
				b.crystal(Vector3(x, 0.45, -0.3), Vector3(x * 0.6, 1, -0.8), 0.62 - absf(x) * 0.4, 0.13, body, core * Color(1, 1, 1, 0.4))
		"hips":
			b.box(Vector3(0, 0.12, 0), Vector3(0.66, 0.42, 0.52), body)
		"head":
			b.box(Vector3(0, 0.16, 0.06), Vector3(0.52, 0.42, 0.5), body)
			b.box(Vector3(0, 0.36, 0.04), Vector3(0.6, 0.16, 0.56), cap)
			for x in [-0.12, 0.12]:
				b.box(Vector3(x, 0.17, 0.32), Vector3(0.11, 0.08, 0.05), core)
		"upper":
			b.box(Vector3(0, 0.1, 0), Vector3(0.36, 0.36, 0.36), body, Basis(Vector3.UP, 0.3))
			b.box(Vector3(0, -0.02, 0), Vector3(0.52, 0.3, 0.52), cap, Basis(Vector3.UP, 0.2))
		"lower":
			b.box(Vector3(0, 0.16, 0), Vector3(0.42, 0.44, 0.42), body, Basis(Vector3.UP, -0.2))
			b.shaft(Vector3(0, 0.02, 0), Vector3(0, 0.06, 0), 0.26, 0.26, 6, core, core)
		"hand":
			b.box(Vector3(0, 0.12, 0), Vector3(0.48, 0.4, 0.48), cap, Basis(Vector3.UP, 0.4))
		"thigh":
			b.box(Vector3(0, 0.12, 0), Vector3(0.36, 0.34, 0.4), body)
		"shin":
			b.box(Vector3(0, 0.1, 0.0), Vector3(0.4, 0.3, 0.46), cap)


static func _statue(b: Brush, stone: Color) -> void:
	b.box(Vector3(0, 0.2, 0), Vector3(1.4, 0.4, 1.4), stone.darkened(0.15))
	b.box(Vector3(0, 1.05, 0), Vector3(0.72, 1.3, 0.5), stone)
	b.box(Vector3(0, 1.85, 0), Vector3(1.02, 0.42, 0.56), stone.lightened(0.05))
	b.box(Vector3(0.02, 2.36, 0.02), Vector3(0.5, 0.56, 0.5), stone.lightened(0.1), Basis(Vector3.UP, 0.25))
	# 오른팔은 부러져 나갔다.
	b.box(Vector3(0.62, 1.45, 0.16), Vector3(0.26, 0.9, 0.28), stone, Basis(Vector3.RIGHT, -0.5))
	b.box(Vector3(-0.58, 1.78, 0), Vector3(0.24, 0.34, 0.26), stone.darkened(0.1), Basis(Vector3.BACK, 0.4))
	b.shaft(Vector3(0.66, 0.4, 0.5), Vector3(0.62, 2.5, 0.46), 0.05, 0.05, 5, stone.darkened(0.3), stone.darkened(0.2))


static func _coral(b: Brush, from: Vector3, dir: Vector3, length: float, radius: float, depth: int, low: Color, high: Color) -> void:
	var to := from + dir.normalized() * length
	b.shaft(from, to, radius, radius * 0.7, 6, low, low.lerp(high, 0.5 if depth > 0 else 1.0))
	if depth == 0:
		return
	for i in 3 if depth == 3 else 2:
		var angle := TAU * i / 3.0 + b.rng.randf() * 1.2
		var out := Vector3(sin(angle), 0, cos(angle)) * b.rng.randf_range(0.5, 0.95)
		_coral(b, to, dir.normalized() + out, length * b.rng.randf_range(0.55, 0.75), radius * 0.68, depth - 1, low.lerp(high, 0.3), high)
