class_name HeroProps
## 직업의 첫 무기와 기사의 방패. 이름은 h_종류. 손잡이 축은 +Y, 방패의 앞은 +Z (KayKit 무기 규격).

const STEEL := Color(0.66, 0.71, 0.82)
const EDGE := Color(0.86, 0.9, 0.97)
const GOLD := Color(0.88, 0.66, 0.3)
const GRIP := Color(0.24, 0.15, 0.13)
## 모델에 딸린 부위 -> 갈아 끼울 모양
const SWAPS := {
	"1H_Sword": "h_sword", "Round_Shield": "h_shield_round", "Badge_Shield": "h_shield_badge", "Rectangle_Shield": "h_shield_tower", "Spike_Shield": "h_shield_spike",
	"2H_Staff": "h_staff", "Knife": "h_knife", "Knife_Offhand": "h_knife", "2H_Axe": "h_axe", "Spellbook": "h_book", "Spellbook_open": "h_open",
}
## 방패: [바탕, 짙은 바탕, 테, 문장의 빛]
const SHIELDS := {
	"round": [Color(0.2, 0.33, 0.68), Color(0.11, 0.17, 0.42), GOLD, Color(0.5, 0.8, 1.0)],
	"badge": [Color(0.5, 0.68, 0.86), Color(0.26, 0.38, 0.62), Color(0.88, 0.93, 1.0), Color(0.55, 0.9, 1.0)],
	"tower": [Color(0.56, 0.17, 0.18), Color(0.3, 0.09, 0.12), GOLD, Color(1.0, 0.6, 0.25)],
	"spike": [Color(0.3, 0.24, 0.5), Color(0.16, 0.12, 0.3), Color(0.68, 0.68, 0.82), Color(0.75, 0.45, 1.0)],
}


static func _g(color: Color, glow := 0.0) -> Color:
	return Color(color.r, color.g, color.b, glow)


static func draw(b: RegionProps.Brush, piece: String) -> bool:
	if not piece.begins_with("h_"):
		return false
	var steel := _g(STEEL)
	var edge := _g(EDGE)
	var gold := _g(GOLD, 0.06)
	var grip := _g(GRIP)
	match piece:
		"h_sword":
			b.shaft(Vector3(0, -0.24, 0), Vector3(0, 0.06, 0), 0.036, 0.034, 6, grip, grip)
			b.ball(Vector3(0, -0.28, 0), Vector3(0.062, 0.062, 0.05), gold, gold, 6, 4)
			for side in [-1.0, 1.0]:
				b.limb([Vector3(0, 0.09, 0), Vector3(side * 0.13, 0.1, 0), Vector3(side * 0.24, 0.18, 0)] as Array[Vector3], [0.05, 0.042, 0.012] as Array[float], 6, gold, gold)
			b.ball(Vector3(0, 0.1, 0.03), Vector3(0.045, 0.045, 0.035), _g(Color(0.4, 0.75, 1.0), 1.4), _g(Color(0.6, 0.9, 1.0), 1.4), 6, 4)
			_flat(b, [[0.13, 0.082], [0.3, 0.07], [0.95, 0.074], [1.14, 0.066], [1.38, 0.0]], 0.024, steel, edge)
			b.box(Vector3(0, 0.44, 0), Vector3(0.026, 0.56, 0.05), _g(Color(0.42, 0.52, 0.76)))
		"h_knife":
			var red := _g(Color(0.62, 0.15, 0.17))
			b.shaft(Vector3(0, -0.16, 0), Vector3(0, 0.05, 0), 0.032, 0.03, 6, red, red)
			b.crystal(Vector3(0, -0.15, 0), Vector3.DOWN, 0.09, 0.04, gold, gold)
			for side in [-1.0, 1.0]:
				b.limb([Vector3(0, 0.07, 0), Vector3(side * 0.09, 0.08, 0), Vector3(side * 0.13, 0.16 if side > 0 else 0.0, 0)] as Array[Vector3], [0.04, 0.032, 0.008] as Array[float], 5, gold, gold)
			# 휘어진 날
			_flat(b, [[0.1, 0.055, 0.0], [0.3, 0.07, 0.012], [0.52, 0.062, 0.03], [0.68, 0.04, 0.0], [0.82, 0.0, -0.06]], 0.02, _g(Color(0.5, 0.52, 0.62)), edge)
			b.box(Vector3(0.0, 0.26, 0), Vector3(0.016, 0.24, 0.046), _g(Color(0.95, 0.25, 0.25), 0.9))
		"h_staff":
			var violet := _g(Color(0.72, 0.5, 1.0), 1.7)
			b.shaft(Vector3(0, -0.88, 0), Vector3(0, 0.72, 0), 0.03, 0.036, 7, _g(Color(0.36, 0.2, 0.3)), _g(Color(0.46, 0.28, 0.4)))
			b.crystal(Vector3(0, -0.86, 0), Vector3.DOWN, 0.12, 0.05, gold, gold)
			for y in [-0.3, 0.26, 0.7]:
				b.shaft(Vector3(0, y, 0), Vector3(0, y + 0.07, 0), 0.055, 0.055, 8, gold, gold)
			_ring(b, Vector3(0, 1.03, 0), 0.25, 0.03, gold)
			for i in 5:
				var turn := TAU * i / 5.0
				var out := Vector3(sin(turn), cos(turn), 0)
				if i != 0:
					b.shaft(Vector3(0, 1.03, 0) + out * 0.25, Vector3(0, 1.03, 0) + out * 0.36, 0.034, 0.0, 5, gold, gold)
			b.shaft(Vector3(0, 1.26, 0), Vector3(0, 1.44, 0), 0.045, 0.0, 5, gold, gold)
			_star(b, Vector3(0, 1.03, 0), 0.17, 0.055, 0.05, violet)
		"h_axe":
			var red := _g(Color(0.6, 0.13, 0.13))
			b.shaft(Vector3(0, -0.42, 0), Vector3(0, 1.12, 0), 0.036, 0.042, 7, grip, _g(Color(0.34, 0.22, 0.18)))
			for i in 4:
				b.shaft(Vector3(0, -0.24 + i * 0.09, 0), Vector3(0, -0.19 + i * 0.09, 0), 0.046, 0.046, 6, red, red)
			b.crystal(Vector3(0, -0.4, 0), Vector3.DOWN, 0.14, 0.06, gold, gold)
			b.box(Vector3(0, 0.86, 0), Vector3(0.14, 0.34, 0.12), _g(Color(0.34, 0.34, 0.42)))
			b.crystal(Vector3(0, 1.06, 0), Vector3.UP, 0.26, 0.055, steel, edge)
			# 커다란 앞날과 작은 뒷날
			_wedge(b, -1.0, 0.62, 0.5, 0.86, steel, edge)
			_wedge(b, 1.0, 0.36, 0.26, 0.86, steel, edge)
			for z in [-0.065, 0.065]:
				b.ball(Vector3(0, 0.86, z), Vector3(0.05, 0.05, 0.03), _g(Color(1.0, 0.35, 0.2), 1.4), _g(Color(1.0, 0.5, 0.3), 1.4), 6, 4)
		"h_mace":
			var sun := _g(Color(1.0, 0.86, 0.5), 1.6)
			b.shaft(Vector3(0, -0.66, 0), Vector3(0, 0.66, 0), 0.03, 0.034, 7, _g(Color(0.86, 0.84, 0.86)), _g(Color(0.95, 0.93, 0.95)))
			b.crystal(Vector3(0, -0.64, 0), Vector3.DOWN, 0.13, 0.05, gold, gold)
			for y in [-0.24, 0.2, 0.62]:
				b.shaft(Vector3(0, y, 0), Vector3(0, y + 0.06, 0), 0.054, 0.054, 8, gold, gold)
			for side in [-1.0, 1.0]:
				b.limb([Vector3(0, 0.68, 0), Vector3(side * 0.16, 0.7, 0), Vector3(side * 0.26, 0.82, 0)] as Array[Vector3], [0.045, 0.036, 0.004] as Array[float], 5, gold, gold)
			_ring(b, Vector3(0, 0.98, 0), 0.2, 0.026, gold)
			for i in 8:
				var turn := TAU * i / 8.0
				var out := Vector3(sin(turn), cos(turn), 0)
				b.shaft(Vector3(0, 0.98, 0) + out * 0.2, Vector3(0, 0.98, 0) + out * (0.36 if i % 2 == 0 else 0.28), 0.034, 0.0, 5, gold, gold)
			b.ball(Vector3(0, 0.98, 0), Vector3(0.105, 0.105, 0.08), sun, sun, 9, 6)
		"h_book":
			_book(b, false, gold)
		"h_open":
			_book(b, true, gold)
		_:
			_shield(b, piece.trim_prefix("h_shield_"))
	return true


## 납작한 마름모 단면의 날. rows: [높이, 반폭, 가로로 밀린 거리]
static func _flat(b: RegionProps.Brush, rows: Array, thick: float, body: Color, edge: Color) -> void:
	for i in rows.size() - 1:
		var low: Array = rows[i]
		var high: Array = rows[i + 1]
		var x0: float = low[2] if low.size() > 2 else 0.0
		var x1: float = high[2] if high.size() > 2 else 0.0
		for z: float in [-1.0, 1.0]:
			for side: float in [-1.0, 1.0]:
				var a := Vector3(x0 + side * low[1], low[0], 0)
				var c := Vector3(x1 + side * high[1], high[0], 0)
				var m0 := Vector3(x0, low[0], z * thick)
				var m1 := Vector3(x1, high[0], z * thick * (0.0 if high[1] == 0.0 else 1.0))
				_face(b, a, m0, m1, edge, body, body, Vector3(side, 0, z * 2.0))
				_face(b, a, m1, c, edge, body, edge, Vector3(side, 0, z * 2.0))


static func _face(b: RegionProps.Brush, p: Vector3, q: Vector3, r: Vector3, cp: Color, cq: Color, cr: Color, out: Vector3) -> void:
	if (r - p).cross(q - p).dot(out) >= 0.0:
		b.tri(p, q, r, cp, cq, cr)
	else:
		b.tri(p, r, q, cp, cr, cq)


## 도끼의 한쪽 날. side 쪽으로 far만큼 뻗는다.
static func _wedge(b: RegionProps.Brush, side: float, far: float, tall: float, y: float, body: Color, edge: Color) -> void:
	const N := 8
	for i in N:
		var t0 := float(i) / N * 2.0 - 1.0
		var t1 := float(i + 1) / N * 2.0 - 1.0
		var rim := func(t: float) -> Vector3: return Vector3(side * far * (1.0 - 0.34 * t * t), y + tall * t * 1.05, 0)
		var mid := func(t: float, z: float) -> Vector3: return Vector3(side * far * (0.72 - 0.2 * t * t), y + tall * t * 0.8, z * 0.034)
		var root := func(t: float, z: float) -> Vector3: return Vector3(side * 0.05, y + 0.13 * t, z * 0.055)
		for z: float in [-1.0, 1.0]:
			var out := Vector3(0, 0, z)
			_face(b, rim.call(t0), rim.call(t1), mid.call(t1, z), edge, edge, body, out)
			_face(b, rim.call(t0), mid.call(t1, z), mid.call(t0, z), edge, body, body, out)
			var dark := body.darkened(0.28)
			_face(b, mid.call(t0, z), mid.call(t1, z), root.call(t1, z), dark, dark, dark, out)
			_face(b, mid.call(t0, z), root.call(t1, z), root.call(t0, z), dark, dark, dark, out)
	for t: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var p := Vector3(side * far * 0.52, y + tall * t * 0.8, z * 0.034)
			_face(b, p, Vector3(side * 0.05, y + 0.13 * t, z * 0.055), Vector3(side * 0.05, y + 0.13 * t, -z * 0.055), body, body, body, Vector3(0, t, 0))
			_face(b, p, Vector3(p.x, p.y, -p.z), Vector3(side * 0.05, y + 0.13 * t, -z * 0.055), body, body, body, Vector3(0, t, 0))


static func _ring(b: RegionProps.Brush, center: Vector3, radius: float, thick: float, color: Color) -> void:
	for i in 16:
		var a0 := TAU * i / 16.0
		var a1 := TAU * (i + 1) / 16.0
		b.shaft(center + Vector3(sin(a0), cos(a0), 0) * radius, center + Vector3(sin(a1), cos(a1), 0) * radius, thick, thick, 5, color, color)


static func _star(b: RegionProps.Brush, center: Vector3, reach: float, inner: float, thick: float, color: Color) -> void:
	for i in 8:
		var a0 := TAU * i / 8.0
		var a1 := TAU * (i + 1) / 8.0
		var p := center + Vector3(sin(a0), cos(a0), 0) * (reach if i % 2 == 0 else inner)
		var q := center + Vector3(sin(a1), cos(a1), 0) * (inner if i % 2 == 0 else reach)
		for z: float in [-1.0, 1.0]:
			_face(b, center + Vector3(0, 0, z * thick), p, q, color, color.lightened(0.2), color, Vector3(0, 0, z))


## 위는 평평하고 아래는 뾰족한 방패. 가운데가 볼록하다.
static func _shield(b: RegionProps.Brush, kind: String) -> void:
	var tone: Array = SHIELDS[kind]
	var tall := 1.2 if kind == "tower" else 1.0
	var outline: Array[Vector2] = [Vector2(0, 0.52), Vector2(0.22, 0.47), Vector2(0.44, 0.52), Vector2(0.45, 0.2), Vector2(0.39, -0.1), Vector2(0.25, -0.38), Vector2(0, -0.62)]
	if kind == "spike":
		outline = [Vector2(0, 0.66), Vector2(0.18, 0.42), Vector2(0.52, 0.6), Vector2(0.44, 0.2), Vector2(0.5, -0.02), Vector2(0.27, -0.34), Vector2(0, -0.74)]
	var loop: Array[Vector2] = outline.duplicate()
	for i in range(outline.size() - 2, 0, -1):
		loop.append(Vector2(-outline[i].x, outline[i].y))
	var spot := func(p: Vector2, k: float, lift: float) -> Vector3:
		return Vector3(p.x * k, p.y * k * tall, 0.12 * (1.0 - k * k * 0.9 * (p.x * p.x / 0.2 + 0.1)) + lift)
	var rim := _g(tone[2], 0.06)
	var main := _g(tone[0])
	var deep := _g(tone[1])
	for i in loop.size():
		var p := loop[i]
		var q := loop[(i + 1) % loop.size()]
		var front := Vector3(0, 0, 1)
		# 테, 짙은 골, 바탕, 볼록한 가운데
		for band: Array in [[1.0, 0.0, 0.86, 0.03, rim, rim], [0.86, 0.03, 0.84, -0.005, rim, deep], [0.84, -0.005, 0.5, 0.0, main, main], [0.5, 0.0, 0.0, 0.01, main, main.lightened(0.12)]]:
			var a: Vector3 = spot.call(p, band[0], band[1])
			var c: Vector3 = spot.call(q, band[0], band[1])
			var d: Vector3 = spot.call(q, band[2], band[3])
			var e: Vector3 = spot.call(p, band[2], band[3])
			_face(b, a, c, d, band[4], band[4], band[5], front)
			if band[2] > 0.0:
				_face(b, a, d, e, band[4], band[5], band[5], front)
		var back := Vector3(0, 0, -0.045)
		var m: Vector3 = spot.call(p, 1.0, 0.0)
		var n: Vector3 = spot.call(q, 1.0, 0.0)
		var out := (m + n) * 0.5
		out.z = 0.0
		_face(b, m, n, n + back, rim, rim, rim, out)
		_face(b, m, n + back, m + back, rim, rim, rim, out)
		_face(b, m + back, n + back, spot.call(Vector2.ZERO, 0.0, 0.0) + back, deep, deep, deep, Vector3(0, 0, -1))
	# 문장
	var light := _g(tone[3], 1.5)
	var z := 0.15
	match kind:
		"round", "tower":
			b.box(Vector3(0, -0.02 * tall, z), Vector3(0.075, 0.72 * tall, 0.03), rim)
			b.box(Vector3(0, 0.12 * tall, z - 0.012), Vector3(0.56, 0.075, 0.05), rim)
			for i in 4:
				var end: Vector2 = [Vector2(0, 0.36), Vector2(0, -0.4), Vector2(0.27, 0.12), Vector2(-0.27, 0.12)][i]
				b.box(Vector3(end.x, end.y * tall, z - (0.012 if i > 1 else 0.0)), Vector3(0.1, 0.1, 0.045), rim, Basis(Vector3.BACK, PI / 4.0))
			b.ball(Vector3(0, 0.12 * tall, z + 0.012), Vector3(0.075, 0.075, 0.05), light, light, 7, 5)
		"badge":
			_star(b, Vector3(0, 0.04, z - 0.02), 0.34, 0.1, 0.06, rim)
			b.ball(Vector3(0, 0.04, z + 0.02), Vector3(0.075, 0.075, 0.05), light, light, 7, 5)
		"spike":
			for i in 5:
				var turn := lerpf(-1.0, 1.0, i / 4.0)
				b.shaft(Vector3(turn * 0.2, 0.05 - absf(turn) * 0.1, z - 0.04), Vector3(turn * 0.34, 0.12 - absf(turn) * 0.1, z + 0.2), 0.055, 0.0, 5, rim, rim)
			b.ball(Vector3(0, -0.2, z - 0.03), Vector3(0.07, 0.1, 0.05), light, light, 7, 5)
	# 손잡이
	b.box(Vector3(0, 0, -0.03), Vector3(0.05, 0.34, 0.05), _g(GRIP))


## 닫힌 책은 z가 두께, 펼친 책은 위가 +Y인 두 쪽.
static func _book(b: RegionProps.Brush, open: bool, gold: Color) -> void:
	var cover := _g(Color(0.32, 0.2, 0.46))
	var page := _g(Color(0.93, 0.89, 0.8))
	var glow := _g(Color(0.75, 0.65, 1.0), 0.9)
	if not open:
		b.box(Vector3(0, 0, 0), Vector3(0.27, 0.54, 0.34), page)
		for x in [-0.14, 0.14]:
			b.box(Vector3(x, 0, 0.01), Vector3(0.035, 0.58, 0.4), cover)
			for y in [-0.26, 0.26]:
				b.box(Vector3(x, y, 0.17), Vector3(0.045, 0.08, 0.09), gold)
		b.box(Vector3(0, 0, -0.19), Vector3(0.3, 0.58, 0.035), cover)
		for x in [-0.16, 0.16]:
			_star_side(b, Vector3(x, 0, 0.01), 0.12, signf(x), gold)
		return
	for side: float in [-1.0, 1.0]:
		var lean := Basis(Vector3.UP, side * -0.2)
		b.box(Vector3(side * 0.2, 0, 0.0), Vector3(0.4, 0.57, 0.03), cover, lean)
		b.box(Vector3(side * 0.195, 0, 0.038), Vector3(0.36, 0.51, 0.05), page, lean)
		for i in 5:
			b.box(Vector3(side * 0.2, 0.17 - i * 0.085, 0.066), Vector3(0.24 - 0.05 * (i % 2), 0.014, 0.01), _g(Color(0.5, 0.4, 0.5)), lean)
		for y in [-0.26, 0.26]:
			b.box(Vector3(side * 0.37, y, 0.02 + 0.035), Vector3(0.07, 0.07, 0.05), gold, lean)
	b.box(Vector3(0, -0.02, 0.05), Vector3(0.02, 0.6, 0.02), glow)


static func _star_side(b: RegionProps.Brush, center: Vector3, reach: float, side: float, color: Color) -> void:
	for i in 8:
		var a0 := TAU * i / 8.0
		var a1 := TAU * (i + 1) / 8.0
		var p := center + Vector3(0, cos(a0), sin(a0)) * (reach if i % 2 == 0 else reach * 0.35)
		var q := center + Vector3(0, cos(a1), sin(a1)) * (reach * 0.35 if i % 2 == 0 else reach)
		_face(b, center + Vector3(side * 0.03, 0, 0), p, q, color, color, color, Vector3(side, 0, 0))
