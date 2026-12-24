class_name SetProps
## 갑옷·장갑·신발·투구의 전용 모양. 이름은 "set_세트_부위_단계".
## 단계는 등급에서 온다: 0 일반·고급, 1 희귀·영웅, 2 전설·신화. 오를수록 장식이 붙는다.
## 뼈마다 축이 다르다. 가슴·허리·머리는 +Z가 앞, 팔은 +Y가 손 쪽, 종아리는 +Y가 발 쪽이고 -Z가 앞이다.

const PREFIX := "set_"
## 세트 -> [바탕, 어두운 바탕, 테두리, 빛깔, 빛 세기]
const TONES := {
	"mail": [Color(0.5, 0.53, 0.58), Color(0.36, 0.24, 0.16), Color(0.62, 0.66, 0.72), Color(0.85, 0.75, 0.5), 0.1],
	"plate": [Color(0.6, 0.64, 0.7), Color(0.38, 0.42, 0.5), Color(0.92, 0.7, 0.32), Color(0.45, 0.68, 1.0), 0.5],
	"crypt": [Color(0.3, 0.28, 0.35), Color(0.18, 0.16, 0.22), Color(0.86, 0.8, 0.66), Color(0.95, 0.35, 0.28), 1.3],
	"frost": [Color(0.42, 0.62, 0.86), Color(0.2, 0.36, 0.62), Color(0.88, 0.95, 1.0), Color(0.6, 0.88, 1.0), 0.9],
	"sunken": [Color(0.16, 0.46, 0.48), Color(0.08, 0.26, 0.32), Color(0.95, 0.52, 0.48), Color(0.62, 1.0, 0.92), 0.9],
	"void": [Color(0.17, 0.13, 0.26), Color(0.09, 0.07, 0.15), Color(0.44, 0.3, 0.68), Color(0.72, 0.36, 1.0), 1.6],
	"ash": [Color(0.66, 0.45, 0.22), Color(0.27, 0.19, 0.17), Color(0.9, 0.68, 0.32), Color(1.0, 0.5, 0.14), 1.7],
	"grove": [Color(0.36, 0.27, 0.18), Color(0.22, 0.17, 0.12), Color(0.38, 0.6, 0.24), Color(0.68, 1.0, 0.34), 1.2],
	"ink": [Color(0.13, 0.13, 0.15), Color(0.07, 0.07, 0.085), Color(0.8, 0.76, 0.67), Color(0.78, 0.17, 0.13), 0.5],
	"origin": [Color(0.8, 0.82, 0.9), Color(0.2, 0.22, 0.42), Color(0.96, 0.78, 0.4), Color(1.0, 0.92, 0.66), 1.7],
}

static var _cache: Dictionary[String, ArrayMesh] = {}


static func piece(kit: String, part: String, rarity: int) -> String:
	return "%s%s_%s_%d" % [PREFIX, kit, part, clampi(rarity / 2, 0, 2)]


static func mesh(id: String) -> ArrayMesh:
	if not _cache.has(id):
		var bits := id.trim_prefix(PREFIX).split("_")
		var maker := SetProps.new(bits[0], int(bits[2]))
		maker.call("_" + bits[1])
		_cache[id] = maker.b.finish()
	return _cache[id]


static func color(kit: String) -> Color:
	return TONES[kit][3]


var b: RegionProps.Brush
var kit: String
var stage: int
var base: Color
var dark: Color
var trim: Color
var glow: Color


func _init(set_id: String, level: int) -> void:
	b = RegionProps.Brush.new(hash(set_id))
	kit = set_id
	stage = level
	var tone: Array = TONES[kit]
	base = Color(tone[0], 0.0)
	dark = Color(tone[1], 0.0)
	trim = Color(tone[2], 0.0)
	glow = Color(tone[3], tone[4] * (0.7 + 0.3 * level))


# --- 붓 ---

## 몸을 감싸는 판. rows는 [높이, 가로 반지름, 앞뒤 반지름]이고 각도 0이 앞이다.
func _shell(rows: Array, from: float, to: float, steps: int, low: Color, high: Color, edge := Color.TRANSPARENT) -> void:
	for j in rows.size() - 1:
		var c0 := low.lerp(high, float(j) / (rows.size() - 1))
		var c1 := low.lerp(high, float(j + 1) / (rows.size() - 1))
		for i in steps:
			var a := lerpf(from, to, float(i) / steps)
			var c := lerpf(from, to, float(i + 1) / steps)
			var p := _on(rows[j], a)
			var q := _on(rows[j], c)
			var r := _on(rows[j + 1], a)
			var s := _on(rows[j + 1], c)
			b.tri(p, q, s, c0, c0, c1)
			b.tri(p, s, r, c0, c1, c1)
	if edge.a >= 0.0 and edge != Color.TRANSPARENT:
		for row: Array in [rows[0], rows[-1]]:
			_rim(row, from, to, steps, 0.02, edge)


func _on(row: Array, angle: float) -> Vector3:
	return Vector3(sin(angle) * row[1], row[0], cos(angle) * row[2])


func _rim(row: Array, from: float, to: float, steps: int, thick: float, tint: Color) -> void:
	for i in steps:
		b.shaft(_on(row, lerpf(from, to, float(i) / steps)), _on(row, lerpf(from, to, float(i + 1) / steps)), thick, thick, 4, tint, tint)


## 관 모양 부위(팔, 종아리)를 두르는 고리.
func _band(y: float, radius: float, thick: float, tint: Color, center := Vector3.ZERO) -> void:
	for i in 8:
		var a := TAU * i / 8.0
		var c := TAU * (i + 1) / 8.0
		b.shaft(center + Vector3(sin(a) * radius, y, cos(a) * radius), center + Vector3(sin(c) * radius, y, cos(c) * radius), thick, thick, 4, tint, tint)


## 마름모꼴 보석.
func _gem(at: Vector3, size: float, tint: Color, up := Vector3.UP) -> void:
	b.shaft(at, at + up * size, size * 0.62, 0.0, 6, tint, tint)
	b.shaft(at, at - up * size, size * 0.62, 0.0, 6, tint, tint)


func _spike(at: Vector3, dir: Vector3, long: float, thick: float, low: Color, high: Color) -> void:
	b.shaft(at, at + dir.normalized() * long, thick, 0.0, 5, low, high)


## 한 겹짜리 잎이나 지느러미.
func _leaf(at: Vector3, dir: Vector3, across: Vector3, long: float, wide: float, low: Color, high: Color) -> void:
	var mid := at + dir.normalized() * long * 0.45
	var tip := at + dir.normalized() * long
	var side := across.normalized() * wide
	b.tri(at, mid + side, tip, low, high, high)
	b.tri(at, tip, mid - side, low, high, high)


# --- 가슴 ---

const TORSO := [[-0.3, 0.415, 0.395], [-0.15, 0.44, 0.425], [0.0, 0.425, 0.41], [0.1, 0.36, 0.36]]


func _chest() -> void:
	var wide := 1.1
	match kit:
		"mail":
			# 가죽 조끼 위로 사슬 고리가 줄지어 있다.
			for turn: float in [0.0, PI]:
				_shell(TORSO, turn - wide, turn + wide, 7, dark, dark.lightened(0.08))
				for row in 4:
					var y := -0.26 + row * 0.1
					_rim([y, 0.445 - row * 0.012, 0.425 - row * 0.012], turn - wide, turn + wide, 9, 0.022, base if row % 2 else trim)
			if stage > 0:
				_shell([[-0.12, 0.46, 0.44], [0.08, 0.41, 0.4]], -0.5, 0.5, 4, base, trim, trim)
		"plate":
			for turn: float in [0.0, PI]:
				_shell(TORSO, turn - wide, turn + wide, 7, dark, base, trim)
			# 가운데 능선이 솟은 흉갑.
			b.tri(Vector3(0, -0.29, 0.43), Vector3(0.2, 0.05, 0.38), Vector3(0, 0.08, 0.45), base, base, trim)
			b.tri(Vector3(0, -0.29, 0.43), Vector3(0, 0.08, 0.45), Vector3(-0.2, 0.05, 0.38), base, trim, base)
			_gem(Vector3(0, -0.06, 0.45), 0.055 + 0.015 * stage, glow)
		"crypt":
			for turn: float in [0.0, PI]:
				_shell(TORSO, turn - wide, turn + wide, 7, dark, base)
			# 갈비뼈가 가슴을 감싼다.
			for row in 4:
				var y := 0.05 - row * 0.09
				for side: float in [-1.0, 1.0]:
					b.limb([Vector3(side * 0.04, y - 0.02, 0.44), Vector3(side * 0.24, y + 0.02, 0.4 - row * 0.005), Vector3(side * 0.42, y - 0.03, 0.2)] as Array[Vector3], [0.03, 0.028, 0.012] as Array[float], 5, trim, trim.darkened(0.15))
			b.shaft(Vector3(0, -0.28, 0.44), Vector3(0, 0.08, 0.43), 0.028, 0.036, 5, trim, trim)
			_gem(Vector3(0, -0.02, 0.47), 0.06, glow)
			for i in 4:
				_spike(Vector3(0, 0.06 - i * 0.1, -0.41), Vector3(0, 0.4, -1), 0.1 + 0.04 * stage, 0.035, trim, trim)
		"frost":
			for turn: float in [0.0, PI]:
				_shell(TORSO, turn - wide, turn + wide, 5, dark, base, trim)
			for i in 5 + stage * 2:
				var a := (i - (4 + stage * 2) * 0.5) * 0.32
				b.crystal(_on([-0.05, 0.4, 0.39], a), Vector3(sin(a) * 0.5, -1.0 if i % 2 else 1.0, 0.55), 0.17 + 0.03 * stage, 0.05, base, glow)
			_gem(Vector3(0, -0.03, 0.46), 0.075, glow)
		"sunken":
			# 비늘이 겹겹이 내려앉는다.
			for turn: float in [0.0, PI]:
				_shell(TORSO, turn - wide, turn + wide, 7, dark, base)
				for row in 4:
					for i in 6 - row % 2:
						var a := turn + (i - (5 - row % 2) * 0.5) * 0.36
						var at := _on([0.08 - row * 0.09, 0.4 + row * 0.014, 0.4 + row * 0.01], a)
						_leaf(at, Vector3(sin(a) * 0.25, -1, cos(a) * 0.25), Vector3(cos(a), 0, -sin(a)), 0.14, 0.075, base, trim if (i + row) % 3 == 0 else base.lightened(0.25))
			b.ball(Vector3(0, 0.02, 0.44), Vector3.ONE * (0.055 + 0.01 * stage), glow, glow, 7, 5)
			for side: float in [-1.0, 1.0]:
				_leaf(Vector3(side * 0.05, 0.0, 0.43), Vector3(side, 0.55, 0.1), Vector3(0, 1, 0), 0.24, 0.07, trim, trim.lightened(0.2))
		"void":
			for turn: float in [0.0, PI]:
				_shell(TORSO, turn - wide, turn + wide, 5, dark, base)
			# 갈라진 틈으로 빛이 샌다.
			var crack: Array[Vector3] = [Vector3(-0.14, 0.09, 0.36), Vector3(-0.03, -0.01, 0.435), Vector3(-0.09, -0.12, 0.44), Vector3(0.05, -0.28, 0.41)]
			b.limb(crack, [0.02, 0.032, 0.026, 0.008] as Array[float], 4, glow, glow)
			b.limb([crack[1], Vector3(0.13, 0.03, 0.4), Vector3(0.24, -0.06, 0.35)] as Array[Vector3], [0.024, 0.02, 0.006] as Array[float], 4, glow, glow)
			for side: float in [-1.0, 1.0]:
				_spike(Vector3(side * 0.2, 0.07, 0.34), Vector3(side * 0.6, 0.9, 0.5), 0.2 + 0.05 * stage, 0.05, base, trim)
		"ash":
			for turn: float in [0.0, PI]:
				_shell(TORSO, turn - wide, turn + wide, 6, dark, base, trim)
			# 가슴 한가운데 화로가 탄다.
			for i in 8:
				var a := TAU * i / 8.0
				var c := TAU * (i + 1) / 8.0
				b.shaft(Vector3(sin(a) * 0.13, -0.09 + cos(a) * 0.13, 0.44), Vector3(sin(c) * 0.13, -0.09 + cos(c) * 0.13, 0.44), 0.026, 0.026, 4, trim, trim)
			b.ball(Vector3(0, -0.09, 0.42), Vector3(0.11, 0.11, 0.05), glow, glow, 8, 4)
			for i in 3:
				b.box(Vector3(0, -0.15 + i * 0.06, 0.475), Vector3(0.2, 0.014, 0.014), dark)
			for side: float in [-1.0, 1.0]:
				b.shaft(Vector3(side * 0.17, -0.05, -0.42), Vector3(side * 0.2, 0.24 + 0.05 * stage, -0.5), 0.055, 0.065, 6, dark, trim)
				b.shaft(Vector3(side * 0.2, 0.24 + 0.05 * stage, -0.5), Vector3(side * 0.2, 0.26 + 0.05 * stage, -0.505), 0.045, 0.045, 6, glow, glow)
		"grove":
			for turn: float in [0.0, PI]:
				for i in 7:
					var a := turn + (i - 3) * 0.31
					b.limb([_on([-0.31, 0.41, 0.39], a), _on([-0.12, 0.45, 0.43], a + 0.05), _on([0.11, 0.35, 0.35], a - 0.03)] as Array[Vector3], [0.05, 0.075, 0.04] as Array[float], 5, dark, base.lightened(0.08 * (i % 2)))
			b.limb([Vector3(-0.36, -0.25, 0.2), Vector3(-0.1, -0.12, 0.5), Vector3(0.14, 0.02, 0.48), Vector3(0.32, 0.1, 0.22)] as Array[Vector3], [0.03, 0.035, 0.03, 0.02] as Array[float], 5, trim.darkened(0.2), trim)
			for i in 4 + stage * 2:
				var t := i / float(3 + stage * 2)
				var at := Vector3(lerpf(-0.3, 0.3, t), lerpf(-0.22, 0.1, t), 0.5 - absf(t - 0.5) * 0.4)
				_leaf(at, Vector3(b.rng.randf_range(-0.6, 0.6), 0.6 if i % 2 else -0.7, 0.5), Vector3(1, 0.4, 0), 0.13, 0.05, trim, trim.lightened(0.25))
			b.ball(Vector3(0.02, -0.05, 0.5), Vector3.ONE * (0.045 + 0.012 * stage), glow, glow, 6, 4)
		"ink":
			# 겹쳐 여민 도포와 흰 동정, 붉은 낙관.
			for turn: float in [0.0, PI]:
				_shell(TORSO, turn - wide, turn + wide, 7, dark, base)
			for side: float in [-1.0, 1.0]:
				var front: float = 0.012 if side > 0 else 0.0
				# 오른섶이 위로 덮인다. 왼섶은 만나는 데서 속으로 들어간다.
				var reach: float = 1.0 if side > 0 else 0.3
				b.limb([Vector3(side * 0.2, 0.12, 0.33), Vector3(side * 0.08, 0.0, 0.44 + front), Vector3(-side * 0.1 * reach, -0.16 * reach, 0.45 + front), Vector3(-side * 0.2 * reach, -0.29 * reach, 0.41 + front)] as Array[Vector3], [0.03, 0.036, 0.034, 0.026] as Array[float], 5, trim, trim)
			b.box(Vector3(0.24, 0.0, 0.385), Vector3(0.11, 0.11, 0.05), glow)
			for i in stage + 1:
				b.limb([Vector3(-0.22 + i * 0.07, -0.1, 0.42), Vector3(-0.2 + i * 0.07, -0.42 - 0.06 * i, 0.47), Vector3(-0.24 + i * 0.08, -0.66 - 0.05 * i, 0.44)] as Array[Vector3], [0.012, 0.016, 0.0] as Array[float], 4, glow, glow)
		"origin":
			for turn: float in [0.0, PI]:
				_shell(TORSO, turn - wide, turn + wide, 7, dark, base, trim)
				_shell([[-0.31, 0.425, 0.405], [-0.16, 0.45, 0.435]], turn - wide, turn + wide, 7, dark, dark.lightened(0.1))
			# 가슴에 박힌 별.
			for i in 8:
				var a := TAU * i / 8.0
				_spike(Vector3(0, -0.05, 0.45), Vector3(sin(a), cos(a), 0.08), 0.18 if i % 2 == 0 else 0.1, 0.03, glow, glow)
			b.ball(Vector3(0, -0.05, 0.455), Vector3.ONE * 0.045, glow, glow, 7, 5)


# --- 허리 ---

func _hips() -> void:
	_rim([0.15, 0.43, 0.41], 0.0, TAU, 14, 0.03, dark)
	match kit:
		"mail":
			for i in 10:
				var a := TAU * (i + 0.5) / 10.0
				_plate(a, 0.17, 0.22, 0.05, dark, base)
			_gem(Vector3(0, 0.15, 0.45), 0.05, trim)
		"plate":
			for a: float in [-0.75, 0.75, 1.7, -1.7, 2.6, -2.6]:
				_plate(a, 0.25, 0.23, 0.08, base, dark, trim)
			_gem(Vector3(0, 0.15, 0.46), 0.06, trim)
		"crypt":
			for i in 9:
				var a := TAU * (i + 0.5) / 9.0
				_plate(a, 0.18, 0.24 + b.rng.randf_range(-0.05, 0.05), 0.07, base, dark)
				b.shaft(_on([0.13, 0.46, 0.44], a), _on([-0.0, 0.5, 0.48], a), 0.022, 0.03, 5, trim, trim)
			_skull(Vector3(0, 0.15, 0.45), 0.9)
		"frost":
			for i in 11:
				var a := TAU * (i + 0.5) / 11.0
				b.crystal(_on([0.16, 0.43, 0.41], a), Vector3(sin(a) * 0.35, -1, cos(a) * 0.35), 0.24 + 0.08 * (i % 2) + 0.03 * stage, 0.065, base, glow if i % 2 else trim)
			_gem(Vector3(0, 0.15, 0.46), 0.06, glow)
		"sunken":
			for i in 12:
				var a := TAU * (i + 0.5) / 12.0
				_leaf(_on([0.16, 0.43, 0.41], a), Vector3(sin(a) * 0.4, -1, cos(a) * 0.4), Vector3(cos(a), 0, -sin(a)), 0.3 if i % 2 else 0.22, 0.09, base, trim if i % 2 else base.lightened(0.3))
			b.ball(Vector3(0, 0.15, 0.45), Vector3.ONE * 0.05, glow, glow, 7, 5)
		"void":
			for i in 7:
				var a := TAU * (i + 0.5) / 7.0
				_plate(a, 0.17, 0.34, 0.12, base, dark)
				_spike(_on([0.02, 0.5, 0.48], a), Vector3(sin(a) * 0.4, -1, cos(a) * 0.4), 0.2, 0.022, glow, glow)
			_gem(Vector3(0, 0.15, 0.46), 0.06, glow)
		"ash":
			for a: float in [-0.72, 0.72, 1.6, -1.6, 2.5, -2.5]:
				_plate(a, 0.24, 0.24, 0.09, base, dark, trim)
				b.box(_on([0.02, 0.51, 0.49], a), Vector3(0.05, 0.05, 0.05), glow, Basis(Vector3.UP, a))
			for i in 8:
				var a := TAU * i / 8.0
				b.box(Vector3(sin(a) * 0.08, 0.15 + cos(a) * 0.08, 0.45), Vector3(0.035, 0.035, 0.04), trim, Basis(Vector3.BACK, -a))
			b.ball(Vector3(0, 0.15, 0.45), Vector3(0.05, 0.05, 0.03), glow, glow, 7, 4)
		"grove":
			for i in 14:
				var a := TAU * i / 14.0
				_leaf(_on([0.17, 0.42, 0.4], a), Vector3(sin(a) * 0.5, -1, cos(a) * 0.5), Vector3(cos(a), 0, -sin(a)), 0.34 if i % 2 else 0.25, 0.075, trim.darkened(0.25), trim if i % 2 else trim.lightened(0.2))
			b.ball(Vector3(0.12, 0.17, 0.43), Vector3(0.07, 0.045, 0.07), glow, glow, 7, 4)
			b.ball(Vector3(0.02, 0.15, 0.45), Vector3(0.045, 0.03, 0.045), glow, glow, 6, 4)
		"ink":
			# 길게 갈라진 도포 자락
			for a: float in [-0.45, 0.45, 1.25, -1.25, 2.05, -2.05, 2.8, -2.8]:
				_plate(a, 0.24, 0.42 + 0.04 * stage, 0.12, base, dark, trim if stage > 0 else Color.TRANSPARENT)
			_rim([0.17, 0.45, 0.43], 0.0, TAU, 14, 0.035, glow)
		"origin":
			for a: float in [-0.65, 0.65, 1.55, -1.55, 2.5, -2.5]:
				_plate(a, 0.22, 0.32, 0.1, base, dark, trim)
			_gem(Vector3(0, 0.15, 0.47), 0.07, glow)
			if stage > 0:
				# 허리를 도는 궤도.
				b.float_amount = 0.02
				for i in 20:
					var p := Vector3(sin(TAU * i / 20.0) * 0.74, 0.12 + sin(TAU * i / 20.0) * 0.09, cos(TAU * i / 20.0) * 0.74)
					var q := Vector3(sin(TAU * (i + 1) / 20.0) * 0.74, 0.12 + sin(TAU * (i + 1) / 20.0) * 0.09, cos(TAU * (i + 1) / 20.0) * 0.74)
					b.shaft(p, q, 0.013, 0.013, 4, glow, glow)
				for i in 1 + stage:
					var a := TAU * i / (1.0 + stage) + 0.7
					b.ball(Vector3(sin(a) * 0.74, 0.12 + sin(a) * 0.09, cos(a) * 0.74), Vector3.ONE * 0.05, glow, glow, 6, 4)


## 허리에서 바깥으로 벌어지며 내려가는 판 하나.
func _plate(angle: float, half: float, long: float, flare: float, high: Color, low: Color, edge := Color.TRANSPARENT) -> void:
	var foot := [0.15 - long * 0.7, 0.44 + flare * 0.85, 0.42 + flare * 0.85]
	_shell([foot, [0.16, 0.43, 0.41]], angle - half, angle + half, 2, low.lerp(high, 0.3), high)
	var tip := _on([0.15 - long * 1.15, 0.44 + flare, 0.42 + flare], angle)
	b.tri(_on(foot, angle - half), _on(foot, angle), tip, low.lerp(high, 0.3), low.lerp(high, 0.3), low)
	b.tri(_on(foot, angle), _on(foot, angle + half), tip, low.lerp(high, 0.3), low.lerp(high, 0.3), low)
	if edge != Color.TRANSPARENT:
		b.shaft(_on(foot, angle - half), tip, 0.018, 0.018, 4, edge, edge)
		b.shaft(_on(foot, angle + half), tip, 0.018, 0.018, 4, edge, edge)


func _skull(at: Vector3, size: float, out := 1.0) -> void:
	b.ball(at + Vector3(0, 0.02, 0) * size, Vector3(0.075, 0.07, 0.06) * size, trim, trim.lightened(0.08), 8, 5)
	b.box(at + Vector3(0, -0.05, out * 0.02) * size, Vector3(0.08, 0.05, 0.06) * size, trim.darkened(0.12))
	for side: float in [-1.0, 1.0]:
		b.box(at + Vector3(side * 0.03, 0.015, out * 0.055) * size, Vector3(0.032, 0.034, 0.02) * size, glow)


# --- 어깨: 위가 +Y ---

func _shoulder() -> void:
	match kit:
		"mail":
			b.mound(0.24, 0.17, 8, dark, base, Vector3(0, -0.02, 0))
			_band(0.0, 0.24, 0.026, trim)
			_band(0.07, 0.19, 0.022, base)
		"plate":
			for i in 3:
				b.mound(0.31 - i * 0.055, 0.17, 8, dark if i == 0 else base.darkened(0.08), base.lightened(0.06 * i), Vector3(0, -0.05 + i * 0.08, 0))
				_band(-0.03 + i * 0.08, 0.3 - i * 0.055, 0.02, trim)
			if stage > 0:
				b.crystal(Vector3(0, 0.24, 0), Vector3.UP, 0.14 + 0.06 * stage, 0.05, trim, glow)
		"crypt":
			b.mound(0.28, 0.2, 8, dark, base, Vector3(0, -0.02, 0))
			b.ball(Vector3(0, 0.2, 0.03), Vector3(0.13, 0.12, 0.13), trim, trim.lightened(0.06), 8, 5)
			b.box(Vector3(0, 0.1, 0.13), Vector3(0.13, 0.07, 0.08), trim.darkened(0.12))
			for side: float in [-1.0, 1.0]:
				b.box(Vector3(side * 0.05, 0.19, 0.145), Vector3(0.05, 0.05, 0.03), glow)
				if stage > 0:
					b.limb([Vector3(side * 0.1, 0.25, 0), Vector3(side * 0.24, 0.35, -0.02), Vector3(side * 0.22, 0.5 + 0.06 * stage, 0.02)] as Array[Vector3], [0.045, 0.035, 0.0] as Array[float], 5, trim.darkened(0.2), trim)
		"frost":
			b.mound(0.27, 0.2, 7, dark, base, Vector3(0, -0.01, 0))
			b.crystal(Vector3(0, 0.08, 0), Vector3(0.15, 1, -0.1), 0.42 + 0.08 * stage, 0.1, base, glow)
			for i in 4 + stage:
				var a := TAU * i / (4.0 + stage)
				b.crystal(Vector3(sin(a) * 0.14, 0.05, cos(a) * 0.14), Vector3(sin(a) * 0.9, 0.9, cos(a) * 0.9), 0.24, 0.06, base, trim if i % 2 else glow)
		"sunken":
			# 부채조개 껍데기.
			b.mound(0.25, 0.14, 8, dark, base, Vector3(0, -0.02, 0))
			for i in 7:
				var a := lerpf(-1.25, 1.25, i / 6.0)
				var tip := Vector3(sin(a) * 0.36, 0.1 + cos(a) * (0.32 + 0.04 * stage), -0.05)
				var next := Vector3(sin(a + 0.4) * 0.36, 0.1 + cos(a + 0.4) * (0.32 + 0.04 * stage), -0.05)
				b.shaft(Vector3(0, 0.02, 0.1), tip, 0.025, 0.05, 5, trim.darkened(0.15), trim.lightened(0.15))
				if i < 6:
					b.tri(Vector3(0, 0.02, 0.1), tip, next, trim.darkened(0.2), trim, trim)
			b.ball(Vector3(0, 0.1, 0.16), Vector3.ONE * 0.06, glow, glow, 7, 5)
		"void":
			b.mound(0.26, 0.18, 6, dark, base, Vector3(0, -0.01, 0))
			for i in 3:
				var lean := Vector3(-0.35 + i * 0.35, 1, -0.25)
				_spike(Vector3(-0.1 + i * 0.1, 0.08, -0.02), lean, 0.46 - absf(i - 1) * 0.12, 0.07, base, trim)
			b.float_amount = 0.05
			for i in 2 + stage:
				var a := TAU * i / (2.0 + stage)
				var at := Vector3(sin(a) * 0.26, 0.38 + 0.06 * (i % 2), cos(a) * 0.26)
				_gem(at, 0.07, glow)
		"ash":
			b.mound(0.29, 0.22, 7, dark, base, Vector3(0, -0.02, 0))
			_band(0.0, 0.29, 0.03, trim)
			for i in 3:
				var x := -0.13 + i * 0.13
				var top := 0.36 + 0.05 * stage - absf(i - 1) * 0.08
				b.shaft(Vector3(x, 0.1, -0.02), Vector3(x * 1.3, top, -0.05), 0.045, 0.052, 6, dark, trim)
				b.shaft(Vector3(x * 1.3, top, -0.05), Vector3(x * 1.35, top + 0.09 + 0.04 * stage, -0.055), 0.036, 0.0, 5, glow, glow)
		"grove":
			b.mound(0.28, 0.2, 7, dark, base, Vector3(0, -0.02, 0))
			# 버섯과 새순이 자란다.
			for i in 3:
				var a := TAU * i / 3.0 + 0.4
				var foot := Vector3(sin(a) * 0.12, 0.1, cos(a) * 0.12)
				var head := foot + Vector3(sin(a) * 0.08, 0.16 + 0.05 * i, cos(a) * 0.08)
				b.shaft(foot, head, 0.03, 0.022, 5, base.lightened(0.4), base.lightened(0.5))
				b.mound(0.09 + 0.015 * i, 0.075, 7, Color(glow, glow.a * 0.35), glow, head)
			for i in 6 + stage * 2:
				var a := TAU * i / (6.0 + stage * 2)
				_leaf(Vector3(sin(a) * 0.2, 0.02, cos(a) * 0.2), Vector3(sin(a), 0.25, cos(a)), Vector3(cos(a), 0, -sin(a)), 0.2, 0.06, trim.darkened(0.2), trim.lightened(0.1))
		"ink":
			for row in 2 + stage / 2:
				for i in 7:
					var a := (i - 3) * 0.44
					var out := Vector3(sin(a), 0, cos(a) * 0.9)
					_leaf(out * (0.1 + row * 0.05) + Vector3(0, 0.02 + row * 0.08, 0), out + Vector3(0, 0.75, 0), Vector3(cos(a), 0, -sin(a)), 0.25, 0.07, dark, base.lerp(trim, 0.12 + 0.12 * row))
			_band(-0.04, 0.2, 0.024, glow)
		"origin":
			for i in 2:
				b.mound(0.3 - i * 0.07, 0.17, 6, dark if i == 0 else base.darkened(0.1), base, Vector3(0, -0.03 + i * 0.09, 0))
				_band(-0.02 + i * 0.09, 0.29 - i * 0.07, 0.02, trim)
			b.float_amount = 0.03
			var long := 0.3 + 0.06 * stage
			for i in 4:
				var dir := Vector3.UP.rotated(Vector3.BACK, TAU * i / 4.0)
				_spike(Vector3(0, 0.42, 0), dir, long * (0.7 if i == 0 else 0.4), 0.035, glow, glow)


# --- 팔: +Y가 손, +Z가 손등 ---

func _arm() -> void:
	b.shaft(Vector3(0, 0.0, 0), Vector3(0, 0.25, 0), 0.195, 0.165, 8, dark, base)
	match kit:
		"mail":
			for i in 3:
				_band(0.04 + i * 0.085, 0.193 - i * 0.01, 0.02, trim if i != 1 else base)
		"plate":
			_band(0.02, 0.2, 0.03, trim)
			b.shaft(Vector3(0, 0.02, 0.05), Vector3(0, -0.12, 0.13), 0.13, 0.0, 5, base, trim)
			b.box(Vector3(0, 0.13, 0.17), Vector3(0.13, 0.18, 0.04), base)
			_gem(Vector3(0, 0.13, 0.2), 0.045, glow)
		"crypt":
			_band(0.24, 0.17, 0.024, trim)
			for i in 3:
				_spike(Vector3((i - 1) * 0.08, 0.06 + 0.05 * (i % 2), 0.16), Vector3((i - 1) * 0.3, -0.6, 1), 0.16 + 0.04 * stage, 0.035, trim.darkened(0.15), trim)
			b.box(Vector3(0, 0.19, 0.16), Vector3(0.06, 0.05, 0.03), glow)
		"frost":
			_band(0.02, 0.2, 0.025, trim)
			for i in 3 + stage:
				b.crystal(Vector3((i - (2 + stage) * 0.5) * 0.075, 0.16, 0.13), Vector3((i - (2 + stage) * 0.5) * 0.2, -1, 0.5), 0.25 + 0.03 * stage, 0.045, base, glow)
		"sunken":
			_band(0.24, 0.17, 0.024, trim)
			for i in 3:
				_leaf(Vector3(0, 0.22 - i * 0.08, 0.15), Vector3(0, -0.6, 1), Vector3(0, 1, 0.4), 0.26 + 0.04 * stage - i * 0.04, 0.05, base.lightened(0.15), trim)
			b.ball(Vector3(0, 0.2, 0.18), Vector3.ONE * 0.035, glow, glow, 6, 4)
		"void":
			for i in 3:
				b.limb([Vector3(sin(i * 2.1) * 0.2, 0.0, cos(i * 2.1) * 0.2), Vector3(sin(i * 2.1 + 0.5) * 0.19, 0.12, cos(i * 2.1 + 0.5) * 0.19), Vector3(sin(i * 2.1 + 0.2) * 0.17, 0.25, cos(i * 2.1 + 0.2) * 0.17)] as Array[Vector3], [0.012, 0.022, 0.008] as Array[float], 4, glow, glow)
			_spike(Vector3(0, 0.08, 0.15), Vector3(0, -1, 0.7), 0.24 + 0.05 * stage, 0.06, base, trim)
		"ash":
			_band(0.02, 0.2, 0.03, trim)
			_band(0.24, 0.17, 0.025, trim)
			for i in 3:
				b.box(Vector3((i - 1) * 0.07, 0.13, 0.17 - absf(i - 1) * 0.02), Vector3(0.035, 0.15, 0.04), glow)
			if stage > 0:
				for side: float in [-1.0, 1.0]:
					b.shaft(Vector3(side * 0.17, 0.12, 0.05), Vector3(side * 0.24, -0.04, 0.12), 0.035, 0.04, 5, dark, trim)
		"grove":
			for i in 4:
				var a := i * TAU / 4.0
				b.limb([Vector3(sin(a) * 0.18, -0.02, cos(a) * 0.18), Vector3(sin(a + 0.7) * 0.2, 0.12, cos(a + 0.7) * 0.2), Vector3(sin(a + 1.3) * 0.17, 0.27, cos(a + 1.3) * 0.17)] as Array[Vector3], [0.03, 0.035, 0.015] as Array[float], 5, base, trim.darkened(0.15))
				_spike(Vector3(sin(a + 0.7) * 0.2, 0.12, cos(a + 0.7) * 0.2), Vector3(sin(a + 0.7), -0.4, cos(a + 0.7)), 0.12 + 0.03 * stage, 0.025, trim, glow)
		"ink":
			for i in 4 + stage:
				_band(-0.02 + i * 0.055, 0.19 - i * 0.008, 0.02, trim if i % 2 else base)
			_leaf(Vector3(0, 0.2, 0.15), Vector3(0.2, -1, 0.9), Vector3.RIGHT, 0.2 + 0.05 * stage, 0.045, glow, glow)
		"origin":
			_band(0.02, 0.2, 0.025, trim)
			_band(0.24, 0.17, 0.02, trim)
			for i in 5:
				_spike(Vector3(0, 0.13, 0.17), Vector3(sin(TAU * i / 5.0), cos(TAU * i / 5.0), 0.15), 0.1, 0.025, glow, glow)
			if stage > 0:
				_leaf(Vector3(0, 0.05, 0.16), Vector3(0, -1, 0.6), Vector3.RIGHT, 0.3, 0.05, base, trim)


# --- 종아리: +Y가 발, -Z가 앞 ---

func _leg() -> void:
	b.shaft(Vector3(0, 0.0, 0.0), Vector3(0, 0.17, 0.0), 0.15, 0.155, 8, base, dark)
	# 발등을 덮는 신.
	b.ball(Vector3(0, 0.205, -0.07), Vector3(0.138, 0.095, 0.205), base.darkened(0.12), dark, 8, 5)
	match kit:
		"mail":
			_band(0.02, 0.153, 0.024, dark.lightened(0.2))
			_band(0.1, 0.156, 0.018, trim)
		"plate":
			_band(0.0, 0.152, 0.024, trim)
			_gem(Vector3(0, -0.02, -0.15), 0.05, trim)
			for i in 3:
				_rim([0.16 - i * 0.0, 0.13 - i * 0.02, 0.17 + i * 0.05], PI - 0.9, PI + 0.9, 4, 0.016, trim)
		"crypt":
			_spike(Vector3(0, 0.05, -0.13), Vector3(0, -0.8, -0.7), 0.16 + 0.04 * stage, 0.045, trim.darkened(0.15), trim)
			for i in 3:
				_spike(Vector3((i - 1) * 0.07, 0.21, -0.22), Vector3((i - 1) * 0.3, 0.25, -1), 0.1, 0.025, trim, trim)
		"frost":
			_band(0.0, 0.152, 0.026, trim)
			for i in 3 + stage:
				var x := (i - (2 + stage) * 0.5) * 0.07
				b.crystal(Vector3(x, 0.12, -0.12), Vector3(x * 2.0, -1, -0.45), 0.2, 0.04, base, glow)
			b.crystal(Vector3(0, 0.2, -0.2), Vector3(0, 0.1, -1), 0.14, 0.05, base, glow)
		"sunken":
			for side: float in [-1.0, 1.0]:
				for i in 2:
					_leaf(Vector3(side * 0.13, 0.1 + i * 0.06, 0.02), Vector3(side, -0.8 + i * 0.5, 0.7), Vector3(0, 1, 0), 0.2 + 0.03 * stage, 0.05, base.lightened(0.15), trim)
			_band(0.0, 0.152, 0.024, trim)
			b.ball(Vector3(0, 0.03, -0.16), Vector3.ONE * 0.035, glow, glow, 6, 4)
		"void":
			_spike(Vector3(0, 0.1, -0.13), Vector3(0, -1, -0.4), 0.24, 0.05, base, trim)
			for side: float in [-1.0, 1.0]:
				b.limb([Vector3(side * 0.1, 0.0, -0.11), Vector3(side * 0.14, 0.1, -0.05), Vector3(side * 0.1, 0.2, -0.2)] as Array[Vector3], [0.01, 0.02, 0.008] as Array[float], 4, glow, glow)
		"ash":
			_band(0.0, 0.153, 0.028, trim)
			_band(0.15, 0.158, 0.024, trim)
			b.box(Vector3(0, 0.08, -0.15), Vector3(0.09, 0.08, 0.03), glow)
			for side: float in [-1.0, 1.0]:
				b.shaft(Vector3(side * 0.09, 0.14, 0.12), Vector3(side * 0.1, 0.0, 0.2 + 0.02 * stage), 0.032, 0.038, 5, dark, trim)
		"grove":
			for i in 5 + stage:
				var a := PI + (i - (4 + stage) * 0.5) * 0.55
				_leaf(Vector3(sin(a) * 0.15, 0.04, cos(a) * 0.15), Vector3(sin(a) * 0.6, -1, cos(a) * 0.6), Vector3(cos(a), 0, -sin(a)), 0.17, 0.05, trim.darkened(0.25), trim)
			b.limb([Vector3(-0.14, 0.02, 0), Vector3(0, 0.08, -0.17), Vector3(0.15, 0.13, 0)] as Array[Vector3], [0.02, 0.028, 0.02] as Array[float], 5, base, base.lightened(0.1))
			b.ball(Vector3(0.05, 0.13, -0.17), Vector3.ONE * 0.03, glow, glow, 6, 4)
		"ink":
			for i in 3 + stage:
				_band(-0.1 + i * 0.05, 0.158, 0.014, trim if i % 2 else dark)
			_gem(Vector3(0, 0.0, -0.165), 0.035, glow)
		"origin":
			_band(0.0, 0.153, 0.022, trim)
			_gem(Vector3(0, 0.05, -0.16), 0.06, glow)
			for side: float in [-1.0, 1.0]:
				for i in 1 + stage:
					_leaf(Vector3(side * 0.13, 0.12 - i * 0.03, 0.05), Vector3(side * 0.7, -0.7 - i * 0.4, 0.8), Vector3(0, 1, 0.3), 0.24 - i * 0.03, 0.04, trim, glow)


# --- 투구: 머리 위에 얹히는 관. 기본 장비와 묘지 세트만 여기서 만든다 ---

func _head() -> void:
	match kit:
		"mail":
			_shell([[-0.06, 0.49, 0.49], [0.06, 0.47, 0.47]], 0.0, TAU, 14, dark, base, trim)
			_leaf(Vector3(0, 0.02, 0.48), Vector3(0, 1, 0.1), Vector3.RIGHT, 0.24, 0.07, base, trim)
		"plate":
			_shell([[-0.06, 0.49, 0.49], [0.07, 0.47, 0.47]], 0.0, TAU, 14, base, trim, trim)
			for side: float in [-1.0, 1.0]:
				for i in 2 + stage:
					_leaf(Vector3(side * 0.47, 0.02, 0.05 - i * 0.1), Vector3(side * 0.35, 1, -0.5 - i * 0.2), Vector3(0, 0.4, 1), 0.42 - i * 0.07, 0.07, base, trim)
			_gem(Vector3(0, 0.03, 0.5), 0.08, glow)
		"crypt":
			_shell([[-0.06, 0.49, 0.49], [0.05, 0.48, 0.48]], 0.0, TAU, 14, dark, base, trim)
			for i in 9:
				var a := TAU * i / 9.0
				b.limb([_on([0.03, 0.48, 0.48], a), _on([0.2, 0.55, 0.55], a), _on([0.34 + (0.12 if i % 3 == 0 else 0.0) + 0.04 * stage, 0.5, 0.5], a)] as Array[Vector3], [0.05, 0.035, 0.0] as Array[float], 5, trim.darkened(0.2), trim)
			_skull(Vector3(0, 0.05, 0.5), 1.4)


# --- 무기를 도는 조각: 강화할수록 는다 ---

func _orbit() -> void:
	b.float_amount = 0.03
	for i in 2 + stage:
		var at := _on([0, 0.2, 0.2], TAU * i / (2.0 + stage))
		_gem(at + Vector3.UP * (0.12 * (i % 2)), 0.05, glow)
	for i in 12:
		if stage > 0 and i % 3 < 2:
			b.shaft(_on([0.04, 0.2, 0.2], TAU * i / 12.0), _on([0.04, 0.2, 0.2], TAU * (i + 1) / 12.0), 0.008, 0.008, 4, glow, glow)


# --- 발밑 문양 ---

func _sigil() -> void:
	# 붉은 바닥은 위험하다는 뜻이다. 붉은 세트의 문양은 테두리 색으로 그린다.
	var tone := Color(trim, 0.8) if kit == "ink" or (kit in ["crypt", "ash", "sunken"] and glow.r > 0.9) else glow
	var line := Color(tone, tone.a * 0.55)
	var points := 3 + TONES.keys().find(kit)
	for i in 24:
		if i % 4 == 3:
			continue
		b.shaft(_on([0, 0.98, 0.98], TAU * i / 24.0), _on([0, 0.98, 0.98], TAU * (i + 1) / 24.0), 0.012, 0.012, 4, line, line)
	for i in points:
		var a := TAU * i / points
		b.shaft(_on([0, 0.86, 0.86], a), _on([0, 0.86, 0.86], a + TAU * 2.0 / points if points > 4 else a + TAU / points), 0.007, 0.007, 4, line, line)
		var out := _on([0, 1.0, 1.0], a)
		_leaf(out, out, out.cross(Vector3.UP), 0.2, 0.05, tone, line)
