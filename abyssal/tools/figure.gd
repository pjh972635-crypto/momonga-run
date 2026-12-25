class_name Figure
extends Garments
## 직업 열 명의 몸을 처음부터 빚는다. 큰 눈, 덩어리진 머리카락, 금테를 두른 옷.
## 옷 도구(cloth, hem, rod, block)는 Garments의 것을 쓰되, 자리는 고쳐진 뼈대(Proportions) 위에서 잰다.
## 색 칸의 뜻은 tools/make_figures.py와 같다.

const SKIN := [0, 0]
const BLUSH := [1, 0]
const HAIR := [2, 0]
const HAIR2 := [3, 0]
const MAIN := [4, 0]
const MAIN2 := [5, 0]
const SUB := [6, 0]
const SUB2 := [7, 0]
const LIGHT := [0, 1]
const TRIM := [1, 1]
const TRIM2 := [2, 1]
const LEATHER := [3, 1]
const LEATHER2 := [4, 1]
const METAL := [5, 1]
const METAL2 := [6, 1]
const GLOW := [7, 1]
const BOOT := [0, 2]
const BLACK := [1, 2]
const CAPE := [2, 2]
const LINING := [3, 2]
const WHITE := [4, 2]
const GEM := [5, 2]
const FUR := [6, 2]
const BONE := [7, 2]
const STRAP := [1, 3]
const SOCK := [2, 3]

const ARM_Y := 1.436
const LEG_X := 0.144
## 얼굴의 자리. 눈의 뼈(CharacterVisual이 눌러 감긴다)와 같은 높이다.
const EYE := Vector3(0.108, 1.852, 0.0)

## 머리의 단면: [높이, 가로, 앞, 뒤]
const HEAD := [
	[2.215, 0.0, 0.0, 0.03], [2.2, 0.095, 0.075, 0.12], [2.15, 0.18, 0.155, 0.2], [2.07, 0.24, 0.214, 0.262], [1.97, 0.271, 0.246, 0.29],
	[1.88, 0.274, 0.253, 0.286], [1.81, 0.262, 0.25, 0.256], [1.755, 0.236, 0.243, 0.2], [1.71, 0.19, 0.232, 0.14], [1.675, 0.13, 0.216, 0.085], [1.65, 0.062, 0.19, 0.03], [1.643, 0.0, 0.15, -0.1],
]

## 얼굴 그림(눈, 눈썹, 입, 볼)은 다른 재질이라 따로 모은다.
var face := SurfaceTool.new()
## 모자와 두건. 다른 머리 외형을 고르면 벗는다.
var hat := SurfaceTool.new()
var _main: SurfaceTool
## 여성스러운 몸인가. 어깨가 좁고 허리가 가늘다.
var _slim := false


func _init(bone_index: Dictionary) -> void:
	super(bone_index)
	_main = tool
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	hat.begin(Mesh.PRIMITIVE_TRIANGLES)
	hat.set_smooth_group(0)


## {body, face, hat}. 모자가 없으면 hat은 빈 배열이다.
func build(kind: String, row: int) -> Dictionary:
	_slim = kind in ["mage", "ranger", "cleric", "abyssal"]
	_head(row)
	call("_" + kind)
	tool = _main
	_main.generate_normals()
	var out := {"body": _main.commit_to_arrays(), "face": face.commit_to_arrays(), "hat": []}
	hat.generate_normals()
	var top := hat.commit_to_arrays()
	if top[Mesh.ARRAY_VERTEX] != null and (top[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
		out.hat = top
	return out


func _on_hat() -> void:
	tool = hat


func _on_body() -> void:
	tool = _main


# --- 뼈에 물리기 ---

func _weigh(kind: String, p: Vector3) -> Array:
	match kind:
		"skirt", "robe":
			var t := clampf((0.9 - p.y) / 0.62, 0.0, 1.0)
			var legs := pow(t, 0.85) * (0.86 if kind == "robe" else 0.72)
			var left := smoothstep(-0.17, 0.17, p.x)
			var shin := smoothstep(0.46, 0.12, p.y) * 0.4
			return [["hips", 1.0 - legs], ["upperleg.l", legs * left * (1.0 - shin)], ["upperleg.r", legs * (1.0 - left) * (1.0 - shin)], ["lowerleg.l" if left > 0.5 else "lowerleg.r", legs * maxf(left, 1.0 - left) * shin]]
		"cape":
			var low := smoothstep(1.25, 0.75, p.y)
			var hang := smoothstep(0.8, 0.15, p.y) * 0.4
			var side := smoothstep(-0.25, 0.25, p.x)
			return [["chest", 1.0 - low], ["hips", low * (1.0 - hang)], ["upperleg.l", low * hang * side], ["upperleg.r", low * hang * (1.0 - side)]]
		"torso":
			if p.y < 0.9:
				return [["hips", 1.0]]
			if p.y < 1.08:
				var a := smoothstep(0.9, 1.08, p.y)
				return [["hips", 1.0 - a], ["spine", a]]
			var b := smoothstep(1.1, 1.32, p.y)
			return [["spine", 1.0 - b], ["chest", b]]
		"neck":
			var n := smoothstep(1.52, 1.66, p.y)
			return [["chest", 1.0 - n], ["head", n]]
		"mane":
			# 어깨 아래로 내려온 긴 머리는 몸을 따른다.
			var fall := smoothstep(1.62, 1.2, p.y) * 0.75
			return [["head", 1.0 - fall], ["chest", fall]]
		"arm.l", "arm.r":
			var end := kind.right(2)
			var far := absf(p.x)
			var root := smoothstep(0.17, 0.27, far)
			var low := smoothstep(0.47, 0.6, far)
			var tip := smoothstep(0.84, 0.9, far)
			return [["chest", 1.0 - root], ["upperarm" + end, root * (1.0 - low)], ["lowerarm" + end, low * (1.0 - tip)], ["wrist" + end, low * tip]]
		"leg.l", "leg.r":
			var foot := kind.right(2)
			var hip := smoothstep(0.92, 0.78, p.y)
			var knee := smoothstep(0.49, 0.35, p.y)
			var sole := smoothstep(0.17, 0.1, p.y)
			return [["hips", 1.0 - hip], ["upperleg" + foot, hip * (1.0 - knee)], ["lowerleg" + foot, knee * (1.0 - sole)], ["foot" + foot, sole]]
		"shoe.l", "shoe.r":
			var end2 := kind.right(2)
			var bend := smoothstep(0.05, 0.11, p.z)
			return [["foot" + end2, 1.0 - bend], ["toes" + end2, bend]]
	return [[kind, 1.0]]


# --- 덩어리 빚기 ---

func _tri(a: Vector3, b: Vector3, c: Vector3, tone: Array, s: Array, kind: String, away: Vector3) -> void:
	if (c - a).cross(b - a).dot(away) >= 0.0:
		_vertex(a, tone, s[0], kind); _vertex(b, tone, s[1], kind); _vertex(c, tone, s[2], kind)
	else:
		_vertex(a, tone, s[0], kind); _vertex(c, tone, s[2], kind); _vertex(b, tone, s[1], kind)


## 고리를 잇는 살. ring = [가운데, 가로 벡터, 세로 벡터, 밝기]. from~to는 두르는 각도(0이 세로 벡터 쪽).
func loft(rings: Array, tone: Array, kind: String, sides := 14, caps := true, from := 0.0, to := 360.0) -> void:
	var grid: Array = []
	for ring: Array in rings:
		var line: Array[Vector3] = []
		for i in sides + 1:
			var a := deg_to_rad(lerpf(from, to, float(i) / sides))
			line.append(ring[0] + ring[1] * sin(a) + ring[2] * cos(a))
		if to - from >= 359.9:
			line[sides] = line[0]
		grid.append(line)
	for r in rings.size() - 1:
		var middle: Vector3 = (rings[r][0] + rings[r + 1][0]) * 0.5
		for i in sides:
			var a: Vector3 = grid[r][i]
			var b: Vector3 = grid[r][i + 1]
			var c: Vector3 = grid[r + 1][i + 1]
			var d: Vector3 = grid[r + 1][i]
			var away := (a + b + c + d) * 0.25 - middle
			var top: float = rings[r][3]
			var low: float = rings[r + 1][3]
			if not a.is_equal_approx(b):
				_tri(a, b, c, tone, [top, top, low], kind, away)
			if not c.is_equal_approx(d):
				_tri(a, c, d, tone, [top, low, low], kind, away)
	if caps:
		for end: Array in [[0, 1], [rings.size() - 1, rings.size() - 2]]:
			var ring: Array = rings[end[0]]
			var away: Vector3 = ring[0] - rings[end[1]][0]
			for i in sides:
				var p: Vector3 = grid[end[0]][i]
				var q: Vector3 = grid[end[0]][i + 1]
				if not p.is_equal_approx(q):
					_tri(ring[0], p, q, tone, [ring[3], ring[3], ring[3]], kind, away)


## 위아래로 선 살. rows: [높이, 가로, 앞, 뒤, 밝기, 앞뒤 중심]
func column(rows: Array, tone: Array, kind: String, sides := 18, x := 0.0, caps := true) -> void:
	var grid: Array = []
	for row: Array in rows:
		var line: Array[Vector3] = []
		for i in sides:
			line.append(_round(row, TAU * i / sides) + Vector3(x, 0, 0))
		line.append(line[0])
		grid.append(line)
	for r in rows.size() - 1:
		var middle := Vector3(x, (float(rows[r][0]) + rows[r + 1][0]) * 0.5, rows[r][5] if rows[r].size() > 5 else 0.0)
		for i in sides:
			var a: Vector3 = grid[r][i]
			var b: Vector3 = grid[r][i + 1]
			var c: Vector3 = grid[r + 1][i + 1]
			var d: Vector3 = grid[r + 1][i]
			var away := (a + b + c + d) * 0.25 - middle
			if not a.is_equal_approx(b):
				_tri(a, b, c, tone, [rows[r][4], rows[r][4], rows[r + 1][4]], kind, away)
			if not c.is_equal_approx(d):
				_tri(a, c, d, tone, [rows[r][4], rows[r + 1][4], rows[r + 1][4]], kind, away)
	if caps:
		for end: Array in [[0, 1.0], [rows.size() - 1, -1.0]]:
			var row: Array = rows[end[0]]
			var core := Vector3(x, row[0], row[5] if row.size() > 5 else 0.0)
			for i in sides:
				if not grid[end[0]][i].is_equal_approx(grid[end[0]][i + 1]):
					_tri(core, grid[end[0]][i], grid[end[0]][i + 1], tone, [row[4], row[4], row[4]], kind, Vector3.UP * end[1])


static func _round(row: Array, a: float) -> Vector3:
	var s := sin(a)
	var c := cos(a)
	return Vector3(s * row[1], row[0], (c * row[2] if c > 0.0 else c * row[3]) + (row[5] if row.size() > 5 else 0.0))


static func _bow(points: Array, count: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in count + 1:
		var t := float(i) / count * (points.size() - 1)
		var k := mini(int(t), points.size() - 2)
		var p0: Vector3 = points[maxi(k - 1, 0)]
		var p3: Vector3 = points[mini(k + 2, points.size() - 1)]
		out.append((points[k] as Vector3).cubic_interpolate(points[k + 1], p0, p3, t - k))
	return out


## 휘어지며 가늘어지는 가닥. 머리카락, 촉수, 띠에 쓴다. core는 안쪽이 어디인지 알려 준다.
## widths: 길이를 따라 바뀌는 반폭. flat: 두께의 비율.
func strand(points: Array, widths: Array, flat: float, tone: Array, s0: float, s1: float, kind: String, core := Vector3.INF, steps := 6, sides := 6) -> void:
	var path := _bow(points, steps)
	var rings: Array = []
	for i in path.size():
		var t := float(i) / steps
		var along := (path[mini(i + 1, steps)] - path[maxi(i - 1, 0)]).normalized()
		var out := (path[i] - core) if core != Vector3.INF else Vector3.BACK
		out = (out - along * out.dot(along)).normalized()
		var side := along.cross(out).normalized()
		var w := t * (widths.size() - 1)
		var k := mini(int(w), widths.size() - 2)
		var wide: float = lerpf(widths[k], widths[k + 1], w - k)
		rings.append([path[i], side * wide, out * wide * flat, lerpf(s0, s1, t)])
	loft(rings, tone, kind, sides)


## 테를 두른 갑옷 판. 뼈 하나에 물린 휘어진 껍질. 가운데가 솟는다.
func plate(center: Vector3, turn: Basis, size: Vector3, tone: Array, edge: Array, kind: String, tip := 0.0) -> void:
	# 가로 6칸, 세로 4칸의 껍질
	var at := func(u: float, v: float, grow: float) -> Vector3:
		var x := u * (1.0 + grow)
		var y := v * (1.0 + grow)
		var bulge := cos(clampf(u, -1, 1) * PI * 0.5) * 0.5 + 0.5 - v * v * 0.35
		var narrow := 1.0 - tip * clampf(-v, 0.0, 1.0)
		var drop := -tip * 0.55 * (1.0 - absf(u)) * clampf(-v, 0.0, 1.0)
		return center + turn * Vector3(x * size.x * 0.5 * narrow, (y + drop) * size.y * 0.5, bulge * size.z + grow * -0.02)
	for layer: Array in [[edge, 0.13, -0.012], [tone, 0.0, 0.0]]:
		for iy in 4:
			for ix in 6:
				var u0 := -1.0 + ix / 3.0
				var u1 := -1.0 + (ix + 1) / 3.0
				var v0 := 1.0 - iy * 0.5
				var v1 := 1.0 - (iy + 1) * 0.5
				var push := turn * Vector3(0, 0, layer[2])
				var a: Vector3 = at.call(u0, v0, layer[1]) + push
				var b: Vector3 = at.call(u1, v0, layer[1]) + push
				var c: Vector3 = at.call(u1, v1, layer[1]) + push
				var d: Vector3 = at.call(u0, v1, layer[1]) + push
				var s0 := 0.05 + iy * 0.17
				_tri(a, b, c, layer[0], [s0, s0, s0 + 0.17], kind, turn * Vector3.BACK)
				_tri(a, c, d, layer[0], [s0, s0 + 0.17, s0 + 0.17], kind, turn * Vector3.BACK)
				if layer[1] > 0.0:
					_tri(a, b, c, layer[0], [0.9, 0.9, 1.0], kind, turn * Vector3.FORWARD)
					_tri(a, c, d, layer[0], [0.9, 1.0, 1.0], kind, turn * Vector3.FORWARD)


## 여덟 면 보석.
func gem(center: Vector3, wide: float, tall: float, thick: float, tone: Array, kind: String, turn := Basis.IDENTITY) -> void:
	tool.set_smooth_group(-1)
	var ends := [Vector3(0, tall, 0), Vector3(0, -tall, 0)]
	var ring := [Vector3(wide, 0, 0), Vector3(0, 0, thick), Vector3(-wide, 0, 0), Vector3(0, 0, -thick)]
	for i in 4:
		for e in 2:
			var a: Vector3 = turn * ends[e]
			var b: Vector3 = turn * ring[i]
			var c: Vector3 = turn * ring[(i + 1) % 4]
			var s := [0.0, 0.25, 0.7, 0.45][i] + e * 0.2 as float
			_tri(center + a, center + b, center + c, tone, [s, s, s], kind, a + b + c)
	tool.set_smooth_group(0)


## 납작한 별 또는 십자. spikes 갈래.
func star(center: Vector3, turn: Basis, reach: float, inner: float, spikes: int, tone: Array, kind: String, thick := 0.022, skew := 1.0) -> void:
	tool.set_smooth_group(-1)
	for i in spikes * 2:
		var point := func(k: int) -> Vector3:
			var a := PI * k / spikes
			var r := reach * (skew if k % 4 == 2 and spikes == 4 else 1.0) if k % 2 == 0 else inner
			return Vector3(sin(a) * r, cos(a) * r, 0)
		var p: Vector3 = turn * point.call(i)
		var q: Vector3 = turn * point.call(i + 1)
		var up := turn * Vector3(0, 0, thick)
		var s := 0.05 if i % 2 == 0 else 0.45
		_tri(center + up, center + p, center + q, tone, [s, s, s], kind, up)
		_tri(center - up, center + p, center + q, tone, [0.9, 0.9, 0.9], kind, -up)
	tool.set_smooth_group(0)


## 허리띠와 버클.
func belt(y: float, rx: float, rz: float, tall: float, tone: Array, buckle: Array, tilt := 0.0, stone := []) -> void:
	cloth([[y + tall * 0.5, rx, rz, 0.0, 0.1], [y, rx + 0.012, rz + 0.012, 0.0, 0.3], [y - tall * 0.5, rx + 0.004, rz + 0.004, 0.0, 0.7]], tone, "hips", -180, 180, 20)
	if buckle:
		star(Vector3(tilt, y, rz + 0.024), Basis.IDENTITY, tall * 0.95, tall * 0.42, 4, buckle, "hips", 0.02)
		if stone:
			gem(Vector3(tilt, y, rz + 0.04), tall * 0.3, tall * 0.42, 0.02, stone, "hips")


# --- 몸의 바탕 ---

static func _span(rows: Array, y: float) -> Array:
	for i in rows.size() - 1:
		if y <= rows[i][0] and y >= rows[i + 1][0]:
			var t: float = (rows[i][0] - y) / maxf(rows[i][0] - rows[i + 1][0], 0.0001)
			# 단면의 끝은 둥글게 닫힌다.
			var out := [y]
			for k in range(1, 4):
				out.append(lerpf(rows[i][k], rows[i + 1][k], t))
			return out
	return rows[0] if y > rows[0][0] else rows[-1]


## 얼굴 겉면의 앞쪽 깊이.
static func _skin_z(x: float, y: float) -> float:
	var row := _span(HEAD, y)
	var u := clampf(absf(x) / maxf(row[1], 0.01), 0.0, 1.0)
	return row[2] * sqrt(1.0 - u * u)


func _head(row: int) -> void:
	var rows: Array = []
	for h: Array in HEAD:
		rows.append([h[0], h[1], h[2], h[3], lerpf(0.08, 0.36, smoothstep(1.8, 1.645, h[0]))])
	column(rows, SKIN, "head", 26)
	# 코끝, 귀, 목
	var nose := Vector3(0, 1.772, _skin_z(0, 1.772))
	for side: float in [-1.0, 1.0]:
		_tri(nose + Vector3(0, 0.026, -0.004), nose + Vector3(side * 0.013, -0.009, -0.002), nose + Vector3(0, -0.004, 0.017), SKIN, [0.05, 0.3, 0.0], "head", Vector3(side, 0.3, 1))
		_tri(nose + Vector3(0, -0.004, 0.017), nose + Vector3(side * 0.013, -0.009, -0.002), nose + Vector3(0, -0.013, -0.004), SKIN, [0.0, 0.5, 0.8], "head", Vector3(side, -1.0, 0.6))
		var ear := Vector3(side * 0.268, 1.83, -0.01)
		loft([[ear + Vector3(-side * 0.02, 0.05, 0.0), Vector3(0, 0, 0.016), Vector3(side * 0.008, 0, 0), 0.2], [ear + Vector3(side * 0.012, 0.025, -0.008), Vector3(0, 0, 0.034), Vector3(side * 0.014, 0, 0), 0.25], [ear + Vector3(side * 0.006, -0.02, 0.0), Vector3(0, 0, 0.026), Vector3(side * 0.012, 0, 0), 0.4], [ear + Vector3(-side * 0.012, -0.05, 0.006), Vector3(0, 0, 0.008), Vector3(side * 0.006, 0, 0), 0.5]], SKIN, "head", 8)
	var neck := 0.062 if _slim else 0.076
	column([[1.72, neck, neck, neck, 0.75, 0.0], [1.6, neck, neck, neck, 0.62, -0.004], [1.5, neck * 1.25, neck * 1.2, neck * 1.2, 0.4, -0.008]], SKIN, "neck", 12)
	# 그림: 눈은 눈의 뼈에, 나머지는 머리에
	for side: float in [-1.0, 1.0]:
		_patch(Vector2(EYE.x * side, EYE.y), Vector2(0.168, 0.186), row, 0, side < 0, "eyes", 0.006, 1.0)
		_patch(Vector2(0.112 * side, 1.962), Vector2(0.132, 0.132), row, 1, side < 0, "head", 0.007, 1.0)
		_patch(Vector2(0.15 * side, 1.772), Vector2(0.13, 0.12), row, 3, false, "head", 0.003, 1.0)
	_patch(Vector2(0.0, 1.712), Vector2(0.105, 0.105), row, 2, false, "head", 0.005, 1.0)


## 얼굴 겉면을 따라 휘는 그림 한 장.
func _patch(at: Vector2, size: Vector2, row: int, cell: int, flip: bool, bone: String, lift: float, _s: float) -> void:
	const N := 6
	var corner := Vector2((row % 2) * 4 + cell, row / 2)
	for iy in N:
		for ix in N:
			var pts: Array = []
			for c: Vector2 in [Vector2(ix, iy), Vector2(ix + 1, iy), Vector2(ix + 1, iy + 1), Vector2(ix, iy), Vector2(ix + 1, iy + 1), Vector2(ix, iy + 1)]:
				var uv := c / N
				var x := at.x + (uv.x - 0.5) * size.x
				var y := at.y - (uv.y - 0.5) * size.y
				pts.append([Vector3(x, y, _skin_z(x, y) + lift), Vector2(1.0 - uv.x if flip else uv.x, uv.y)])
			for p: Array in pts:
				var spot: Vector3 = p[0]
				face.set_normal(Vector3(spot.x * 1.6, (spot.y - 1.86) * 0.6, 0.3).normalized())
				face.set_uv(Vector2((corner.x + clampf(p[1].x, 0.004, 0.996)) / 8.0, (corner.y + clampf(p[1].y, 0.004, 0.996)) / 5.0))
				face.set_bones(PackedInt32Array([bones[bone], 0, 0, 0]))
				face.set_weights(PackedFloat32Array([1, 0, 0, 0]))
				face.add_vertex(spot)


## 몸통. 색은 옷감이다. 살이 드러나는 곳은 옷본마다 따로 덮는다.
func _torso(tone: Array, wide := 1.0) -> void:
	if _slim:
		column([[1.53, 0.07, 0.066, 0.07, 0.1, -0.008], [1.5, 0.115, 0.075, 0.085, 0.12, -0.008], [1.44, 0.165, 0.098, 0.105, 0.15], [1.36, 0.172, 0.128, 0.115, 0.2], [1.29, 0.163, 0.142, 0.11, 0.32], [1.21, 0.142, 0.122, 0.1, 0.45], [1.11, 0.12, 0.1, 0.09, 0.5], [1.03, 0.124, 0.104, 0.095, 0.52], [0.95, 0.158, 0.122, 0.128, 0.58], [0.87, 0.178, 0.128, 0.145, 0.66], [0.8, 0.165, 0.115, 0.125, 0.8], [0.76, 0.09, 0.07, 0.08, 0.95]], tone, "torso", 20)
		return
	var w := wide
	column([[1.54, 0.08, 0.07, 0.076, 0.1, -0.008], [1.5, 0.15 * w, 0.09, 0.1, 0.12, -0.008], [1.44, 0.21 * w, 0.122 * w, 0.125 * w, 0.15], [1.35, 0.212 * w, 0.146 * w, 0.132 * w, 0.22], [1.24, 0.194 * w, 0.142 * w, 0.122 * w, 0.36], [1.12, 0.166 * w, 0.122 * w, 0.11, 0.48], [1.02, 0.158 * w, 0.116 * w, 0.108, 0.54], [0.93, 0.166 * w, 0.122, 0.122, 0.6], [0.86, 0.176 * w, 0.124, 0.132, 0.68], [0.79, 0.16, 0.112, 0.118, 0.82], [0.75, 0.09, 0.07, 0.08, 0.95]], tone, "torso", 20)


## 팔을 두르는 관. rings: [어깨에서의 x, 반지름, 밝기, 아래로 처짐]
func arm(rings: Array, tone: Array, sides := 12, only := 0.0) -> void:
	for side: float in ([-1.0, 1.0] if only == 0.0 else [only]):
		var list: Array = []
		for r: Array in rings:
			var drop: float = r[3] if r.size() > 3 else 0.0
			list.append([Vector3(side * r[0], ARM_Y - drop, -0.008 * sin(PI * clampf((absf(r[0]) - 0.23) / 0.63, 0, 1))), Vector3(0, 0, r[1]), Vector3(0, r[1] * (1.0 + drop * 1.6), 0), r[2]])
		loft(list, tone, "arm.l" if side > 0 else "arm.r", sides)


func _arms(tone: Array, fore: Array, thick := 1.0) -> void:
	var k := thick * (0.82 if _slim else 1.0)
	arm([[0.17, 0.05 * k, 0.1], [0.21, 0.082 * k, 0.12], [0.26, 0.086 * k, 0.18], [0.36, 0.074 * k, 0.3], [0.46, 0.064 * k, 0.4], [0.54, 0.06 * k, 0.45]], tone)
	arm([[0.52, 0.059 * k, 0.3], [0.6, 0.064 * k, 0.32], [0.7, 0.057 * k, 0.4], [0.82, 0.043 * k, 0.5], [0.9, 0.038 * k, 0.55]], fore)


## 무기를 쥔 손.
func _hands(tone: Array) -> void:
	var k := 0.88 if _slim else 1.04
	for side: float in [-1.0, 1.0]:
		var end := ".l" if side > 0 else ".r"
		var at := func(x: float, y: float, z: float) -> Vector3:
			return Vector3(side * (0.9 + (x - 0.9) * k), ARM_Y + (y - ARM_Y) * k, z * k)
		loft([[at.call(0.885, 1.436, 0), Vector3(0, 0, 0.034) * k, Vector3(0, 0.03, 0) * k, 0.15], [at.call(0.92, 1.437, 0), Vector3(0, 0, 0.05) * k, Vector3(0, 0.032, 0) * k, 0.1], [at.call(0.965, 1.434, 0), Vector3(0, 0, 0.056) * k, Vector3(0, 0.03, 0) * k, 0.1], [at.call(0.995, 1.428, 0), Vector3(0, 0, 0.05) * k, Vector3(0, 0.022, 0) * k, 0.2]], tone, "hand" + end, 10)
		for i in 4:
			var z: float = 0.042 - i * 0.028
			var long: float = [0.95, 1.0, 0.97, 0.86][i]
			strand([at.call(0.985, 1.44, z), at.call(0.985 + 0.05 * long, 1.425, z), at.call(0.985 + 0.056 * long, 1.375, z), at.call(0.995, 1.352, z)], [0.017 * k, 0.018 * k, 0.017 * k, 0.012 * k], 0.95, tone, 0.1, 0.6, "hand" + end, Vector3.INF, 5, 6)
		strand([at.call(0.93, 1.425, 0.05), at.call(0.965, 1.4, 0.068), at.call(1.0, 1.375, 0.05)], [0.019 * k, 0.019 * k, 0.012 * k], 0.95, tone, 0.1, 0.55, "hand" + end, Vector3.INF, 4, 6)


## 다리를 두르는 관. rings: [높이, 반지름, 밝기]. 종아리는 뒤로 조금 부푼다.
func leg(rings: Array, tone: Array, sides := 12, only := 0.0) -> void:
	for side: float in ([-1.0, 1.0] if only == 0.0 else [only]):
		var list: Array = []
		for r: Array in rings:
			var z := lerpf(-0.03, 0.014, smoothstep(0.14, 0.42, r[0]))
			list.append([Vector3(side * LEG_X * lerpf(1.0, 0.72, smoothstep(0.6, 0.86, r[0])), r[0], z), Vector3(r[1], 0, 0), Vector3(0, 0, r[1] * 1.06), r[2]])
		loft(list, tone, "leg.l" if side > 0 else "leg.r", sides)


func _legs(tone: Array, thick := 1.0) -> void:
	var k := thick * (0.93 if _slim else 1.0)
	leg([[0.87, 0.075 * k, 0.4], [0.8, 0.101 * k, 0.4], [0.7, 0.098 * k, 0.35], [0.56, 0.08 * k, 0.4], [0.44, 0.066 * k, 0.45], [0.34, 0.066 * k, 0.5], [0.24, 0.055 * k, 0.6], [0.14, 0.045 * k, 0.7]], tone)


## 장화. top은 목의 높이.
func _boots(top: float, tone: Array, cuff := [], heel := 0.0, thick := 1.0) -> void:
	for side: float in [-1.0, 1.0]:
		var end := ".l" if side > 0 else ".r"
		var x := side * LEG_X
		leg([[top, 0.082 * thick, 0.05], [top - 0.05, 0.078 * thick, 0.2], [0.24, 0.064 * thick, 0.4], [0.15, 0.058 * thick, 0.55], [0.1, 0.06 * thick, 0.7]], tone, 12, side)
		# 발등에서 코까지
		var shoe := "shoe" + end
		loft([[Vector3(x, 0.062, -0.105), Vector3(0.03, 0, 0) * thick, Vector3(0, 0.04, 0), 0.6], [Vector3(x, 0.07, -0.075), Vector3(0.056, 0, 0) * thick, Vector3(0, 0.062, 0), 0.5], [Vector3(x, 0.072, -0.02), Vector3(0.064, 0, 0) * thick, Vector3(0, 0.066, 0), 0.4], [Vector3(x, 0.06, 0.05), Vector3(0.069, 0, 0) * thick, Vector3(0, 0.054, 0), 0.3], [Vector3(x, 0.048, 0.12), Vector3(0.07, 0, 0) * thick, Vector3(0, 0.043, 0), 0.25], [Vector3(x, 0.038, 0.18), Vector3(0.05, 0, 0) * thick, Vector3(0, 0.032, 0), 0.3], [Vector3(x, 0.03, 0.212), Vector3(0.016, 0, 0) * thick, Vector3(0, 0.016, 0), 0.4]], tone, shoe, 12)
		# 밑창
		for part: Array in [[-0.058, 0.09, 0.115], [0.04, 0.115, 0.13], [0.145, 0.11, 0.126]]:
			block(Vector3(x, 0.006, part[0]), Vector3(part[2] * thick, 0.026, part[1]), BLACK, 0.3, shoe)
		if heel > 0.0:
			block(Vector3(x, 0.012, -0.075), Vector3(0.062, 0.04, 0.05), BLACK, 0.4, "foot" + end)
		if cuff:
			leg([[top + 0.02, 0.09 * thick, 0.0], [top - 0.012, 0.097 * thick, 0.2], [top - 0.045, 0.088 * thick, 0.6]], cuff, 14, side)


# --- 머리카락 ---

const CORE := Vector3(0, 1.93, -0.02)

## 머리통을 덮는 바탕. front는 이마 선의 높이, low는 뒤통수가 내려오는 곳.
func _scalp(tone := HAIR, low := 1.72, grow := 0.022, line := 2.03) -> void:
	# 가마의 틈을 덮는다.
	column([[2.243, 0.0, 0.0, 0.0, 0.1, -0.015], [2.236, 0.055, 0.05, 0.06, 0.1, -0.015], [2.21, 0.105, 0.095, 0.12, 0.12, -0.015], [2.18, 0.12, 0.11, 0.14, 0.14, -0.015]], tone, "head", 14)
	var grid: Array = []
	var ys := [2.24, 2.225, 2.17, 2.09, 1.99, 1.9, 1.82, low]
	for y: float in ys:
		var row := _span(HEAD, minf(y, 2.215) - 0.004)
		var over := grow if y < 2.23 else 0.0
		# 앞은 이마 선에서, 옆은 귀 앞에서 멎는다.
		var open := 0.0 if y > line else lerpf(38.0, 84.0, smoothstep(line, 1.86, y))
		var drawn: Array = [y, row[1] + over, row[2] + over, row[3] + over + 0.012]
		var ring: Array[Vector3] = []
		for i in 25:
			ring.append(_round(drawn, deg_to_rad(lerpf(open, 360.0 - open, i / 24.0))))
		grid.append(ring)
	for r in grid.size() - 1:
		for i in 24:
			var a: Vector3 = grid[r][i]
			var c: Vector3 = grid[r + 1][i + 1]
			var s0 := lerpf(0.05, 0.75, float(r) / (grid.size() - 1))
			var s1 := lerpf(0.05, 0.75, float(r + 1) / (grid.size() - 1))
			var away := (a + c) * 0.5 - CORE
			if not a.is_equal_approx(grid[r][i + 1]):
				_tri(a, grid[r][i + 1], c, tone, [s0, s0, s1], "head", away)
			_tri(a, c, grid[r + 1][i], tone, [s0, s1, s1], "head", away)


## 정수리 언저리에서 나와 겉면을 타고 흐르는 가닥. 각도 0이 정면, 양수가 왼쪽(+X).
## from, to: [각도, 높이, 겉면에서 뜬 거리]
func lock(from: Array, to: Array, wide: float, tone := HAIR, kind := "head", bulge := 0.03, s0 := 0.12, s1 := 0.62) -> void:
	var points: Array = []
	for k in 5:
		var t := k / 4.0
		var a := deg_to_rad(lerpf(from[0], to[0], t * t * 0.4 + t * 0.6))
		var y := lerpf(from[1], to[1], t)
		var row := _span(HEAD, clampf(y, 1.8, 2.2))
		var off := lerpf(from[2], to[2], t) + sin(PI * t) * bulge
		points.append(_round([y, float(row[1]) + off, float(row[2]) + off, float(row[3]) + off], a))
	strand(points, [wide * 0.55, wide, wide * 0.95, wide * 0.6, 0.002], 0.42, tone, s0, s1, kind, CORE, 7, 6)


## 앞머리. parts: [이마에서의 각도, 끝 각도, 끝 높이, 폭]
func _bangs(parts: Array, tone := HAIR, high := 2.17) -> void:
	for i in parts.size():
		var p: Array = parts[i]
		lock([p[0], high, 0.012], [p[1], p[2], 0.02], p[3], HAIR2 if p.size() > 4 else tone, "head", 0.028, 0.1 + 0.05 * (i % 2), 0.55)


## 뒤와 옆의 짧은 가닥들.
func _short_back(spike := 0.05, tone := HAIR, tip := 1.68) -> void:
	for ring: Array in [[9, 2.1, 1.86, 0.075, 1.0], [10, 1.98, tip, 0.07, 0.6]]:
		for i in int(ring[0]):
			var a := lerpf(82.0, 278.0, (i + 0.5) / ring[0])
			var wave := 0.03 * sin(i * 2.4)
			lock([a, ring[1], 0.016], [a + 9.0 * sin(i * 1.7), float(ring[2]) + wave, spike * ring[4] + 0.012 * (i % 2)], ring[3], tone, "head", 0.03, 0.15, 0.75)


## 정수리를 덮으며 흩어지는 결. 겉면을 타고 눕다가 끝만 들린다.
func _tufts(count: int, reach: float, tone := HAIR) -> void:
	for i in count:
		var a := 360.0 * (i + 0.5) / count + 12.0 * sin(i * 2.3)
		if a < 40.0 or a > 320.0:
			continue
		lock([a - 25.0, 2.212, -0.02], [a + 10.0 * sin(i * 1.7), 2.0 + 0.05 * sin(i * 2.9), reach + 0.02 * (i % 2)], 0.078, tone, "head", 0.022, 0.05, 0.6)


## 불꽃처럼 뒤로 곤두선 가시 머리.
func _spikes(count: int, reach: float, tone := HAIR, shift := 0.0) -> void:
	for i in count:
		var a := TAU * fmod(i * 0.618034 + shift, 1.0)
		var high := lerpf(2.2, 1.93, (i + 0.5) / count)
		var root := _round(_span(HEAD, high), a)
		if root.z > 0.13 and high < 2.13:
			continue
		var out := (root - CORE).normalized()
		var way := (out * 0.75 + Vector3(0, 0.42, -0.38)).normalized()
		var long := reach * (0.8 + 0.35 * absf(sin(i * 1.9)))
		strand([root - out * 0.03, root + out * long * 0.3, root + way * long * 0.7 + out * 0.02, root + way * long + Vector3(0, long * 0.16, 0)], [0.066, 0.078, 0.046, 0.002], 0.7, tone, 0.35, 0.02, "head", CORE, 6, 6)


## 등으로 흐르는 긴 머리. low는 끝의 높이.
func _long_back(low: float, wide := 1.0, tone := HAIR, wave := 0.03, sway := 0.1) -> void:
	for layer in 2:
		var count := 7 if layer == 0 else 6
		for i in count:
			var t := (i + 0.5) / count
			var a := deg_to_rad(lerpf(88.0, 272.0, t))
			var out := Vector3(sin(a), 0, cos(a))
			var top := _round([2.02 - layer * 0.1, 0.27, 0.25, 0.292], a)
			var end := low + 0.09 * absf(t - 0.5) * 2.0 + 0.05 * (i % 2) + layer * 0.1
			var mid := 1.5
			strand([top, Vector3(out.x * 0.31 * wide, 1.76, out.z * 0.32 - 0.02), Vector3(out.x * 0.26 * wide + wave * sin(i * 2.0), mid, out.z * 0.2 - 0.13), Vector3(out.x * 0.29 * wide - wave * sin(i * 1.3), (mid + end) * 0.5, out.z * 0.15 - 0.17 - sway * 0.4), Vector3(out.x * 0.33 * wide + wave * cos(i * 1.9), end, out.z * 0.13 - 0.18 - sway)], [0.06, 0.088, 0.082, 0.072, 0.045, 0.003], 0.42, tone, 0.12 + layer * 0.1, 0.72, "mane", Vector3(0, 1.6, 0.1), 9, 6)


## 얼굴 옆으로 흘러내리는 긴 옆머리.
func _side_locks(low: float, tone := HAIR, wide := 0.042) -> void:
	for side: float in [-1.0, 1.0]:
		for i in 2:
			var x := side * (0.262 + i * 0.018)
			strand([Vector3(side * 0.2, 2.08, 0.14 - i * 0.05), Vector3(x + side * 0.012, 1.93, 0.13 - i * 0.07), Vector3(x, 1.76, 0.14 - i * 0.08), Vector3(side * (0.225 + i * 0.03), 1.62, 0.15 - i * 0.07), Vector3(side * (0.2 + i * 0.05), low + i * 0.07, 0.16 - i * 0.06)], [wide * 0.8, wide, wide, wide * 0.8, 0.002], 0.5, tone, 0.15 + 0.08 * i, 0.65, "mane", Vector3(0, 1.8, -0.05), 8, 6)


# --- 옷의 조각 ---

## 두 갈래로 벌어진 옷자락. open은 앞이 벌어진 각도, low는 밑단의 높이.
func _coat_tail(tone: Array, edge: Array, low: float, open := 40.0, flare := 1.0, jag := 0.05, kind := "skirt", from := 0.0) -> void:
	var a := open
	var b := 360.0 - open
	if from > 0.0:
		a = from
		b = 360.0 - from
	var rows := [[0.99, 0.158, 0.135, 0.0, 0.1], [0.86, 0.225, 0.2, -0.005, 0.22], [lerpf(0.86, low, 0.45), 0.3 * flare, 0.285 * flare, -0.02, 0.42], [low, 0.37 * flare, 0.37 * flare, -0.045, 0.72]]
	cloth(rows, tone, kind, a, b, 22, jag, 0.07, 0.012)
	hem([low, 0.37 * flare, 0.37 * flare, -0.045], 0.04, edge, 0.3, kind, a, b, 22, jag, 0.007)
	for s: float in [-1.0, 1.0]:
		var at := a if s > 0 else -a
		var line: Array = []
		for row: Array in rows:
			line.append([row[0], row[1] + 0.006, row[2] + 0.006, row[3], 0.2])
		cloth(line, edge, kind, at - 2.6, at + 2.6, 1, 0.0, 0.0, 0.012)


## 어깨에서 등을 타고 내리는 망토.
func _cape(tone: Array, lining: Array, edge: Array, low: float, wide := 1.0, jag := 0.0) -> void:
	var rows := [[1.53, 0.12, 0.11, -0.03, 0.05], [1.44, 0.235, 0.16, -0.035, 0.12], [1.2, 0.27 * wide, 0.21, -0.06, 0.32], [0.8, 0.33 * wide, 0.27, -0.09, 0.5], [low, 0.42 * wide, 0.35, -0.12, 0.8]]
	cloth(rows, tone, "cape", 104, 256, 16, jag, 0.08, 0.012)
	if edge:
		hem([low, 0.42 * wide, 0.35, -0.12], 0.04, edge, 0.3, "cape", 104, 256, 16, jag, 0.008)
	# 안감: 안쪽 면을 다른 색으로 덧댄다.
	var inner: Array = []
	for row: Array in rows:
		inner.append([row[0] - 0.004, row[1] - 0.018, row[2] - 0.018, row[3], 0.35 + row[4] * 0.4])
	cloth(inner, lining, "cape", 106, 254, 16, jag, 0.08, 0.002)


func _pauldrons(tone: Array, edge: Array, size := 1.0, layers := 2, only := 0.0) -> void:
	for side: float in ([-1.0, 1.0] if only == 0.0 else [only]):
		for i in layers:
			var out := Vector3(side * (0.262 + i * 0.045 * size), 1.475 - i * 0.062 * size, 0.0)
			var tilt := Basis(Vector3.BACK, -side * (0.62 + i * 0.32))
			# 어깨를 감싸는 둥근 덮개
			var rings: Array = []
			for k in 5:
				var t := k / 4.0
				var r := (0.03 + 0.098 * sin(t * PI * 0.5)) * size
				rings.append([out + tilt * Vector3(0, (0.075 * cos(t * PI * 0.5) - 0.01) * size, 0), tilt * Vector3(r, 0, 0), Vector3(0, 0, r * 1.12), 0.02 + 0.5 * t])
			loft(rings, tone, "chest", 14, true)
			var last: Array = rings[-1]
			loft([[last[0] + tilt * Vector3(0, 0.014, 0), last[1] * 1.03, last[2] * 1.03, 0.1], [last[0], last[1] * 1.08, last[2] * 1.08, 0.2], [last[0] - tilt * Vector3(0, 0.014, 0), last[1] * 1.02, last[2] * 1.02, 0.6]], edge, "chest", 14, false)


## 팔뚝을 감싼 보호대와 손목의 테.
func _bracers(tone: Array, edge: Array, thick := 1.0) -> void:
	var k := thick * (0.86 if _slim else 1.0)
	arm([[0.6, 0.072 * k, 0.1], [0.64, 0.08 * k, 0.12], [0.75, 0.068 * k, 0.35], [0.86, 0.056 * k, 0.5]], tone)
	arm([[0.595, 0.079 * k, 0.1], [0.612, 0.087 * k, 0.15], [0.63, 0.08 * k, 0.4]], edge)
	arm([[0.838, 0.06 * k, 0.1], [0.855, 0.065 * k, 0.15], [0.872, 0.059 * k, 0.4]], edge)


func _collar(tone: Array, edge: Array, high := 1.62, wide := 0.115) -> void:
	cloth([[high, wide * 1.12, wide * 1.05, -0.012, 0.05], [1.545, wide, wide * 0.9, -0.01, 0.3], [1.49, wide * 1.28, wide, -0.01, 0.55]], tone, "chest", 24, 336, 16, 0.0, 0.0, 0.012)
	if edge:
		cloth([[high + 0.006, wide * 1.15, wide * 1.09, -0.012, 0.05], [high - 0.018, wide * 1.13, wide * 1.06, -0.012, 0.4]], edge, "chest", 24, 336, 16, 0.0, 0.0, 0.01)


## 두건. 얼굴 둘레만 열린다. peak는 뒤로 솟은 끝, deep은 앞으로 나온 챙.
func _hood(tone: Array, edge: Array, peak := 0.1, deep := 0.05, inner := BLACK) -> void:
	_on_hat()
	var rows := [[2.31 + peak * 0.5, 0.03, 0.03, 0.05 + peak, 0.0, -0.1], [2.3, 0.14, 0.13, 0.2, 0.05, -0.04], [2.24, 0.25, 0.235, 0.315, 0.1, -0.02], [2.11, 0.33, 0.31, 0.375, 0.2, 0.0], [1.94, 0.356, 0.335, 0.4, 0.35, 0.0], [1.78, 0.345, 0.31, 0.38, 0.5, 0.0], [1.64, 0.275, 0.24, 0.3, 0.66, -0.01], [1.54, 0.215, 0.17, 0.23, 0.82, -0.01]]
	var opening := [0.0, 0.0, 30.0, 46.0, 52.0, 52.0, 46.0, 34.0]
	var grid: Array = []
	for r in rows.size():
		var row: Array = rows[r]
		var ring: Array[Vector3] = []
		for i in 27:
			var a := lerpf(opening[r], 360.0 - opening[r], i / 26.0)
			var p := _round(row, deg_to_rad(a))
			# 얼굴 쪽 끝은 앞으로 조금 내민다.
			var rim := maxf(0.0, 1.0 - minf(i, 26 - i) / 3.0)
			p.z += rim * deep
			ring.append(p)
		grid.append(ring)
	for r in grid.size() - 1:
		for i in 26:
			var a: Vector3 = grid[r][i]
			var b: Vector3 = grid[r][i + 1]
			var c: Vector3 = grid[r + 1][i + 1]
			var d: Vector3 = grid[r + 1][i]
			var away := (a + c) * 0.5 - CORE
			var s0: float = rows[r][4]
			var s1: float = rows[r + 1][4]
			_tri(a, b, c, tone, [s0, s0, s1], "head", away)
			_tri(a, c, d, tone, [s0, s1, s1], "head", away)
			var pull := func(p: Vector3) -> Vector3: return CORE + (p - CORE) * 0.955
			_tri(pull.call(a), pull.call(b), pull.call(c), inner, [0.8, 0.8, 0.9], "head", -away)
			_tri(pull.call(a), pull.call(c), pull.call(d), inner, [0.8, 0.9, 0.9], "head", -away)
	# 테두리
	for side in 2:
		var path: Array = []
		for r in range(2, grid.size()):
			path.append(grid[r][0 if side == 0 else 26])
		strand(path, [0.014, 0.017, 0.017, 0.014], 0.8, edge, 0.1, 0.4, "head", CORE, 12, 6)
	strand([grid[2][0], (grid[2][0] + grid[2][26]) * 0.5 + Vector3(0, 0.022, 0.03), grid[2][26]], [0.014, 0.018, 0.014], 0.8, edge, 0.1, 0.1, "head", CORE, 6, 6)
	_on_body()


# --- 직업 ---

## 은빛 갑옷에 푸른 겉옷, 붉은 망토. 짧게 헝클어진 갈색 머리.
func _knight() -> void:
	_torso(MAIN, 1.04)
	_arms(MAIN2, MAIN2, 1.05)
	_hands(LEATHER)
	_legs(LIGHT, 1.02)
	_boots(0.4, METAL, TRIM, 0.0, 1.08)
	# 흉갑
	plate(Vector3(0, 1.31, 0.07), Basis(Vector3.RIGHT, -0.08), Vector3(0.36, 0.3, 0.105), METAL, TRIM, "chest", 0.35)
	star(Vector3(0, 1.335, 0.196), Basis.IDENTITY, 0.07, 0.022, 4, TRIM, "chest", 0.02)
	gem(Vector3(0, 1.335, 0.212), 0.018, 0.024, 0.016, GEM, "chest")
	plate(Vector3(0, 1.33, -0.07), Basis(Vector3.UP, PI), Vector3(0.36, 0.3, 0.08), METAL, METAL2, "chest", 0.2)
	cloth([[1.16, 0.18, 0.136, 0.0, 0.2], [1.02, 0.172, 0.13, 0.0, 0.5]], MAIN2, "torso", -180, 180, 18)
	_collar(MAIN2, TRIM, 1.6)
	belt(0.985, 0.182, 0.146, 0.062, LEATHER, TRIM, 0.0, GEM)
	# 앞뒤로 늘어진 푸른 자락과 허벅지의 강철판
	for back: float in [0.0, 180.0]:
		cloth([[0.97, 0.182, 0.15, 0.0, 0.15], [0.78, 0.23, 0.205, 0.0, 0.35], [0.5, 0.27, 0.26, 0.0, 0.7]], MAIN, "skirt", back - 26, back + 26, 6, -0.05, 0.0, 0.012)
		hem([0.5, 0.27, 0.26, 0.0], 0.035, TRIM, 0.2, "skirt", back - 26, back + 26, 6, -0.05, 0.008)
	for side: float in [-1.0, 1.0]:
		for i in 2:
			var a := side * 1.22
			plate(Vector3(sin(a) * (0.17 + i * 0.03), 0.86 - i * 0.125, cos(a) * 0.15), Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.24), Vector3(0.21, 0.17, 0.06), METAL, TRIM if i == 1 else METAL2, "hips" if i == 0 else ("upperleg.l" if side > 0 else "upperleg.r"), 0.3)
		var end := ".l" if side > 0 else ".r"
		# 무릎
		plate(Vector3(side * LEG_X, 0.435, 0.05), Basis.IDENTITY, Vector3(0.13, 0.13, 0.05), METAL, TRIM, "lowerleg" + end, 0.4)
		plate(Vector3(side * LEG_X, 0.27, 0.025), Basis.IDENTITY, Vector3(0.115, 0.2, 0.05), METAL, METAL2, "lowerleg" + end, 0.2)
	_pauldrons(METAL, TRIM, 1.2, 3)
	_bracers(METAL, TRIM, 1.12)
	_cape(CAPE, LINING, TRIM, 0.24, 0.95)
	for side: float in [-1.0, 1.0]:
		gem(Vector3(side * 0.12, 1.475, 0.125), 0.028, 0.028, 0.02, TRIM, "chest")
	# 머리
	_scalp()
	_short_back(0.06)
	_tufts(11, 0.055)
	_bangs([[-52, -58, 1.85, 0.05], [-30, -44, 1.89, 0.062], [-6, -26, 1.915, 0.062, 1], [12, 2, 1.9, 0.05], [22, 30, 1.915, 0.062, 1], [42, 50, 1.87, 0.058], [66, 70, 1.8, 0.05], [-70, -72, 1.79, 0.05]])


## 별을 단 마녀 모자, 금테를 두른 긴 겉옷. 허리까지 내려오는 라벤더빛 머리.
func _mage() -> void:
	_torso(MAIN)
	_arms(MAIN, MAIN)
	_hands(SKIN)
	_legs(SOCK)
	_boots(0.38, BOOT, TRIM, 1.0, 0.95)
	# 앞섶과 코르셋
	cloth([[1.42, 0.15, 0.112, 0.0, 0.1], [1.31, 0.166, 0.148, 0.0, 0.2], [1.2, 0.144, 0.128, 0.0, 0.45]], SUB, "chest", -30, 30, 6, 0.0, 0.0, 0.004)
	cloth([[1.24, 0.156, 0.136, 0.0, 0.1], [1.12, 0.13, 0.11, 0.0, 0.3], [1.0, 0.148, 0.122, 0.0, 0.6]], MAIN2, "torso", -180, 180, 20)
	for side: float in [-1.0, 1.0]:
		cloth([[1.25, 0.16, 0.14, 0.0, 0.1], [1.12, 0.134, 0.114, 0.0, 0.2], [1.0, 0.152, 0.126, 0.0, 0.4]], TRIM, "torso", side * 17 - 2.5, side * 17 + 2.5, 1, 0.0, 0.0, 0.008)
		star(Vector3(0, 1.44, 0.122), Basis.IDENTITY, 0.034, 0.014, 4, TRIM, "chest", 0.014)
	gem(Vector3(0, 1.44, 0.134), 0.014, 0.018, 0.012, GEM, "chest")
	belt(0.985, 0.158, 0.132, 0.045, TRIM, TRIM, 0.0, GEM)
	# 하얀 속치마와 갈라진 겉옷
	cloth([[0.98, 0.15, 0.126, 0.0, 0.1], [0.8, 0.205, 0.18, 0.0, 0.25], [0.42, 0.235, 0.225, 0.0, 0.7]], SUB, "skirt", -34, 34, 8, -0.05, 0.05, 0.01)
	_coat_tail(MAIN, TRIM, 0.13, 32.0, 1.08, 0.045, "robe")
	# 어깨 망토와 나팔 소매
	cloth([[1.5, 0.12, 0.09, -0.01, 0.05], [1.44, 0.225, 0.14, -0.01, 0.15], [1.33, 0.265, 0.18, -0.01, 0.5]], CAPE, "chest", 34, 326, 20, 0.035, 0.04, 0.012)
	hem([1.33, 0.265, 0.18, -0.01], 0.025, TRIM, 0.2, "chest", 34, 326, 20, 0.035, 0.006)
	arm([[0.5, 0.06, 0.1], [0.62, 0.068, 0.2, 0.004], [0.74, 0.092, 0.35, 0.016], [0.85, 0.128, 0.6, 0.04]], MAIN, 14)
	arm([[0.82, 0.12, 0.1, 0.034], [0.856, 0.134, 0.2, 0.042], [0.862, 0.126, 0.7, 0.042]], TRIM, 14)
	arm([[0.8, 0.05, 0.1], [0.87, 0.075, 0.3, 0.01]], SUB, 12)
	_collar(MAIN2, TRIM, 1.6, 0.092)
	# 머리
	_scalp()
	_long_back(0.72, 1.12, HAIR, 0.045, 0.16)
	_side_locks(1.3)
	_bangs([[-44, -56, 1.83, 0.05], [-26, -36, 1.885, 0.055], [-8, -16, 1.905, 0.05, 1], [8, 6, 1.89, 0.048], [24, 26, 1.9, 0.055, 1], [44, 54, 1.84, 0.052]])
	# 모자: 넓은 챙, 뒤로 꺾인 고깔
	_on_hat()
	var tilt := Basis(Vector3.RIGHT, -0.13)
	var spot := func(p: Vector3) -> Vector3: return Vector3(0, 2.1, -0.03) + tilt * p
	var brim: Array = []
	for r in 5:
		var ring: Array[Vector3] = []
		var wide: float = [0.27, 0.36, 0.45, 0.52, 0.535][r]
		for i in 29:
			var a := TAU * (i % 28) / 28.0
			var sag := -0.055 * pow(maxf(0.0, float(r) - 0.6) / 3.4, 1.5) * (1.0 + 0.7 * cos(a * 2.0 + PI) ) + 0.02 * sin(a * 3.0) * r / 4.0
			ring.append(spot.call(Vector3(sin(a) * wide * 1.02, sag + (0.008 if r < 4 else -0.012), cos(a) * wide * 0.96)))
		brim.append(ring)
	for r in 4:
		for i in 28:
			var q := [brim[r][i], brim[r][i + 1], brim[r + 1][i + 1], brim[r + 1][i]]
			var tone: Array = TRIM if r == 3 else MAIN
			var s0 := 0.12 + r * 0.1
			_tri(q[0], q[1], q[2], tone, [s0, s0, s0 + 0.1], "head", tilt * Vector3.UP)
			_tri(q[0], q[2], q[3], tone, [s0, s0 + 0.1, s0 + 0.1], "head", tilt * Vector3.UP)
			var under := tilt * Vector3(0, -0.02, 0)
			_tri(q[0] + under, q[1] + under, q[2] + under, TRIM if r == 3 else MAIN2, [0.7, 0.7, 0.8], "head", tilt * Vector3.DOWN)
			_tri(q[0] + under, q[2] + under, q[3] + under, TRIM if r == 3 else MAIN2, [0.7, 0.8, 0.8], "head", tilt * Vector3.DOWN)
	var cone: Array = []
	var spine := _bow([Vector3(0, -0.02, 0), Vector3(0, 0.16, -0.02), Vector3(0.02, 0.32, -0.09), Vector3(0.05, 0.42, -0.22), Vector3(0.09, 0.4, -0.36)], 9)
	for i in spine.size():
		var t := float(i) / (spine.size() - 1)
		var along: Vector3 = (spine[mini(i + 1, 9)] - spine[maxi(i - 1, 0)]).normalized()
		var u := along.cross(Vector3.FORWARD if absf(along.z) < 0.7 else Vector3.UP).normalized()
		var r := lerpf(0.29, 0.015, pow(t, 0.72)) * (1.0 + (0.07 if i % 3 == 2 else 0.0))
		cone.append([spot.call(spine[i]), tilt * u * r, tilt * along.cross(u) * r, 0.1 + 0.4 * t + (0.15 if i % 3 == 0 and i > 0 else 0.0)])
	loft(cone, MAIN, "head", 18, false)
	loft([[spot.call(Vector3(0, 0.0, 0)), tilt * Vector3(0.292, 0, 0), tilt * Vector3(0, 0, 0.285), 0.2], [spot.call(Vector3(0, 0.03, 0)), tilt * Vector3(0.294, 0, 0), tilt * Vector3(0, 0, 0.287), 0.1], [spot.call(Vector3(0, 0.065, 0)), tilt * Vector3(0.265, 0, 0), tilt * Vector3(0, 0, 0.26), 0.4]], TRIM, "head", 20, false)
	star(spot.call(Vector3(0.12, 0.07, 0.275)), Basis(Vector3.UP, 0.42), 0.105, 0.036, 4, TRIM, "head", 0.03)
	gem(spot.call(Vector3(0.12, 0.07, 0.3)), 0.022, 0.03, 0.022, GEM, "head", Basis(Vector3.UP, 0.42))
	star(spot.call(Vector3(0.09, 0.38, -0.38)), Basis.IDENTITY, 0.05, 0.02, 4, TRIM, "head", 0.02)
	_on_body()


## 검은 가죽, 붉은 목도리와 두건. 눈을 가릴 듯한 검은 앞머리.
func _rogue() -> void:
	_torso(MAIN, 0.94)
	_arms(MAIN2, MAIN2, 0.95)
	_hands(LEATHER2)
	_legs(MAIN2, 1.12)
	_boots(0.36, BOOT, LEATHER, 0.0, 1.02)
	# 부푼 바지
	leg([[0.62, 0.098, 0.3], [0.5, 0.105, 0.35], [0.4, 0.1, 0.5], [0.35, 0.075, 0.8]], MAIN2)
	cloth([[1.46, 0.2, 0.122, 0.0, 0.1], [1.32, 0.21, 0.152, 0.0, 0.2], [1.12, 0.172, 0.13, 0.0, 0.45], [0.96, 0.172, 0.135, 0.0, 0.65]], LEATHER2, "torso", 20, 340, 18, 0.0, 0.0, 0.01)
	for i in 4:
		var y := 1.36 - i * 0.09
		block(Vector3(0, y, 0.15 - i * 0.006), Vector3(0.11, 0.022, 0.012), LEATHER, 0.2, "chest" if i < 2 else "spine")
		block(Vector3(0, y, 0.158 - i * 0.006), Vector3(0.026, 0.032, 0.012), TRIM, 0.1, "chest" if i < 2 else "spine")
	# 어깨에서 허리로 내린 띠와 단검집
	var strap: Array = []
	for i in 7:
		var t := i / 6.0
		var a := deg_to_rad(lerpf(-64, 58, t))
		strap.append(Vector3(sin(a) * 0.212, lerpf(1.46, 1.0, t), cos(a) * 0.162))
	strand(strap, [0.022, 0.024, 0.022], 0.35, LEATHER, 0.1, 0.4, "torso", Vector3(0, 1.2, 0), 10, 6)
	belt(0.985, 0.178, 0.146, 0.05, LEATHER, METAL)
	belt(0.92, 0.19, 0.158, 0.035, LEATHER2, [])
	for side: float in [-1.0, 1.0]:
		block(Vector3(side * 0.178, 0.92, 0.09), Vector3(0.05, 0.09, 0.07), LEATHER, 0.15, "hips", Basis(Vector3.UP, side * 1.0))
	_coat_tail(MAIN, SUB, 0.36, 58.0, 0.98, 0.09)
	# 한쪽으로 늘어진 붉은 천
	cloth([[0.96, 0.19, 0.158, 0.0, 0.15], [0.7, 0.25, 0.225, 0.0, 0.4], [0.44, 0.285, 0.265, 0.0, 0.75]], SUB, "skirt", 30, 62, 4, -0.07, 0.0, 0.01)
	_pauldrons(LEATHER2, SUB, 0.92, 2)
	arm([[0.34, 0.082, 0.1], [0.38, 0.086, 0.2], [0.42, 0.08, 0.5]], SUB)
	_bracers(LEATHER, METAL2, 1.0)
	# 목도리와 등 뒤로 날리는 끝
	cloth([[1.66, 0.15, 0.15, 0.0, 0.05], [1.6, 0.205, 0.195, 0.0, 0.15], [1.52, 0.215, 0.195, 0.0, 0.4], [1.46, 0.165, 0.14, 0.0, 0.8]], SUB, "chest", -180, 180, 18, 0.0, 0.07, 0.015)
	for side: float in [-1.0, 1.0]:
		strand([Vector3(side * 0.05, 1.54, -0.19), Vector3(side * 0.11, 1.38, -0.27), Vector3(side * 0.13, 1.12, -0.29), Vector3(side * 0.2, 0.86 + side * 0.07, -0.36)], [0.04, 0.062, 0.072, 0.05, 0.004], 0.22, SUB, 0.15, 0.75, "cape", Vector3(0, 1.2, 0), 8, 6)
	_scalp()
	_short_back(-0.012, HAIR, 1.78)
	_bangs([[-50, -56, 1.8, 0.052], [-32, -40, 1.86, 0.06], [-14, -22, 1.88, 0.056], [4, -4, 1.87, 0.05], [18, 22, 1.89, 0.058, 1], [36, 42, 1.85, 0.056], [54, 58, 1.79, 0.05]])
	_hood(MAIN, SUB2, 0.12, 0.05)
	_on_hat()
	star(Vector3(0, 2.235, 0.262), Basis(Vector3.RIGHT, -0.6), 0.045, 0.014, 4, TRIM, "head", 0.014)
	_on_body()


## 깃털 꽂은 초록 두건, 잎 단을 댄 짧은 겉옷. 귀가 뾰족한 금발.
func _ranger() -> void:
	_torso(MAIN)
	_arms(LIGHT, LIGHT)
	_hands(LEATHER)
	_legs(SOCK)
	_boots(0.44, BOOT, TRIM, 0.0, 1.0)
	cloth([[1.3, 0.172, 0.152, 0.0, 0.1], [1.2, 0.15, 0.132, 0.0, 0.25], [1.1, 0.13, 0.112, 0.0, 0.4], [1.0, 0.15, 0.124, 0.0, 0.6]], LEATHER, "torso", -180, 180, 20)
	for i in 3:
		block(Vector3(0, 1.21 - i * 0.07, 0.137 - i * 0.012), Vector3(0.07, 0.012, 0.012), TRIM, 0.1, "spine", Basis(Vector3.BACK, 0.5 if i % 2 else -0.5))
	cloth([[1.325, 0.172, 0.155, 0.0, 0.1], [1.295, 0.176, 0.158, 0.0, 0.4]], TRIM, "chest", -180, 180, 20, 0.0, 0.0, 0.008)
	belt(0.98, 0.16, 0.134, 0.055, LEATHER2, TRIM, 0.0, GEM)
	# 잎사귀 치마 두 겹과 뒷자락
	for i in 10:
		var a := TAU * (i + 0.5) / 10.0
		var out := Vector3(sin(a), 0, cos(a) * 0.9)
		strand([out * 0.15 + Vector3(0, 0.97, 0), out * 0.225 + Vector3(0, 0.84, 0), out * 0.27 + Vector3(0, 0.66, 0)], [0.05, 0.078, 0.066, 0.004], 0.16, MAIN if i % 2 else MAIN2, 0.1, 0.65, "skirt", Vector3(0, 0.85, 0), 6, 6)
	cloth([[0.97, 0.148, 0.126, 0.0, 0.3], [0.7, 0.225, 0.21, 0.0, 0.8]], SOCK, "skirt", -180, 180, 18)
	_cape(CAPE, LINING, TRIM, 0.42, 0.98, 0.09)
	# 어깨 망토
	cloth([[1.55, 0.12, 0.105, 0.0, 0.05], [1.46, 0.225, 0.155, 0.0, 0.15], [1.35, 0.262, 0.185, 0.0, 0.5]], CAPE, "chest", 26, 334, 20, 0.05, 0.04, 0.012)
	hem([1.35, 0.262, 0.185, 0.0], 0.024, TRIM, 0.2, "chest", 26, 334, 20, 0.05, 0.006)
	gem(Vector3(0, 1.475, 0.128), 0.024, 0.03, 0.02, GEM, "chest")
	_bracers(LEATHER, TRIM, 1.0)
	leg([[0.66, 0.094, 0.1], [0.645, 0.098, 0.2], [0.63, 0.092, 0.5]], LEATHER)
	# 엘프의 귀
	for side: float in [-1.0, 1.0]:
		strand([Vector3(side * 0.255, 1.825, 0.0), Vector3(side * 0.34, 1.865, -0.035), Vector3(side * 0.445, 1.945, -0.085)], [0.036, 0.034, 0.002], 0.4, SKIN, 0.1, 0.35, "head", Vector3(0, 1.8, -0.4), 5, 6)
	_scalp()
	_long_back(1.0, 1.05, HAIR, 0.04, 0.1)
	_side_locks(1.34)
	_bangs([[-46, -54, 1.84, 0.05], [-26, -40, 1.885, 0.058], [-6, -22, 1.905, 0.056, 1], [10, 6, 1.9, 0.046], [26, 34, 1.9, 0.056, 1], [46, 54, 1.845, 0.05]])
	_hood(CAPE, TRIM, 0.14, 0.03, LINING)
	_on_hat()
	for i in 3:
		var foot := Vector3(0.27, 2.12, 0.15 - i * 0.03)
		var tip := foot + Vector3(0.12 + i * 0.05, 0.36 - i * 0.07, -0.2 - i * 0.07)
		strand([foot, foot.lerp(tip, 0.5) + Vector3(0.05, 0.03, 0), tip], [0.02, 0.05, 0.044, 0.003], 0.16, WHITE if i != 1 else MAIN, 0.05, 0.4, "head", Vector3(0, 2.0, 0), 6, 6)
	star(Vector3(0.275, 2.11, 0.17), Basis(Vector3.UP, 1.0), 0.042, 0.018, 4, TRIM, "head", 0.018)
	gem(Vector3(0.285, 2.11, 0.177), 0.014, 0.018, 0.014, GEM, "head", Basis(Vector3.UP, 1.0))
	_on_body()


## 상아빛 예복과 금실, 머리 뒤의 태양 고리. 발목 가까이 내려오는 흰 머리.
func _cleric() -> void:
	_torso(MAIN)
	_arms(MAIN, MAIN)
	_hands(SKIN)
	_legs(SOCK)
	_boots(0.36, BOOT, TRIM, 1.0, 0.95)
	cloth([[1.24, 0.156, 0.138, 0.0, 0.1], [1.12, 0.132, 0.112, 0.0, 0.3], [1.0, 0.15, 0.124, 0.0, 0.55]], SUB, "torso", -180, 180, 20)
	for side: float in [-1.0, 1.0]:
		cloth([[1.42, 0.17, 0.122, 0.0, 0.1], [1.24, 0.16, 0.142, 0.0, 0.2], [1.0, 0.154, 0.128, 0.0, 0.4]], TRIM, "torso", side * 20 - 3, side * 20 + 3, 1, 0.0, 0.0, 0.008)
	belt(0.985, 0.158, 0.132, 0.045, TRIM, TRIM, 0.0, GEM)
	# 앞에 늘어진 영대, 양옆으로 갈라진 예복
	cloth([[0.98, 0.15, 0.126, 0.0, 0.1], [0.7, 0.22, 0.2, 0.0, 0.3], [0.14, 0.29, 0.28, 0.0, 0.7]], LIGHT, "robe", -40, 40, 8, 0.0, 0.05, 0.01)
	cloth([[0.975, 0.16, 0.136, 0.0, 0.1], [0.7, 0.228, 0.208, 0.0, 0.3], [0.24, 0.29, 0.28, 0.0, 0.6]], SUB, "robe", -13, 13, 3, -0.05, 0.0, 0.01)
	star(Vector3(0, 0.44, 0.262), Basis(Vector3.RIGHT, 0.15), 0.07, 0.022, 4, TRIM, "skirt", 0.014)
	_coat_tail(MAIN, TRIM, 0.09, 36.0, 1.05, 0.0, "robe")
	# 어깨 덮개와 넓은 소매
	cloth([[1.53, 0.1, 0.085, -0.008, 0.02], [1.455, 0.225, 0.145, -0.005, 0.12], [1.3, 0.272, 0.195, 0.0, 0.5]], LIGHT, "chest", 16, 344, 22, -0.03, 0.03, 0.012)
	hem([1.3, 0.272, 0.195, 0.0], 0.028, TRIM, 0.2, "chest", 16, 344, 22, -0.03, 0.006)
	gem(Vector3(0, 1.465, 0.12), 0.026, 0.036, 0.022, GEM, "chest")
	star(Vector3(0, 1.465, 0.11), Basis.IDENTITY, 0.06, 0.024, 4, TRIM, "chest", 0.014)
	arm([[0.48, 0.06, 0.1], [0.62, 0.074, 0.2, 0.006], [0.74, 0.104, 0.35, 0.022], [0.85, 0.146, 0.6, 0.052]], MAIN, 14)
	arm([[0.815, 0.135, 0.1, 0.044], [0.856, 0.152, 0.2, 0.054], [0.862, 0.142, 0.7, 0.054]], TRIM, 14)
	_collar(LIGHT, TRIM, 1.6, 0.092)
	_scalp()
	_long_back(0.52, 1.12, HAIR, 0.05, 0.14)
	_side_locks(1.16)
	_bangs([[-46, -56, 1.84, 0.05], [-28, -36, 1.88, 0.055], [-10, -14, 1.9, 0.05, 1], [8, 8, 1.895, 0.048], [26, 30, 1.89, 0.055, 1], [46, 56, 1.84, 0.05]])
	# 태양 고리와 머리 장식
	_on_hat()
	var center := Vector3(0, 2.13, -0.36)
	var ring: Array = []
	for i in 29:
		var a := TAU * i / 28.0
		ring.append([center + Vector3(sin(a), cos(a), 0) * 0.33, Vector3(sin(a), cos(a), 0) * 0.017, Vector3(0, 0, 0.014), 0.1])
	loft(ring, TRIM, "head", 6, false)
	for i in 12:
		var a := TAU * i / 12.0
		var out := Vector3(sin(a), cos(a), 0)
		var long := 0.12 if i % 3 == 0 else 0.062
		strand([center + out * 0.335, center + out * (0.335 + long * 0.5), center + out * (0.335 + long)], [0.022, 0.017, 0.002], 0.6, TRIM if i % 3 else GLOW, 0.05, 0.2, "head", Vector3.INF, 3, 4)
	var small: Array = []
	for i in 25:
		var a := TAU * i / 24.0
		small.append([center + Vector3(sin(a), cos(a), 0) * 0.235 + Vector3(0, 0, 0.0), Vector3(sin(a), cos(a), 0) * 0.008, Vector3(0, 0, 0.008), 0.1])
	loft(small, GLOW, "head", 5, false)
	for side: float in [-1.0, 1.0]:
		star(Vector3(side * 0.292, 2.0, 0.07), Basis(Vector3.UP, side * 1.25), 0.05, 0.02, 4, TRIM, "head", 0.018)
		gem(Vector3(side * 0.305, 2.0, 0.075), 0.014, 0.02, 0.014, GEM, "head", Basis(Vector3.UP, side * 1.25))
	_on_body()


## 털 어깨, 맨가슴에 가죽끈, 붉은 허리천. 불꽃처럼 선 붉은 머리.
func _berserker() -> void:
	_torso(SKIN, 1.1)
	_arms(SKIN, SKIN, 1.28)
	_hands(LEATHER2)
	_legs(MAIN2, 1.15)
	_boots(0.38, BOOT, FUR, 0.0, 1.2)
	leg([[0.64, 0.112, 0.25], [0.5, 0.118, 0.3], [0.4, 0.11, 0.5], [0.34, 0.08, 0.8]], MAIN)
	# 가슴과 배의 골
	for side: float in [-1.0, 1.0]:
		loft([[Vector3(side * 0.088, 1.42, 0.112), Vector3(0.085, 0, 0), Vector3(0, 0.0, 0.022), 0.06], [Vector3(side * 0.09, 1.38, 0.13), Vector3(0.096, 0, 0), Vector3(0, 0.0, 0.028), 0.08], [Vector3(side * 0.09, 1.325, 0.136), Vector3(0.092, 0, 0), Vector3(0, 0, 0.026), 0.18], [Vector3(side * 0.088, 1.3, 0.132), Vector3(0.08, 0, 0), Vector3(0, 0, 0.018), 0.75]], SKIN, "chest", 12)
		for i in 3:
			block(Vector3(side * 0.04, 1.215 - i * 0.068, 0.137 - i * 0.004), Vector3(0.062, 0.052, 0.028), SKIN, 0.12, "spine", Basis.IDENTITY, 0.9)
		# 엇갈린 끈
		var line: Array = []
		for i in 7:
			var t := i / 6.0
			var a := deg_to_rad(lerpf(side * 62, side * -48, t))
			line.append(Vector3(sin(a) * 0.236, lerpf(1.47, 1.05, t), cos(a) * 0.18))
		strand(line, [0.022, 0.025, 0.022], 0.35, LEATHER, 0.1, 0.4, "torso", Vector3(0, 1.2, 0), 10, 6)
	star(Vector3(0, 1.275, 0.205), Basis.IDENTITY, 0.05, 0.028, 4, METAL, "chest", 0.022)
	gem(Vector3(0, 1.275, 0.222), 0.016, 0.02, 0.014, GEM, "chest")
	belt(0.985, 0.192, 0.15, 0.08, LEATHER2, METAL, 0.0, GEM)
	block(Vector3(0, 0.985, 0.172), Vector3(0.12, 0.1, 0.02), METAL2, 0.1, "hips")
	# 털 허리옷과 붉은 천
	for i in 14:
		var a := TAU * (i + 0.5) / 14.0
		var out := Vector3(sin(a), 0, cos(a) * 0.92)
		strand([out * 0.185 + Vector3(0, 0.955, 0), out * 0.245 + Vector3(0, 0.87, 0), out * 0.275 + Vector3(0, 0.76 + 0.03 * (i % 2), 0)], [0.05, 0.062, 0.04, 0.004], 0.4, FUR, 0.1, 0.7, "skirt", Vector3(0, 0.9, 0), 5, 6)
	for back: float in [0.0, 180.0]:
		cloth([[0.95, 0.195, 0.17, 0.0, 0.15], [0.72, 0.255, 0.24, 0.0, 0.35], [0.36, 0.3, 0.3, 0.0, 0.75]], SUB, "skirt", back - 24, back + 24, 5, 0.1, 0.0, 0.012)
	# 어깨: 가시 돋은 쇠와 털
	_pauldrons(METAL2, METAL, 1.15, 2)
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var foot := Vector3(side * (0.3 + i * 0.045), 1.555 - i * 0.045, 0.02 - i * 0.02)
			strand([foot, foot + Vector3(side * 0.05, 0.05, 0), foot + Vector3(side * 0.075, 0.12, -0.01)], [0.03, 0.022, 0.002], 0.9, BONE, 0.1, 0.0, "chest", Vector3.INF, 3, 6)
	for ring: Array in [[16, 1.5, 0.13, 0.31, 0.02], [14, 1.55, 0.1, 0.24, 0.05]]:
		for i in int(ring[0]):
			var a := TAU * (i + 0.5) / float(ring[0])
			var out := Vector3(sin(a), 0, cos(a) * 0.72)
			var long := 1.0 + 0.12 * sin(i * 2.7)
			strand([out * float(ring[2]) + Vector3(0, ring[1], -0.01), out * lerpf(ring[2], ring[3], 0.6) * long + Vector3(0, float(ring[1]) + ring[4], -0.01), out * float(ring[3]) * long + Vector3(0, float(ring[1]) - 0.045, -0.01)], [0.05, 0.062, 0.045, 0.004], 0.6, FUR, 0.05, 0.6, "chest", Vector3(0, 1.4, 0), 4, 6)
	_bracers(LEATHER2, METAL, 1.32)
	arm([[0.55, 0.09, 0.1], [0.58, 0.108, 0.15], [0.62, 0.09, 0.6]], FUR)
	_scalp()
	_short_back(0.09, HAIR, 1.7)
	_spikes(22, 0.27)
	_spikes(9, 0.21, HAIR2, 0.33)
	_bangs([[-58, -66, 1.84, 0.055], [-36, -54, 1.92, 0.062], [-14, -34, 1.945, 0.062, 1], [8, 10, 1.92, 0.05], [24, 36, 1.945, 0.062, 1], [46, 58, 1.9, 0.06], [68, 74, 1.82, 0.052]])


## 어깨를 드러낸 짙은 청록 드레스와 등에서 피어난 촉수. 바다꽃을 꽂은 검은 긴 머리.
func _abyssal() -> void:
	_torso(MAIN)
	_arms(SKIN, MAIN2)
	_hands(MAIN2)
	_legs(SOCK)
	_boots(0.5, BOOT, TRIM, 1.0, 0.95)
	cloth([[1.525, 0.085, 0.075, -0.008, 0.1], [1.455, 0.17, 0.106, -0.004, 0.15], [1.385, 0.17, 0.122, 0.0, 0.2]], SKIN, "chest", -180, 180, 20, 0.0, 0.0, 0.002)
	cloth([[1.4, 0.177, 0.135, 0.0, 0.1], [1.375, 0.179, 0.14, 0.0, 0.4]], TRIM, "chest", -180, 180, 20, 0.0, 0.0, 0.008)
	cloth([[1.24, 0.156, 0.138, 0.0, 0.1], [1.12, 0.132, 0.112, 0.0, 0.3], [1.0, 0.15, 0.124, 0.0, 0.6]], MAIN2, "torso", -180, 180, 20)
	for side: float in [-1.0, 1.0]:
		strand([Vector3(side * 0.13, 1.38, 0.13), Vector3(side * 0.09, 1.25, 0.148), Vector3(side * 0.03, 1.08, 0.12), Vector3(0, 0.99, 0.135)], [0.012, 0.014, 0.01], 0.6, TRIM, 0.1, 0.2, "torso", Vector3(0, 1.2, 0), 7, 5)
	gem(Vector3(0, 1.36, 0.155), 0.026, 0.036, 0.022, GEM, "chest")
	_collar(MAIN2, TRIM, 1.6, 0.08)
	gem(Vector3(0, 1.565, 0.08), 0.016, 0.022, 0.014, GEM, "chest")
	belt(0.985, 0.158, 0.132, 0.045, TRIM, TRIM, 0.0, GEM)
	for side: float in [-1.0, 1.0]:
		gem(Vector3(side * 0.12, 0.965, 0.112), 0.02, 0.034, 0.016, GEM, "hips", Basis(Vector3.UP, side * 0.8))
	# 한쪽이 트인 치마, 물결치는 겉자락
	cloth([[0.98, 0.15, 0.126, 0.0, 0.15], [0.74, 0.222, 0.202, 0.0, 0.4], [0.3, 0.262, 0.255, 0.0, 0.8]], MAIN2, "robe", -62, 16, 9, -0.06, 0.05, 0.01)
	_coat_tail(CAPE, TRIM, 0.12, 48.0, 1.12, 0.08, "robe")
	_pauldrons(MAIN2, TRIM, 0.72, 2)
	_bracers(MAIN, TRIM, 1.05)
	for side: float in [-1.0, 1.0]:
		gem(Vector3(side * 0.7, ARM_Y + 0.066, 0), 0.034, 0.012, 0.018, GEM, "lowerarm.l" if side > 0 else "lowerarm.r")
	# 등에서 피어난 촉수 여섯
	for i in 6:
		var side := -1.0 if i % 2 else 1.0
		var tier := i / 2
		var foot := Vector3(side * 0.05, 1.3 - tier * 0.09, -0.11)
		var path: Array = [[foot, foot + Vector3(side * 0.18, 0.1, -0.16), foot + Vector3(side * 0.42, 0.42, -0.2), foot + Vector3(side * 0.36, 0.68, -0.14), foot + Vector3(side * 0.2, 0.62, -0.1)],
			[foot, foot + Vector3(side * 0.24, -0.06, -0.16), foot + Vector3(side * 0.54, 0.1, -0.16), foot + Vector3(side * 0.62, 0.34, -0.08), foot + Vector3(side * 0.47, 0.38, -0.02)],
			[foot, foot + Vector3(side * 0.22, -0.2, -0.18), foot + Vector3(side * 0.44, -0.42, -0.18), foot + Vector3(side * 0.64, -0.4, -0.08), foot + Vector3(side * 0.6, -0.24, 0.0)]][tier]
		strand(path, [0.05, 0.058, 0.05, 0.036, 0.004], 0.85, SUB, 0.15, 0.55, "chest", Vector3.INF, 14, 8)
		# 안쪽의 빛나는 빨판
		var spots := _bow(path, 14)
		for k in range(4, 13):
			var inward := (Vector3(side * 0.32, 1.45 - tier * 0.1, -0.1) - spots[k]).normalized()
			var size := lerpf(0.02, 0.008, k / 13.0)
			gem(spots[k] + inward * lerpf(0.046, 0.018, k / 13.0), size, size, size, GLOW, "chest")
	_scalp()
	_long_back(0.92, 1.08, HAIR, 0.06, 0.12)
	_side_locks(1.24)
	_bangs([[-46, -56, 1.835, 0.05], [-30, -40, 1.875, 0.055], [-12, -20, 1.895, 0.052], [6, 2, 1.885, 0.048, 1], [22, 24, 1.89, 0.054], [42, 52, 1.84, 0.052]])
	# 바다꽃 머리장식
	_on_hat()
	var bloom := Vector3(0.275, 2.06, 0.1)
	for i in 6:
		var a := TAU * i / 6.0
		var turn := Basis(Vector3.UP, 1.15)
		var out := turn * Vector3(cos(a), sin(a), 0.25)
		strand([bloom, bloom + out * 0.05, bloom + out * 0.105], [0.012, 0.032, 0.002], 0.3, TRIM if i % 2 else LIGHT, 0.05, 0.4, "head", CORE, 4, 6)
	gem(bloom + Vector3(0.022, 0, 0.012), 0.022, 0.024, 0.022, GEM, "head")
	strand([bloom + Vector3(0.0, 0.03, -0.03), bloom + Vector3(0.05, 0.14, -0.08), bloom + Vector3(0.02, 0.22, -0.13)], [0.014, 0.014, 0.002], 0.6, TRIM, 0.1, 0.1, "head", Vector3.INF, 5, 5)
	_on_body()


## 보랏빛 갑옷과 갈가리 찢긴 망토, 복면과 깊은 두건.
func _shade() -> void:
	_torso(MAIN, 1.0)
	_arms(MAIN2, MAIN2, 1.0)
	_hands(METAL2)
	_legs(MAIN2, 1.08)
	_boots(0.42, METAL2, TRIM, 0.0, 1.08)
	leg([[0.62, 0.1, 0.3], [0.52, 0.106, 0.35], [0.44, 0.1, 0.5], [0.4, 0.08, 0.8]], MAIN)
	plate(Vector3(0, 1.32, 0.062), Basis(Vector3.RIGHT, -0.08), Vector3(0.35, 0.27, 0.105), METAL2, TRIM, "chest", 0.55)
	star(Vector3(0, 1.35, 0.186), Basis.IDENTITY, 0.075, 0.018, 4, METAL, "chest", 0.02, 1.6)
	gem(Vector3(0, 1.35, 0.204), 0.016, 0.03, 0.014, GLOW, "chest")
	for i in 2:
		cloth([[1.17 - i * 0.08, 0.176, 0.136, 0.0, 0.1], [1.1 - i * 0.08, 0.18, 0.14, 0.0, 0.6]], METAL2 if i == 0 else MAIN2, "torso", -180, 180, 18)
	belt(0.985, 0.18, 0.146, 0.052, LEATHER2, METAL, 0.0, GLOW)
	belt(0.93, 0.192, 0.158, 0.03, STRAP, [])
	cloth([[0.97, 0.182, 0.15, 0.0, 0.15], [0.74, 0.235, 0.215, 0.0, 0.35], [0.44, 0.27, 0.26, 0.0, 0.8]], MAIN, "skirt", -20, 20, 4, -0.09, 0.0, 0.012)
	_coat_tail(CAPE, TRIM2, 0.16, 44.0, 1.08, 0.13)
	for side: float in [-1.0, 1.0]:
		var a := side * 1.15
		plate(Vector3(sin(a) * 0.185, 0.85, cos(a) * 0.165), Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.25), Vector3(0.18, 0.2, 0.05), METAL2, TRIM, "hips", 0.6)
		var end := ".l" if side > 0 else ".r"
		plate(Vector3(side * LEG_X, 0.45, 0.052), Basis.IDENTITY, Vector3(0.125, 0.15, 0.05), METAL2, METAL, "lowerleg" + end, 0.6)
		# 어깨에서 날카롭게 선 깃
		for i in 3:
			var foot := Vector3(side * (0.27 + i * 0.05), 1.52 - i * 0.045, -0.02 - i * 0.02)
			strand([foot, foot + Vector3(side * 0.09, 0.06 - i * 0.02, -0.02), foot + Vector3(side * 0.19, 0.12 - i * 0.05, -0.05)], [0.045, 0.036, 0.002], 0.35, METAL if i == 0 else METAL2, 0.15, 0.0, "chest", Vector3(0, 1.2, 0), 4, 6)
	_pauldrons(METAL2, TRIM, 1.05, 2)
	_bracers(METAL2, TRIM, 1.08)
	_cape(CAPE, LINING, [], 0.3, 1.02, 0.16)
	# 목도리
	cloth([[1.67, 0.155, 0.155, 0.0, 0.05], [1.6, 0.215, 0.205, 0.0, 0.2], [1.51, 0.225, 0.2, 0.0, 0.45], [1.45, 0.17, 0.14, 0.0, 0.85]], SUB, "chest", -180, 180, 18, 0.0, 0.07, 0.015)
	for i in 2:
		strand([Vector3(-0.06 + i * 0.1, 1.54, -0.2), Vector3(-0.16 + i * 0.16, 1.4, -0.34), Vector3(-0.24 + i * 0.2, 1.24 + i * 0.05, -0.5), Vector3(-0.36 + i * 0.24, 1.16 + i * 0.1, -0.62)], [0.04, 0.062, 0.066, 0.045, 0.004], 0.22, SUB, 0.15, 0.7, "chest", Vector3(0, 1.0, 0), 8, 6)
	_scalp()
	_short_back(-0.012, HAIR, 1.78)
	_bangs([[-52, -58, 1.79, 0.05], [-34, -44, 1.85, 0.06], [-14, -28, 1.875, 0.058, 1], [4, -8, 1.865, 0.05], [18, 20, 1.88, 0.056], [36, 42, 1.85, 0.054, 1], [54, 58, 1.79, 0.05]])
	# 코 아래를 가린 복면
	var mask: Array = []
	for y: float in [1.785, 1.75, 1.71, 1.675, 1.64]:
		var row := _span(HEAD, y)
		mask.append([y, float(row[1]) + 0.012, float(row[2]) + 0.012 + (0.012 if y > 1.7 else 0.0), 0.0, 0.1 + (1.785 - y) * 4.0])
	cloth(mask, MAIN2, "head", -86, 86, 16, 0.0, 0.0, 0.006)
	_hood(CAPE, TRIM, 0.2, 0.07)
	_on_hat()
	star(Vector3(0, 2.245, 0.285), Basis(Vector3.RIGHT, -0.6), 0.07, 0.016, 4, METAL, "head", 0.016, 1.5)
	_on_body()


## 높은 깃의 검은 예복과 독빛 문양, 허리의 해골. 헝클어진 검은 머리.
func _warlock() -> void:
	_torso(MAIN, 0.95)
	_arms(MAIN, MAIN2, 0.95)
	_hands(SKIN)
	_legs(MAIN2)
	_boots(0.36, BOOT, TRIM, 0.0, 1.0)
	cloth([[1.42, 0.2, 0.128, 0.0, 0.1], [1.28, 0.204, 0.15, 0.0, 0.25], [1.12, 0.17, 0.13, 0.0, 0.45], [0.98, 0.17, 0.134, 0.0, 0.65]], MAIN2, "torso", 18, 342, 18, 0.0, 0.0, 0.01)
	for side: float in [-1.0, 1.0]:
		cloth([[1.43, 0.206, 0.134, 0.0, 0.1], [1.28, 0.21, 0.156, 0.0, 0.15], [1.12, 0.176, 0.136, 0.0, 0.25], [0.98, 0.176, 0.14, 0.0, 0.4]], TRIM, "torso", side * 19 - 2.4, side * 19 + 2.4, 1, 0.0, 0.0, 0.008)
	gem(Vector3(0, 1.4, 0.14), 0.03, 0.045, 0.024, GEM, "chest")
	star(Vector3(0, 1.4, 0.128), Basis.IDENTITY, 0.075, 0.026, 4, TRIM, "chest", 0.014, 1.3)
	belt(0.985, 0.178, 0.144, 0.055, LEATHER2, TRIM)
	# 허리춤의 해골
	var skull := Vector3(-0.12, 0.93, 0.165)
	loft([[skull + Vector3(0, 0.066, -0.01), Vector3(0.02, 0, 0), Vector3(0, 0, 0.02), 0.0], [skull + Vector3(0, 0.05, 0), Vector3(0.05, 0, 0), Vector3(0, 0, 0.046), 0.02], [skull, Vector3(0.056, 0, 0), Vector3(0, 0, 0.05), 0.1], [skull + Vector3(0, -0.035, 0.008), Vector3(0.036, 0, 0), Vector3(0, 0, 0.04), 0.35], [skull + Vector3(0, -0.068, 0.012), Vector3(0.028, 0, 0), Vector3(0, 0, 0.03), 0.5]], BONE, "hips", 10)
	for x: float in [-0.022, 0.022]:
		block(skull + Vector3(x, 0.0, 0.043), Vector3(0.024, 0.028, 0.016), BLACK, 0.8, "hips")
	block(skull + Vector3(0, -0.026, 0.047), Vector3(0.01, 0.014, 0.01), BLACK, 0.8, "hips")
	# 앞에 늘어진 문양 천, 삐죽삐죽 갈라진 자락
	cloth([[0.97, 0.18, 0.148, 0.0, 0.1], [0.7, 0.232, 0.215, 0.0, 0.3], [0.2, 0.29, 0.285, 0.0, 0.8]], MAIN2, "robe", -30, 30, 5, -0.08, 0.0, 0.012)
	for side: float in [-1.0, 1.0]:
		cloth([[0.94, 0.19, 0.158, 0.0, 0.1], [0.7, 0.238, 0.222, 0.0, 0.2], [0.3, 0.286, 0.28, 0.0, 0.4]], GLOW, "robe", side * 9 - 1.2, side * 9 + 1.2, 1, 0.0, 0.0, 0.006)
	gem(Vector3(0, 0.3, 0.296), 0.034, 0.075, 0.018, GEM, "robe")
	_coat_tail(CAPE, TRIM2, 0.07, 32.0, 1.18, 0.14, "robe")
	# 높이 선 깃과 뾰족한 어깨
	for i in 9:
		var a := deg_to_rad(74.0 + i * 26.5)
		var foot := Vector3(sin(a) * 0.12, 1.49, cos(a) * 0.105 - 0.01)
		var tall := 1.66 + 0.08 * sin(PI * i / 8.0)
		strand([foot, Vector3(sin(a) * 0.2, 1.58, cos(a) * 0.18 - 0.02), Vector3(sin(a) * 0.3, tall, cos(a) * 0.26 - 0.04)], [0.05, 0.058, 0.003], 0.18, CAPE if i % 2 else MAIN2, 0.2, 0.1, "chest", Vector3(0, 1.5, 0), 4, 6)
	cloth([[1.52, 0.11, 0.095, -0.008, 0.05], [1.45, 0.24, 0.15, -0.005, 0.15], [1.33, 0.31, 0.19, 0.0, 0.55]], CAPE, "chest", 30, 330, 18, -0.07, 0.03, 0.012)
	hem([1.33, 0.31, 0.19, 0.0], 0.024, TRIM, 0.2, "chest", 30, 330, 18, -0.07, 0.006)
	arm([[0.5, 0.066, 0.1], [0.64, 0.082, 0.2, 0.008], [0.76, 0.118, 0.4, 0.03], [0.86, 0.17, 0.75, 0.075]], CAPE, 14)
	arm([[0.825, 0.158, 0.1, 0.062], [0.866, 0.176, 0.2, 0.076], [0.872, 0.164, 0.7, 0.076]], TRIM2, 14)
	_bracers(MAIN2, GLOW, 0.95)
	_scalp()
	_short_back(0.05, HAIR, 1.66)
	_tufts(11, 0.075)

	_bangs([[-54, -60, 1.81, 0.052], [-36, -48, 1.86, 0.06], [-16, -32, 1.885, 0.06], [2, -12, 1.87, 0.052, 1], [16, 18, 1.89, 0.056], [34, 44, 1.865, 0.056], [54, 60, 1.8, 0.05]])


## 붉은 가죽 겉옷과 온몸에 감은 사슬. 높이 묶은 은빛 머리의 간수.
func _chainer() -> void:
	_torso(MAIN, 1.0)
	_arms(MAIN2, MAIN2, 1.04)
	_hands(LEATHER2)
	_legs(MAIN2, 1.08)
	_boots(0.46, BOOT, METAL, 0.0, 1.06)
	cloth([[1.45, 0.2, 0.122, 0.0, 0.1], [1.33, 0.216, 0.156, 0.0, 0.2], [1.2, 0.19, 0.146, 0.0, 0.4], [1.08, 0.17, 0.13, 0.0, 0.55], [0.97, 0.174, 0.136, 0.0, 0.7]], SUB, "torso", 22, 338, 18, 0.0, 0.0, 0.01)
	for i in 4:
		var y := 1.36 - i * 0.085
		block(Vector3(0, y, 0.156 - i * 0.007), Vector3(0.13, 0.024, 0.012), STRAP, 0.2, "chest" if i < 2 else "spine")
		block(Vector3(0, y, 0.165 - i * 0.007), Vector3(0.028, 0.036, 0.01), METAL, 0.1, "chest" if i < 2 else "spine")
	belt(0.985, 0.184, 0.15, 0.056, LEATHER2, METAL)
	belt(0.92, 0.194, 0.162, 0.034, SUB2, [])
	_coat_tail(SUB, METAL2, 0.3, 50.0, 1.02, 0.1)
	leg([[0.62, 0.096, 0.1], [0.605, 0.102, 0.2], [0.59, 0.096, 0.5]], SUB)
	# 찢긴 어깨 망토와 높은 깃
	cloth([[1.52, 0.13, 0.1, -0.008, 0.05], [1.46, 0.24, 0.145, -0.005, 0.15], [1.34, 0.285, 0.185, 0.0, 0.6]], SUB, "chest", 40, 320, 16, -0.07, 0.04, 0.012)
	_collar(SUB, METAL, 1.61, 0.1)
	_pauldrons(METAL2, METAL, 1.12, 3, 1.0)
	_bracers(LEATHER2, SUB, 1.06)
	arm([[0.36, 0.082, 0.1], [0.39, 0.088, 0.2], [0.42, 0.08, 0.5]], SUB)
	# 사슬: 허리에 비스듬히, 왼팔에 나선으로, 등 뒤로 크게
	var hip: Array = []
	for i in 25:
		var a := TAU * i / 24.0
		hip.append(Vector3(sin(a) * 0.236, 0.9 + 0.05 * sin(a + 0.6), cos(a) * 0.208))
	_chain(hip, 26, "hips", 0.9)
	var coil: Array = []
	for i in 25:
		var t := i / 24.0
		var a := t * TAU * 3.0
		coil.append(Vector3(lerpf(0.6, 0.86, t), ARM_Y + cos(a) * lerpf(0.09, 0.07, t), sin(a) * lerpf(0.09, 0.07, t)))
	_chain(coil, 28, "lowerarm.l", 0.75)
	_chain(_bow([Vector3(0.2, 1.52, -0.02), Vector3(0.13, 1.4, 0.175), Vector3(-0.06, 1.2, 0.18), Vector3(-0.205, 1.02, 0.09), Vector3(-0.185, 1.0, -0.13), Vector3(0.05, 1.25, -0.16), Vector3(0.2, 1.5, -0.08)], 24), 26, "torso", 0.9)
	_scalp()
	# 높이 묶은 꼬리머리
	_on_body()
	var knot := Vector3(0, 2.12, -0.27)
	cloth([[2.16, 0.0, 0.0, -0.25, 0.1], [2.15, 0.06, 0.055, -0.25, 0.1], [2.09, 0.066, 0.06, -0.26, 0.5]], SUB, "head", -180, 180, 10)
	for i in 7:
		var a := TAU * i / 7.0
		var off := Vector3(sin(a) * 0.05, 0, cos(a) * 0.035)
		strand([knot + off * 0.4, knot + off * 1.6 + Vector3(0, 0.06, -0.13), knot + off * 2.4 + Vector3(0.02, -0.2, -0.26), knot + off * 2.2 + Vector3(0.05, -0.56, -0.2 - 0.02 * i), knot + off * 3.2 + Vector3(0.1, -0.92 - 0.05 * (i % 3), -0.26)], [0.045, 0.075, 0.08, 0.066, 0.003], 0.5, HAIR2 if i % 3 == 0 else HAIR, 0.1, 0.7, "mane", knot + Vector3(0, -0.3, 0.1), 10, 6)
	for side: float in [-1.0, 1.0]:
		for i in 2:
			strand([knot + Vector3(side * 0.02, 0.0, 0), knot + Vector3(side * (0.13 + i * 0.05), 0.07 - i * 0.03, -0.02), knot + Vector3(side * (0.2 + i * 0.02), 0.0 - i * 0.12, -0.05)], [0.02, 0.04, 0.03], 0.25, SUB, 0.1, 0.5, "head", Vector3.INF, 5, 6)
	for i in 8:
		var a := lerpf(80.0, 280.0, (i + 0.5) / 8.0)
		var low := _round([1.76, 0.262, 0.25, 0.262], deg_to_rad(a))
		strand([low, _round([1.95, 0.302, 0.28, 0.315], deg_to_rad(a)), knot], [0.045, 0.06, 0.02], 0.35, HAIR, 0.5, 0.1, "head", CORE, 6, 6)
	_side_locks(1.58, HAIR, 0.034)
	_bangs([[-46, -56, 1.83, 0.05], [-28, -42, 1.88, 0.056], [-8, -24, 1.9, 0.054, 1], [8, 0, 1.885, 0.046], [22, 26, 1.895, 0.056, 1], [44, 54, 1.84, 0.052]])


## 길을 따라 놓은 쇠고리.
func _chain(path: Array, links: int, kind: String, size := 1.0) -> void:
	for i in links:
		var t := (i + 0.5) / links * (path.size() - 1)
		var k := mini(int(t), path.size() - 2)
		var at: Vector3 = (path[k] as Vector3).lerp(path[k + 1], t - k)
		var along: Vector3 = (path[k + 1] - path[k]).normalized()
		var side := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
		if i % 2:
			side = along.cross(side).normalized()
		var ring: Array = []
		for n in 9:
			var a := TAU * n / 8.0
			var out := along * cos(a) * 0.036 * size + side * sin(a) * 0.022 * size
			ring.append([at + out, out.normalized() * 0.0085 * size, along.cross(side) * 0.0085 * size, 0.1 + 0.3 * (n % 2)])
		loft(ring, METAL if i % 2 else METAL2, kind, 4, false)
