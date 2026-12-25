class_name SteedBody
extends Node3D
## 탈것의 몸. 직업마다 다른 짐승 한 마리씩이고, 모양과 걸음을 모두 코드로 만든다. 앞은 +Z.
## 몸통, 목, 머리, 꼬리, 두 마디 다리 넷이 저마다 꺾인다. 가오리는 다리 대신 날개 둘로 떠서 간다.

const DARK := Color(0.06, 0.05, 0.07)

## hip 몸통 높이, seat 안장 높이(몸통에서), rows 몸통의 단면 [앞뒤, 높이, 가로, 세로],
## neck [뿌리, 끝, 굵기 둘], leg [벌림, 앞다리 자리, 뒷다리 자리, 굵기 셋], pace 걸음의 폭, foot 발의 종류
const PLANS := {
	&"knight": {"hip": 1.04, "seat": 0.3, "coat": Color(0.44, 0.42, 0.42), "belly": Color(0.3, 0.28, 0.3), "mark": Color(0.2, 0.36, 0.68), "metal": Color(0.72, 0.75, 0.82),
		"rows": [[-0.8, 0.1, 0.1, 0.12], [-0.68, 0.08, 0.24, 0.26], [-0.42, 0.06, 0.32, 0.34], [-0.05, 0.0, 0.28, 0.3], [0.28, 0.01, 0.31, 0.34], [0.55, 0.08, 0.27, 0.34], [0.74, 0.16, 0.13, 0.2]],
		"neck": [Vector3(0, 0.2, 0.52), Vector3(0, 0.6, 0.36), 0.24, 0.14], "leg": [0.18, 0.48, -0.52, 0.13, 0.085, 0.07], "pace": 0.75, "foot": "hoof"},
	&"mage": {"hip": 1.06, "seat": 0.25, "coat": Color(0.76, 0.69, 0.56), "belly": Color(0.86, 0.81, 0.7), "mark": Color(0.42, 0.26, 0.62), "metal": Color(0.86, 0.68, 0.36),
		"rows": [[-0.66, 0.12, 0.08, 0.1], [-0.55, 0.08, 0.2, 0.22], [-0.32, 0.04, 0.24, 0.26], [0.0, 0.0, 0.21, 0.25], [0.3, 0.02, 0.24, 0.3], [0.52, 0.1, 0.19, 0.27], [0.66, 0.2, 0.09, 0.14]],
		"neck": [Vector3(0, 0.22, 0.46), Vector3(0, 0.66, 0.24), 0.16, 0.1], "leg": [0.14, 0.42, -0.42, 0.095, 0.055, 0.045], "pace": 0.7, "foot": "cloven"},
	&"ranger": {"hip": 0.92, "seat": 0.3, "coat": Color(0.68, 0.75, 0.82), "belly": Color(0.48, 0.57, 0.64), "mark": Color(0.3, 0.52, 0.46), "metal": Color(0.62, 0.46, 0.3),
		"rows": [[-0.76, 0.06, 0.1, 0.12], [-0.62, 0.04, 0.22, 0.24], [-0.36, 0.0, 0.26, 0.28], [0.0, 0.0, 0.26, 0.29], [0.3, 0.02, 0.32, 0.36], [0.55, 0.06, 0.28, 0.33], [0.72, 0.1, 0.14, 0.18]],
		"neck": [Vector3(0, 0.12, 0.54), Vector3(0, 0.3, 0.34), 0.3, 0.2], "leg": [0.18, 0.44, -0.48, 0.13, 0.085, 0.08], "pace": 0.85, "foot": "paw"},
	&"rogue": {"hip": 0.86, "seat": 0.24, "coat": Color(0.13, 0.13, 0.17), "belly": Color(0.22, 0.21, 0.26), "mark": Color(0.2, 0.5, 0.36), "metal": Color(0.72, 0.76, 0.78),
		"rows": [[-0.8, 0.08, 0.08, 0.1], [-0.66, 0.08, 0.2, 0.22], [-0.4, 0.04, 0.24, 0.26], [0.0, -0.02, 0.21, 0.23], [0.36, 0.02, 0.25, 0.28], [0.6, 0.06, 0.2, 0.24], [0.74, 0.1, 0.1, 0.13]],
		"neck": [Vector3(0, 0.12, 0.6), Vector3(0, 0.2, 0.3), 0.19, 0.15], "leg": [0.16, 0.5, -0.5, 0.115, 0.075, 0.075], "pace": 0.9, "foot": "paw"},
	&"berserker": {"hip": 1.0, "seat": 0.36, "coat": Color(0.4, 0.2, 0.14), "belly": Color(0.24, 0.12, 0.1), "mark": Color(0.62, 0.14, 0.1), "metal": Color(0.66, 0.56, 0.44),
		"rows": [[-0.84, 0.0, 0.1, 0.14], [-0.7, 0.0, 0.26, 0.28], [-0.42, 0.0, 0.32, 0.34], [0.0, 0.02, 0.35, 0.38], [0.36, 0.12, 0.42, 0.48], [0.64, 0.12, 0.36, 0.42], [0.86, 0.06, 0.2, 0.24]],
		"neck": [Vector3(0, 0.14, 0.72), Vector3(0, 0.02, 0.34), 0.32, 0.22], "leg": [0.24, 0.5, -0.56, 0.17, 0.1, 0.085], "pace": 0.6, "foot": "cloven"},
	&"cleric": {"hip": 0.98, "seat": 0.3, "coat": Color(0.8, 0.77, 0.7), "belly": Color(0.6, 0.56, 0.5), "mark": Color(0.72, 0.56, 0.24), "metal": Color(1.0, 0.82, 0.4),
		"rows": [[-0.7, 0.06, 0.14, 0.18], [-0.56, 0.04, 0.29, 0.32], [-0.28, 0.0, 0.34, 0.36], [0.04, 0.0, 0.32, 0.34], [0.32, 0.03, 0.34, 0.38], [0.55, 0.08, 0.27, 0.32], [0.7, 0.14, 0.13, 0.18]],
		"neck": [Vector3(0, 0.2, 0.5), Vector3(0, 0.42, 0.26), 0.25, 0.15], "leg": [0.19, 0.42, -0.42, 0.12, 0.07, 0.06], "pace": 0.62, "foot": "cloven"},
	&"shade": {"hip": 1.06, "seat": 0.28, "coat": Color(0.13, 0.11, 0.2), "belly": Color(0.2, 0.15, 0.32), "mark": Color(0.5, 0.36, 0.86), "metal": Color(0.62, 0.6, 0.74),
		"rows": [[-0.8, 0.12, 0.08, 0.1], [-0.66, 0.1, 0.21, 0.23], [-0.4, 0.06, 0.27, 0.29], [-0.04, 0.0, 0.23, 0.26], [0.28, 0.0, 0.27, 0.31], [0.54, 0.08, 0.23, 0.31], [0.72, 0.18, 0.11, 0.17]],
		"neck": [Vector3(0, 0.22, 0.52), Vector3(0, 0.66, 0.34), 0.2, 0.12], "leg": [0.16, 0.46, -0.5, 0.11, 0.07, 0.055], "pace": 0.8, "foot": "smoke"},
	&"warlock": {"hip": 0.84, "seat": 0.38, "coat": Color(0.27, 0.22, 0.21), "belly": Color(0.17, 0.13, 0.14), "mark": Color(0.36, 0.5, 0.16), "metal": Color(0.92, 0.86, 0.7),
		"rows": [[-0.76, 0.0, 0.12, 0.16], [-0.6, 0.02, 0.28, 0.32], [-0.32, 0.04, 0.35, 0.39], [0.04, 0.06, 0.37, 0.42], [0.38, 0.08, 0.38, 0.44], [0.64, 0.04, 0.3, 0.36], [0.8, 0.0, 0.18, 0.24]],
		"neck": [Vector3(0, 0.06, 0.68), Vector3(0, -0.04, 0.24), 0.3, 0.24], "leg": [0.22, 0.42, -0.44, 0.13, 0.075, 0.065], "pace": 0.72, "foot": "cloven"},
	&"chainer": {"hip": 0.96, "seat": 0.42, "coat": Color(0.46, 0.45, 0.45), "belly": Color(0.32, 0.31, 0.33), "mark": Color(0.5, 0.34, 0.2), "metal": Color(0.4, 0.4, 0.45),
		"rows": [[-0.9, 0.02, 0.16, 0.2], [-0.74, 0.02, 0.33, 0.36], [-0.42, 0.02, 0.4, 0.42], [0.0, 0.02, 0.42, 0.44], [0.4, 0.06, 0.43, 0.46], [0.7, 0.06, 0.35, 0.4], [0.9, 0.02, 0.22, 0.26]],
		"neck": [Vector3(0, 0.06, 0.8), Vector3(0, -0.02, 0.26), 0.32, 0.27], "leg": [0.26, 0.54, -0.58, 0.18, 0.14, 0.14], "pace": 0.5, "foot": "slab"},
	&"abyssal": {"hip": 0.95, "seat": 0.2, "coat": Color(0.1, 0.3, 0.38), "belly": Color(0.72, 0.86, 0.86), "mark": Color(0.4, 1.0, 0.92), "metal": Color(0.9, 0.8, 0.62),
		"rows": [[-0.95, 0.0, 0.08, 0.06], [-0.6, 0.02, 0.26, 0.15], [-0.2, 0.03, 0.42, 0.2], [0.25, 0.03, 0.46, 0.21], [0.62, 0.01, 0.38, 0.17], [0.88, -0.01, 0.24, 0.1]],
		"neck": [], "leg": [], "pace": 0.0, "foot": ""},
}

var kind: StringName
var plan: Dictionary
## 달리는 속력 0에서 1, 몸을 기울이는 정도 -1에서 1
var gait := 0.0
var bank := 0.0
## 앞발을 드는 정도. 처음 만날 때와 뛰어내릴 때 쓴다.
var rear := 0.0
## 고개를 숙여 풀을 뜯는 정도
var graze := 0.0

var trunk := Node3D.new()
var _neck := Node3D.new()
var _head := Node3D.new()
var _tail := Node3D.new()
var _tail_tip := Node3D.new()
## 앞왼, 앞오른, 뒤왼, 뒤오른: [엉덩이 마디, 무릎 마디]
var _legs: Array[Array] = []
## 가오리의 날개: [안쪽, 바깥쪽]
var _wings: Array[Array] = []
var _paint: ShaderMaterial
var _phase := randf() * TAU
var _clock := randf() * 9.0
var _beat := 0
## 발굽이 땅을 칠 때
signal stepped


static func create(id: StringName) -> SteedBody:
	var node := SteedBody.new()
	node.kind = id
	node.plan = PLANS[id]
	node._paint = RegionProps.material(0.8, true)
	# 어두운 털은 바닥에 묻히므로 더 밝게 비춘다.
	node._paint.set_shader_parameter(&"enchant", Vector3.ONE * lerpf(2.9, 1.2, smoothstep(0.1, 0.78, (node.plan.coat as Color).get_luminance())))
	node._build()
	return node


## 타는 이가 앉는 자리(이 노드 기준).
func seat() -> Vector3:
	return trunk.position + trunk.basis * Vector3(0, plan.seat, -0.04)


# --- 빚기 ---

static var _made := {}


func _mesh(part: String, draw: Callable) -> MeshInstance3D:
	var key := "%s/%s" % [kind, part]
	if not _made.has(key):
		var b := RegionProps.Brush.new(hash(key))
		draw.call(b)
		_made[key] = b.finish()
	var node := MeshInstance3D.new()
	node.mesh = _made[key]
	node.material_override = _paint
	return node


func _build() -> void:
	add_child(trunk)
	trunk.position.y = plan.hip
	trunk.add_child(_mesh("body", _draw_body))
	trunk.add_child(_tail)
	_tail.position = Vector3(0, plan.rows[0][1] + 0.02, plan.rows[0][0] + 0.06)
	_tail.add_child(_mesh("tail", _draw_tail))
	_tail.add_child(_tail_tip)
	_tail_tip.position = _tail_end()
	_tail_tip.add_child(_mesh("tail_tip", _draw_tail_tip))
	if kind == &"abyssal":
		for side: float in [1.0, -1.0]:
			var inner := Node3D.new()
			var outer := Node3D.new()
			trunk.add_child(inner)
			inner.position = Vector3(side * 0.34, 0.03, 0.1)
			inner.add_child(_mesh("wing_in%d" % side, _draw_wing.bind(side, false)))
			inner.add_child(outer)
			outer.position = Vector3(side * 0.5, 0, -0.04)
			outer.add_child(_mesh("wing_out%d" % side, _draw_wing.bind(side, true)))
			_wings.append([inner, outer])
		return
	trunk.add_child(_neck)
	_neck.position = plan.neck[0]
	_neck.add_child(_mesh("neck", _draw_neck))
	_neck.add_child(_head)
	_head.position = plan.neck[1]
	_head.add_child(_mesh("head", _draw_head))
	var leg: Array = plan.leg
	for i in 4:
		var front := i < 2
		var hip := Node3D.new()
		var knee := Node3D.new()
		trunk.add_child(hip)
		hip.position = Vector3(leg[0] * (1.0 if i % 2 == 0 else -1.0), -0.06 if front else -0.03, leg[1] if front else leg[2])
		hip.add_child(_mesh("thigh_f" if front else "thigh_b", _draw_thigh.bind(front)))
		hip.add_child(knee)
		knee.position = Vector3(0, -_thigh(), 0)
		knee.add_child(_mesh("shin", _draw_shin))
		_legs.append([hip, knee])


func _thigh() -> float:
	return (plan.hip - 0.06) * 0.5


## 몸통의 단면들을 잇는다. 등은 coat, 배는 belly 빛이다.
func _hull(b: RegionProps.Brush, rows: Array, top: Color, low: Color, sides := 12) -> void:
	var rings := []
	for row: Array in rows:
		var ring := []
		for i in sides:
			var a := TAU * (i + 0.5) / sides
			ring.append([Vector3(sin(a) * row[2], row[1] + cos(a) * row[3], row[0]), low.lerp(top, smoothstep(-0.75, 0.15, cos(a)))])
		rings.append(ring)
	for j in rings.size() - 1:
		for i in sides:
			var n := (i + 1) % sides
			var p: Array = rings[j][i]
			var q: Array = rings[j][n]
			var r: Array = rings[j + 1][i]
			var s: Array = rings[j + 1][n]
			b.tri(p[0], s[0], q[0], p[1], s[1], q[1])
			b.tri(p[0], r[0], s[0], p[1], r[1], s[1])
	for end: int in [0, rings.size() - 1]:
		var row: Array = rows[end]
		var tip := Vector3(0, row[1], row[0] + (0.05 if end else -0.05))
		for i in sides:
			var p: Array = rings[end][i]
			var q: Array = rings[end][(i + 1) % sides]
			if end:
				b.tri(p[0], tip, q[0], p[1], top, q[1])
			else:
				b.tri(p[0], q[0], tip, p[1], q[1], top)


## 몸통의 z 자리에서 단면을 어림한다: [높이, 가로, 세로]
func _girth(z: float) -> Array:
	var rows: Array = plan.rows
	for i in rows.size() - 1:
		if z <= rows[i + 1][0]:
			var t: float = clampf(inverse_lerp(rows[i][0], rows[i + 1][0], z), 0.0, 1.0)
			return [lerpf(rows[i][1], rows[i + 1][1], t), lerpf(rows[i][2], rows[i + 1][2], t), lerpf(rows[i][3], rows[i + 1][3], t)]
	return [rows[-1][1], rows[-1][2], rows[-1][3]]


## 등에 걸친 천이나 띠. from에서 to까지, 등에서 아래로 drop(라디안)만큼 감싼다.
func _cloth(b: RegionProps.Brush, from: float, to: float, drop: float, color: Color, edge: Color, puff := 0.025, flare := 0.0) -> void:
	const STEPS := 12
	var spans := 6
	for j in spans:
		for i in STEPS:
			var quad := []
			for c: Array in [[j, i], [j, i + 1], [j + 1, i], [j + 1, i + 1]]:
				var z := lerpf(from, to, float(c[0]) / spans)
				var a := lerpf(-drop, drop, float(c[1]) / STEPS)
				var g := _girth(z)
				var out := puff + flare * pow(absf(a) / drop, 3.0)
				quad.append([Vector3(sin(a) * (g[1] + out), g[0] + cos(a) * (g[2] + puff), z), color])
			if j == 0 or j == spans - 1 or i == 0 or i == STEPS - 1:
				for corner: Array in quad:
					corner[1] = edge
			b.tri(quad[0][0], quad[3][0], quad[1][0], quad[0][1], quad[3][1], quad[1][1])
			b.tri(quad[0][0], quad[2][0], quad[3][0], quad[0][1], quad[2][1], quad[3][1])
			b.tri(quad[0][0], quad[1][0], quad[3][0], color.darkened(0.4), color.darkened(0.4), color.darkened(0.4))
			b.tri(quad[0][0], quad[3][0], quad[2][0], color.darkened(0.4), color.darkened(0.4), color.darkened(0.4))


func _saddle(b: RegionProps.Brush, leather: Color) -> void:
	var top: float = _girth(-0.04)[0] + _girth(-0.04)[2]
	b.ball(Vector3(0, top + 0.02, -0.04), Vector3(0.19, 0.06, 0.25), leather.darkened(0.3), leather, 10, 5)
	b.ball(Vector3(0, top + 0.08, -0.26), Vector3(0.16, 0.09, 0.05), leather.darkened(0.2), leather.lightened(0.12), 8, 5)
	b.ball(Vector3(0, top + 0.08, 0.17), Vector3(0.06, 0.08, 0.05), leather.darkened(0.2), leather.lightened(0.12), 8, 5)
	for side: float in [-1.0, 1.0]:
		var g := _girth(0.03)
		b.limb([Vector3(side * 0.16, top, 0.03), Vector3(side * (g[1] + 0.03), g[0], 0.05), Vector3(side * (g[1] + 0.04), g[0] - 0.24, 0.05)] as Array[Vector3], [0.022, 0.022, 0.022] as Array[float], 4, leather.darkened(0.35), leather.darkened(0.35))
		b.box(Vector3(side * (g[1] + 0.04), g[0] - 0.27, 0.06), Vector3(0.09, 0.03, 0.13), plan.metal)


func _draw_body(b: RegionProps.Brush) -> void:
	var coat: Color = Color(plan.coat, 0.0)
	var belly: Color = Color(plan.belly, 0.0)
	var mark: Color = Color(plan.mark, 0.0)
	var metal: Color = Color(plan.metal, 0.0)
	_hull(b, plan.rows, coat, belly)
	match kind:
		&"knight":
			# 성문지기의 마갑: 푸른 천과 가슴판
			_cloth(b, -0.74, -0.2, 1.75, mark, metal, 0.03, 0.05)
			_cloth(b, 0.2, 0.6, 1.6, mark, metal, 0.03, 0.03)
			for i in 3:
				var g := _girth(0.62)
				b.ball(Vector3(0, g[0] - 0.02 - i * 0.12, 0.68 - i * 0.035), Vector3(0.2 - i * 0.03, 0.09, 0.07), metal.darkened(0.3), metal, 8, 4)
			_saddle(b, Color(0.36, 0.2, 0.12, 0))
		&"mage":
			# 접힌 자국과 줄글
			for side: float in [-1.0, 1.0]:
				for i in 4:
					var g := _girth(-0.4 + i * 0.05)
					b.box(Vector3(side * (g[1] + 0.004), g[0] - 0.08 + i * 0.05, -0.3), Vector3(0.012, 0.016, 0.24 - (i % 2) * 0.07), Color(0.34, 0.24, 0.42, 0))
				b.tri(Vector3(side * 0.05, 0.3, -0.1), Vector3(side * 0.34, 0.12, -0.36), Vector3(side * 0.16, 0.2, -0.5), belly, coat.darkened(0.15), coat)
			_cloth(b, -0.24, 0.18, 1.5, mark, metal, 0.02, 0.04)
			_saddle(b, Color(0.3, 0.17, 0.4, 0))
		&"ranger":
			# 어깨 갈기와 담요
			for i in 9:
				var a := lerpf(-1.9, 1.9, i / 8.0)
				var g := _girth(0.5)
				var root := Vector3(sin(a) * g[1] * 0.9, g[0] + cos(a) * g[2] * 0.9, 0.52)
				b.shaft(root, root + Vector3(sin(a) * 0.13, cos(a) * 0.1, -0.26), 0.1, 0.0, 4, coat.darkened(0.08), coat.lightened(0.2))
			_cloth(b, -0.32, 0.2, 1.35, mark, Color(0.86, 0.78, 0.56, 0), 0.025, 0.03)
			_cloth(b, -0.1, 0.0, 1.35, Color(0.72, 0.36, 0.24, 0), Color(0.72, 0.36, 0.24, 0), 0.035, 0.03)
		&"rogue":
			for i in 11:
				var z := -0.6 + 0.11 * i
				var g := _girth(z)
				var a := sin(i * 2.3) * 1.2
				b.ball(Vector3(sin(a) * g[1], g[0] + cos(a) * g[2], z), Vector3(0.045, 0.02, 0.055), DARK, DARK, 6, 3, Basis(Vector3.BACK, -a))
			_cloth(b, -0.24, 0.16, 1.25, mark, metal, 0.02, 0.02)
			# 훔친 짐: 돌돌 만 담요와 주머니
			b.shaft(Vector3(-0.26, 0.3, -0.36), Vector3(0.26, 0.3, -0.36), 0.085, 0.085, 8, Color(0.46, 0.34, 0.22, 0), Color(0.56, 0.42, 0.28, 0))
			b.ball(Vector3(0.27, 0.08, -0.3), Vector3(0.08, 0.13, 0.11), Color(0.32, 0.22, 0.14, 0), Color(0.5, 0.36, 0.22, 0), 8, 5)
		&"berserker":
			# 어깨의 혹과 투기장의 번호
			b.ball(Vector3(0, 0.42, 0.36), Vector3(0.3, 0.24, 0.34), coat, coat.darkened(0.25), 10, 6)
			_cloth(b, -0.34, 0.14, 1.3, mark, metal, 0.03, 0.04)
			for i in 5:
				b.shaft(Vector3(0, 0.62 - absf(i - 2) * 0.05, 0.16 + i * 0.1), Vector3(0, 0.78 - absf(i - 2) * 0.07, 0.1 + i * 0.1), 0.06, 0.0, 4, DARK, Color(0.5, 0.16, 0.08, 0.2))
			for side: float in [-1.0, 1.0]:
				b.limb([Vector3(side * 0.4, 0.2, 0.62), Vector3(side * 0.46, -0.1, 0.5), Vector3(side * 0.3, -0.34, 0.3)] as Array[Vector3], [0.028, 0.028, 0.028] as Array[float], 5, metal.darkened(0.3), metal)
		&"cleric":
			# 뭉실한 털
			for i in 26:
				var z := lerpf(-0.6, 0.5, (i % 7) / 6.0)
				var a := lerpf(-2.2, 2.2, fposmod(i * 0.618, 1.0))
				var g := _girth(z)
				b.ball(Vector3(sin(a) * g[1] * 0.95, g[0] + cos(a) * g[2] * 0.95, z), Vector3(0.12, 0.1, 0.12), belly.lightened(0.1), coat.lightened(0.2), 6, 4)
			_cloth(b, -0.24, 0.2, 1.45, Color(0.96, 0.94, 0.88, 0), mark, 0.07, 0.04)
			_cloth(b, -0.06, 0.02, 1.45, mark, mark, 0.08, 0.04)
		&"shade":
			for i in 7:
				var g := _girth(-0.6 + i * 0.07)
				b.shaft(Vector3(0, g[0] + g[2] * 0.7, -0.62 + i * 0.07), Vector3(sin(i * 1.9) * 0.1, g[0] + g[2] + 0.1, -0.86 + i * 0.07), 0.07, 0.0, 4, coat, Color(plan.mark, 0.7), 0.0, 0.0, 0.03)
			_cloth(b, -0.28, 0.2, 1.7, Color(0.24, 0.2, 0.38, 0), Color(plan.mark, 0.35), 0.025, 0.06)
			_saddle(b, Color(0.18, 0.15, 0.24, 0))
		&"warlock":
			# 등줄기를 따라 타는 불씨
			for i in 9:
				var z := -0.62 + i * 0.15
				var g := _girth(z)
				if absf(z + 0.06) > 0.22:
					b.shaft(Vector3(0, g[0] + g[2] * 0.85, z), Vector3(0, g[0] + g[2] + 0.17 + 0.05 * (i % 2), z - 0.12), 0.075, 0.0, 4, Color(0.3, 0.16, 0.1, 0.3), Color(0.72, 1.0, 0.3, 1.5), 0.0, 0.0, 0.025)
			for i in 8:
				var g := _girth(-0.5 + i * 0.14)
				var a := 1.0 + 0.5 * sin(i * 1.7)
				for side: float in [-1.0, 1.0]:
					b.box(Vector3(side * sin(a) * (g[1] + 0.003), g[0] + cos(a) * g[2], -0.5 + i * 0.14), Vector3(0.02, 0.025, 0.13), Color(0.66, 1.0, 0.3, 0.9), Basis(Vector3.RIGHT, 0.6 * sin(i * 2.0)))
			_cloth(b, -0.26, 0.16, 1.2, mark, metal, 0.03, 0.03)
		&"chainer":
			# 감옥의 쇠판과 사슬
			for i in 4:
				_cloth(b, -0.78 + i * 0.13, -0.68 + i * 0.13, 1.5, metal, metal.lightened(0.25), 0.03 + 0.012 * i, 0.0)
			_cloth(b, 0.26, 0.42, 1.6, metal, metal.lightened(0.25), 0.05, 0.0)
			_cloth(b, 0.4, 0.64, 1.6, metal, metal.lightened(0.25), 0.035, 0.0)
			_cloth(b, -0.24, 0.24, 1.15, mark, Color(0.72, 0.5, 0.3, 0), 0.04, 0.02)
			for side: float in [-1.0, 1.0]:
				for i in 7:
					var z := -0.5 + i * 0.17
					var g := _girth(z)
					b.box(Vector3(side * (g[1] * 0.97 + 0.03), g[0] - 0.17 - 0.05 * sin(i * 0.95), z), Vector3(0.03, 0.05, 0.13) if i % 2 else Vector3(0.05, 0.03, 0.13), metal.lightened(0.3))
		&"abyssal":
			for side: float in [-1.0, 1.0]:
				# 머리의 지느러미 뿔과 눈
				b.limb([Vector3(side * 0.24, 0, 0.8), Vector3(side * 0.3, -0.03, 1.02), Vector3(side * 0.2, -0.05, 1.16)] as Array[Vector3], [0.09, 0.06, 0.02] as Array[float], 6, coat, coat.lightened(0.2))
				b.ball(Vector3(side * 0.36, 0.1, 0.66), Vector3(0.06, 0.06, 0.07), Color(0.9, 1.0, 1.0, 0.6), Color(1, 1, 1, 0.6), 8, 5)
				b.ball(Vector3(side * 0.4, 0.11, 0.69), Vector3(0.03, 0.036, 0.036), DARK, DARK, 6, 4)
			for i in 9:
				b.ball(Vector3(sin(i * 2.4) * 0.26, 0.21 - 0.02 * (i % 3), -0.5 + i * 0.13), Vector3(0.04, 0.018, 0.05), Color(plan.mark, 0.9), Color(plan.mark, 1.2), 6, 3)
			_cloth(b, -0.3, 0.16, 0.9, Color(0.86, 0.72, 0.52, 0), Color(0.95, 0.5, 0.45, 0), 0.02, 0.01)


func _draw_neck(b: RegionProps.Brush) -> void:
	var coat: Color = Color(plan.coat, 0.0)
	var mark: Color = Color(plan.mark, 0.0)
	var metal: Color = Color(plan.metal, 0.0)
	var end: Vector3 = plan.neck[1]
	var wide: float = plan.neck[2]
	var thin: float = plan.neck[3]
	var back := Vector3(0, end.z, -end.y).normalized()
	b.limb([Vector3(0, -0.1, -0.12), end * 0.3, end * 0.7, end + end.normalized() * 0.03] as Array[Vector3], [wide * 0.95, wide * 0.92, lerpf(wide, thin, 0.7), thin] as Array[float], 9, coat.darkened(0.06), coat)
	match kind:
		&"knight", &"shade":
			var tip := Color(0.16, 0.14, 0.16, 0) if kind == &"knight" else Color(plan.mark, 1.0)
			var root := Color(0.12, 0.1, 0.12, 0) if kind == &"knight" else coat
			for i in 9:
				var t := i / 8.0
				var at := end * lerpf(-0.05, 1.05, t) - back * -lerpf(wide, thin, t) * 0.75
				b.shaft(at, at + back * (0.2 if kind == &"knight" else 0.34) + Vector3(sin(i * 2.0) * 0.07, -0.16 if kind == &"knight" else 0.06, 0), 0.085, 0.0, 4, root, tip, 0.0, 0.0, 0.03)
			if kind == &"knight":
				for i in 4:
					var t := 0.12 + i * 0.22
					b.ball(end * t - back * 0.02, Vector3(lerpf(wide, thin, t) + 0.02, 0.05, lerpf(wide, thin, t) + 0.02), metal.darkened(0.3), metal, 9, 3, Basis(Vector3.RIGHT, atan2(end.z, end.y)))
		&"mage":
			b.ball(end * 0.55, Vector3(0.15, 0.035, 0.15), mark, mark.lightened(0.2), 9, 3, Basis(Vector3.RIGHT, 0.35))
			b.crystal(end * 0.5 + Vector3(0, -0.02, 0.17), Vector3.DOWN, 0.13, 0.035, Color(0.7, 0.5, 1.0, 0.8), Color(0.9, 0.8, 1.0, 1.0))
		&"ranger":
			for i in 14:
				var a := TAU * i / 14.0
				var at := end * (0.25 if i % 2 else 0.6)
				var out := (Vector3.RIGHT * cos(a) + back * sin(a))
				b.shaft(at + out * wide * 0.7, at + out * wide * 1.35 - end.normalized() * 0.22, 0.1, 0.0, 4, coat.darkened(0.06), coat.lightened(0.2))
		&"berserker":
			for i in 8:
				var a := TAU * i / 8.0
				b.shaft(end * 0.3 + Vector3(sin(a), cos(a), 0) * wide * 0.8, end * 0.1 + Vector3(sin(a), cos(a), 0) * wide * 1.3, 0.13, 0.0, 4, coat.darkened(0.4), coat.darkened(0.15))
			b.ball(end * 0.7 + Vector3(0, -0.28, 0), Vector3(0.06, 0.07, 0.06), metal.darkened(0.3), metal, 8, 5)
		&"cleric":
			for i in 10:
				var a := TAU * i / 10.0
				var out := (Vector3.RIGHT * cos(a) + back * sin(a))
				b.ball(end * (0.15 + 0.3 * (i % 2)) + out * wide * 0.7, Vector3.ONE * 0.12, Color(plan.belly, 0).lightened(0.1), coat.lightened(0.2), 6, 4)
			# 목에 건 종
			b.ball(end * 0.62, Vector3(0.2, 0.035, 0.2), Color(0.5, 0.2, 0.18, 0), Color(0.62, 0.26, 0.2, 0), 10, 3, Basis(Vector3.RIGHT, 0.5))
			b.shaft(end * 0.45 + Vector3(0, -0.2, 0.2), end * 0.45 + Vector3(0, -0.02, 0.2), 0.12, 0.05, 9, Color(0.8, 0.58, 0.2, 0.15), Color(1.0, 0.86, 0.45, 0.3))
			b.ball(end * 0.45 + Vector3(0, -0.22, 0.2), Vector3.ONE * 0.04, metal, metal, 6, 4)
		&"rogue":
			b.ball(end * 0.5, Vector3(0.2, 0.2, 0.035), Color(0.5, 0.42, 0.2, 0), metal, 10, 3, Basis(Vector3.RIGHT, -0.5))
		&"chainer":
			b.ball(end * 0.45, Vector3(0.35, 0.35, 0.07), metal, metal.lightened(0.2), 12, 4)


func _draw_head(b: RegionProps.Brush) -> void:
	var coat: Color = Color(plan.coat, 0.0)
	var belly: Color = Color(plan.belly, 0.0)
	var mark: Color = Color(plan.mark, 0.0)
	var metal: Color = Color(plan.metal, 0.0)
	var horn := Color(0.86, 0.8, 0.66, 0)
	match kind:
		&"knight", &"shade":
			b.ball(Vector3(0, 0.02, 0.02), Vector3(0.14, 0.16, 0.18), coat.darkened(0.1), coat, 9, 6)
			b.limb([Vector3(0, 0.0, 0.08), Vector3(0, -0.12, 0.3), Vector3(0, -0.2, 0.46), Vector3(0, -0.23, 0.54)] as Array[Vector3], [0.13, 0.1, 0.09, 0.06] as Array[float], 8, coat, coat.darkened(0.35))
			_pair(b, func(s: float) -> void:
				b.shaft(Vector3(s * 0.08, 0.13, -0.02), Vector3(s * 0.12, 0.32, 0.02), 0.05, 0.0, 5, coat, coat.lightened(0.1)))
			if kind == &"knight":
				# 이마의 쇠가리개와 푸른 깃
				b.limb([Vector3(0, 0.14, 0.08), Vector3(0, 0.02, 0.32), Vector3(0, -0.07, 0.44)] as Array[Vector3], [0.1, 0.08, 0.04] as Array[float], 6, metal.darkened(0.15), metal)
				b.limb([Vector3(0, 0.18, 0.06), Vector3(0, 0.42, 0.0), Vector3(0, 0.4, -0.2)] as Array[Vector3], [0.03, 0.07, 0.0] as Array[float], 6, mark, mark.lightened(0.3))
				_eyes(b, Vector3(0.12, 0.03, 0.14), 0.03, Color(0.95, 0.92, 0.8, 0.3))
			else:
				_eyes(b, Vector3(0.115, 0.03, 0.15), 0.034, Color(0.8, 0.62, 1.0, 1.8))
				for i in 4:
					b.shaft(Vector3(0, 0.14, 0.06 - i * 0.05), Vector3(sin(i * 2.0) * 0.08, 0.3, -0.16 - i * 0.05), 0.05, 0.0, 4, coat, Color(plan.mark, 1.0), 0.0, 0.0, 0.03)
		&"mage":
			b.ball(Vector3(0, 0.02, 0.0), Vector3(0.115, 0.13, 0.14), coat, belly, 7, 5)
			b.limb([Vector3(0, 0.0, 0.06), Vector3(0, -0.08, 0.24), Vector3(0, -0.13, 0.38)] as Array[Vector3], [0.1, 0.07, 0.045] as Array[float], 6, belly, coat)
			b.ball(Vector3(0, -0.12, 0.39), Vector3(0.035, 0.03, 0.03), Color(0.3, 0.2, 0.36, 0), Color(0.3, 0.2, 0.36, 0), 6, 4)
			_eyes(b, Vector3(0.1, 0.03, 0.09), 0.028, Color(0.72, 0.5, 1.0, 1.2))
			_pair(b, func(s: float) -> void:
				b.tri(Vector3(s * 0.08, 0.08, -0.02), Vector3(s * 0.32, 0.16, -0.06), Vector3(s * 0.1, 0.0, -0.06), belly, coat, coat.darkened(0.2))
				b.tri(Vector3(s * 0.08, 0.08, -0.02), Vector3(s * 0.1, 0.0, -0.06), Vector3(s * 0.32, 0.16, -0.06), coat.darkened(0.2), coat.darkened(0.2), coat.darkened(0.2))
				# 책장으로 접은 뿔
				var stem: Array[Vector3] = [Vector3(s * 0.05, 0.12, 0), Vector3(s * 0.2, 0.36, -0.08), Vector3(s * 0.26, 0.6, 0.0), Vector3(s * 0.16, 0.82, 0.08)]
				b.limb(stem, [0.032, 0.028, 0.022, 0.0] as Array[float], 5, Color(0.5, 0.34, 0.22, 0), Color(0.78, 0.6, 0.36, 0))
				for i in 3:
					var root := stem[i].lerp(stem[i + 1], 0.75)
					var tip := root + Vector3(s * 0.2, 0.16, 0.1 - i * 0.08)
					b.shaft(root, tip, 0.022, 0.0, 4, Color(0.6, 0.44, 0.28, 0), horn)
					b.tri(root, tip, root + Vector3(s * 0.04, 0.17, 0.02), belly, belly.lightened(0.2), coat)
					b.tri(root, root + Vector3(s * 0.04, 0.17, 0.02), tip, coat, coat, belly))
		&"ranger":
			b.ball(Vector3(0, 0.04, 0.02), Vector3(0.21, 0.19, 0.22), coat.darkened(0.08), coat.lightened(0.15), 9, 6)
			b.limb([Vector3(0, 0.0, 0.12), Vector3(0, -0.05, 0.32), Vector3(0, -0.07, 0.44)] as Array[Vector3], [0.14, 0.095, 0.06] as Array[float], 7, coat, coat.lightened(0.2))
			b.ball(Vector3(0, -0.03, 0.46), Vector3(0.045, 0.035, 0.035), DARK, DARK, 6, 4)
			b.limb([Vector3(0, -0.1, 0.1), Vector3(0, -0.14, 0.36)] as Array[Vector3], [0.09, 0.04] as Array[float], 6, belly, belly)
			_eyes(b, Vector3(0.12, 0.07, 0.19), 0.03, Color(0.5, 0.95, 0.88, 0.9))
			_pair(b, func(s: float) -> void:
				b.shaft(Vector3(s * 0.13, 0.17, -0.02), Vector3(s * 0.18, 0.42, 0.0), 0.085, 0.0, 4, coat, coat.lightened(0.15))
				b.shaft(Vector3(s * 0.13, 0.19, 0.03), Vector3(s * 0.175, 0.37, 0.03), 0.045, 0.0, 4, belly.darkened(0.3), belly)
				b.shaft(Vector3(s * 0.17, -0.02, 0.04), Vector3(s * 0.33, -0.14, -0.08), 0.1, 0.0, 4, coat, coat.lightened(0.2)))
		&"rogue":
			b.ball(Vector3(0, 0.04, 0.04), Vector3(0.17, 0.15, 0.18), coat, coat.lightened(0.08), 9, 6)
			b.ball(Vector3(0, -0.03, 0.18), Vector3(0.1, 0.075, 0.1), belly, coat.lightened(0.1), 8, 5)
			b.ball(Vector3(0, 0.0, 0.275), Vector3(0.032, 0.024, 0.02), Color(0.36, 0.2, 0.22, 0), Color(0.36, 0.2, 0.22, 0), 6, 4)
			_eyes(b, Vector3(0.085, 0.07, 0.165), 0.034, Color(0.45, 1.0, 0.62, 1.8))
			_pair(b, func(s: float) -> void:
				b.shaft(Vector3(s * 0.11, 0.14, 0.02), Vector3(s * 0.15, 0.28, 0.0), 0.065, 0.02, 6, coat, coat.lightened(0.06))
				# 귀에 단 은고리
				b.ball(Vector3(s * 0.17, 0.2, 0.02), Vector3(0.012, 0.035, 0.035), metal, metal, 6, 4))
		&"berserker":
			b.ball(Vector3(0, 0.04, 0.04), Vector3(0.22, 0.24, 0.22), coat.darkened(0.2), coat, 9, 6)
			b.limb([Vector3(0, 0.0, 0.12), Vector3(0, -0.12, 0.3), Vector3(0, -0.18, 0.42)] as Array[Vector3], [0.19, 0.15, 0.13] as Array[float], 8, coat, Color(0.5, 0.36, 0.3, 0))
			b.ball(Vector3(0, -0.24, 0.45), Vector3(0.06, 0.065, 0.022), metal, metal.lightened(0.2), 8, 4)
			_eyes(b, Vector3(0.17, 0.07, 0.18), 0.032, Color(1.0, 0.55, 0.2, 1.4))
			_pair(b, func(s: float) -> void:
				b.shaft(Vector3(s * 0.2, 0.06, -0.02), Vector3(s * 0.42, 0.0, -0.06), 0.07, 0.0, 5, coat, coat.darkened(0.3))
				b.limb([Vector3(s * 0.15, 0.18, 0.02), Vector3(s * 0.42, 0.24, 0.02), Vector3(s * 0.56, 0.42, 0.12), Vector3(s * 0.5, 0.6, 0.24)] as Array[Vector3], [0.085, 0.075, 0.05, 0.0] as Array[float], 7, Color(0.44, 0.36, 0.28, 0), horn)
				b.ball(Vector3(s * 0.36, 0.225, 0.02), Vector3(0.03, 0.09, 0.09), metal.darkened(0.2), metal, 8, 4))
		&"cleric":
			b.ball(Vector3(0, 0.02, 0.0), Vector3(0.14, 0.16, 0.17), coat.darkened(0.06), coat.lightened(0.1), 9, 6)
			b.limb([Vector3(0, 0.0, 0.08), Vector3(0, -0.09, 0.26), Vector3(0, -0.13, 0.36)] as Array[Vector3], [0.12, 0.085, 0.06] as Array[float], 7, coat, belly)
			b.shaft(Vector3(0, -0.14, 0.24), Vector3(0, -0.36, 0.2), 0.05, 0.0, 5, coat, coat.lightened(0.2), 0.0, 0.0, 0.02)
			_eyes(b, Vector3(0.115, 0.03, 0.12), 0.028, Color(0.95, 0.78, 0.36, 0.7))
			_pair(b, func(s: float) -> void:
				b.shaft(Vector3(s * 0.12, 0.05, -0.04), Vector3(s * 0.3, -0.04, -0.06), 0.045, 0.0, 5, coat, belly)
				# 뒤로 말린 뿔
				var ring: Array[Vector3] = []
				var fat: Array[float] = []
				for i in 9:
					var a := 0.4 + i * 0.52
					ring.append(Vector3(s * (0.1 + i * 0.022), 0.1 + sin(a) * 0.2, -0.12 - cos(a) * -0.18))
					fat.append(0.07 * (1.0 - i / 9.5))
				b.limb(ring, fat, 6, Color(0.7, 0.58, 0.4, 0), horn))
		&"warlock":
			b.ball(Vector3(0, 0.04, 0.0), Vector3(0.23, 0.23, 0.22), coat.darkened(0.2), coat, 9, 6)
			b.limb([Vector3(0, 0.0, 0.08), Vector3(0, -0.09, 0.32), Vector3(0, -0.12, 0.48)] as Array[Vector3], [0.19, 0.13, 0.105] as Array[float], 8, coat, Color(0.42, 0.3, 0.28, 0))
			_pair(b, func(s: float) -> void:
				b.ball(Vector3(s * 0.04, -0.12, 0.485), Vector3(0.022, 0.03, 0.012), DARK, DARK, 6, 3)
				b.shaft(Vector3(s * 0.15, 0.18, -0.04), Vector3(s * 0.27, 0.35, -0.08), 0.08, 0.0, 4, coat, coat.lightened(0.1))
				b.limb([Vector3(s * 0.1, -0.16, 0.38), Vector3(s * 0.2, -0.13, 0.46), Vector3(s * 0.21, 0.05, 0.5)] as Array[Vector3], [0.045, 0.04, 0.0] as Array[float], 6, metal.darkened(0.2), metal)
				b.limb([Vector3(s * 0.12, -0.14, 0.28), Vector3(s * 0.19, -0.1, 0.32), Vector3(s * 0.2, 0.02, 0.34)] as Array[Vector3], [0.035, 0.03, 0.0] as Array[float], 6, metal.darkened(0.2), metal))
			_eyes(b, Vector3(0.165, 0.07, 0.17), 0.032, Color(0.72, 1.0, 0.3, 1.8))
		&"chainer":
			b.ball(Vector3(0, 0.02, 0.04), Vector3(0.25, 0.25, 0.28), coat.darkened(0.15), coat, 9, 6)
			b.limb([Vector3(0, -0.02, 0.16), Vector3(0, -0.12, 0.42), Vector3(0, -0.16, 0.58)] as Array[Vector3], [0.21, 0.165, 0.12] as Array[float], 8, coat, coat.darkened(0.2))
			b.limb([Vector3(0, -0.02, 0.56), Vector3(0, 0.14, 0.7), Vector3(0, 0.38, 0.72)] as Array[Vector3], [0.105, 0.075, 0.0] as Array[float], 7, metal, Color(0.86, 0.86, 0.92, 0))
			b.shaft(Vector3(0, 0.06, 0.36), Vector3(0, 0.24, 0.38), 0.07, 0.0, 6, coat.darkened(0.2), horn)
			b.box(Vector3(0, 0.17, 0.12), Vector3(0.34, 0.05, 0.3), metal, Basis(Vector3.RIGHT, 0.35))
			_eyes(b, Vector3(0.21, 0.03, 0.2), 0.026, Color(1.0, 0.8, 0.45, 0.9))
			_pair(b, func(s: float) -> void:
				b.shaft(Vector3(s * 0.16, 0.2, -0.04), Vector3(s * 0.24, 0.38, -0.02), 0.075, 0.03, 6, coat, coat.lightened(0.1)))


func _pair(_b: RegionProps.Brush, draw: Callable) -> void:
	draw.call(1.0)
	draw.call(-1.0)


func _eyes(b: RegionProps.Brush, at: Vector3, r: float, color: Color) -> void:
	for s: float in [1.0, -1.0]:
		b.ball(at * Vector3(s, 1, 1), Vector3(r * 0.7, r, r * 1.15), color, color, 6, 4)


func _tail_end() -> Vector3:
	match kind:
		&"rogue": return Vector3(0, 0.02, -0.5)
		&"ranger": return Vector3(0, 0.06, -0.34)
		&"abyssal": return Vector3(0, 0.0, -0.7)
		&"mage", &"cleric", &"warlock": return Vector3(0, 0.06, -0.14)
	return Vector3(0, -0.16, -0.2)


func _draw_tail(b: RegionProps.Brush) -> void:
	var coat: Color = Color(plan.coat, 0.0)
	var end := _tail_end()
	var fat := 0.045
	match kind:
		&"ranger": fat = 0.11
		&"knight", &"shade": fat = 0.08
		&"rogue": fat = 0.05
		&"abyssal": fat = 0.06
	b.limb([Vector3(0, 0, 0.06), end * 0.5 + Vector3(0, 0.03, 0), end] as Array[Vector3], [fat * 0.8, fat, fat * 0.95] as Array[float], 6, coat, coat)


func _draw_tail_tip(b: RegionProps.Brush) -> void:
	var coat: Color = Color(plan.coat, 0.0)
	var belly: Color = Color(plan.belly, 0.0)
	match kind:
		&"knight", &"shade":
			var root := Color(0.12, 0.1, 0.12, 0) if kind == &"knight" else coat
			var tip := Color(0.2, 0.17, 0.18, 0) if kind == &"knight" else Color(plan.mark, 1.0)
			for i in 6:
				b.limb([Vector3(0, 0.02, 0), Vector3(sin(i * 1.05) * 0.07, -0.26, -0.1 + cos(i * 1.05) * 0.05), Vector3(sin(i * 1.05) * 0.05, -0.62, -0.08 - (0.12 if kind == &"shade" else 0.0))] as Array[Vector3], [0.05, 0.05, 0.0] as Array[float], 4, root, tip)
		&"ranger":
			b.limb([Vector3(0, 0, 0.03), Vector3(0, -0.02, -0.18), Vector3(0, 0.02, -0.36), Vector3(0, 0.1, -0.52)] as Array[Vector3], [0.11, 0.15, 0.1, 0.0] as Array[float], 7, coat, coat.lightened(0.25))
		&"rogue":
			b.limb([Vector3(0, 0, 0.02), Vector3(0, 0.08, -0.22), Vector3(0, 0.26, -0.34), Vector3(0, 0.36, -0.26)] as Array[Vector3], [0.048, 0.042, 0.036, 0.02] as Array[float], 6, coat, coat.lightened(0.15))
		&"abyssal":
			b.limb([Vector3(0, 0, 0.02), Vector3(0, 0.03, -0.4), Vector3(0, 0.1, -0.8)] as Array[Vector3], [0.055, 0.035, 0.0] as Array[float], 6, coat, Color(plan.mark, 1.0))
		&"berserker", &"chainer":
			b.limb([Vector3(0, 0, 0), Vector3(0, -0.3, -0.03)] as Array[Vector3], [0.04, 0.03] as Array[float], 5, coat, coat)
			b.limb([Vector3(0, -0.28, -0.03), Vector3(0, -0.38, -0.03), Vector3(0, -0.52, -0.03)] as Array[Vector3], [0.03, 0.075, 0.0] as Array[float], 6, DARK, coat.darkened(0.3))
		_:
			b.ball(Vector3(0, 0.02, -0.02), Vector3(0.07, 0.1, 0.08), belly, coat.lightened(0.2), 6, 5)


func _draw_thigh(b: RegionProps.Brush, front: bool) -> void:
	var coat: Color = Color(plan.coat, 0.0)
	var leg: Array = plan.leg
	var down := _thigh()
	var fat: float = leg[3] * (1.0 if front else 1.18)
	b.ball(Vector3(0, -0.02, 0), Vector3(fat * 1.1, fat * 1.5, fat * 1.35), coat.darkened(0.12), coat, 8, 5)
	b.limb([Vector3(0, -0.04, 0), Vector3(0, -down * 0.55, 0.01 if front else 0.05), Vector3(0, -down, 0)] as Array[Vector3], [fat, lerpf(fat, leg[4], 0.55), leg[4]] as Array[float], 8, coat, coat.darkened(0.12))
	b.ball(Vector3(0, -down, 0), Vector3.ONE * leg[4] * 1.08, coat.darkened(0.15), coat.darkened(0.08), 7, 4)
	if kind == &"chainer":
		b.shaft(Vector3(0, -down + 0.02, 0), Vector3(0, -down + 0.12, 0), leg[4] * 1.25, leg[4] * 1.3, 9, Color(plan.metal, 0), Color(plan.metal, 0).lightened(0.2))


func _draw_shin(b: RegionProps.Brush) -> void:
	var coat: Color = Color(plan.coat, 0.0)
	var belly: Color = Color(plan.belly, 0.0)
	var leg: Array = plan.leg
	var down := _thigh()
	var ankle: float = leg[5]
	var low := coat.darkened(0.2)
	if kind in [&"mage", &"cleric"]:
		low = belly.darkened(0.15)
	b.limb([Vector3.ZERO, Vector3(0, -down * 0.6, 0), Vector3(0, -down + 0.1, 0)] as Array[Vector3], [leg[4], lerpf(leg[4], ankle, 0.8), ankle] as Array[float], 8, coat.darkened(0.12), low)
	match plan.foot:
		"hoof":
			b.shaft(Vector3(0, -down, 0.02), Vector3(0, -down + 0.13, 0.0), 0.1, 0.075, 8, DARK, Color(0.2, 0.17, 0.16, 0))
			for i in 7:
				var a := TAU * i / 7.0
				b.shaft(Vector3(sin(a) * 0.06, -down + 0.22, cos(a) * 0.06), Vector3(sin(a) * 0.12, -down + 0.06, cos(a) * 0.12), 0.05, 0.0, 4, Color(0.7, 0.68, 0.66, 0), Color(0.86, 0.84, 0.8, 0))
		"cloven":
			for s: float in [-1.0, 1.0]:
				b.shaft(Vector3(s * 0.036, -down, 0.045), Vector3(s * 0.024, -down + 0.13, 0), 0.055, 0.042, 6, DARK, Color(0.24, 0.18, 0.16, 0))
		"paw":
			b.ball(Vector3(0, -down + 0.05, 0.05), Vector3(0.1, 0.055, 0.14), low, coat, 8, 4)
			for i in 3:
				b.ball(Vector3((i - 1) * 0.06, -down + 0.035, 0.16), Vector3(0.036, 0.036, 0.045), coat, coat.lightened(0.1), 6, 4)
		"slab":
			b.shaft(Vector3(0, -down, 0.02), Vector3(0, -down + 0.14, 0), ankle * 1.2, ankle, 9, low, low)
			for i in 3:
				b.ball(Vector3((i - 1) * 0.09, -down + 0.045, 0.15), Vector3(0.045, 0.045, 0.035), Color(0.7, 0.66, 0.6, 0), Color(0.8, 0.76, 0.7, 0), 6, 4)
		"smoke":
			b.shaft(Vector3(0, -down + 0.02, 0.02), Vector3(0, -down + 0.13, 0), 0.085, 0.06, 7, Color(plan.mark, 0.6), coat)
			for i in 6:
				var a := TAU * i / 6.0
				b.shaft(Vector3(sin(a) * 0.05, -down + 0.2, cos(a) * 0.05), Vector3(sin(a) * 0.1, -down + 0.12, cos(a) * 0.1 - 0.14), 0.045, 0.0, 4, coat, Color(plan.mark, 1.0), 0.0, 0.0, 0.02)


func _draw_wing(b: RegionProps.Brush, side: float, outer: bool) -> void:
	var coat: Color = Color(plan.coat, 0.0)
	var belly: Color = Color(plan.belly, 0.0)
	var edge := Color(plan.mark, 0.8)
	# 앞뒤 자리와 두께: 몸 쪽에서 끝 쪽으로
	var near := [Vector2(0.44, -0.62), 0.13]
	var far := [Vector2(0.34, -0.5), 0.07]
	var reach := 0.5
	if outer:
		near = [Vector2(0.38, -0.46), 0.07]
		far = [Vector2(-0.12, -0.3), 0.012]
		reach = 0.66
	for s in 4:
		var t0 := s / 4.0
		var t1 := (s + 1) / 4.0
		for k in 4:
			var c0 := k / 4.0
			var c1 := (k + 1) / 4.0
			var quad := []
			for c: Array in [[t0, c0], [t0, c1], [t1, c0], [t1, c1]]:
				var span: Vector2 = near[0].lerp(far[0], c[0])
				var thick: float = lerpf(near[1], far[1], c[0]) * sin(PI * clampf(c[1], 0.04, 0.96))
				quad.append([Vector3(side * reach * c[0], 0, lerpf(span.x, span.y, c[1])), thick])
			for up: float in [1.0, -1.0]:
				var tone := [coat.lightened(0.1 * t0), coat] if up > 0.0 else [belly, belly.darkened(0.1)]
				var tint: Color = edge if (k == 0 and up > 0.0 or outer and s == 3) else tone[0]
				var p: Vector3 = quad[0][0] + Vector3.UP * quad[0][1] * up
				var q: Vector3 = quad[1][0] + Vector3.UP * quad[1][1] * up
				var r: Vector3 = quad[2][0] + Vector3.UP * quad[2][1] * up
				var v: Vector3 = quad[3][0] + Vector3.UP * quad[3][1] * up
				if side * up > 0.0:
					b.tri(p, r, v, tint, tint, tone[1])
					b.tri(p, v, q, tint, tone[1], tone[1])
				else:
					b.tri(p, v, r, tint, tone[1], tint)
					b.tri(p, q, v, tint, tone[1], tone[1])


# --- 움직임 ---

func _process(delta: float) -> void:
	_clock += delta
	var breath := sin(_clock * 1.7)
	if kind == &"abyssal":
		_swim(delta, breath)
		return
	var pace: float = plan.pace
	var run := smoothstep(0.5, 0.95, gait)
	var rate := lerpf(5.5, 10.5, run) * (1.15 if pace > 0.8 else 0.9 if pace < 0.6 else 1.0)
	if gait > 0.03:
		_phase += delta * rate
		var beat := int(_phase / PI)
		if beat != _beat:
			_beat = beat
			stepped.emit()
	var stir := clampf(gait * 1.8, 0.0, 1.0)
	# 걸을 때는 대각선 두 발씩, 달릴 때는 뒷발로 차고 앞발로 뻗는다.
	const WALK: Array[float] = [0.0, PI, PI, 0.0]
	var bend: float = 0.5 if plan.foot == "slab" else 1.0
	const RUN: Array[float] = [0.35, 0.0, PI + 0.3, PI]
	for i in 4:
		var at := _phase + lerpf(WALK[i], RUN[i], run)
		var front := i < 2
		var swing := sin(at) * pace * lerpf(0.62, 1.0, run) * stir
		var fold := maxf(cos(at), 0.0) * lerpf(0.7, 1.35, run) * stir
		var hip: Node3D = _legs[i][0]
		var knee: Node3D = _legs[i][1]
		var up := rear * (1.25 if front else 0.0)
		# 뒷다리는 서 있을 때도 무릎이 앞으로, 발목이 뒤로 꺾여 있다.
		hip.rotation.x = -swing - up + (rear * 0.5 if not front else 0.0) + (0.05 if front else -0.3 * bend)
		knee.rotation.x = fold + (-0.05 if front else 0.55 * bend) + rear * (1.5 + sin(_clock * 9.0 + i) * 0.25 if front else 0.0)
		hip.rotation.z = -bank * 0.1
	var hop := absf(sin(_phase)) * lerpf(0.035, 0.12, run) * stir
	trunk.position.y = plan.hip + hop + breath * 0.008
	trunk.rotation.x = sin(_phase + 0.6) * 0.075 * run - rear * 0.55
	trunk.rotation.z = bank * -0.16
	if rear > 0.0:
		trunk.position.y += rear * 0.16
	_neck.rotation.x = -sin(_phase + 0.2) * 0.1 * stir + run * 0.22 + graze * 1.35 + breath * 0.025 - rear * 0.1
	_neck.rotation.y = -bank * 0.25 + sin(_clock * 0.6) * 0.12 * (1.0 - stir)
	_head.rotation.x = sin(_phase + 1.0) * 0.08 * stir - run * 0.12 - graze * 0.35 + (sin(_clock * 7.0) * 0.05 * graze)
	_head.rotation.y = sin(_clock * 0.43) * 0.25 * (1.0 - stir) * (1.0 - graze)
	_tail.rotation.x = 0.5 * run * (1.0 if kind in [&"knight", &"shade"] else 0.3) + sin(_phase) * 0.12 * stir
	_tail.rotation.y = sin(_clock * 2.3) * 0.28 * (1.0 - run * 0.7)
	_tail_tip.rotation.y = sin(_clock * 2.3 - 0.8) * 0.35
	_tail_tip.rotation.x = 0.7 * run * (1.0 if kind in [&"knight", &"shade"] else 0.0)


func _swim(delta: float, breath: float) -> void:
	_phase += delta * lerpf(1.6, 5.4, gait)
	if int(_phase / PI) != _beat:
		_beat = int(_phase / PI)
		if gait > 0.1:
			stepped.emit()
	var beat := sin(_phase)
	var wide := lerpf(0.22, 0.5, gait)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		_wings[i][0].rotation.z = side * (beat * wide + 0.08 + rear * 0.5)
		_wings[i][1].rotation.z = side * (sin(_phase - 0.9) * wide * 1.3 + 0.05)
	trunk.position.y = plan.hip - beat * 0.07 + breath * 0.03 + rear * 0.3 - graze * 0.35
	trunk.rotation.x = cos(_phase) * 0.05 + 0.06 * gait - rear * 0.5 + graze * 0.1
	trunk.rotation.z = bank * -0.35
	_tail.rotation.x = -cos(_phase) * 0.12
	_tail.rotation.y = sin(_clock * 1.2) * 0.2 - bank * 0.3
	_tail_tip.rotation.y = sin(_clock * 1.2 - 0.9) * 0.35
