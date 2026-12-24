class_name Garments
extends RefCounted
## 직업마다 다른 옷과 몸집. 뼈에 물려 함께 휘는 면을 만들고 모델의 색상표에서 색을 고른다.
## 색상표는 8칸 x 4줄이고 칸 안은 위에서 아래로 어두워진다. 그래서 염색 외형이 옷에도 그대로 먹는다.
## 정면은 +Z, 왼쪽은 +X. 단위는 모델 단위다.

var tool := SurfaceTool.new()
var bones: Dictionary


func _init(bone_index: Dictionary) -> void:
	bones = bone_index
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)


func finish(kind: String) -> Array:
	call("_" + kind)
	_details(kind)
	tool.generate_normals()
	return tool.commit_to_arrays()


## 원본 모델마다 손, 보호대, 머리카락이 쓰는 색 칸.
const SKIN_TONES := {
	"knight": {"hand": [3, 0], "pad": [4, 0], "hair": [1, 0], "locks": "swept"},
	"shade": {"hand": [3, 0], "pad": [4, 0]},
	"mage": {"hand": [7, 2], "hair": [1, 0], "locks": "long"},
	"cleric": {"hand": [7, 2]},
	"abyssal": {"hand": [7, 2]},
	"warlock": {"hand": [7, 2], "hair": [1, 0], "locks": "long"},
	"rogue": {"hand": [5, 2], "pad": [4, 0]},
	"ranger": {"hand": [5, 2], "pad": [0, 1], "hair": [1, 0], "locks": "short"},
	"chainer": {"hand": [5, 2], "pad": [4, 0], "hair": [1, 0], "locks": "swept"},
	"berserker": {"hand": [7, 2], "pad": [6, 0]},
}


## 모든 직업이 함께 갖는 몸의 디테일: 손가락, 장화의 밑창과 목단, 무릎받이, 머리카락.
func _details(kind: String) -> void:
	var tones: Dictionary = SKIN_TONES[kind]
	for sign: float in [1.0, -1.0]:
		var end := ".l" if sign > 0 else ".r"
		for i in 4:
			# 가운데 손가락이 가장 길고 새끼로 갈수록 짧다.
			var z := 0.078 - i * 0.052
			var long: float = [0.94, 1.0, 0.96, 0.84][i]
			block(Vector3(sign * 0.955, 1.085, z), Vector3(0.05, 0.13 * long, 0.04), tones.hand, 0.2, "hand" + end)
			block(Vector3(sign * 0.915, 0.985, z), Vector3(0.1 * long, 0.05, 0.04), tones.hand, 0.35, "hand" + end)
		rod(Vector3(sign * 0.83, 1.08, 0.115), Vector3(sign * 0.9, 1.03, 0.14), 0.038, 0.034, 6, tones.hand, 0.2, 0.25, "hand" + end)
		rod(Vector3(sign * 0.9, 1.03, 0.14), Vector3(sign * 0.945, 1.0, 0.1), 0.034, 0.026, 6, tones.hand, 0.25, 0.35, "hand" + end)
		var x := sign * 0.171
		# 밑창은 모든 색상표에서 가장 어두운 칸을 쓴다.
		block(Vector3(x, 0.01, -0.035), Vector3(0.19, 0.04, 0.18), [2, 0], 0.1, "foot" + end)
		block(Vector3(x, 0.01, 0.11), Vector3(0.215, 0.04, 0.17), [2, 0], 0.1, "toes" + end)
		block(Vector3(x, 0.01, 0.225), Vector3(0.15, 0.04, 0.09), [2, 0], 0.1, "toes" + end)
		if tones.has("pad"):
			# 발등 끈, 장화의 접힌 목단, 무릎받이
			block(Vector3(x, 0.135, 0.12), Vector3(0.235, 0.035, 0.05), tones.pad, 0.6, "foot" + end, Basis(Vector3.RIGHT, 0.5))
			rod(Vector3(x, 0.205, -0.003), Vector3(x, 0.245, 0.0), 0.138, 0.15, 10, tones.pad, 0.55, 0.3, "lowerleg" + end)
			block(Vector3(x, 0.315, 0.118), Vector3(0.17, 0.075, 0.05), tones.pad, 0.15, "lowerleg" + end, Basis(Vector3.RIGHT, -0.15), 0.8)
			block(Vector3(x, 0.27, 0.12), Vector3(0.11, 0.04, 0.04), tones.pad, 0.45, "lowerleg" + end, Basis.IDENTITY, 0.6)
	if tones.has("hair"):
		_locks(tones.hair, tones.locks)


## 머리카락 가닥. 둥근 투구처럼 보이던 뒤통수와 이마의 윤곽을 깨뜨린다.
func _locks(tone: Array, style: String) -> void:
	var lock := func(at: Vector3, to: Vector3, wide: float, shade: float) -> void:
		var middle := at.lerp(to, 0.5) + Vector3(at.x, 0, at.z).normalized() * 0.035
		rod(at, middle, wide, wide * 0.75, 5, tone, shade, shade + 0.1, "head")
		rod(middle, to, wide * 0.75, 0.006, 5, tone, shade + 0.1, shade + 0.3, "head")
	var drop: float = {"long": 1.12, "short": 1.3, "swept": 1.24}[style]
	for i in 7:
		var a := deg_to_rad(105.0 + i * 25.0)
		var out := Vector3(sin(a), 0, cos(a))
		var tip := 0.52 + (0.06 if i % 2 else 0.0)
		lock.call(out * 0.42 + Vector3.UP * 1.62, out * tip + Vector3.UP * (drop + (0.07 if i % 2 else 0.0)), 0.13, 0.35)
	if style == "long":
		return
	# 앞머리: 가르마에서 양옆으로 흐른다.
	for i in 4:
		var x: float = [-0.34, -0.17, 0.12, 0.31][i]
		var lean: float = [-0.1, -0.09, 0.12, 0.1][i]
		lock.call(Vector3(x * 0.8, 2.06, 0.34), Vector3(x + lean, 1.76 + absf(x) * 0.1, 0.5 - absf(x + lean) * 0.25), 0.1, 0.15)
	# 정수리에서 뒤로 넘어가는 결
	for i in 5:
		var x := -0.28 + i * 0.14
		lock.call(Vector3(x, 2.13 - absf(x) * 0.25, 0.18), Vector3(x * 1.25, 2.02 - absf(x) * 0.2, -0.5), 0.1, 0.1 + 0.08 * (i % 2))


## [뼈 이름, 무게] 묶음. 천의 종류와 위치로 정한다.
func _weigh(kind: String, p: Vector3) -> Array:
	match kind:
		"skirt", "robe":
			var top := 0.6
			var t := clampf((top - p.y) / 0.5, 0.0, 1.0)
			var legs := pow(t, 0.8) * (0.9 if kind == "robe" else 0.75)
			var left := smoothstep(-0.2, 0.2, p.x)
			var shin := smoothstep(0.34, 0.1, p.y) * 0.7
			return [["hips", 1.0 - legs], ["upperleg.l", legs * left], ["upperleg.r", legs * (1.0 - left)]] if shin <= 0.0 else \
				[["hips", 1.0 - legs], ["upperleg.l", legs * left * (1.0 - shin * 0.5)], ["upperleg.r", legs * (1.0 - left) * (1.0 - shin * 0.5)], ["lowerleg.l" if left > 0.5 else "lowerleg.r", legs * maxf(left, 1.0 - left) * shin * 0.5]]
		"tail":
			var hang := clampf((0.62 - p.y) / 0.5, 0.0, 1.0) * 0.45
			var side := smoothstep(-0.25, 0.25, p.x)
			return [["hips", 1.0 - hang], ["upperleg.l", hang * side], ["upperleg.r", hang * (1.0 - side)]]
		"torso":
			if p.y < 0.62:
				return [["hips", 1.0]]
			if p.y < 0.92:
				var a := smoothstep(0.62, 0.92, p.y)
				return [["hips", 1.0 - a], ["spine", a]]
			var b := smoothstep(0.92, 1.05, p.y)
			return [["spine", 1.0 - b], ["chest", b]]
		"arm.l", "arm.r":
			var end := kind.right(2)
			var far := absf(p.x)
			var low := smoothstep(0.36, 0.52, far)
			var up := smoothstep(0.16, 0.3, far)
			return [["chest", (1.0 - low) * (1.0 - up)], ["upperarm" + end, (1.0 - low) * up], ["lowerarm" + end, low]]
	return [[kind, 1.0]]


func _vertex(p: Vector3, tone: Array, shade: float, kind: String) -> void:
	var list := PackedInt32Array([0, 0, 0, 0])
	var weights := PackedFloat32Array([0, 0, 0, 0])
	var parts := _weigh(kind, p)
	var total := 0.0
	for part: Array in parts:
		total += part[1]
	for i in mini(4, parts.size()):
		list[i] = bones[parts[i][0]]
		weights[i] = parts[i][1] / total
	tool.set_bones(list)
	tool.set_weights(weights)
	tool.set_uv(Vector2((tone[0] + 0.42) / 8.0, (tone[1] + lerpf(0.06, 0.94, clampf(shade, 0.0, 1.0))) / 4.0))
	tool.add_vertex(p)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tone: Array, s: Array, kind: String) -> void:
	for corner: Array in [[a, s[0]], [b, s[1]], [c, s[2]], [a, s[0]], [c, s[2]], [d, s[3]]]:
		_vertex(corner[0], tone, corner[1], kind)


## 몸을 두르는 천. rows: [높이, 가로 반지름, 앞뒤 반지름, 앞뒤 중심, 밝기]. 각도 0이 정면, 양수가 왼쪽.
## jag는 밑단을 들쭉날쭉하게, dent는 주름의 깊이.
func cloth(rows: Array, tone: Array, kind: String, from := -180.0, to := 180.0, sides := 20, jag := 0.0, dent := 0.0, thick := 0.018) -> void:
	var grid: Array = []
	for r in rows.size():
		var line: Array[Vector3] = []
		var row: Array = rows[r]
		var depth := float(r) / (rows.size() - 1)
		for i in sides + 1:
			var a: float = deg_to_rad(lerpf(from, to, float(i) / sides))
			var fold := 1.0 - dent * depth * (0.5 + 0.5 * cos(PI * i))
			var y: float = row[0]
			if r == rows.size() - 1 and i % 2 == 1:
				y += jag
			line.append(Vector3(sin(a) * row[1] * fold, y, cos(a) * row[2] * fold + row[3]))
		grid.append(line)
	for r in rows.size() - 1:
		for i in sides:
			var a: Vector3 = grid[r][i]
			var b: Vector3 = grid[r][i + 1]
			var c: Vector3 = grid[r + 1][i + 1]
			var d: Vector3 = grid[r + 1][i]
			var s := [rows[r][4], rows[r][4], rows[r + 1][4], rows[r + 1][4]]
			_quad(a, b, c, d, tone, s, kind) if _faces_out(a, b, c, rows[r]) else _quad(a, d, c, b, tone, [s[0], s[3], s[2], s[1]], kind)
			# 안감
			var inside := func(p: Vector3, row: Array) -> Vector3:
				return p - Vector3(p.x, 0, p.z - row[3]).normalized() * thick
			var e: Vector3 = inside.call(a, rows[r])
			var f: Vector3 = inside.call(b, rows[r])
			var g: Vector3 = inside.call(c, rows[r + 1])
			var h: Vector3 = inside.call(d, rows[r + 1])
			var dark := [1.0, 1.0, 1.0, 1.0]
			_quad(e, h, g, f, tone, dark, kind) if _faces_out(a, b, c, rows[r]) else _quad(e, f, g, h, tone, dark, kind)
			if r == rows.size() - 2:
				_quad(d, c, g, h, tone, [1, 1, 1, 1], kind)
				_quad(d, h, g, c, tone, [1, 1, 1, 1], kind)


## 고도의 면 방향: 시계 방향이 앞이다.
func _faces_out(a: Vector3, b: Vector3, c: Vector3, row: Array) -> bool:
	var normal := (c - a).cross(b - a)
	var middle := (a + b + c) / 3.0
	return normal.dot(Vector3(middle.x, 0.35 if absf(normal.normalized().y) > 0.8 else 0.0, middle.z - row[3])) > 0.0


## 밑단을 두르는 띠.
func hem(row: Array, height: float, tone: Array, shade: float, kind: String, from := -180.0, to := 180.0, sides := 20, jag := 0.0, grow := 0.014) -> void:
	cloth([[row[0] + height, row[1] + grow * 0.7, row[2] + grow * 0.7, row[3], shade * 0.6], [row[0] - 0.008, row[1] + grow, row[2] + grow, row[3], shade]], tone, kind, from, to, sides, jag)


## 두 점 사이의 기둥. 뼈 하나에 물린다.
func rod(a: Vector3, b: Vector3, ra: float, rb: float, sides: int, tone: Array, sa: float, sb: float, kind: String) -> void:
	var axis := (b - a).normalized()
	var side := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.UP).normalized()
	var other := axis.cross(side)
	for i in sides:
		var p := side * cos(TAU * i / sides) + other * sin(TAU * i / sides)
		var q := side * cos(TAU * (i + 1) / sides) + other * sin(TAU * (i + 1) / sides)
		_quad(a + p * ra, a + q * ra, b + q * rb, b + p * rb, tone, [sa, sa, sb, sb], kind)
		for cap: Array in [[a, q * ra, p * ra, sa], [b, p * rb, q * rb, sb]]:
			_vertex(cap[0], tone, cap[3], kind)
			_vertex(cap[0] + cap[1], tone, cap[3], kind)
			_vertex(cap[0] + cap[2], tone, cap[3], kind)


## 모난 덩어리. turn으로 돌린다.
func block(center: Vector3, size: Vector3, tone: Array, shade: float, kind: String, turn := Basis.IDENTITY, taper := 1.0) -> void:
	var h := size * 0.5
	var p: Array[Vector3] = []
	for y in [-1, 1]:
		var k := taper if y < 0 else 1.0
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			p.append(center + turn * Vector3(corner.x * h.x * k, y * h.y, corner.y * h.z))
	tool.set_smooth_group(-1)
	for face: Array in [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [4, 5, 6, 7], [3, 2, 1, 0]]:
		var low := shade + 0.18
		var s := [low if face[0] < 4 else shade, low if face[1] < 4 else shade, low if face[2] < 4 else shade, low if face[3] < 4 else shade]
		_quad(p[face[0]], p[face[1]], p[face[2]], p[face[3]], tone, s, kind)
	tool.set_smooth_group(0)


## 팔을 두르는 소매. x는 어깨에서 손목까지의 거리.
func sleeve(rings: Array, tone: Array, sides := 12, both := true) -> void:
	for sign: float in ([1.0, -1.0] if both else [1.0]):
		var kind := "arm.l" if sign > 0 else "arm.r"
		for r in rings.size() - 1:
			for i in sides:
				var q: Array[Vector3] = []
				for pick: Array in [[r, i], [r, i + 1], [r + 1, i + 1], [r + 1, i]]:
					var ring: Array = rings[pick[0]]
					var a: float = TAU * pick[1] / sides
					q.append(Vector3(sign * ring[0], 1.107 + cos(a) * ring[1] - ring[2], sin(a) * ring[1]))
				var s := [rings[r][3], rings[r][3], rings[r + 1][3], rings[r + 1][3]]
				if sign > 0:
					_quad(q[0], q[1], q[2], q[3], tone, s, kind)
				else:
					_quad(q[0], q[3], q[2], q[1], tone, [s[0], s[3], s[2], s[1]], kind)
				if r == rings.size() - 2:
					# 소맷부리 안쪽은 어둡게 막는다.
					var deep := Vector3(sign * (rings[r + 1][0] - 0.06), 1.107 - rings[r + 1][2], 0)
					var pair := [q[2], q[3]] if sign > 0 else [q[3], q[2]]
					_vertex(deep, tone, 1.0, kind)
					_vertex(pair[1], tone, 1.0, kind)
					_vertex(pair[0], tone, 1.0, kind)


const GOLD_K := [4, 1]
const STEEL := [3, 0]
const DARK_STEEL := [4, 0]
const BROWN := [6, 0]


## 앞뒤로 늘어진 서코트, 목가리개, 허벅지를 덮는 강철판.
func _knight() -> void:
	var red := [0, 1]
	for back in [0.0, 180.0]:
		var wide := 27.0
		var rows := [[1.16, 0.33, 0.31, 0.0, 0.3], [0.95, 0.4, 0.37, 0.0, 0.4], [0.66, 0.43, 0.41, 0.0, 0.5]]
		cloth(rows, red, "torso", back - wide, back + wide, 6)
		cloth([[0.66, 0.43, 0.41, 0.0, 0.5], [0.44, 0.47, 0.47, 0.0, 0.6], [0.2, 0.5, 0.53, 0.0, 0.82]], red, "tail", back - wide, back + wide, 6, 0.0, 0.0)
		hem([0.2, 0.5, 0.53, 0.0], 0.05, GOLD_K, 0.5, "tail", back - wide, back + wide, 6)
		for edge in [-1.0, 1.0]:
			var at: float = back + edge * wide
			cloth([[1.16, 0.34, 0.32, 0.0, 0.3], [0.95, 0.41, 0.38, 0.0, 0.3], [0.66, 0.44, 0.42, 0.0, 0.4]], GOLD_K, "torso", at - 3.0, at + 3.0, 1)
			cloth([[0.66, 0.44, 0.42, 0.0, 0.4], [0.44, 0.48, 0.48, 0.0, 0.5], [0.2, 0.51, 0.54, 0.0, 0.7]], GOLD_K, "tail", at - 3.0, at + 3.0, 1)
	# 문장
	block(Vector3(0, 0.98, 0.39), Vector3(0.17, 0.17, 0.03), GOLD_K, 0.25, "spine", Basis(Vector3.BACK, PI * 0.25))
	block(Vector3(0, 0.98, 0.405), Vector3(0.09, 0.09, 0.03), [1, 1], 0.2, "spine", Basis(Vector3.BACK, PI * 0.25))
	cloth([[1.24, 0.33, 0.33, 0.0, 0.1], [1.12, 0.36, 0.35, 0.0, 0.5]], STEEL, "chest", -180, 180, 16)
	hem([1.21, 0.33, 0.33, 0.0], 0.05, GOLD_K, 0.4, "chest", -180, 180, 16)
	cloth([[0.72, 0.435, 0.41, 0.0, 0.3], [0.64, 0.45, 0.425, 0.0, 0.6]], BROWN, "hips", -180, 180, 20)
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var low := 0.62 - i * 0.1
			var at := side * 72.0
			cloth([[low + 0.02, 0.44 + i * 0.03, 0.42 + i * 0.03, 0.0, 0.1 + i * 0.1], [low - 0.1, 0.49 + i * 0.03, 0.47 + i * 0.03, 0.0, 0.55 + i * 0.1]], STEEL if i % 2 == 0 else DARK_STEEL, "skirt", at - 38, at + 38, 5)


## 발목까지 퍼지는 로브, 어깨 망토, 넓은 소매.
func _mage() -> void:
	var robe := [0, 1]
	var light := [1, 1]
	var gold := [0, 3]
	var pink := [2, 1]
	cloth([[0.72, 0.42, 0.4, 0.0, 0.25], [0.55, 0.47, 0.46, 0.0, 0.4], [0.34, 0.55, 0.54, -0.01, 0.6], [0.1, 0.62, 0.62, -0.02, 0.85]], robe, "robe", 16, 344, 26, 0.0, 0.07)
	hem([0.1, 0.62, 0.62, -0.02], 0.06, gold, 0.5, "robe", 16, 344, 26)
	# 앞섶 사이의 속치마
	cloth([[0.72, 0.4, 0.38, 0.0, 0.3], [0.45, 0.46, 0.46, 0.0, 0.5], [0.16, 0.52, 0.53, 0.0, 0.8]], pink, "robe", -30, 30, 6)
	for side: float in [-1.0, 1.0]:
		cloth([[0.72, 0.43, 0.41, 0.0, 0.3], [0.55, 0.48, 0.47, 0.0, 0.35], [0.34, 0.56, 0.55, -0.01, 0.4], [0.1, 0.63, 0.63, -0.02, 0.5]], gold, "robe", side * 18 - 3, side * 18 + 3, 1)
	cloth([[0.75, 0.43, 0.41, 0.0, 0.2], [0.64, 0.445, 0.425, 0.0, 0.6]], pink, "hips", -180, 180, 20)
	block(Vector3(0, 0.695, 0.43), Vector3(0.13, 0.13, 0.05), gold, 0.2, "hips", Basis(Vector3.BACK, PI * 0.25))
	# 어깨 망토: 별이 박힌 짧은 덮개
	cloth([[1.27, 0.24, 0.24, 0.0, 0.05], [1.17, 0.42, 0.36, 0.0, 0.2], [1.0, 0.54, 0.45, 0.0, 0.55]], light, "chest", 24, 336, 20, 0.05)
	hem([1.0, 0.54, 0.45, 0.0], 0.045, gold, 0.45, "chest", 24, 336, 20, 0.05)
	cloth([[1.33, 0.3, 0.3, -0.02, 0.0], [1.2, 0.27, 0.27, 0.0, 0.4]], light, "chest", 35, 325, 14)
	block(Vector3(0, 1.13, 0.36), Vector3(0.12, 0.12, 0.06), [2, 2], 0.35, "chest", Basis(Vector3.BACK, PI * 0.25))
	sleeve([[0.4, 0.15, 0.0, 0.3], [0.55, 0.18, 0.02, 0.45], [0.72, 0.27, 0.08, 0.7]], robe)
	sleeve([[0.685, 0.268, 0.076, 0.3], [0.735, 0.283, 0.086, 0.5]], gold)


## 물결치는 로브 위로 조개 껍질 깃과 촉수 자락. 얼굴만 드러나는 깊은 두건.
func _abyssal() -> void:
	var robe := [0, 1]
	var light := [1, 1]
	var gold := [0, 3]
	var pale := [2, 1]
	cloth([[0.72, 0.41, 0.39, 0.0, 0.3], [0.55, 0.44, 0.43, 0.0, 0.45], [0.34, 0.5, 0.5, -0.01, 0.65], [0.12, 0.6, 0.62, -0.04, 0.9]], robe, "robe", -180, 180, 26, 0.09, 0.09)
	# 허리에서 흘러내리는 촉수 여섯 가닥
	for i in 6:
		var a := deg_to_rad(-150.0 + i * 60.0)
		var out := Vector3(sin(a), 0, cos(a))
		var side := Vector3(out.z, 0, -out.x)
		var points: Array[Vector3] = [out * 0.43 + Vector3.UP * 0.7, out * 0.53 + Vector3.UP * 0.48, out * 0.6 + side * 0.05 + Vector3.UP * 0.26, out * 0.7 - side * 0.04 + Vector3.UP * 0.12, out * 0.82 + side * 0.06 + Vector3.UP * 0.16]
		for k in 4:
			rod(points[k], points[k + 1], [0.075, 0.066, 0.052, 0.034][k], [0.066, 0.052, 0.034, 0.008][k], 7, light, 0.2 + k * 0.1, 0.3 + k * 0.1, "robe")
			if k < 3:
				rod(points[k].lerp(points[k + 1], 0.5), points[k].lerp(points[k + 1], 0.5) + out * 0.085, 0.03, 0.022, 6, gold, 0.1, 0.1, "robe")
	cloth([[0.76, 0.43, 0.41, 0.0, 0.2], [0.65, 0.445, 0.425, 0.0, 0.6]], pale, "hips", -180, 180, 20)
	rod(Vector3(0, 0.7, 0.4), Vector3(0, 0.7, 0.47), 0.085, 0.06, 8, gold, 0.1, 0.3, "hips")
	# 앞섶
	cloth([[1.16, 0.36, 0.34, 0.0, 0.2], [0.95, 0.42, 0.395, 0.0, 0.35], [0.72, 0.44, 0.42, 0.0, 0.5]], pale, "torso", -15, 15, 4)
	# 조개처럼 겹친 어깨 덮개 두 겹
	for ring in 2:
		var low := 1.04 - ring * 0.1
		cloth([[1.28 - ring * 0.06, 0.26 + ring * 0.1, 0.25 + ring * 0.08, 0.0, 0.05], [low + 0.09, 0.45 + ring * 0.05, 0.38 + ring * 0.04, 0.0, 0.25], [low, 0.53 + ring * 0.06, 0.44 + ring * 0.05, 0.0, 0.55]], light if ring == 0 else robe, "chest", 20, 340, 22, -0.055, 0.05)
	# 뒤로 솟은 부채꼴 깃
	for i in 7:
		var a := deg_to_rad(108.0 + i * 24.0)
		var foot := Vector3(sin(a) * 0.3, 1.2, cos(a) * 0.28 - 0.02)
		var tip := Vector3(sin(a) * 0.66, 1.62 + 0.13 * sin(PI * i / 6.0), cos(a) * 0.58 - 0.08)
		rod(foot, tip, 0.075, 0.018, 5, gold if i % 2 == 0 else light, 0.4, 0.05, "chest")
	# 두건
	cloth([[2.27, 0.02, 0.02, -0.14, 0.0], [2.22, 0.24, 0.22, -0.12, 0.05], [2.1, 0.44, 0.42, -0.08, 0.1], [1.9, 0.57, 0.53, -0.05, 0.2], [1.55, 0.6, 0.57, -0.06, 0.4], [1.24, 0.5, 0.5, -0.08, 0.7]], robe, "head", 50, 310, 20, 0.0, 0.02)
	for side: float in [-1.0, 1.0]:
		cloth([[2.1, 0.45, 0.43, -0.08, 0.1], [1.9, 0.585, 0.545, -0.05, 0.2], [1.55, 0.615, 0.585, -0.06, 0.3], [1.24, 0.515, 0.515, -0.08, 0.5]], gold, "head", side * 53 - 3.5, side * 53 + 3.5, 1)
	sleeve([[0.4, 0.15, 0.0, 0.3], [0.55, 0.17, 0.02, 0.45], [0.7, 0.23, 0.06, 0.75]], robe)
	sleeve([[0.665, 0.222, 0.05, 0.3], [0.715, 0.24, 0.065, 0.5]], gold)


## 갈가리 찢긴 겉옷과 망토, 뿔 달린 어깨, 눈만 보이는 깊은 두건.
func _shade() -> void:
	var cape := [0, 1]
	cloth([[1.18, 0.34, 0.32, 0.0, 0.3], [0.95, 0.41, 0.385, 0.0, 0.45], [0.66, 0.44, 0.42, 0.0, 0.6]], DARK_STEEL, "torso", -180, 180, 20)
	# 앞은 짧고 뒤는 발목까지 찢어진 자락
	for back in [0.0, 180.0]:
		var low := 0.4 if back == 0.0 else 0.12
		var wide := 24.0 if back == 0.0 else 78.0
		cloth([[0.7, 0.45, 0.43, 0.0, 0.3], [0.5, 0.48, 0.48, 0.0, 0.5], [low, 0.53 if back == 0.0 else 0.6, 0.55 if back == 0.0 else 0.66, 0.0, 0.85]], cape, "tail", back - wide, back + wide, 7 if back == 0.0 else 17, 0.15, 0.05)
	for side: float in [-1.0, 1.0]:
		for i in 2:
			var at := side * 66.0
			cloth([[0.7 - i * 0.12, 0.45 + i * 0.035, 0.43 + i * 0.035, 0.0, 0.1], [0.53 - i * 0.12, 0.51 + i * 0.035, 0.49 + i * 0.035, 0.0, 0.6]], STEEL if i == 0 else DARK_STEEL, "skirt", at - 34, at + 34, 5, -0.05)
	cloth([[0.75, 0.445, 0.42, 0.0, 0.3], [0.65, 0.455, 0.43, 0.0, 0.6]], BROWN, "hips", -180, 180, 20)
	block(Vector3(0, 0.7, 0.44), Vector3(0.13, 0.13, 0.05), GOLD_K, 0.2, "hips", Basis(Vector3.BACK, PI * 0.25))
	# 갈비뼈 같은 흉갑
	for i in 3:
		var y := 1.1 - i * 0.13
		cloth([[y + 0.045, 0.375 + i * 0.022, 0.35 + i * 0.022, 0.0, 0.1], [y - 0.045, 0.395 + i * 0.022, 0.37 + i * 0.022, 0.0, 0.5]], STEEL, "torso", -62, 62, 10)
	block(Vector3(0, 1.0, 0.405), Vector3(0.06, 0.36, 0.04), GOLD_K, 0.2, "spine")
	# 어깨 망토
	cloth([[1.3, 0.26, 0.25, 0.0, 0.0], [1.17, 0.44, 0.37, 0.0, 0.2], [0.98, 0.55, 0.47, -0.02, 0.6]], cape, "chest", 32, 328, 22, -0.1, 0.05)
	cloth([[1.16, 0.4, 0.38, -0.02, 0.4], [0.85, 0.5, 0.5, -0.04, 0.6], [0.62, 0.55, 0.58, -0.04, 0.8]], cape, "torso", 118, 242, 12, 0.0, 0.06)
	# 어깨에서 치솟는 뿔
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var foot := Vector3(side * (0.36 + i * 0.06), 1.24 - i * 0.05, -0.04 - i * 0.05)
			var bend := foot + Vector3(side * 0.16, 0.16 - i * 0.03, -0.04)
			rod(foot, bend, 0.075 - i * 0.01, 0.055 - i * 0.01, 6, DARK_STEEL, 0.2, 0.3, "chest")
			rod(bend, bend + Vector3(side * 0.05, 0.24 - i * 0.05, -0.05), 0.055 - i * 0.01, 0.0, 6, STEEL, 0.3, 0.0, "chest")
	# 두건과 얼굴 가리개
	cloth([[2.5, 0.02, 0.02, -0.12, 0.0], [2.42, 0.26, 0.24, -0.1, 0.05], [2.24, 0.5, 0.47, -0.06, 0.12], [1.95, 0.63, 0.6, -0.02, 0.25], [1.55, 0.645, 0.62, -0.03, 0.5], [1.22, 0.52, 0.52, -0.06, 0.8]], cape, "head", 40, 320, 20, 0.0, 0.03)
	# 이마를 덮는 챙과 그 아래의 어둠. 두 눈의 빛은 장식이 따로 단다.
	cloth([[2.5, 0.02, 0.02, -0.12, 0.0], [2.42, 0.26, 0.25, -0.1, 0.05], [2.24, 0.525, 0.52, -0.04, 0.12], [1.98, 0.655, 0.68, 0.0, 0.2], [1.82, 0.66, 0.72, 0.0, 0.35]], cape, "head", -47, 47, 8, -0.06)
	cloth([[2.0, 0.55, 0.57, 0.0, 1.0], [1.74, 0.58, 0.62, 0.0, 1.0], [1.5, 0.55, 0.59, 0.0, 1.0]], cape, "head", -44, 44, 10)
	cloth([[1.58, 0.57, 0.63, 0.0, 0.3], [1.4, 0.54, 0.6, 0.0, 0.5], [1.18, 0.38, 0.42, 0.02, 0.8]], DARK_STEEL, "head", -50, 50, 10)
	hem([1.54, 0.575, 0.635, 0.0], 0.04, GOLD_K, 0.3, "head", -50, 50, 10)
	for side: float in [-1.0, 1.0]:
		rod(Vector3(side * 0.42, 2.1, 0.12), Vector3(side * 0.62, 2.28, 0.04), 0.085, 0.06, 6, DARK_STEEL, 0.2, 0.2, "head")
		rod(Vector3(side * 0.62, 2.28, 0.04), Vector3(side * 0.56, 2.64, -0.06), 0.06, 0.0, 6, STEEL, 0.3, 0.0, "head")
	sleeve([[0.42, 0.15, 0.0, 0.3], [0.56, 0.165, 0.0, 0.5]], cape)
	sleeve([[0.55, 0.155, 0.0, 0.1], [0.74, 0.17, 0.0, 0.5]], STEEL)
	sleeve([[0.71, 0.175, 0.0, 0.1], [0.75, 0.182, 0.0, 0.4]], GOLD_K)


## 갈비뼈를 두른 누더기 예복, 높이 선 깃, 숫양 뿔이 달린 해골 가면.
func _warlock() -> void:
	var robe := [0, 1]
	var light := [1, 1]
	var bone := [0, 2]
	var trim := [2, 1]
	cloth([[0.72, 0.41, 0.39, 0.0, 0.3], [0.52, 0.45, 0.44, 0.0, 0.5], [0.3, 0.53, 0.53, 0.0, 0.7], [0.03, 0.62, 0.63, -0.02, 0.95]], robe, "robe", 22, 338, 26, 0.16, 0.08)
	cloth([[0.72, 0.39, 0.37, 0.0, 0.5], [0.45, 0.45, 0.45, 0.0, 0.7], [0.1, 0.52, 0.53, 0.0, 0.95]], light, "robe", -34, 34, 7, 0.1)
	# 앞에 늘어뜨린 긴 부적
	cloth([[0.72, 0.43, 0.42, 0.0, 0.2], [0.45, 0.48, 0.49, 0.0, 0.3], [0.2, 0.52, 0.55, 0.0, 0.5]], trim, "robe", -13, 13, 3, 0.06)
	for i in 3:
		block(Vector3(0, 0.56 - i * 0.12, 0.475 + i * 0.024), Vector3(0.12 - i * 0.02, 0.035, 0.03), bone, 0.1, "robe")
	cloth([[0.76, 0.43, 0.41, 0.0, 0.2], [0.65, 0.445, 0.425, 0.0, 0.6]], trim, "hips", -180, 180, 20)
	# 허리에 매단 작은 해골 셋
	for a: float in [-62.0, 58.0, 84.0]:
		var out := Vector3(sin(deg_to_rad(a)), 0, cos(deg_to_rad(a)))
		block(out * 0.5 + Vector3.UP * 0.58, Vector3(0.13, 0.13, 0.12), bone, 0.1, "hips", Basis(Vector3.UP, deg_to_rad(a)), 0.7)
		for x: float in [-0.03, 0.03]:
			block(out * 0.565 + Vector3.UP * 0.595 + Vector3(out.z, 0, -out.x) * x, Vector3(0.028, 0.035, 0.02), robe, 1.0, "hips", Basis(Vector3.UP, deg_to_rad(a)))
	# 갈비뼈
	for side: float in [-1.0, 1.0]:
		for i in 4:
			var y := 1.12 - i * 0.105
			var wide := 0.4 + i * 0.012
			var last := Vector3.ZERO
			for k in 5:
				var a := deg_to_rad(lerpf(9.0, 78.0, k / 4.0))
				var p := Vector3(side * sin(a) * wide, y - 0.05 * sin(PI * k / 4.0), cos(a) * (wide - 0.02))
				if k > 0:
					rod(last, p, 0.026 - k * 0.002, 0.024 - k * 0.002, 6, bone, 0.1, 0.35, "chest" if i < 2 else "spine")
				last = p
	rod(Vector3(0, 1.16, 0.39), Vector3(0, 0.78, 0.42), 0.032, 0.02, 6, bone, 0.05, 0.4, "spine")
	# 뾰족하게 갈라진 어깨 덮개와 높이 선 깃
	cloth([[1.29, 0.25, 0.24, 0.0, 0.05], [1.17, 0.46, 0.37, 0.0, 0.25], [1.0, 0.62, 0.45, 0.0, 0.7]], light, "chest", 34, 326, 18, -0.13, 0.04)
	for i in 9:
		var a := deg_to_rad(68.0 + i * 28.0)
		var foot := Vector3(sin(a) * 0.29, 1.2, cos(a) * 0.27)
		rod(foot, Vector3(sin(a) * 0.56, 1.58 + 0.2 * sin(PI * i / 8.0), cos(a) * 0.5 - 0.04), 0.1, 0.0, 4, robe if i % 2 == 0 else trim, 0.6, 0.1, "chest")
	# 해골 가면: 이마, 광대, 이빨. 눈구멍은 어둡게 비운다.
	cloth([[2.02, 0.5, 0.47, -0.02, 0.0], [1.9, 0.56, 0.57, 0.0, 0.05], [1.75, 0.575, 0.61, 0.0, 0.2]], bone, "head", -62, 62, 12)
	cloth([[1.76, 0.55, 0.585, 0.0, 1.0], [1.52, 0.55, 0.585, 0.0, 1.0]], robe, "head", -58, 58, 10)
	cloth([[1.77, 0.11, 0.65, 0.0, 0.1], [1.52, 0.09, 0.655, 0.0, 0.25]], bone, "head", -40, 40, 3)
	cloth([[1.56, 0.575, 0.6, 0.0, 0.15], [1.44, 0.55, 0.6, 0.0, 0.35]], bone, "head", -60, 60, 12)
	for i in 6:
		block(Vector3((i - 2.5) * 0.09, 1.39, 0.565 - 0.03 * absf(i - 2.5)), Vector3(0.065, 0.12, 0.05), bone, 0.05, "head", Basis(Vector3.UP, (i - 2.5) * 0.12), 0.7)
	for side: float in [-1.0, 1.0]:
		var ram: Array[Vector3] = [Vector3(side * 0.42, 1.98, 0.08), Vector3(side * 0.68, 2.16, -0.04), Vector3(side * 0.88, 2.04, -0.14), Vector3(side * 0.9, 1.78, -0.06), Vector3(side * 0.78, 1.62, 0.12), Vector3(side * 0.66, 1.68, 0.26)]
		for k in 5:
			rod(ram[k], ram[k + 1], [0.13, 0.115, 0.095, 0.07, 0.045][k], [0.115, 0.095, 0.07, 0.045, 0.0][k], 8, bone if k % 2 == 0 else [4, 2], 0.55 - k * 0.08, 0.5 - k * 0.08, "head")
	sleeve([[0.4, 0.15, 0.0, 0.3], [0.55, 0.2, 0.03, 0.5], [0.72, 0.3, 0.12, 0.85]], robe)
	sleeve([[0.52, 0.14, 0.0, 0.2], [0.74, 0.155, 0.0, 0.5]], trim)


## 몸에 감은 사슬, 한쪽만 거대한 어깨 갑옷, 쇠 입마개, 가죽 앞치마.
func _chainer() -> void:
	var coat := [0, 1]
	var leather := BROWN
	var brass := [1, 3]
	cloth([[0.72, 0.41, 0.38, 0.0, 0.2], [0.5, 0.46, 0.45, 0.0, 0.45], [0.22, 0.53, 0.54, -0.01, 0.8]], coat, "skirt", 48, 312, 18, 0.1, 0.06)
	# 가죽 앞치마
	cloth([[1.02, 0.37, 0.375, 0.0, 0.2], [0.72, 0.43, 0.42, 0.0, 0.4]], leather, "torso", -30, 30, 6)
	cloth([[0.72, 0.43, 0.42, 0.0, 0.4], [0.45, 0.47, 0.485, 0.0, 0.6], [0.24, 0.5, 0.54, 0.0, 0.8]], leather, "tail", -26, 26, 6)
	cloth([[0.77, 0.43, 0.41, 0.0, 0.2], [0.63, 0.45, 0.43, 0.0, 0.6]], DARK_STEEL, "hips", -180, 180, 20)
	rod(Vector3(0, 0.7, 0.42), Vector3(0, 0.7, 0.49), 0.11, 0.09, 8, brass, 0.1, 0.3, "hips")
	# 비스듬히 두 번 감긴 굵은 사슬
	for wrap in 2:
		var count := 26
		for i in count:
			var a := TAU * i / count
			var tilt := (0.16 if wrap == 0 else -0.13) * sin(a)
			var high := 0.96 - wrap * 0.02 + tilt
			var at := Vector3(sin(a) * 0.44, high, cos(a) * 0.415)
			var turn := Basis(Vector3.UP, a) * Basis(Vector3.BACK, PI * 0.5 + (0.3 if i % 2 == 0 else -0.3))
			block(at, Vector3(0.055, 0.115, 0.05 if i % 2 == 0 else 0.085), STEEL if i % 2 == 0 else DARK_STEEL, 0.15, "torso", turn)
	# 목 보호대와 왼쪽 거대한 어깨 갑옷
	cloth([[1.34, 0.31, 0.31, 0.0, 0.1], [1.2, 0.37, 0.36, 0.0, 0.5]], DARK_STEEL, "chest", -180, 180, 16)
	for i in 3:
		var low := 1.2 - i * 0.11
		cloth([[low + 0.13, 0.3 + i * 0.1, 0.27 + i * 0.05, 0.0, 0.05 + i * 0.1], [low - 0.02, 0.56 + i * 0.05, 0.4 + i * 0.03, 0.0, 0.4 + i * 0.12]], STEEL if i % 2 == 0 else DARK_STEEL, "chest", 32, 148, 9)
		hem([low - 0.02, 0.56 + i * 0.05, 0.4 + i * 0.03, 0.0], 0.035, brass, 0.3, "chest", 32, 148, 9)
	for i in 3:
		var foot := Vector3(0.4 + i * 0.1, 1.33 - i * 0.06, 0.13 - i * 0.13)
		rod(foot, foot + Vector3(0.12, 0.27, 0.02), 0.075, 0.0, 6, DARK_STEEL, 0.2, 0.0, "chest")
	# 오른쪽은 찢어진 소매와 붕대
	cloth([[1.22, 0.34, 0.32, 0.0, 0.2], [1.02, 0.5, 0.42, 0.0, 0.7]], coat, "chest", -146, -34, 9, 0.07)
	# 쇠 입마개: 세로 창살 다섯
	cloth([[1.58, 0.565, 0.6, 0.0, 0.2], [1.48, 0.55, 0.61, 0.0, 0.4]], DARK_STEEL, "head", -74, 74, 12)
	cloth([[1.3, 0.47, 0.52, 0.0, 0.3], [1.2, 0.38, 0.42, 0.02, 0.6]], DARK_STEEL, "head", -74, 74, 12)
	for i in 5:
		var x := (i - 2) * 0.13
		rod(Vector3(x, 1.5, 0.62 - absf(x) * 0.24), Vector3(x * 0.85, 1.26, 0.545 - absf(x) * 0.24), 0.032, 0.032, 6, STEEL, 0.1, 0.4, "head")
	for side: float in [-1.0, 1.0]:
		rod(Vector3(side * 0.55, 1.53, 0.14), Vector3(side * 0.62, 1.53, 0.14), 0.09, 0.07, 8, brass, 0.1, 0.3, "head")
	cloth([[1.98, 0.505, 0.495, -0.02, 0.2], [1.87, 0.55, 0.535, -0.02, 0.6]], DARK_STEEL, "head", -180, 180, 18)
	sleeve([[0.42, 0.15, 0.0, 0.3], [0.58, 0.165, 0.0, 0.6]], coat)
	# 왼팔에 감은 사슬
	for i in 5:
		var x := 0.5 + i * 0.055
		sleeve([[x, 0.158, 0.0, 0.1], [x + 0.035, 0.158, 0.0, 0.5]], STEEL if i % 2 == 0 else DARK_STEEL, 10, true)


## 곧게 떨어지는 예복, 금빛 영대, 어깨 덮개, 머리를 덮는 베일.
func _cleric() -> void:
	var robe := [0, 1]
	var white := [0, 2]
	var gold := [0, 3]
	cloth([[0.72, 0.42, 0.4, 0.0, 0.15], [0.5, 0.45, 0.44, 0.0, 0.35], [0.3, 0.485, 0.48, 0.0, 0.55], [0.08, 0.53, 0.53, 0.0, 0.8]], robe, "robe", -180, 180, 24, 0.0, 0.05)
	hem([0.08, 0.53, 0.53, 0.0], 0.09, gold, 0.5, "robe", -180, 180, 24)
	for side: float in [-1.0, 1.0]:
		var at := side * 23.0
		cloth([[1.16, 0.36, 0.34, 0.0, 0.2], [0.95, 0.43, 0.4, 0.0, 0.3], [0.7, 0.45, 0.43, 0.0, 0.4]], gold, "torso", at - 9, at + 9, 2)
		cloth([[0.7, 0.45, 0.43, 0.0, 0.4], [0.5, 0.475, 0.465, 0.0, 0.45], [0.2, 0.53, 0.525, 0.0, 0.6]], gold, "robe", at - 9, at + 9, 2)
		cloth([[0.31, 0.52, 0.515, 0.0, 0.1], [0.23, 0.535, 0.53, 0.0, 0.2]], white, "robe", at - 9, at + 9, 2)
	cloth([[1.27, 0.25, 0.25, 0.0, 0.05], [1.16, 0.43, 0.37, 0.0, 0.2], [0.98, 0.52, 0.45, 0.0, 0.5]], white, "chest", -180, 180, 22, 0.0, 0.05)
	hem([0.98, 0.52, 0.45, 0.0], 0.05, gold, 0.4, "chest", -180, 180, 22)
	block(Vector3(0, 1.08, 0.44), Vector3(0.05, 0.16, 0.04), gold, 0.2, "chest")
	block(Vector3(0, 1.1, 0.442), Vector3(0.13, 0.045, 0.04), gold, 0.2, "chest")
	# 얼굴만 내놓고 머리카락을 덮는 베일
	cloth([[2.16, 0.36, 0.34, -0.06, 0.0], [1.95, 0.56, 0.52, -0.05, 0.1], [1.6, 0.6, 0.57, -0.06, 0.3], [1.25, 0.57, 0.56, -0.1, 0.6], [1.02, 0.52, 0.54, -0.14, 0.8]], white, "head", 62, 298, 18, 0.0, 0.03)
	for side: float in [-1.0, 1.0]:
		cloth([[2.16, 0.365, 0.345, -0.06, 0.2], [1.95, 0.57, 0.53, -0.05, 0.3], [1.6, 0.61, 0.58, -0.06, 0.4], [1.25, 0.58, 0.57, -0.1, 0.5], [1.02, 0.53, 0.55, -0.14, 0.6]], gold, "head", side * 62 - 3, side * 62 + 3, 1)
	sleeve([[0.42, 0.15, 0.0, 0.15], [0.56, 0.17, 0.01, 0.3], [0.74, 0.225, 0.05, 0.6]], robe)
	sleeve([[0.68, 0.217, 0.046, 0.3], [0.75, 0.24, 0.055, 0.5]], gold)


## 두꺼운 목도리, 갈라진 긴 옷자락, 감아 맨 팔.
func _rogue() -> void:
	var dark := [0, 1]
	var cloth_tone := [1, 1]
	var red := [4, 3]
	for side: float in [-1.0, 1.0]:
		var from := side * 98.0
		var a := from - 72.0
		cloth([[0.7, 0.4, 0.37, 0.0, 0.15], [0.5, 0.45, 0.44, 0.0, 0.35], [0.26, 0.53, 0.55, -0.02, 0.6], [0.05 if side > 0 else 0.13, 0.57, 0.63, -0.04, 0.85]], dark, "skirt", a, a + 144, 10, 0.07, 0.05)
	cloth([[0.74, 0.41, 0.38, 0.0, 0.2], [0.63, 0.42, 0.395, 0.0, 0.5]], red, "hips", -180, 180, 18)
	# 옆으로 늘어진 허리끈
	cloth([[0.66, 0.44, 0.42, 0.0, 0.4], [0.45, 0.48, 0.47, 0.0, 0.5], [0.2, 0.52, 0.53, 0.0, 0.7]], red, "skirt", 38, 58, 2, 0.06)
	cloth([[1.36, 0.36, 0.36, 0.02, 0.15], [1.25, 0.47, 0.45, 0.03, 0.3], [1.12, 0.4, 0.38, 0.02, 0.7]], red, "chest", -180, 180, 16, 0.0, 0.05)
	cloth([[1.16, 0.45, 0.4, 0.0, 0.3], [1.0, 0.44, 0.42, 0.0, 0.5], [0.86, 0.42, 0.4, 0.0, 0.75]], red, "chest", 18, 58, 4, 0.08)
	# 엇갈려 맨 가죽 띠와 단검집
	for i in 7:
		var t := i / 6.0
		var a := deg_to_rad(lerpf(-62, 62, t))
		block(Vector3(sin(a) * 0.4, lerpf(1.08, 0.74, t), cos(a) * 0.375), Vector3(0.13, 0.075, 0.04), BROWN, 0.35, "spine", Basis(Vector3.UP, a) * Basis(Vector3.BACK, -0.45))
	for i in 3:
		block(Vector3(-0.21 + i * 0.13, 0.98 - i * 0.1, 0.4), Vector3(0.05, 0.13, 0.05), STEEL, 0.1, "spine", Basis(Vector3.BACK, -0.5), 0.6)
	for x: float in [0.5, 0.58, 0.66]:
		sleeve([[x, 0.142, 0.0, 0.3], [x + 0.055, 0.138, 0.0, 0.6]], cloth_tone)


## 나뭇잎 단을 댄 겉옷, 뒤로 젖힌 두건, 한쪽 어깨 망토, 목 긴 장화.
func _ranger() -> void:
	var dark := [0, 1]
	var leaf := [1, 1]
	var lime := [2, 2]
	cloth([[0.7, 0.4, 0.37, 0.0, 0.2], [0.52, 0.46, 0.44, 0.0, 0.4], [0.24, 0.55, 0.54, 0.0, 0.8]], dark, "skirt", 12, 348, 18, 0.12)
	cloth([[0.7, 0.41, 0.38, 0.0, 0.1], [0.56, 0.46, 0.44, 0.0, 0.3], [0.38, 0.52, 0.5, 0.0, 0.65]], leaf, "skirt", 20, 340, 18, 0.1)
	cloth([[0.74, 0.41, 0.385, 0.0, 0.2], [0.63, 0.425, 0.4, 0.0, 0.6]], BROWN, "hips", -180, 180, 18)
	block(Vector3(0, 0.685, 0.4), Vector3(0.12, 0.1, 0.05), [1, 3], 0.15, "hips")
	block(Vector3(0.3, 0.62, 0.32), Vector3(0.14, 0.15, 0.1), BROWN, 0.2, "hips", Basis(Vector3.UP, 0.75))
	# 젖힌 두건
	cloth([[1.34, 0.33, 0.33, -0.03, 0.1], [1.26, 0.47, 0.47, -0.05, 0.25], [1.12, 0.4, 0.4, -0.02, 0.6]], leaf, "chest", -180, 180, 18, 0.0, 0.03)
	cloth([[1.36, 0.3, 0.2, -0.36, 0.2], [1.22, 0.33, 0.26, -0.4, 0.4], [1.02, 0.2, 0.18, -0.4, 0.75], [0.94, 0.05, 0.05, -0.4, 0.9]], leaf, "chest", -180, 180, 12)
	# 활을 든 쪽 어깨를 덮는 잎 망토
	cloth([[1.2, 0.36, 0.33, 0.0, 0.2], [1.06, 0.5, 0.42, 0.0, 0.45], [0.82, 0.55, 0.47, 0.0, 0.8]], dark, "chest", 22, 158, 10, 0.1)
	cloth([[1.21, 0.37, 0.34, 0.0, 0.1], [1.1, 0.5, 0.42, 0.0, 0.3], [0.96, 0.55, 0.46, 0.0, 0.55]], leaf, "chest", 26, 154, 10, 0.08)
	block(Vector3(0.17, 1.17, 0.36), Vector3(0.1, 0.1, 0.05), [1, 3], 0.1, "chest", Basis(Vector3.BACK, PI * 0.25))
	for side: float in [-1.0, 1.0]:
		var end := ".l" if side > 0 else ".r"
		for band: Array in [[0.31, 0.2, 0.135, 0.155, BROWN, 0.2], [0.33, 0.28, 0.165, 0.158, leaf, 0.4]]:
			rod(Vector3(side * 0.171, band[1], -0.0), Vector3(side * 0.171, band[0], -0.0), band[2], band[3], 10, band[4], band[5] + 0.3, band[5], "lowerleg" + end)
	sleeve([[0.48, 0.138, 0.0, 0.2], [0.62, 0.15, 0.0, 0.35], [0.7, 0.142, 0.0, 0.6]], BROWN)


## 큰 털 깃, 털가죽 허리옷, 뼈 버클, 엇갈린 가죽끈.
func _berserker() -> void:
	var fur := [4, 1]
	var fur_dark := [6, 1]
	var bone := [2, 1]
	for layer: Array in [[0.0, fur_dark, 0.0], [0.05, fur, 9.0]]:
		var up: float = layer[0]
		cloth([[0.7, 0.42 + up * 0.2, 0.4 + up * 0.2, 0.0, 0.2], [0.5, 0.48 + up * 0.3, 0.47 + up * 0.3, 0.0, 0.45], [0.2 + up * 3.0, 0.57 + up * 0.2, 0.56 + up * 0.2, 0.0, 0.85]], layer[1], "skirt", -180 + layer[2], 180 + layer[2], 24, 0.09, 0.08)
	cloth([[0.78, 0.43, 0.4, 0.0, 0.2], [0.62, 0.455, 0.43, 0.0, 0.7]], [5, 1], "hips", -180, 180, 18)
	block(Vector3(0, 0.71, 0.44), Vector3(0.19, 0.16, 0.07), bone, 0.05, "hips", Basis.IDENTITY, 0.65)
	for side: float in [-1.0, 1.0]:
		block(Vector3(side * 0.045, 0.72, 0.475), Vector3(0.045, 0.045, 0.02), [2, 0], 0.6, "hips")
		rod(Vector3(side * 0.09, 0.76, 0.44), Vector3(side * 0.17, 0.85, 0.45), 0.03, 0.004, 5, bone, 0.2, 0.0, "hips")
		# 가죽끈
		for i in 6:
			var t := i / 5.0
			var a := deg_to_rad(lerpf(side * 50, side * -12, t))
			block(Vector3(sin(a) * 0.41, lerpf(1.12, 0.8, t), cos(a) * 0.385), Vector3(0.12, 0.08, 0.04), [5, 1], 0.4, "spine", Basis(Vector3.UP, a) * Basis(Vector3.BACK, side * 0.65))
	block(Vector3(0, 0.93, 0.4), Vector3(0.14, 0.14, 0.05), bone, 0.15, "spine", Basis(Vector3.BACK, PI * 0.25))
	# 털 깃: 두 겹의 가시 같은 털
	for ring: Array in [[14, 1.2, 0.36, 0.6, -0.05, fur], [13, 1.27, 0.3, 0.5, 0.05, fur_dark]]:
		for i in int(ring[0]):
			var a: float = TAU * (i + 0.5) / ring[0]
			var out := Vector3(sin(a), 0, cos(a) * 0.86)
			var long := 1.0 + 0.16 * sin(i * 2.7)
			rod(out * ring[2] * 0.7 + Vector3.UP * ring[1], out * ring[3] * long + Vector3.UP * (ring[1] + ring[4]), 0.1, 0.012, 5, ring[5], 0.6, 0.0, "chest")
	cloth([[1.3, 0.28, 0.28, 0.0, 0.4], [1.14, 0.4, 0.37, 0.0, 0.7]], fur_dark, "chest", -180, 180, 14)
	sleeve([[0.5, 0.15, 0.0, 0.3], [0.68, 0.165, 0.0, 0.6]], [5, 1])
	for i in 8:
		var a := TAU * i / 8.0
		for side: float in [-1.0, 1.0]:
			var out := Vector3(0, cos(a), sin(a))
			rod(Vector3(side * 0.51, 1.107, 0) + out * 0.13, Vector3(side * 0.42, 1.107, 0) + out * 0.23, 0.06, 0.008, 4, fur, 0.6, 0.1, "lowerarm.l" if side > 0 else "lowerarm.r")
