class_name WorldProps
## 열린 세계의 나무, 집, 길가의 물건.

const BARK := Color(0.4, 0.32, 0.26)
const LEAF := Color(0.3, 0.42, 0.24)
const PINE := Color(0.18, 0.31, 0.26)
const SNOW := Color(0.88, 0.92, 0.97)
const STONE := Color(0.54, 0.55, 0.57)
const PLASTER := Color(0.76, 0.69, 0.57)
const TIMBER := Color(0.44, 0.33, 0.25)
const WARM := Color(1.0, 0.72, 0.36)
const BLUE := Color(0.45, 0.72, 1.0)
const CLAY := Color(0.62, 0.3, 0.2)
const SLATE := Color(0.27, 0.32, 0.42)
const STRAW := Color(0.68, 0.56, 0.32)


static func _g(color: Color, glow := 0.0) -> Color:
	return Color(color.r, color.g, color.b, glow)


static func draw(b: RegionProps.Brush, piece: String) -> bool:
	match piece:
		# --- 나무와 풀 ---
		"oak", "oak_gold", "oak_big":
			var big := 1.35 if piece == "oak_big" else 1.0
			var leaf := Color(0.62, 0.42, 0.18) if piece == "oak_gold" else LEAF
			b.limb([Vector3.ZERO, Vector3(0.08, 0.9, 0.04) * big, Vector3(-0.05, 1.9, 0) * big, Vector3(0.1, 2.9, 0) * big] as Array[Vector3], [0.36 * big, 0.24 * big, 0.2 * big, 0.12] as Array[float], 6, _g(BARK.darkened(0.2)), _g(BARK))
			for i in 4:
				var turn := TAU * i / 4.0 + 0.4
				var out := Vector3(sin(turn), 0, cos(turn))
				b.shaft(out * 0.2, out * 0.62 * big + Vector3.DOWN * 0.1, 0.16 * big, 0.03, 4, _g(BARK.darkened(0.25)), _g(BARK.darkened(0.3)))
				b.shaft(Vector3(0, 1.8 * big, 0), out * 0.9 * big + Vector3(0, 2.6 * big, 0), 0.1, 0.05, 4, _g(BARK), _g(BARK))
			for i in 9:
				var turn := TAU * i / 8.0 + b.rng.randf() * 0.4
				var out := Vector3(sin(turn), 0, cos(turn)) * (0.0 if i == 8 else b.rng.randf_range(0.7, 1.15)) * big
				var tone := leaf.lightened(b.rng.randf_range(-0.02, 0.12)).darkened(b.rng.randf_range(0.0, 0.14))
				b.ball(out + Vector3(0, (3.8 if i == 8 else b.rng.randf_range(2.7, 3.3)) * big, 0), Vector3(1.0, 0.76, 1.0) * b.rng.randf_range(0.72, 1.0) * big, _g(tone.darkened(0.38)), _g(tone.lightened(0.1)), 8, 5, Basis(Vector3.UP, turn))
		"pine", "pine_snow", "pine_tall":
			var tall := 1.45 if piece == "pine_tall" else 1.0
			b.shaft(Vector3.ZERO, Vector3(0, 1.4 * tall, 0), 0.24, 0.16, 6, _g(BARK.darkened(0.25)), _g(BARK.darkened(0.1)))
			for i in 5:
				var low := (0.8 + i * 0.72) * tall
				var wide := 1.5 - i * 0.26
				var tone := PINE.lightened(i * 0.03)
				b.shaft(Vector3(0, low, 0), Vector3(b.rng.randf_range(-0.05, 0.05), low + 1.15 * tall, 0), wide, 0.1, 9, _g(tone.darkened(0.35)), _g(tone), 0.3)
				if piece == "pine_snow":
					b.shaft(Vector3(0, low + 0.3 * tall, 0), Vector3(0, low + 1.2 * tall, 0), wide * 0.82, 0.08, 9, _g(SNOW.darkened(0.12)), _g(SNOW, 0.03), 0.3)
		"wind_pine":
			# 바닷바람에 한쪽으로 누운 해송.
			b.limb([Vector3.ZERO, Vector3(0.25, 1.0, 0), Vector3(0.75, 1.9, 0.1), Vector3(1.4, 2.6, 0.1)] as Array[Vector3], [0.28, 0.2, 0.16, 0.08] as Array[float], 6, _g(BARK.darkened(0.1)), _g(BARK.lightened(0.05)))
			for spot: Array in [[Vector3(1.4, 2.8, 0.1), 1.2], [Vector3(0.7, 2.5, -0.6), 0.85], [Vector3(2.0, 2.45, 0.4), 0.8], [Vector3(0.5, 2.1, 0.7), 0.7]]:
				b.ball(spot[0], Vector3(1.0, 0.36, 0.86) * spot[1], _g(PINE.darkened(0.25)), _g(PINE.lerp(LEAF, 0.4).lightened(0.05)), 9, 4)
		"dead_tree", "void_tree", "char_tree":
			var wood: Color = {"dead_tree": Color(0.35, 0.33, 0.32), "void_tree": Color(0.2, 0.16, 0.28), "char_tree": Color(0.17, 0.14, 0.14)}[piece]
			var tip: Color = {"dead_tree": _g(wood.lightened(0.12)), "void_tree": Color(0.68, 0.4, 1.0, 1.4), "char_tree": Color(1.0, 0.45, 0.14, 0.9)}[piece]
			b.limb([Vector3.ZERO, Vector3(0.12, 0.9, 0.05), Vector3(-0.1, 1.8, 0.1), Vector3(0.2, 2.7, 0)] as Array[Vector3], [0.32, 0.22, 0.17, 0.08] as Array[float], 6, _g(wood.darkened(0.2)), _g(wood))
			for i in 7:
				var turn := TAU * i / 7.0 + b.rng.randf() * 0.5
				var low := b.rng.randf_range(1.2, 2.5)
				var out := Vector3(sin(turn), 0, cos(turn))
				var elbow := Vector3(0, low, 0) + out * 0.55 + Vector3.UP * 0.35
				var end := elbow + out * b.rng.randf_range(0.3, 0.8) + Vector3.UP * b.rng.randf_range(0.1, 0.6)
				b.shaft(Vector3(0, low, 0), elbow, 0.09, 0.055, 4, _g(wood), _g(wood))
				b.shaft(elbow, end, 0.055, 0.0, 4, _g(wood), tip)
				b.shaft(elbow, elbow + out.cross(Vector3.UP) * 0.45 + Vector3.UP * 0.3, 0.04, 0.0, 3, _g(wood), tip)
		"bamboo":
			for i in 7:
				var at := Vector3(b.rng.randf_range(-0.8, 0.8), 0, b.rng.randf_range(-0.8, 0.8))
				var lean := Vector3(b.rng.randf_range(-0.3, 0.3), 0, b.rng.randf_range(-0.3, 0.3))
				var tall := b.rng.randf_range(3.2, 5.0)
				var tone := Color(0.26, 0.3, 0.27).lightened(b.rng.randf() * 0.12)
				for k in 5:
					var p0 := at + lean * k / 5.0 + Vector3.UP * tall * k / 5.0
					var p1 := at + lean * (k + 1) / 5.0 + Vector3.UP * tall * (k + 1) / 5.0
					b.shaft(p0, p1, 0.075, 0.06, 5, _g(tone.darkened(0.25)), _g(tone))
					if k > 1:
						for side in 3:
							var turn := b.rng.randf() * TAU
							b.blade(p1, 0.12, 0.07, Vector3(sin(turn), -0.35, cos(turn)) * 0.8, _g(tone.darkened(0.3)), _g(tone.lightened(0.05)), 0.12)
		"bush", "bush_snow", "bush_dry":
			var tone: Color = {"bush": LEAF.darkened(0.08), "bush_snow": SNOW.darkened(0.08), "bush_dry": Color(0.44, 0.36, 0.22)}[piece]
			for i in 5:
				var at := Vector3(b.rng.randf_range(-0.45, 0.45), 0.24, b.rng.randf_range(-0.45, 0.45))
				b.ball(at, Vector3(0.44, 0.38, 0.44) * b.rng.randf_range(0.7, 1.15), _g(tone.darkened(0.4)), _g(tone.lightened(b.rng.randf() * 0.1)), 7, 4)
		"boulder", "boulder_snow", "boulder_dark", "boulder_warm":
			var tone: Color = {"boulder": STONE, "boulder_snow": STONE.lightened(0.06), "boulder_dark": Color(0.25, 0.23, 0.3), "boulder_warm": Color(0.48, 0.38, 0.32)}[piece]
			for i in 3:
				var at := Vector3(b.rng.randf_range(-0.6, 0.6), 0.2, b.rng.randf_range(-0.6, 0.6)) * (0.0 if i == 0 else 1.6)
				var k := 1.0 if i == 0 else b.rng.randf_range(0.35, 0.6)
				b.ball(at + Vector3.UP * 0.3 * k, Vector3(1.15, 0.95, 0.95) * k, _g(tone.darkened(0.35)), _g(tone.lightened(0.06)), 7, 4, Basis.from_euler(Vector3(0.2, b.rng.randf() * TAU, 0.25)))
				if piece == "boulder_snow":
					b.ball(at + Vector3.UP * 0.82 * k, Vector3(0.86, 0.42, 0.72) * k, _g(SNOW.darkened(0.1)), _g(SNOW, 0.03), 8, 4)
		"crag", "crag_dark", "crag_snow", "crag_warm":
			var tone: Color = {"crag": STONE.darkened(0.12), "crag_dark": Color(0.2, 0.17, 0.26), "crag_snow": Color(0.42, 0.48, 0.58), "crag_warm": Color(0.4, 0.31, 0.27)}[piece]
			for i in 5:
				var at := Vector3(b.rng.randf_range(-1.6, 1.6), -0.3, b.rng.randf_range(-0.9, 0.9)) * (0.0 if i == 0 else 1.0)
				var tall := (4.0 if i == 0 else b.rng.randf_range(1.4, 3.0))
				var lean := Vector3(b.rng.randf_range(-0.4, 0.4), 0, b.rng.randf_range(-0.4, 0.4))
				b.shaft(at, at + lean * 0.6 + Vector3.UP * tall * 0.65, tall * 0.38, tall * 0.3, 6, _g(tone.darkened(0.3)), _g(tone), 0.3)
				b.shaft(at + lean * 0.6 + Vector3.UP * tall * 0.65, at + lean + Vector3.UP * tall, tall * 0.3, tall * 0.08, 6, _g(tone), _g(SNOW if piece == "crag_snow" else tone.lightened(0.12)), 0.25)
		"tuft", "tuft_dry", "tuft_snow", "tuft_void", "tuft_ash", "tuft_glow", "tuft_star", "tuft_ink", "reed":
			var low: Color = {"tuft": Color(0.3, 0.37, 0.2), "tuft_dry": Color(0.46, 0.4, 0.27), "tuft_snow": Color(0.62, 0.67, 0.71), "tuft_void": Color(0.27, 0.21, 0.36), "tuft_ash": Color(0.32, 0.26, 0.24), "tuft_glow": Color(0.2, 0.32, 0.2), "tuft_star": Color(0.28, 0.32, 0.47), "tuft_ink": Color(0.4, 0.39, 0.37), "reed": Color(0.3, 0.32, 0.2)}[piece]
			var high: Color = {"tuft": Color(0.52, 0.58, 0.34), "tuft_dry": Color(0.68, 0.58, 0.34), "tuft_snow": Color(0.84, 0.89, 0.93), "tuft_void": Color(0.56, 0.36, 0.85, 0.5), "tuft_ash": Color(0.46, 0.33, 0.27), "tuft_glow": Color(0.45, 0.85, 0.5, 0.35), "tuft_star": Color(0.6, 0.72, 1.0, 0.5), "tuft_ink": Color(0.24, 0.24, 0.25), "reed": Color(0.66, 0.6, 0.38)}[piece]
			var tall := 2.2 if piece == "reed" else 1.0
			for i in 9:
				var at := Vector3(b.rng.randf_range(-0.5, 0.5), 0, b.rng.randf_range(-0.5, 0.5))
				var turn := b.rng.randf() * TAU
				var bend := Vector3(sin(turn), 0, cos(turn)) * b.rng.randf_range(0.1, 0.26)
				var side := bend.cross(Vector3.UP).normalized() * 0.055
				var top := b.rng.randf_range(0.26, 0.58) * tall
				var mid := at + bend * 0.35 + Vector3.UP * top * 0.55
				b.tri(at - side, mid - side * 0.8, at + side, low, low.lerp(high, 0.5), low, 0.0, 0.03, 0.0)
				b.tri(at + side, mid - side * 0.8, mid + side * 0.8, low, low.lerp(high, 0.5), low.lerp(high, 0.5), 0.0, 0.03, 0.03)
				b.tri(mid - side * 0.8, at + bend + Vector3.UP * top, mid + side * 0.8, low.lerp(high, 0.5), high, low.lerp(high, 0.5), 0.03, 0.08, 0.03)
		"flowers", "flowers_red", "flowers_blue":
			var petal: Color = {"flowers": Color(0.93, 0.85, 0.6), "flowers_red": Color(0.78, 0.25, 0.25), "flowers_blue": Color(0.45, 0.6, 0.95)}[piece]
			for i in 6:
				var at := Vector3(b.rng.randf_range(-0.5, 0.5), 0, b.rng.randf_range(-0.5, 0.5))
				var top := at + Vector3(0, b.rng.randf_range(0.25, 0.42), 0)
				b.shaft(at, top, 0.018, 0.014, 3, _g(LEAF.darkened(0.3)), _g(LEAF))
				b.shaft(top, top + Vector3.UP * 0.05, 0.02, 0.1, 5, _g(petal.darkened(0.2)), _g(petal, 0.12))
				b.ball(top + Vector3.UP * 0.06, Vector3.ONE * 0.035, _g(WARM), _g(WARM, 0.2), 5, 3)
		"grave", "grave_cross", "grave_broken":
			var tone := STONE.darkened(0.08)
			if piece == "grave_cross":
				b.box(Vector3(0, 0.7, 0), Vector3(0.2, 1.4, 0.16), _g(tone), Basis(Vector3(0, 0, 1), 0.08))
				b.box(Vector3(-0.03, 0.98, 0), Vector3(0.72, 0.18, 0.16), _g(tone.lightened(0.05)), Basis(Vector3(0, 0, 1), 0.08))
			else:
				var tall := 0.5 if piece == "grave_broken" else 0.86
				b.box(Vector3(0, tall * 0.5, 0), Vector3(0.7, tall, 0.2), _g(tone), Basis(Vector3.RIGHT, -0.08))
				if piece == "grave":
					b.shaft(Vector3(0, tall, 0.02), Vector3(0, tall, -0.16), 0.35, 0.35, 12, _g(tone), _g(tone))
				else:
					b.box(Vector3(0.4, 0.12, 0.5), Vector3(0.6, 0.2, 0.4), _g(tone.darkened(0.1)), Basis(Vector3.UP, 0.6))
			b.mound(0.75, 0.16, 7, _g(Color(0.24, 0.22, 0.2)), _g(Color(0.32, 0.31, 0.26)), Vector3(0, 0, 0.6))
		_:
			return _build(b, piece) or WorldGates.draw(b, piece)
	return true


## 박공지붕. 널을 줄줄이 덮는다.
static func _roof(b: RegionProps.Brush, center: Vector3, size: Vector3, color: Color, snow := false) -> void:
	var half := size.x * 0.5
	var slope := atan2(size.y, half)
	var long := Vector2(half, size.y).length()
	const ROWS := 5
	for side in [-1.0, 1.0]:
		var turn := Basis(Vector3(0, 0, 1), -side * slope)
		for i in ROWS:
			var t := (i + 0.5) / ROWS
			var at := center + Vector3(side * half * t, size.y * (1.0 - t) + 0.05, 0)
			var tone := color.darkened(0.16 * b.rng.randf()).lightened(0.04 * (i % 2))
			b.box(at + Vector3.UP * 0.02 * (ROWS - i), Vector3(long / ROWS * 1.16, 0.13, size.z), _g(tone), turn)
			if snow and i < 4:
				b.box(at + Vector3.UP * (0.13 + 0.02 * (ROWS - i)), Vector3(long / ROWS * 1.1, 0.12, size.z * b.rng.randf_range(0.88, 0.98)), _g(SNOW, 0.02), turn)
	b.box(center + Vector3(0, size.y + 0.15, 0), Vector3(0.26, 0.2, size.z + 0.12), _g((SNOW if snow else color).darkened(0.12)))
	# 박공의 삼각 벽
	for side in [-1.0, 1.0]:
		var z: float = side * (size.z * 0.5 - 0.35)
		var wall := _g(TIMBER.lightened(0.06))
		var a := center + Vector3(-half * 0.92, 0, z)
		var c := center + Vector3(half * 0.92, 0, z)
		var top := center + Vector3(0, size.y * 0.96, z)
		if side > 0.0:
			b.tri(a, top, c, wall, wall, wall)
		else:
			b.tri(a, c, top, wall, wall, wall)


static func _window(b: RegionProps.Brush, at: Vector3, turn: float, glow := 1.5) -> void:
	var way := Basis(Vector3.UP, turn)
	b.box(at, Vector3(0.74, 0.8, 0.1), _g(TIMBER), way)
	b.box(at + way * Vector3(0, 0, 0.04), Vector3(0.54, 0.6, 0.08), _g(WARM, glow), way)
	b.box(at + way * Vector3(0, 0, 0.07), Vector3(0.06, 0.6, 0.08), _g(TIMBER), way)
	b.box(at + way * Vector3(0, 0, 0.07), Vector3(0.54, 0.06, 0.08), _g(TIMBER), way)
	b.box(at + way * Vector3(0, -0.46, 0.1), Vector3(0.86, 0.1, 0.24), _g(TIMBER.lightened(0.1)), way)


static func _door(b: RegionProps.Brush, at: Vector3, turn := 0.0) -> void:
	var way := Basis(Vector3.UP, turn)
	b.box(at + Vector3.UP * 0.92, Vector3(1.16, 1.95, 0.14), _g(TIMBER.darkened(0.2)), way)
	b.box(at + Vector3.UP * 0.86 + way * Vector3(0, 0, 0.05), Vector3(0.88, 1.7, 0.1), _g(Color(0.45, 0.3, 0.19)), way)
	b.box(at + Vector3.UP * 0.86 + way * Vector3(0.28, 0, 0.12), Vector3(0.09, 0.09, 0.09), _g(Color(0.8, 0.62, 0.3), 0.1), way)
	b.box(at + Vector3.UP * 0.06 + way * Vector3(0, 0, 0.4), Vector3(1.4, 0.14, 0.7), _g(STONE), way)


## 집 한 채. 앞(+Z)에 문이 있다.
static func _house(b: RegionProps.Brush, size: Vector3, wall: Color, roof: Color, snow := false) -> void:
	var w := size.x
	var h := size.y
	var d := size.z
	b.box(Vector3(0, 0.16, 0), Vector3(w + 0.24, 0.44, d + 0.24), _g(STONE.darkened(0.15)))
	b.box(Vector3(0, h * 0.5 + 0.2, 0), Vector3(w, h, d), _g(wall))
	# 나무 뼈대
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			b.box(Vector3(x * w * 0.5, h * 0.5 + 0.2, z * d * 0.5), Vector3(0.2, h, 0.2), _g(TIMBER))
	for z in [-1.0, 1.0]:
		b.box(Vector3(0, h + 0.14, z * d * 0.5), Vector3(w, 0.18, 0.18), _g(TIMBER))
		b.box(Vector3(0, h * 0.52 + 0.2, z * d * 0.5), Vector3(w, 0.12, 0.14), _g(TIMBER))
	for x in [-1.0, 1.0]:
		b.box(Vector3(x * w * 0.5, h + 0.14, 0), Vector3(0.18, 0.18, d), _g(TIMBER))
		for z in [-0.25, 0.25]:
			b.box(Vector3(x * w * 0.5, h * 0.5 + 0.2, z * d), Vector3(0.14, h, 0.12), _g(TIMBER))
	_door(b, Vector3(-w * 0.2, 0.2, d * 0.5 + 0.02))
	_window(b, Vector3(w * 0.24, h * 0.55 + 0.2, d * 0.5 + 0.03), 0.0)
	_window(b, Vector3(w * 0.5 + 0.03, h * 0.55 + 0.2, 0), PI * 0.5)
	_window(b, Vector3(-w * 0.5 - 0.03, h * 0.55 + 0.2, 0), -PI * 0.5)
	_roof(b, Vector3(0, h + 0.16, 0), Vector3(w + 1.0, w * 0.42, d + 0.9), roof, snow)
	b.box(Vector3(w * 0.28, h + w * 0.36, -d * 0.2), Vector3(0.6, w * 0.5, 0.6), _g(STONE.darkened(0.08)))
	b.box(Vector3(w * 0.28, h + w * 0.62, -d * 0.2), Vector3(0.76, 0.16, 0.76), _g((SNOW if snow else STONE).darkened(0.2)))


static func _lantern(b: RegionProps.Brush, at: Vector3, color := WARM, k := 1.0) -> void:
	b.shaft(at + Vector3.UP * 0.34 * k, at + Vector3.UP * 0.5 * k, 0.24 * k, 0.04, 6, _g(TIMBER.darkened(0.3)), _g(TIMBER.darkened(0.3)))
	b.shaft(at, at + Vector3.UP * 0.34 * k, 0.15 * k, 0.19 * k, 6, _g(color, 2.6), _g(color.lightened(0.2), 3.4))
	b.shaft(at + Vector3.DOWN * 0.06, at, 0.17 * k, 0.17 * k, 6, _g(TIMBER.darkened(0.3)), _g(TIMBER.darkened(0.3)))


static func _build(b: RegionProps.Brush, piece: String) -> bool:
	match piece:
		"house":
			_house(b, Vector3(5.2, 2.6, 4.4), PLASTER, CLAY)
		"house_blue":
			_house(b, Vector3(4.6, 2.5, 4.2), PLASTER.darkened(0.08), SLATE)
		"house_snow":
			_house(b, Vector3(4.8, 2.5, 4.4), Color(0.5, 0.4, 0.32), SLATE, true)
		"house_dust":
			_house(b, Vector3(5.0, 2.7, 4.6), Color(0.68, 0.53, 0.4), Color(0.42, 0.28, 0.22))
		"guild_hall":
			_house(b, Vector3(9.0, 3.6, 6.0), PLASTER.lightened(0.05), CLAY.darkened(0.12))
			_roof(b, Vector3(-1.8, 3.4, 3.4), Vector3(3.4, 1.3, 2.4), CLAY)
			for x in [-3.2, -0.4]:
				b.shaft(Vector3(x, 0, 4.3), Vector3(x, 3.4, 4.3), 0.15, 0.13, 6, _g(TIMBER), _g(TIMBER))
			b.box(Vector3(-1.8, 3.0, 4.5), Vector3(2.2, 0.62, 0.12), _g(Color(0.2, 0.14, 0.1)))
			b.shaft(Vector3(-1.8, 3.0, 4.56), Vector3(-1.8, 3.0, 4.62), 0.2, 0.2, 8, _g(WARM, 1.6), _g(WARM, 2.0))
			for x in [-3.2, -0.4]:
				_lantern(b, Vector3(x, 2.1, 4.55))
			for x in [2.4, 3.6]:
				_window(b, Vector3(x, 2.4, 3.03), 0.0)
		"house_stilt":
			for x in [-2.0, 2.0]:
				for z in [-1.7, 1.7]:
					b.shaft(Vector3(x, -1.2, z), Vector3(x, 0.9, z), 0.14, 0.12, 6, _g(TIMBER.darkened(0.2)), _g(TIMBER))
			b.box(Vector3(0, 0.55, 0.5), Vector3(5.6, 0.16, 5.6), _g(TIMBER.lightened(0.14)))
			b.box(Vector3(0, 1.75, -0.2), Vector3(4.4, 2.3, 3.6), _g(Color(0.46, 0.5, 0.5)))
			for i in 9:
				b.box(Vector3(-2.0 + i * 0.5, 1.75, 1.62), Vector3(0.06, 2.3, 0.05), _g(Color(0.3, 0.34, 0.35)))
			_door(b, Vector3(-0.9, 0.6, 1.64))
			_window(b, Vector3(1.0, 2.0, 1.66), 0.0)
			_window(b, Vector3(2.23, 2.0, -0.2), PI * 0.5)
			_roof(b, Vector3(0, 2.9, -0.2), Vector3(5.4, 1.5, 4.6), STRAW.darkened(0.2))
			for i in 4:
				b.box(Vector3(-0.9, 0.42 - i * 0.16, 3.4 + i * 0.3), Vector3(1.3, 0.1, 0.32), _g(TIMBER.lightened(0.1)))
		"house_root":
			# 커다란 버섯 갓을 지붕 삼은 이끼골의 집.
			b.shaft(Vector3(0, -0.1, 0), Vector3(0, 2.7, 0), 2.1, 1.7, 11, _g(Color(0.6, 0.53, 0.42).darkened(0.2)), _g(Color(0.68, 0.6, 0.48)))
			b.shaft(Vector3(0, 2.3, 0), Vector3(0, 2.75, 0), 1.75, 3.0, 13, _g(Color(0.5, 0.36, 0.3)), _g(Color(0.62, 0.42, 0.33)))
			b.shaft(Vector3(0, 2.75, 0), Vector3(0, 3.7, 0), 3.0, 2.1, 13, _g(Color(0.55, 0.24, 0.2)), _g(Color(0.66, 0.3, 0.23)), 0.12)
			b.shaft(Vector3(0, 3.7, 0), Vector3(0.1, 4.3, 0), 2.1, 0.3, 13, _g(Color(0.66, 0.3, 0.23)), _g(Color(0.75, 0.4, 0.3)), 0.12)
			for i in 11:
				var turn := b.rng.randf() * TAU
				var far := b.rng.randf_range(0.8, 2.6)
				var up := 4.25 - far * 0.38 if far < 2.1 else 3.55 - (far - 2.1) * 1.2
				b.ball(Vector3(sin(turn) * far, up - 0.06, cos(turn) * far), Vector3(0.3, 0.12, 0.3) * b.rng.randf_range(0.7, 1.3), _g(Color(0.86, 0.8, 0.66)), _g(Color(0.92, 0.88, 0.74), 0.06), 7, 3)
			_door(b, Vector3(0, 0.1, 1.86))
			for turn in [0.95, -0.95]:
				_window(b, Vector3(sin(turn) * 1.9, 1.5, cos(turn) * 1.9), turn)
			for i in 6:
				var turn := TAU * i / 6.0 + 0.5
				var out := Vector3(sin(turn), 0, cos(turn))
				b.limb([out * 1.7 + Vector3.UP * 0.6, out * 2.3 + Vector3.UP * 0.25, out * 3.0 + Vector3.DOWN * 0.2] as Array[Vector3], [0.32, 0.22, 0.08] as Array[float], 5, _g(BARK), _g(BARK.darkened(0.2)))
		"lamp_post":
			b.shaft(Vector3.ZERO, Vector3(0, 0.3, 0), 0.24, 0.16, 6, _g(STONE.darkened(0.1)), _g(STONE))
			b.shaft(Vector3(0, 0.2, 0), Vector3(0, 2.7, 0), 0.075, 0.06, 6, _g(TIMBER.darkened(0.15)), _g(TIMBER))
			b.shaft(Vector3(0, 2.55, 0), Vector3(0.62, 2.72, 0), 0.05, 0.04, 5, _g(TIMBER), _g(TIMBER))
			b.shaft(Vector3(0.55, 2.7, 0), Vector3(0.55, 2.5, 0), 0.015, 0.015, 3, _g(STONE), _g(STONE))
			_lantern(b, Vector3(0.55, 2.02, 0), WARM, 1.15)
		"fence":
			for x in [-1.4, 0.0, 1.4]:
				b.box(Vector3(x, 0.45, 0), Vector3(0.14, 1.0, 0.14), _g(TIMBER.lightened(b.rng.randf() * 0.1)), Basis(Vector3(0, 0, 1), b.rng.randf_range(-0.06, 0.06)))
			for y in [0.38, 0.74]:
				b.box(Vector3(0, y, 0.05), Vector3(3.0, 0.11, 0.07), _g(TIMBER.lightened(0.12)), Basis(Vector3(0, 0, 1), b.rng.randf_range(-0.03, 0.03)))
		"well":
			for i in 10:
				var turn := TAU * i / 10.0
				for row in 3:
					b.box(Vector3(sin(turn + row * 0.3), 0, cos(turn + row * 0.3)) * 0.95 + Vector3.UP * (0.16 + row * 0.28), Vector3(0.62, 0.27, 0.32), _g(STONE.darkened(b.rng.randf() * 0.18)), Basis(Vector3.UP, turn + row * 0.3))
			b.shaft(Vector3(0, 0.5, 0), Vector3(0, 0.56, 0), 0.82, 0.82, 10, _g(Color(0.1, 0.2, 0.28), 0.1), _g(Color(0.2, 0.42, 0.52), 0.25))
			for x in [-1.05, 1.05]:
				b.box(Vector3(x, 1.2, 0), Vector3(0.15, 2.4, 0.15), _g(TIMBER))
			b.shaft(Vector3(-1.05, 1.9, 0), Vector3(1.05, 1.9, 0), 0.09, 0.09, 6, _g(TIMBER.lightened(0.1)), _g(TIMBER.lightened(0.1)))
			b.shaft(Vector3(0.2, 1.9, 0), Vector3(0.2, 1.15, 0), 0.02, 0.02, 3, _g(STRAW), _g(STRAW))
			b.shaft(Vector3(0.2, 0.86, 0), Vector3(0.2, 1.15, 0), 0.14, 0.19, 7, _g(TIMBER.lightened(0.15)), _g(TIMBER.lightened(0.15)))
			_roof(b, Vector3(0, 2.35, 0), Vector3(2.0, 0.7, 2.8), CLAY)
		"stall", "stall_blue", "stall_green":
			var cloth: Color = {"stall": Color(0.7, 0.25, 0.2), "stall_blue": Color(0.24, 0.38, 0.55), "stall_green": Color(0.32, 0.46, 0.28)}[piece]
			for x in [-1.4, 1.4]:
				for z in [-0.8, 0.8]:
					b.box(Vector3(x, 1.15 if z > 0.0 else 1.3, z), Vector3(0.1, 2.3 if z > 0.0 else 2.6, 0.1), _g(TIMBER))
			b.box(Vector3(0, 0.55, 0.35), Vector3(2.9, 0.9, 0.85), _g(TIMBER.lightened(0.12)))
			b.box(Vector3(0, 1.03, 0.35), Vector3(3.1, 0.1, 1.05), _g(TIMBER.lightened(0.24)))
			for i in 6:
				b.box(Vector3(-1.4 + i * 0.56, 2.48, 0.05), Vector3(0.56, 0.07, 2.3), _g(cloth if i % 2 == 0 else Color(0.85, 0.8, 0.68)), Basis(Vector3.RIGHT, 0.17))
				b.box(Vector3(-1.4 + i * 0.56, 2.14, 1.2), Vector3(0.54, 0.26, 0.04), _g(cloth if i % 2 == 0 else Color(0.85, 0.8, 0.68)))
			for i in 9:
				b.ball(Vector3(-1.2 + (i % 5) * 0.55 + b.rng.randf_range(-0.1, 0.1), 1.17, 0.15 + 0.35 * (i / 5)), Vector3.ONE * b.rng.randf_range(0.11, 0.17), _g(Color(0.6, 0.3, 0.16)), _g([Color(0.82, 0.55, 0.22), Color(0.6, 0.66, 0.3), Color(0.75, 0.3, 0.24)][i % 3]), 6, 4)
		"cart":
			b.box(Vector3(0, 0.85, 0), Vector3(1.6, 0.14, 2.6), _g(TIMBER.lightened(0.14)), Basis(Vector3.RIGHT, 0.12))
			for x in [-0.8, 0.8]:
				b.box(Vector3(x, 1.12, 0), Vector3(0.1, 0.45, 2.6), _g(TIMBER.lightened(0.06)), Basis(Vector3.RIGHT, 0.12))
				for i in 10:
					var a0 := TAU * i / 10.0
					var a1 := TAU * (i + 1) / 10.0
					b.shaft(Vector3(x * 1.2, 0.62 + sin(a0) * 0.6, 0.4 + cos(a0) * 0.6), Vector3(x * 1.2, 0.62 + sin(a1) * 0.6, 0.4 + cos(a1) * 0.6), 0.06, 0.06, 4, _g(TIMBER), _g(TIMBER))
					if i % 2 == 0:
						b.shaft(Vector3(x * 1.2, 0.62, 0.4), Vector3(x * 1.2, 0.62 + sin(a0) * 0.6, 0.4 + cos(a0) * 0.6), 0.035, 0.035, 3, _g(TIMBER), _g(TIMBER))
			for i in 4:
				b.ball(Vector3(b.rng.randf_range(-0.4, 0.4), 1.2, b.rng.randf_range(-0.9, 0.9)), Vector3(0.42, 0.3, 0.42), _g(STRAW.darkened(0.3)), _g(STRAW), 7, 4)
		"tent":
			var cloth := Color(0.55, 0.47, 0.36)
			for side in [-1.0, 1.0]:
				b.box(Vector3(side * 0.75, 0.95, 0), Vector3(0.06, 2.4, 3.0), _g(cloth.darkened(0.08 + 0.08 * side)), Basis(Vector3(0, 0, 1), side * 0.66))
			for z in [-1.45, 1.45]:
				b.shaft(Vector3(0, 0, z), Vector3(0, 2.05, z), 0.05, 0.05, 5, _g(TIMBER), _g(TIMBER))
			b.box(Vector3(0, 0.05, 0), Vector3(1.9, 0.08, 2.6), _g(Color(0.4, 0.2, 0.18)))
		"campfire":
			for i in 8:
				var turn := TAU * i / 8.0
				b.ball(Vector3(sin(turn) * 0.62, 0.08, cos(turn) * 0.62), Vector3(0.2, 0.16, 0.18), _g(STONE.darkened(0.3)), _g(STONE), 6, 3)
			for i in 4:
				var turn := TAU * i / 4.0 + 0.3
				b.shaft(Vector3(sin(turn) * 0.5, 0.06, cos(turn) * 0.5), Vector3(0, 0.42, 0), 0.08, 0.06, 5, _g(BARK.darkened(0.3)), _g(Color(0.9, 0.35, 0.1), 1.2))
			b.ball(Vector3(0, 0.3, 0), Vector3(0.24, 0.3, 0.24), _g(Color(1.0, 0.4, 0.1), 1.8), _g(Color(1.0, 0.75, 0.35), 3.0), 7, 5)
		"signpost":
			b.shaft(Vector3.ZERO, Vector3(0, 2.3, 0), 0.09, 0.07, 6, _g(TIMBER.darkened(0.1)), _g(TIMBER))
			for spec: Array in [[1.95, 0.3], [1.55, 2.2], [1.15, -1.3]]:
				var way := Basis(Vector3.UP, spec[1])
				b.box(Vector3(0, spec[0], 0) + way * Vector3(0.55, 0, 0.09), Vector3(1.1, 0.28, 0.07), _g(TIMBER.lightened(0.2)), way)
				b.box(Vector3(0, spec[0], 0) + way * Vector3(1.1, 0, 0.09), Vector3(0.2, 0.2, 0.065), _g(TIMBER.lightened(0.2)), way * Basis(Vector3(0, 0, 1), PI * 0.25))
		"waystone":
			b.shaft(Vector3.ZERO, Vector3(0, 0.22, 0), 1.0, 0.86, 8, _g(STONE.darkened(0.2)), _g(STONE.darkened(0.05)))
			b.shaft(Vector3(0, 0.22, 0), Vector3(0.04, 2.0, 0), 0.42, 0.3, 5, _g(STONE.darkened(0.1)), _g(STONE.lightened(0.08)), 0.2)
			b.shaft(Vector3(0.04, 2.0, 0), Vector3(0.1, 2.45, 0), 0.3, 0.05, 5, _g(STONE.lightened(0.08)), _g(STONE.lightened(0.15)))
			for i in 5:
				var turn := TAU * (i + 0.5) / 5.0
				b.box(Vector3(sin(turn) * 0.33, 1.1 + 0.18 * (i % 2), cos(turn) * 0.33), Vector3(0.07, 0.5, 0.07), _g(BLUE, 1.5), Basis(Vector3.UP, turn))
			b.float_amount = 0.07
			b.crystal(Vector3(0.08, 2.75, 0), Vector3.UP, 0.45, 0.14, _g(BLUE, 1.4), _g(BLUE.lightened(0.3), 2.6))
			b.crystal(Vector3(0.08, 2.75, 0), Vector3.DOWN, 0.25, 0.13, _g(BLUE, 1.4), _g(BLUE, 1.8))
		"notice":
			for x in [-0.9, 0.9]:
				b.box(Vector3(x, 0.95, 0), Vector3(0.14, 1.9, 0.14), _g(TIMBER))
			b.box(Vector3(0, 1.2, 0), Vector3(1.9, 1.1, 0.1), _g(TIMBER.lightened(0.14)))
			_roof(b, Vector3(0, 1.78, 0), Vector3(2.3, 0.4, 0.8), CLAY)
			for i in 6:
				b.box(Vector3(-0.62 + (i % 3) * 0.6, 1.45 - 0.5 * (i / 3), 0.07), Vector3(0.4, 0.4, 0.02), _g(Color(0.86, 0.8, 0.66).darkened(b.rng.randf() * 0.1)), Basis(Vector3(0, 0, 1), b.rng.randf_range(-0.12, 0.12)))
		"forge":
			b.box(Vector3(-0.9, 0.75, -0.6), Vector3(1.9, 1.5, 1.4), _g(STONE.darkened(0.2)))
			b.box(Vector3(-0.9, 2.3, -0.8), Vector3(0.95, 1.9, 0.9), _g(STONE.darkened(0.28)))
			b.box(Vector3(-0.9, 0.85, 0.08), Vector3(1.0, 0.66, 0.14), _g(Color(1.0, 0.42, 0.12), 2.6))
			b.mound(0.5, 0.2, 7, _g(Color(1.0, 0.4, 0.1), 1.8), _g(Color(1.0, 0.7, 0.3), 2.8), Vector3(-0.9, 1.48, -0.5))
			b.shaft(Vector3(0.9, 0, 0.3), Vector3(0.9, 0.55, 0.3), 0.36, 0.32, 8, _g(BARK.darkened(0.1)), _g(BARK))
			b.box(Vector3(0.9, 0.74, 0.3), Vector3(0.75, 0.24, 0.34), _g(Color(0.3, 0.32, 0.36)))
			b.shaft(Vector3(1.25, 0.76, 0.3), Vector3(1.65, 0.82, 0.3), 0.14, 0.0, 5, _g(Color(0.3, 0.32, 0.36)), _g(Color(0.42, 0.44, 0.5)))
			b.shaft(Vector3(0.7, 0.88, 0.3), Vector3(1.2, 0.95, 0.45), 0.035, 0.035, 4, _g(TIMBER), _g(TIMBER))
			b.box(Vector3(1.2, 0.97, 0.45), Vector3(0.18, 0.16, 0.28), _g(Color(0.36, 0.38, 0.42)))
			for x in [-2.0, 2.0]:
				b.box(Vector3(x, 1.35, 1.0), Vector3(0.14, 2.7, 0.14), _g(TIMBER))
			b.box(Vector3(0, 2.8, 0.1), Vector3(4.6, 0.12, 2.5), _g(TIMBER.lightened(0.08)), Basis(Vector3.RIGHT, 0.12))
		"book_stand":
			b.box(Vector3(0, 0.06, 0), Vector3(1.1, 0.12, 0.9), _g(STONE.darkened(0.1)))
			b.shaft(Vector3(0, 0.1, 0), Vector3(0, 1.0, 0), 0.2, 0.13, 6, _g(TIMBER), _g(TIMBER.lightened(0.1)))
			for side in [-1.0, 1.0]:
				b.box(Vector3(side * 0.3, 1.16, 0.02), Vector3(0.62, 0.1, 0.8), _g(Color(0.9, 0.85, 0.72), 0.12), Basis.from_euler(Vector3(0.45, 0, side * 0.14)))
			for x in [-1.0, 1.0]:
				b.box(Vector3(x, 1.0, -0.6), Vector3(0.9, 2.0, 0.4), _g(TIMBER))
				for row in 3:
					for i in 5:
						b.box(Vector3(x - 0.34 + i * 0.17, 0.4 + row * 0.58, -0.42), Vector3(0.12, b.rng.randf_range(0.34, 0.48), 0.2), _g([Color(0.55, 0.22, 0.2), Color(0.24, 0.35, 0.5), Color(0.55, 0.45, 0.22), Color(0.26, 0.4, 0.3)][b.rng.randi() % 4]))
		"mirror":
			b.box(Vector3(0, 0.08, 0), Vector3(1.4, 0.16, 0.7), _g(Color(0.62, 0.46, 0.24)))
			b.shaft(Vector3(0, 1.35, -0.05), Vector3(0, 1.35, 0.05), 0.95, 0.95, 14, _g(Color(0.62, 0.46, 0.24), 0.05), _g(Color(0.72, 0.55, 0.3), 0.05))
			b.shaft(Vector3(0, 1.35, 0.05), Vector3(0, 1.35, 0.08), 0.8, 0.8, 14, _g(Color(0.6, 0.78, 0.9), 0.5), _g(Color(0.75, 0.88, 0.96), 0.7))
			b.crystal(Vector3(0, 2.25, 0), Vector3.UP, 0.4, 0.12, _g(Color(0.7, 0.52, 0.28)), _g(WARM, 0.4))
		"altar":
			b.shaft(Vector3.ZERO, Vector3(0, 0.25, 0), 1.5, 1.35, 10, _g(STONE.darkened(0.2)), _g(STONE.darkened(0.05)))
			b.shaft(Vector3(0, 0.25, 0), Vector3(0, 0.95, 0), 0.7, 0.85, 8, _g(STONE.darkened(0.05)), _g(STONE.lightened(0.08)))
			# 금테를 두른 검은 석판. 판 위에 뜬 별 조각이 직업의 자리를 가리킨다.
			b.shaft(Vector3(0, 0.95, 0), Vector3(0, 1.0, 0), 0.8, 0.8, 8, _g(Color(0.62, 0.48, 0.22), 0.1), _g(Color(0.72, 0.56, 0.27), 0.12))
			b.shaft(Vector3(0, 1.0, 0), Vector3(0, 1.02, 0), 0.66, 0.66, 8, _g(Color(0.09, 0.09, 0.13)), _g(Color(0.11, 0.11, 0.17)))
			for i in 4:
				var ray := TAU * i / 4.0
				b.crystal(Vector3(sin(ray), 0, cos(ray)) * 0.08 + Vector3.UP * 1.05, Vector3(sin(ray), 0.02, cos(ray)), 0.42, 0.07, _g(Color(0.85, 0.68, 0.34), 0.3), _g(Color(0.98, 0.86, 0.55), 0.6))
			b.crystal(Vector3(0, 1.2, 0), Vector3.UP, 0.34, 0.13, _g(Color(0.45, 0.6, 0.9), 0.4), _g(Color(0.75, 0.88, 1.0), 0.8))
			for i in 5:
				var turn := TAU * i / 5.0
				var out := Vector3(sin(turn), 0, cos(turn))
				b.shaft(out * 1.12 + Vector3.UP * 0.25, out * 1.1 + Vector3.UP * 1.9, 0.05, 0.05, 4, _g(TIMBER), _g(Color(0.6, 0.62, 0.68)))
				b.shaft(out * 1.1 + Vector3.UP * 1.9, out * 1.1 + Vector3.UP * 2.5, 0.12, 0.0, 4, _g(Color(0.7, 0.72, 0.8), 0.15), _g(Color(0.85, 0.88, 0.95), 0.3))
		"pier":
			for i in 7:
				b.box(Vector3(0, 0.1, -2.7 + i * 0.9), Vector3(2.2, 0.12, 0.8), _g(TIMBER.lightened(0.1 + b.rng.randf() * 0.12)), Basis(Vector3.UP, b.rng.randf_range(-0.03, 0.03)))
			for z in [-2.6, 0.0, 2.6]:
				for x in [-1.05, 1.05]:
					b.shaft(Vector3(x, -2.6, z), Vector3(x, 0.75, z), 0.13, 0.12, 6, _g(TIMBER.darkened(0.3)), _g(TIMBER))
		"boat":
			for side in [-1.0, 1.0]:
				b.box(Vector3(side * 0.62, 0.35, 0), Vector3(0.12, 0.62, 3.0), _g(Color(0.34, 0.4, 0.42)), Basis(Vector3(0, 0, 1), -side * 0.3))
				b.box(Vector3(side * 0.34, 0.38, 1.85), Vector3(0.12, 0.6, 1.1), _g(Color(0.34, 0.4, 0.42)), Basis(Vector3.UP, -side * 0.6))
			b.box(Vector3(0, 0.1, 0.1), Vector3(1.1, 0.12, 3.1), _g(TIMBER))
			b.box(Vector3(0, 0.35, -1.5), Vector3(1.24, 0.6, 0.12), _g(Color(0.34, 0.4, 0.42)))
			for z in [-0.6, 0.7]:
				b.box(Vector3(0, 0.48, z), Vector3(1.2, 0.09, 0.32), _g(TIMBER.lightened(0.16)))
			b.shaft(Vector3(-1.1, 0.5, 0.3), Vector3(1.0, 0.75, -0.5), 0.035, 0.035, 4, _g(TIMBER.lightened(0.2)), _g(TIMBER.lightened(0.2)))
		"net_rack":
			for x in [-1.2, 1.2]:
				b.shaft(Vector3(x, 0, 0), Vector3(x, 1.9, 0), 0.07, 0.06, 5, _g(TIMBER), _g(TIMBER))
			b.shaft(Vector3(-1.4, 1.8, 0), Vector3(1.4, 1.8, 0), 0.05, 0.05, 5, _g(TIMBER), _g(TIMBER))
			for i in 9:
				b.shaft(Vector3(-1.1 + i * 0.27, 1.8, 0.02), Vector3(-1.0 + i * 0.25, 0.4 + 0.2 * (i % 3), 0.12), 0.014, 0.014, 3, _g(STRAW), _g(STRAW.darkened(0.2)))
			for i in 4:
				b.shaft(Vector3(-1.1, 1.5 - i * 0.28, 0.04), Vector3(1.1, 1.45 - i * 0.26, 0.05), 0.014, 0.014, 3, _g(STRAW), _g(STRAW))
		"trilith":
			for x in [-1.3, 1.3]:
				b.shaft(Vector3(x, -0.2, 0), Vector3(x * 0.92, 3.4, 0), 0.68, 0.52, 5, _g(STONE.darkened(0.25)), _g(STONE), 0.2)
				for y in [1.0, 1.7, 2.4]:
					b.box(Vector3(x, y, 0.56), Vector3(0.36, 0.1, 0.08), _g(BLUE, 0.9), Basis(Vector3(0, 0, 1), b.rng.randf_range(-0.7, 0.7)))
			b.box(Vector3(0, 3.65, 0), Vector3(4.2, 0.66, 1.15), _g(STONE.lightened(0.03)), Basis(Vector3(0, 0, 1), 0.05))
		"fallen_star":
			# 땅에 박힌 채 아직 식지 않은 별
			for i in 9:
				var turn := TAU * i / 9.0 + b.rng.randf() * 0.3
				var out := Vector3(sin(turn), 0, cos(turn))
				b.ball(out * b.rng.randf_range(1.15, 1.5) + Vector3.UP * 0.12, Vector3(0.42, b.rng.randf_range(0.26, 0.5), 0.34), _g(STONE.darkened(0.5)), _g(STONE.darkened(0.18)), 6, 4, Basis(Vector3.UP, turn))
			b.shaft(Vector3(0, 0.02, 0), Vector3(0, 0.07, 0), 1.15, 0.9, 9, _g(Color(0.2, 0.24, 0.4), 0.2), _g(Color(0.45, 0.55, 0.9), 0.55))
			var heart := Vector3(0.12, 1.05, 0)
			for i in 5:
				var turn := TAU * i / 5.0 + 0.22
				var way := Vector3(sin(turn), cos(turn), 0.12)
				b.shaft(heart, heart + way * 1.15, 0.36, 0.0, 4, _g(Color(0.98, 0.84, 0.5), 0.75), _g(Color(1.0, 0.95, 0.78), 1.0))
			b.ball(heart, Vector3(0.42, 0.42, 0.3), _g(Color(0.95, 0.78, 0.42), 0.7), _g(Color(1.0, 0.92, 0.7), 0.95), 8, 5)
		"telescope":
			for i in 3:
				var turn := TAU * i / 3.0
				b.shaft(Vector3(sin(turn) * 0.62, 0, cos(turn) * 0.62), Vector3(0, 1.45, 0), 0.06, 0.05, 5, _g(TIMBER.darkened(0.15)), _g(TIMBER))
			b.ball(Vector3(0, 1.5, 0), Vector3.ONE * 0.16, _g(WARM.darkened(0.45)), _g(WARM.darkened(0.25)), 7, 5)
			var way := Vector3(0, 0.66, 0.75).normalized()
			var brass := Color(0.7, 0.53, 0.28)
			var eye := Vector3(0, 1.62, 0)
			b.shaft(eye - way * 0.85, eye - way * 0.1, 0.1, 0.13, 8, _g(brass.darkened(0.25)), _g(brass))
			b.shaft(eye - way * 0.1, eye + way * 0.7, 0.16, 0.18, 8, _g(SLATE), _g(SLATE.lightened(0.15)))
			b.shaft(eye + way * 0.7, eye + way * 1.25, 0.21, 0.24, 8, _g(brass), _g(brass.lightened(0.15)))
			b.shaft(eye + way * 1.25, eye + way * 1.27, 0.2, 0.2, 8, _g(BLUE, 0.5), _g(BLUE, 0.6))
		"wish_line":
			# 소원을 적은 천과 작은 등
			for x in [-1.6, 1.6]:
				b.shaft(Vector3(x, 0, 0), Vector3(x * 1.05, 2.5, 0), 0.08, 0.06, 5, _g(TIMBER.darkened(0.2)), _g(TIMBER))
			var last := Vector3(-1.68, 2.42, 0)
			for i in range(1, 9):
				var t := i / 8.0
				var spot := Vector3(lerpf(-1.68, 1.68, t), 2.42 - 0.55 * sin(t * PI), 0)
				b.shaft(last, spot, 0.018, 0.018, 3, _g(STRAW.darkened(0.3)), _g(STRAW.darkened(0.3)))
				if i % 3 == 2:
					b.ball(spot + Vector3.DOWN * 0.2, Vector3(0.13, 0.17, 0.13), _g(WARM, 0.75), _g(WARM.lightened(0.2), 0.95), 7, 4)
				elif i < 8:
					var cloth: Color = [Color(0.72, 0.4, 0.38), Color(0.45, 0.55, 0.75), Color(0.85, 0.8, 0.66)][i % 3]
					b.tri(spot + Vector3(-0.1, 0, 0), spot + Vector3(0.1, 0, 0), spot + Vector3(0.05, -0.62, 0.03), _g(cloth), _g(cloth), _g(cloth.lightened(0.1)), 0.0, 0.0, 0.07)
					b.tri(spot + Vector3(-0.1, 0, 0), spot + Vector3(0.05, -0.62, 0.03), spot + Vector3(-0.09, -0.52, 0.03), _g(cloth), _g(cloth.lightened(0.1)), _g(cloth), 0.0, 0.07, 0.06)
				last = spot
		"spring_rock":
			for i in 8:
				var at := Vector3(b.rng.randf_range(-1.7, 1.7), 0, b.rng.randf_range(-0.7, 0.3))
				var tall := 1.25 - absf(at.x) * 0.42
				b.ball(at + Vector3.UP * tall * 0.4, Vector3(0.85, tall, 0.75), _g(STONE.darkened(0.4)), _g(STONE.darkened(b.rng.randf() * 0.15)), 7, 5, Basis(Vector3.UP, b.rng.randf() * TAU))
			b.ball(Vector3(-0.5, 1.72, -0.3), Vector3(0.7, 0.24, 0.6), _g(LEAF.darkened(0.25)), _g(LEAF.lightened(0.08)), 8, 4)
			b.ball(Vector3(1.0, 1.1, -0.1), Vector3(0.6, 0.2, 0.5), _g(LEAF.darkened(0.3)), _g(LEAF), 8, 4)
			# 바위 틈에서 흘러내리는 물줄기
			var fall: Array[Vector3] = [Vector3(0.1, 1.72, 0.2), Vector3(0.1, 1.6, 0.85), Vector3(0.12, 0.9, 1.12), Vector3(0.1, 0.02, 1.3)]
			for i in 3:
				var wide := 0.24 + i * 0.07
				var pour := Color(0.62, 0.84, 0.84)
				var a := fall[i]
				var c := fall[i + 1]
				b.tri(a + Vector3.LEFT * wide, a + Vector3.RIGHT * wide, c + Vector3.RIGHT * (wide + 0.07), _g(pour, 0.25), _g(pour, 0.25), _g(pour.lightened(0.2), 0.4))
				b.tri(a + Vector3.LEFT * wide, c + Vector3.RIGHT * (wide + 0.07), c + Vector3.LEFT * (wide + 0.07), _g(pour, 0.25), _g(pour.lightened(0.2), 0.4), _g(pour.lightened(0.2), 0.4))
		"lotus":
			for i in 3:
				var turn := TAU * i / 3.0 + b.rng.randf()
				b.shaft(Vector3(sin(turn), 0.1, cos(turn)) * Vector3(0.42, 1, 0.42), Vector3(sin(turn) * 0.42, 0.12, cos(turn) * 0.42), 0.3, 0.32, 9, _g(LEAF.darkened(0.2)), _g(LEAF.lightened(0.12)))
			for ring in 2:
				for i in 7:
					var turn := TAU * i / 7.0 + ring * 0.45
					var out := Vector3(sin(turn), 0, cos(turn))
					var tone := Color(0.9, 0.66, 0.72).lightened(ring * 0.25)
					b.shaft(Vector3(0, 0.14, 0), Vector3(0, 0.3 + ring * 0.12, 0) + out * (0.3 - ring * 0.12), 0.08, 0.0, 4, _g(tone.darkened(0.1)), _g(tone, 0.15))
			b.ball(Vector3(0, 0.24, 0), Vector3.ONE * 0.07, _g(WARM, 0.3), _g(WARM, 0.5), 6, 4)
		"lighthouse":
			for row in 7:
				var r := 2.0 - row * 0.13
				b.shaft(Vector3(0, row * 0.95, 0), Vector3(0, row * 0.95 + 0.97, 0), r, r - 0.12, 12, _g((Color(0.8, 0.77, 0.7) if row % 2 == 0 else Color(0.5, 0.26, 0.22)).darkened(0.12)), _g(Color(0.8, 0.77, 0.7) if row % 2 == 0 else Color(0.5, 0.26, 0.22)))
			# 꼭대기는 반쯤 무너졌다
			b.shaft(Vector3(0, 6.65, 0), Vector3(0, 6.85, 0), 1.5, 1.5, 12, _g(STONE.darkened(0.2)), _g(STONE))
			for i in 5:
				var turn := TAU * i / 7.0
				b.shaft(Vector3(sin(turn) * 1.1, 6.85, cos(turn) * 1.1), Vector3(sin(turn) * 1.1, 7.4 + 0.3 * (i % 3), cos(turn) * 1.1), 0.08, 0.07, 4, _g(STONE.darkened(0.3)), _g(STONE.darkened(0.2)))
			b.ball(Vector3(0, 7.2, 0), Vector3.ONE * 0.38, _g(Color(0.4, 0.5, 0.55), 0.1), _g(Color(0.6, 0.72, 0.78), 0.25), 8, 5)
			_door(b, Vector3(0, 0, 1.98))
			for i in 6:
				b.box(Vector3(b.rng.randf_range(-3, 3), 0.15, b.rng.randf_range(2.4, 4.0)), Vector3.ONE * b.rng.randf_range(0.3, 0.7), _g(STONE.darkened(0.1)), Basis.from_euler(Vector3(b.rng.randf(), b.rng.randf(), b.rng.randf())))
		"flower_cart":
			# 꽃을 가득 실은 손수레
			b.box(Vector3(0, 0.72, 0), Vector3(2.5, 0.14, 1.3), _g(TIMBER))
			for z in [-0.68, 0.68]:
				b.box(Vector3(0, 0.95, z), Vector3(2.6, 0.36, 0.09), _g(TIMBER.lightened(0.12)))
			for x in [-1.28, 1.28]:
				b.box(Vector3(x, 0.95, 0), Vector3(0.09, 0.36, 1.4), _g(TIMBER.lightened(0.08)))
			for z in [-0.82, 0.82]:
				b.shaft(Vector3(0.35, 0.52, z - 0.05), Vector3(0.35, 0.52, z + 0.05), 0.52, 0.52, 10, _g(TIMBER.darkened(0.25)), _g(TIMBER.darkened(0.1)))
				b.shaft(Vector3(-1.05, 0, z * 0.7), Vector3(-1.05, 0.7, z * 0.7), 0.06, 0.06, 4, _g(TIMBER), _g(TIMBER))
			for i in 34:
				var at := Vector3(b.rng.randf_range(-1.15, 1.15), b.rng.randf_range(1.05, 1.4), b.rng.randf_range(-0.55, 0.55))
				var bloom: Color = [Color(0.86, 0.36, 0.34), Color(0.93, 0.89, 0.8), Color(0.9, 0.68, 0.3), Color(0.52, 0.52, 0.82)][int((at.x + 1.2) * 1.6) % 4]
				b.ball(at, Vector3(0.17, 0.13, 0.17), _g(bloom.darkened(0.25)), _g(bloom, 0.05), 6, 3)
				if i % 3 == 0:
					b.ball(at + Vector3.DOWN * 0.12, Vector3(0.2, 0.12, 0.2), _g(LEAF.darkened(0.2)), _g(LEAF), 6, 3)
			for x in [-1.2, 1.2]:
				b.shaft(Vector3(x, 0.9, -0.62), Vector3(x, 2.45, -0.62), 0.05, 0.05, 5, _g(TIMBER), _g(TIMBER))
			for i in 6:
				b.box(Vector3(-1.1 + i * 0.44, 2.36 - 0.05 * (i % 2), -0.2), Vector3(0.44, 0.06, 1.3), _g(Color(0.84, 0.78, 0.66) if i % 2 else Color(0.62, 0.34, 0.4)), Basis(Vector3.RIGHT, 0.24))
		"snowman":
			b.ball(Vector3(0, 0.5, 0), Vector3(0.68, 0.6, 0.66), _g(SNOW.darkened(0.16)), _g(SNOW, 0.03), 10, 7)
			b.ball(Vector3(0, 1.28, 0), Vector3(0.48, 0.44, 0.47), _g(SNOW.darkened(0.12)), _g(SNOW, 0.03), 9, 6)
			b.ball(Vector3(0, 1.88, 0), Vector3(0.34, 0.33, 0.34), _g(SNOW.darkened(0.08)), _g(SNOW, 0.03), 9, 6)
			b.shaft(Vector3(0, 1.88, 0.3), Vector3(0.02, 1.84, 0.62), 0.07, 0.0, 5, _g(Color(0.86, 0.46, 0.2)), _g(Color(0.95, 0.6, 0.3)))
			for x in [-0.12, 0.12]:
				b.ball(Vector3(x, 1.98, 0.29), Vector3.ONE * 0.05, _g(Color(0.1, 0.1, 0.12)), _g(Color(0.1, 0.1, 0.12)), 5, 3)
			b.shaft(Vector3(0, 1.52, 0), Vector3(0, 1.64, 0), 0.38, 0.34, 9, _g(Color(0.6, 0.22, 0.2)), _g(Color(0.7, 0.28, 0.24)))
			b.box(Vector3(0.22, 1.3, 0.42), Vector3(0.16, 0.52, 0.06), _g(Color(0.65, 0.24, 0.21)), Basis(Vector3(0, 0, 1), 0.16))
			for x in [-1.0, 1.0]:
				b.shaft(Vector3(x * 0.42, 1.34, 0), Vector3(x * 1.05, 1.72, 0.1), 0.04, 0.02, 4, _g(BARK), _g(BARK))
			b.shaft(Vector3(0, 2.12, 0), Vector3(0, 2.18, 0), 0.4, 0.4, 9, _g(SLATE.darkened(0.3)), _g(SLATE.darkened(0.2)))
			b.shaft(Vector3(0, 2.18, 0), Vector3(0.03, 2.52, 0), 0.25, 0.23, 9, _g(SLATE.darkened(0.3)), _g(SLATE.darkened(0.15)))
		"ice_lamp":
			# 얼음을 깎아 속에 불을 켠 등
			b.shaft(Vector3.ZERO, Vector3(0, 0.26, 0), 0.5, 0.42, 6, _g(SNOW.darkened(0.15)), _g(SNOW))
			for i in 6:
				var turn := TAU * i / 6.0
				var out := Vector3(sin(turn), 0, cos(turn))
				b.shaft(out * 0.32 + Vector3.UP * 0.24, out * 0.26 + Vector3.UP * 1.16, 0.1, 0.07, 4, _g(Color(0.55, 0.76, 0.92), 0.2), _g(Color(0.8, 0.92, 1.0), 0.35))
			b.shaft(Vector3(0, 0.3, 0), Vector3(0, 0.86, 0), 0.15, 0.03, 6, _g(WARM, 2.4), _g(WARM.lightened(0.3), 3.0))
			b.crystal(Vector3(0, 1.1, 0), Vector3.UP, 0.62, 0.32, _g(Color(0.6, 0.82, 0.96), 0.3), _g(Color(0.88, 0.96, 1.0), 0.5))
		"sail_boat":
			# 돛을 올린 고깃배
			for i in 7:
				var t := i / 6.0
				var wide := 0.98 * sin(clampf(0.18 + t * 0.82, 0.0, 1.0) * PI * 0.86 + 0.25)
				b.box(Vector3(0, 0.3, -2.0 + t * 4.0), Vector3(wide * 1.5, 0.18, 0.72), _g(TIMBER.darkened(0.25)))
				for x in [-1.0, 1.0]:
					b.box(Vector3(x * wide * 0.86, 0.58, -2.0 + t * 4.0), Vector3(0.12, 0.52, 0.72), _g(TIMBER.lightened(0.08 * (i % 2))), Basis(Vector3(0, 0, 1), -x * 0.24))
					b.box(Vector3(x * wide * 0.94, 0.86, -2.0 + t * 4.0), Vector3(0.18, 0.1, 0.74), _g(Color(0.3, 0.45, 0.52)))
			b.shaft(Vector3(0, 0.3, 0.2), Vector3(0, 4.3, 0.2), 0.1, 0.06, 6, _g(TIMBER.darkened(0.1)), _g(TIMBER.lightened(0.1)))
			b.shaft(Vector3(0, 1.2, 0.2), Vector3(0.5, 1.15, -1.7), 0.05, 0.04, 5, _g(TIMBER), _g(TIMBER))
			var sail := Color(0.84, 0.78, 0.66)
			for i in 5:
				var a := i / 5.0
				var c := (i + 1) / 5.0
				var edge := func(t: float) -> Vector3: return Vector3(0.48 * (1.0 - t), 1.25 + 2.8 * t, 0.2 - 1.8 * (1.0 - t))
				var belly := func(t: float) -> Vector3: return Vector3(0.62 * sin(t * PI) * 0.8 + 0.3 * (1.0 - t), 1.25 + 2.8 * t, 0.2 - 0.95 * (1.0 - t))
				var mast := func(t: float) -> Vector3: return Vector3(0.05, 1.25 + 2.8 * t, 0.15)
				var tone := _g(sail if i % 2 else Color(0.5, 0.62, 0.66))
				for pair: Array in [[mast, belly], [belly, edge]]:
					b.tri(pair[0].call(a), pair[0].call(c), pair[1].call(a), tone, tone, tone)
					b.tri(pair[1].call(a), pair[0].call(c), pair[1].call(c), tone, tone, tone)
					b.tri(pair[0].call(a), pair[1].call(a), pair[0].call(c), tone, tone, tone)
					b.tri(pair[1].call(a), pair[1].call(c), pair[0].call(c), tone, tone, tone)
			b.ball(Vector3(0.1, 0.5, 1.2), Vector3(0.4, 0.2, 0.4), _g(Color(0.45, 0.42, 0.34)), _g(Color(0.55, 0.52, 0.42)), 7, 4)
			_lantern(b, Vector3(0, 0.95, 2.0), WARM, 0.9)
		"flag_pole":
			# 기도를 적은 다섯 빛깔 천
			b.shaft(Vector3.ZERO, Vector3(0, 0.3, 0), 0.4, 0.24, 6, _g(STONE.darkened(0.2)), _g(STONE))
			b.shaft(Vector3(0, 0.2, 0), Vector3(0, 3.9, 0), 0.07, 0.05, 6, _g(TIMBER.darkened(0.15)), _g(TIMBER))
			b.ball(Vector3(0, 3.98, 0), Vector3.ONE * 0.12, _g(WARM.darkened(0.3)), _g(WARM, 0.3), 6, 4)
			var tones: Array[Color] = [Color(0.4, 0.52, 0.78), Color(0.88, 0.85, 0.78), Color(0.74, 0.34, 0.32), Color(0.42, 0.58, 0.42), Color(0.85, 0.67, 0.34)]
			for i in 5:
				var top := 3.75 - i * 0.56
				var cloth := _g(tones[i])
				var pale := _g(tones[i].darkened(0.18))
				var last := Vector3(0.05, top, 0)
				for k in 3:
					var next := Vector3(0.05 + (k + 1) * 0.36, top - 0.06 * (k + 1), 0.13 * sin((k + 1) * 1.9 + i))
					var drop := Vector3.DOWN * (0.46 - 0.05 * k)
					for flip in [false, true]:
						var one := next if flip else last
						var two := last if flip else next
						b.tri(one, two, one + drop, cloth, cloth, pale, 0.03, 0.06, 0.06)
						b.tri(two, two + drop, one + drop, cloth, pale, pale, 0.06, 0.08, 0.06)
					last = next
		"windmill":
			b.shaft(Vector3(0, -0.1, 0), Vector3(0, 0.5, 0), 1.75, 1.62, 10, _g(STONE.darkened(0.25)), _g(STONE.darkened(0.05)))
			b.shaft(Vector3(0, 0.5, 0), Vector3(0, 4.4, 0), 1.55, 1.02, 10, _g(Color(0.68, 0.53, 0.4).darkened(0.12)), _g(Color(0.76, 0.62, 0.47)))
			for i in 5:
				var turn := TAU * i / 5.0 + 0.6
				b.shaft(Vector3(sin(turn) * 1.6, 0.5, cos(turn) * 1.6), Vector3(sin(turn) * 1.05, 4.4, cos(turn) * 1.05), 0.09, 0.08, 4, _g(TIMBER), _g(TIMBER))
			b.shaft(Vector3(0, 4.35, 0), Vector3(0, 4.55, 0), 1.25, 1.3, 10, _g(TIMBER), _g(TIMBER))
			b.shaft(Vector3(0, 4.5, 0), Vector3(0, 5.8, 0), 1.35, 0.12, 10, _g(Color(0.42, 0.28, 0.22).darkened(0.1)), _g(Color(0.55, 0.36, 0.27)), 0.1)
			_door(b, Vector3(0, 0.1, 1.62))
			_window(b, Vector3(0, 3.0, 1.26), 0.0)
			b.shaft(Vector3(0, 4.1, 0.9), Vector3(0, 4.1, 1.72), 0.13, 0.11, 6, _g(TIMBER.darkened(0.2)), _g(TIMBER))
		"windmill_blades":
			b.shaft(Vector3(0, 0, -0.08), Vector3(0, 0, 0.12), 0.24, 0.2, 8, _g(TIMBER.darkened(0.2)), _g(TIMBER))
			for i in 4:
				var way := Basis(Vector3(0, 0, 1), TAU * i / 4.0)
				b.box(way * Vector3(0, 1.35, 0), Vector3(0.1, 2.7, 0.08), _g(TIMBER), way)
				for k in 5:
					b.box(way * Vector3(0.34, 0.75 + k * 0.44, 0), Vector3(0.62, 0.05, 0.05), _g(TIMBER.lightened(0.1)), way)
				b.box(way * Vector3(0.36, 1.64, -0.02), Vector3(0.56, 2.0, 0.03), _g(Color(0.86, 0.79, 0.65)), way)
		"sunflowers":
			for i in 9:
				var at := Vector3((i % 3 - 1) * 0.75 + b.rng.randf_range(-0.15, 0.15), 0, (i / 3 - 1) * 0.7 + b.rng.randf_range(-0.15, 0.15))
				var tall := b.rng.randf_range(1.1, 1.6)
				var head := at + Vector3(b.rng.randf_range(-0.08, 0.08), tall, 0.1)
				b.shaft(at, head, 0.045, 0.035, 4, _g(LEAF.darkened(0.2)), _g(LEAF))
				for k in 2:
					b.ball(at + Vector3((k * 2 - 1) * 0.2, tall * (0.4 + k * 0.2), 0), Vector3(0.2, 0.05, 0.12), _g(LEAF.darkened(0.15)), _g(LEAF.lightened(0.1)), 6, 3)
				var way := Vector3(0.25, 0.45, 0.85).normalized()
				b.shaft(head, head + way * 0.05, 0.3, 0.27, 9, _g(Color(0.88, 0.6, 0.18)), _g(Color(0.96, 0.75, 0.26), 0.05))
				b.shaft(head + way * 0.04, head + way * 0.1, 0.15, 0.12, 8, _g(Color(0.32, 0.2, 0.12)), _g(Color(0.4, 0.26, 0.15)))
		"greenhouse":
			# 유리 돔 속에 빛나는 싹
			b.shaft(Vector3.ZERO, Vector3(0, 0.45, 0), 1.95, 1.85, 12, _g(STONE.darkened(0.25)), _g(STONE.darkened(0.05)))
			b.shaft(Vector3(0, 0.44, 0), Vector3(0, 0.5, 0), 1.7, 1.7, 12, _g(Color(0.26, 0.2, 0.15)), _g(Color(0.3, 0.24, 0.17)))
			for i in 8:
				var turn := TAU * i / 8.0
				var rib: Array[Vector3] = []
				for k in 5:
					var up := k / 4.0 * PI * 0.5
					rib.append(Vector3(sin(turn) * cos(up) * 1.8, 0.45 + sin(up) * 2.2, cos(turn) * cos(up) * 1.8))
				b.limb(rib, [0.06, 0.055, 0.05, 0.05, 0.05] as Array[float], 4, _g(Color(0.5, 0.42, 0.3)), _g(Color(0.66, 0.56, 0.4)))
			for ring: float in [0.62, 1.05]:
				var last := Vector3(0, 0.45 + sin(ring) * 2.2, cos(ring) * 1.8)
				for i in range(1, 13):
					var turn := TAU * i / 12.0
					var next := Vector3(sin(turn) * cos(ring) * 1.8, last.y, cos(turn) * cos(ring) * 1.8)
					b.shaft(last, next, 0.04, 0.04, 4, _g(Color(0.6, 0.5, 0.36)), _g(Color(0.6, 0.5, 0.36)))
					last = next
			b.limb([Vector3(0, 0.45, 0), Vector3(0.1, 1.1, 0), Vector3(-0.05, 1.7, 0.05)] as Array[Vector3], [0.14, 0.1, 0.06] as Array[float], 5, _g(BARK), _g(LEAF.lightened(0.1)))
			for i in 7:
				var turn := TAU * i / 6.0
				var out := Vector3(sin(turn), 0, cos(turn)) * (0.0 if i == 6 else 0.5)
				b.ball(out + Vector3(0, 1.95 if i == 6 else 1.6, 0), Vector3(0.36, 0.26, 0.36), _g(Color(0.24, 0.5, 0.34), 0.25), _g(Color(0.5, 0.95, 0.66), 0.75), 7, 4)
			for i in 8:
				var turn := TAU * (i + 0.5) / 8.0
				b.ball(Vector3(sin(turn) * 1.2, 0.6, cos(turn) * 1.2), Vector3(0.2, 0.22, 0.2), _g(LEAF.darkened(0.2)), _g(Color(0.55, 0.85, 0.6), 0.4), 6, 4)
		"bell_tower":
			b.box(Vector3(0, 0.3, 0), Vector3(2.8, 0.6, 2.8), _g(STONE.darkened(0.2)))
			b.box(Vector3(0, 0.75, 0), Vector3(2.3, 0.34, 2.3), _g(STONE))
			for row in 6:
				b.box(Vector3(0, 1.2 + row * 0.56, 0), Vector3(1.9 - row * 0.05, 0.54, 1.9 - row * 0.05), _g(STONE.lightened(0.05).darkened(b.rng.randf() * 0.16)))
			_door(b, Vector3(0, 0.9, 1.0))
			_window(b, Vector3(0, 3.6, 0.86), 0.0, 1.2)
			b.box(Vector3(0, 4.55, 0), Vector3(2.2, 0.2, 2.2), _g(TIMBER))
			for x in [-0.85, 0.85]:
				for z in [-0.85, 0.85]:
					b.box(Vector3(x, 5.3, z), Vector3(0.2, 1.5, 0.2), _g(TIMBER.lightened(0.06)))
			b.box(Vector3(0, 6.05, 0), Vector3(2.3, 0.16, 2.3), _g(TIMBER))
			b.shaft(Vector3(0, 6.1, 0), Vector3(0, 7.5, 0), 1.7, 0.08, 4, _g(SLATE), _g(SLATE.lightened(0.12)), 0.0)
			b.shaft(Vector3(0, 5.0, 0), Vector3(0, 5.6, 0), 0.52, 0.24, 9, _g(Color(0.6, 0.45, 0.22)), _g(Color(0.8, 0.63, 0.34), 0.1))
			b.ball(Vector3(0, 5.6, 0), Vector3(0.25, 0.18, 0.25), _g(Color(0.7, 0.54, 0.28)), _g(Color(0.85, 0.68, 0.38), 0.1), 8, 4)
			b.ball(Vector3(0, 4.95, 0), Vector3.ONE * 0.1, _g(Color(0.3, 0.24, 0.16)), _g(Color(0.35, 0.28, 0.18)), 6, 4)
			for i in 5:
				var turn := TAU * i / 5.0
				b.shaft(Vector3(0, 7.8, 0), Vector3(sin(turn) * 0.46, 7.8 + cos(turn) * 0.46, 0), 0.13, 0.0, 4, _g(Color(1.0, 0.86, 0.5), 1.2), _g(Color(1.0, 0.95, 0.75), 1.6))
		"easel":
			# 여백을 채우는 중인 그림: 노을 아래 다섯 마을
			for foot: Vector3 in [Vector3(-0.7, 0, 0.3), Vector3(0.7, 0, 0.3), Vector3(0, 0, -0.8)]:
				b.shaft(foot, Vector3(foot.x * 0.2, 2.35, 0), 0.05, 0.04, 5, _g(TIMBER.darkened(0.1)), _g(TIMBER.lightened(0.08)))
			b.box(Vector3(0, 0.82, 0.2), Vector3(1.8, 0.08, 0.2), _g(TIMBER.lightened(0.1)))
			var lean := Basis(Vector3.RIGHT, -0.14)
			b.box(Vector3(0, 1.5, 0.12), Vector3(1.9, 1.34, 0.07), _g(TIMBER.darkened(0.2)), lean)
			b.box(Vector3(0, 1.5, 0.16), Vector3(1.76, 1.2, 0.06), _g(Color(0.9, 0.86, 0.76)), lean)
			for band: Array in [[1.86, 0.36, Color(0.86, 0.55, 0.4)], [1.6, 0.2, Color(0.92, 0.75, 0.5)], [1.38, 0.24, Color(0.42, 0.5, 0.42)]]:
				b.box(Vector3(-0.14, band[0], 0.2 - (band[0] - 1.5) * 0.14), Vector3(1.4, band[1], 0.03), _g(band[2]), lean)
			for i in 5:
				b.box(Vector3(-0.72 + i * 0.27, 1.47 + 0.05 * (i % 2), 0.24), Vector3(0.12, 0.12, 0.03), _g(WARM, 0.8), lean)
			b.shaft(Vector3(1.15, 0, 0.5), Vector3(1.15, 0.5, 0.5), 0.26, 0.24, 7, _g(TIMBER), _g(TIMBER.lightened(0.1)))
			for i in 3:
				b.ball(Vector3(1.05 + 0.1 * i, 0.55, 0.42 + 0.1 * (i % 2)), Vector3(0.09, 0.06, 0.09), _g([Color(0.75, 0.3, 0.26), Color(0.3, 0.45, 0.66), Color(0.9, 0.75, 0.35)][i]), _g([Color(0.75, 0.3, 0.26), Color(0.3, 0.45, 0.66), Color(0.9, 0.75, 0.35)][i]), 6, 3)
		"hero_plinth":
			# 이름의 뜰의 대좌. 이름판은 앞(+Z)에 있다.
			b.shaft(Vector3(0, -0.1, 0), Vector3(0, 0.2, 0), 0.98, 0.94, 8, _g(STONE.darkened(0.3)), _g(STONE.darkened(0.12)))
			b.shaft(Vector3(0, 0.2, 0), Vector3(0, 0.72, 0), 0.76, 0.7, 8, _g(STONE.darkened(0.16)), _g(STONE))
			b.shaft(Vector3(0, 0.72, 0), Vector3(0, 0.86, 0), 0.86, 0.82, 8, _g(STONE.darkened(0.05)), _g(STONE.lightened(0.08)))
			b.box(Vector3(0, 0.46, 0.7), Vector3(0.7, 0.26, 0.1), _g(WARM.darkened(0.45)))
		"name_stone":
			# 뜰 한가운데, 아무 이름도 새기지 않은 돌
			b.shaft(Vector3(0, -0.1, 0), Vector3(0, 0.24, 0), 1.25, 1.15, 10, _g(STONE.darkened(0.3)), _g(STONE.darkened(0.1)))
			b.box(Vector3(0, 1.45, 0), Vector3(1.1, 2.5, 0.42), _g(STONE.lightened(0.04)), Basis(Vector3(0, 0, 1), 0.03))
			b.box(Vector3(0, 2.72, 0), Vector3(1.3, 0.24, 0.6), _g(STONE.darkened(0.08)), Basis(Vector3(0, 0, 1), 0.03))
			for i in 5:
				b.box(Vector3(0, 2.1 - i * 0.3, 0.22), Vector3(0.62 - 0.08 * (i % 3), 0.05, 0.03), _g(BLUE, 0.7))
		"plinth":
			# 채집하거나 살펴볼 것을 알리는 낮은 돌.
			b.shaft(Vector3.ZERO, Vector3(0, 0.35, 0), 0.6, 0.46, 7, _g(STONE.darkened(0.2)), _g(STONE))
		"garden":
			for row in 3:
				b.mound(0.5, 0.2, 7, _g(Color(0.25, 0.19, 0.15)), _g(Color(0.33, 0.25, 0.19)), Vector3(-1.0 + row, 0, 0))
				b.box(Vector3(-1.0 + row, 0.08, 0), Vector3(0.7, 0.2, 3.2), _g(Color(0.3, 0.22, 0.17)))
				for i in 5:
					b.ball(Vector3(-1.0 + row, 0.32, -1.3 + i * 0.65), Vector3(0.2, 0.24, 0.2), _g(LEAF.darkened(0.3)), _g(LEAF.lightened(0.1 * row)), 6, 4)
		"hay":
			b.shaft(Vector3(0, 0, 0), Vector3(0, 1.1, 0), 1.0, 0.9, 10, _g(STRAW.darkened(0.25)), _g(STRAW))
			b.shaft(Vector3(0, 1.1, 0), Vector3(0, 1.7, 0), 1.05, 0.1, 10, _g(STRAW.darkened(0.1)), _g(STRAW.lightened(0.1)))
		"water_wheel":
			for i in 12:
				var a0 := TAU * i / 12.0
				var a1 := TAU * (i + 1) / 12.0
				for z in [-0.35, 0.35]:
					b.shaft(Vector3(cos(a0) * 1.6, 1.4 + sin(a0) * 1.6, z), Vector3(cos(a1) * 1.6, 1.4 + sin(a1) * 1.6, z), 0.07, 0.07, 4, _g(TIMBER), _g(TIMBER))
				b.box(Vector3(cos(a0) * 1.55, 1.4 + sin(a0) * 1.55, 0), Vector3(0.36, 0.06, 0.8), _g(TIMBER.lightened(0.15)), Basis(Vector3(0, 0, 1), a0))
		_:
			return false
	return true
