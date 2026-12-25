class_name Garments
extends RefCounted
## 뼈에 물려 함께 휘는 천과 막대, 덩이를 만드는 옷 도구. 색은 색상표에서 고른다. Figure가 이것으로 직업의 몸을 빚는다.
## 색상표는 8칸 x 4줄이고 칸 안은 위에서 아래로 어두워진다. 그래서 염색 외형이 옷에도 그대로 먹는다.
## 정면은 +Z, 왼쪽은 +X. 단위는 모델 단위다.

var tool := SurfaceTool.new()
var bones: Dictionary


func _init(bone_index: Dictionary) -> void:
	bones = bone_index
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)


## [뼈 이름, 무게] 묶음. Figure가 천의 종류와 위치로 정한다.
func _weigh(kind: String, _p: Vector3) -> Array:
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
