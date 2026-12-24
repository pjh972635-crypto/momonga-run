extends SceneTree
## 열린 세계를 굽는다. godot --headless -s tools/bake_world.gd
## 결과: resources/world/world.res, assets/world/world_color.png

const G := WorldData.GRID
const TEXEL := 0.5
const TOWARD_CAMERA := Vector2(0.7071, 0.7071)

const TONES: Dictionary[StringName, Dictionary] = {
	&"meadow": {"a": Color(0.33, 0.37, 0.25), "b": Color(0.42, 0.43, 0.29), "path": Color(0.5, 0.42, 0.31), "rock": Color(0.36, 0.36, 0.35)},
	&"grave": {"a": Color(0.31, 0.33, 0.29), "b": Color(0.39, 0.39, 0.34), "path": Color(0.4, 0.37, 0.33), "rock": Color(0.31, 0.32, 0.34)},
	&"snow": {"a": Color(0.72, 0.78, 0.84), "b": Color(0.83, 0.87, 0.91), "path": Color(0.5, 0.52, 0.55), "rock": Color(0.42, 0.47, 0.55)},
	&"coast": {"a": Color(0.4, 0.43, 0.34), "b": Color(0.55, 0.53, 0.44), "path": Color(0.62, 0.55, 0.42), "rock": Color(0.4, 0.44, 0.44)},
	&"void": {"a": Color(0.27, 0.24, 0.34), "b": Color(0.35, 0.3, 0.43), "path": Color(0.36, 0.31, 0.43), "rock": Color(0.2, 0.17, 0.27)},
	&"dust": {"a": Color(0.45, 0.4, 0.32), "b": Color(0.54, 0.48, 0.38), "path": Color(0.58, 0.48, 0.36), "rock": Color(0.43, 0.34, 0.29)},
	&"ash": {"a": Color(0.33, 0.29, 0.28), "b": Color(0.42, 0.36, 0.34), "path": Color(0.46, 0.38, 0.33), "rock": Color(0.3, 0.22, 0.2)},
	&"grove": {"a": Color(0.25, 0.31, 0.23), "b": Color(0.33, 0.38, 0.27), "path": Color(0.37, 0.31, 0.24), "rock": Color(0.26, 0.26, 0.22)},
	&"star": {"a": Color(0.3, 0.33, 0.44), "b": Color(0.38, 0.4, 0.52), "path": Color(0.5, 0.5, 0.62), "rock": Color(0.3, 0.31, 0.43)},
	&"ink": {"a": Color(0.5, 0.49, 0.45), "b": Color(0.62, 0.6, 0.55), "path": Color(0.75, 0.72, 0.65), "rock": Color(0.27, 0.27, 0.28)},
}
## 나무(막힌 곳), 낮은 것(가장자리), 풀(걷는 곳)
const GROWS: Dictionary[StringName, Dictionary] = {
	&"meadow": {"tall": {"oak": 3.0, "oak_gold": 1.0, "pine": 1.0, "crag": 0.5}, "low": {"bush": 3.0, "boulder": 1.0, "flowers": 1.0}, "grass": {"tuft": 12.0, "flowers": 1.0, "flowers_red": 0.4}, "lush": 0.55},
	&"grave": {"tall": {"dead_tree": 2.0, "pine": 1.5, "crag": 1.0}, "low": {"bush_dry": 1.5, "boulder": 1.4, "grave_broken": 0.6}, "grass": {"tuft_dry": 10.0, "tuft": 3.0, "grave_broken": 0.12}, "lush": 0.34},
	&"snow": {"tall": {"pine_snow": 4.0, "crag_snow": 1.0}, "low": {"boulder_snow": 1.4, "bush_snow": 1.4, "ice_crystal": 0.35}, "grass": {"tuft_snow": 6.0, "snow_drift": 1.2}, "lush": 0.24},
	&"coast": {"tall": {"wind_pine": 2.4, "crag": 1.0, "oak": 0.6}, "low": {"boulder": 1.6, "reed": 2.4, "bush": 0.8}, "grass": {"tuft_dry": 6.0, "reed": 0.5, "tuft": 3.0}, "lush": 0.34},
	&"void": {"tall": {"void_tree": 2.0, "crag_dark": 1.8, "void_crystal": 0.5}, "low": {"boulder_dark": 1.6, "void_shards": 1.0}, "grass": {"tuft_void": 6.0, "void_shards": 0.35}, "lush": 0.3},
	&"dust": {"tall": {"dead_tree": 1.4, "crag_warm": 1.2, "oak_gold": 1.2}, "low": {"boulder_warm": 1.5, "bush_dry": 2.0}, "grass": {"tuft_dry": 10.0}, "lush": 0.42},
	&"ash": {"tall": {"char_tree": 2.0, "crag_warm": 1.6}, "low": {"magma_rock": 0.7, "boulder_warm": 1.2, "ash_dune": 0.7}, "grass": {"tuft_ash": 7.0, "cinder_rocks": 1.0}, "lush": 0.24},
	&"grove": {"tall": {"giant_mushroom": 1.0, "oak": 2.4, "pine_tall": 1.0}, "low": {"fern": 3.0, "mushrooms": 1.4, "bush": 1.2, "root_knot": 0.4}, "grass": {"tuft_glow": 5.0, "tuft": 5.0, "fern": 1.0, "mushrooms": 0.5}, "lush": 0.62},
	&"star": {"tall": {"crag_dark": 1.6, "pine": 1.4, "origin_pillar": 0.25}, "low": {"star_shards": 0.8, "boulder_dark": 1.4}, "grass": {"tuft_star": 8.0, "star_shards": 0.25}, "lush": 0.36},
	&"ink": {"tall": {"bamboo": 3.0, "ink_pine": 1.4, "crag": 0.6}, "low": {"ink_stone": 0.8, "boulder": 0.6, "bamboo": 0.6}, "grass": {"tuft_ink": 7.0, "ink_blot": 0.5}, "lush": 0.26},
}
const NO_SHADOW: Array[String] = ["tuft", "tuft_dry", "tuft_snow", "tuft_void", "tuft_ash", "tuft_glow", "tuft_star", "tuft_ink", "flowers", "flowers_red", "flowers_blue", "snow_drift", "ink_blot", "void_shards", "cinder_rocks", "star_shards", "fern", "mushrooms", "lotus"]

var noise := FastNoiseLite.new()
var fine := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()
## 길의 토막: ax, ay, bx, by
var roads: Array[PackedVector2Array] = []
var glades := WorldPlan.wild_spots()
var data := WorldData.new()
var batches := {}


func _init() -> void:
	noise.seed = 7
	noise.frequency = 0.022
	fine.seed = 21
	fine.frequency = 0.11
	rng.seed = 4242
	for road in WorldPlan.ROADS:
		roads.append(WorldPlan.road_points(road))
	var began := Time.get_ticks_msec()
	_fields()
	_ground()
	_fence()
	_scatter()
	_paint()
	DirAccess.make_dir_recursive_absolute("res://resources/world")
	print("save ", ResourceSaver.save(data, "res://resources/world/world.res", ResourceSaver.FLAG_COMPRESS))
	print("columns=%d rows=%d chunks=%d scatter=%d trunks=%d fence=%d  %.1fs" % [data.columns, data.rows, data.ground.size(), data.scatter.size(), data.trunks.size(), data.fence.size() / 6, (Time.get_ticks_msec() - began) * 0.001])
	quit()


func _road_gap(p: Vector2) -> float:
	return p.distance_to(_road_near(p))


func _road_near(p: Vector2) -> Vector2:
	var best := INF
	var out := p
	for line in roads:
		for i in line.size() - 1:
			var spot := Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])
			var gap := p.distance_squared_to(spot)
			if gap < best:
				best = gap
				out = spot
	return out


## 길과 다른 물건을 피해 비켜난 자리.
func _nudge(p: Vector2, wide: float, taken: Array[Vector3]) -> Vector2:
	for i in 60:
		var push := Vector2.ZERO
		var road := _road_near(p)
		if p.distance_to(road) < wide + 0.7:
			push += (p - road).normalized()
		for t in taken:
			var gap := p - Vector2(t.x, t.y)
			if gap.length() < t.z + wide + 0.2:
				push += gap.normalized()
		if push == Vector2.ZERO:
			break
		p += push.normalized() * 0.2 + Vector2(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.05, 0.05))
	return p


## 바다까지 들어간 깊이. 0보다 크면 바다다.
func _sea(p: Vector2) -> float:
	var coast := -122.0 + noise.get_noise_2d(p.y * 1.4, 500.0) * 22.0 - 0.09 * (p.y - 20.0)
	return coast - p.x if p.y > -48.0 else coast - p.x - (-48.0 - p.y) * 1.4


func _walk_at(p: Vector2) -> float:
	var open := 6.4 - _road_gap(p)
	for id in WorldPlan.PLACES:
		open = maxf(open, WorldPlan.PLACES[id].radius - p.distance_to(WorldPlan.PLACES[id].pos))
	for glade in glades:
		open = maxf(open, WorldPlan.GLADE - p.distance_to(glade[0]))
	open += noise.get_noise_2d(p.x * 3.0, p.y * 3.0) * 2.4
	# 세계의 끝
	var rect := WorldPlan.RECT.grow(-8.0)
	open = minf(open, minf(minf(p.x - rect.position.x, rect.end.x - p.x), minf(p.y - rect.position.y, rect.end.y - p.y)))
	return open


func _fields() -> void:
	data.columns = int(WorldPlan.RECT.size.x / G) + 1
	data.rows = int(WorldPlan.RECT.size.y / G) + 1
	data.heights.resize(data.columns * data.rows)
	data.walk.resize(data.columns * data.rows)
	for y in data.rows:
		for x in data.columns:
			var p := WorldPlan.RECT.position + Vector2(x, y) * G
			var open := _walk_at(p)
			data.walk[y * data.columns + x] = open
			var total := 0.0
			var tall := 0.0
			var near := 1.0
			for id in WorldPlan.PLACES:
				var place := WorldPlan.PLACES[id]
				var far: float = maxf(p.distance_to(place.pos) - place.radius * 0.75, 0.0)
				var pull := 1.0 / pow(far + 1.0, 2.6)
				total += pull
				tall += place.height * pull
				near = minf(near, far / 9.0)
			tall /= total
			tall += near * (noise.get_noise_2dv(p) * 3.4 + fine.get_noise_2dv(p) * 0.35)
			var out := clampf(-open, 0.0, 24.0)
			var sea := _sea(p)
			# 바다 쪽은 가라앉고, 뭍은 언덕으로 솟는다.
			var rise := smoothstep(0.0, 14.0, out) * (4.0 + 3.0 * noise.get_noise_2d(p.x * 2.0 + 90.0, p.y * 2.0)) + smoothstep(1.0, 5.0, out) * fine.get_noise_2d(p.x * 1.5, p.y * 1.5) * 1.6
			var sink := -6.0 - tall
			var wet := smoothstep(-8.0, 3.0, sea) * smoothstep(0.0, 5.0, out)
			data.heights[y * data.columns + x] = tall + lerpf(rise, sink, wet)


func _ground() -> void:
	var n := WorldData.CHUNK
	for y in n:
		for x in n:
			var a := y * (n + 1) + x
			data.ground_index.append_array(PackedInt32Array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]))
	for cy in ceili((data.rows - 1.0) / n):
		for cx in ceili((data.columns - 1.0) / n):
			var points := PackedVector3Array()
			var normals := PackedVector3Array()
			for y in n + 1:
				for x in n + 1:
					var i := mini(cx * n + x, data.columns - 1)
					var j := mini(cy * n + y, data.rows - 1)
					var p := WorldPlan.RECT.position + Vector2(i, j) * G
					points.append(Vector3(p.x, _h(i, j), p.y))
					normals.append(Vector3(_h(i - 1, j) - _h(i + 1, j), 2.0 * G, _h(i, j - 1) - _h(i, j + 1)).normalized())
			data.ground.append([points, normals])


func _h(i: int, j: int) -> float:
	return data.heights[clampi(j, 0, data.rows - 1) * data.columns + clampi(i, 0, data.columns - 1)]


## 걸을 수 있는 곳의 테두리를 따라 벽을 세운다(마칭 스퀘어).
func _fence() -> void:
	for y in data.rows - 1:
		for x in data.columns - 1:
			var values: Array[float] = []
			var corners: Array[Vector2] = []
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				values.append(data.walk[(y + step.y) * data.columns + x + step.x])
				corners.append(WorldPlan.RECT.position + Vector2(x + step.x, y + step.y) * G)
			var cuts: Array[Vector2] = []
			for k in 4:
				var next := (k + 1) % 4
				if (values[k] > 0.0) != (values[next] > 0.0):
					cuts.append(corners[k].lerp(corners[next], values[k] / (values[k] - values[next])))
			for k in range(0, cuts.size() - 1, 2):
				var a := cuts[k]
				var c := cuts[k + 1]
				var low_a := Vector3(a.x, -1, a.y)
				var low_c := Vector3(c.x, -1, c.y)
				var up := Vector3(0, 5, 0)
				data.fence.append_array(PackedVector3Array([low_a, low_c, low_c + up, low_a, low_c + up, low_a + up]))


func _biome(p: Vector2, wobble := 9.0) -> StringName:
	var at := p + Vector2(noise.get_noise_2d(p.x * 2.4, p.y * 2.4 + 300.0), noise.get_noise_2d(p.x * 2.4 + 700.0, p.y * 2.4)) * wobble
	var best := INF
	var out: StringName = &"meadow"
	for id in WorldPlan.PLACES:
		var gap: float = at.distance_to(WorldPlan.PLACES[id].pos) - WorldPlan.PLACES[id].radius
		if gap < best:
			best = gap
			out = WorldPlan.PLACES[id].biome
	return out


func _choose(table: Dictionary) -> String:
	var total := 0.0
	for weight: float in table.values():
		total += weight
	var roll := rng.randf() * total
	for key: String in table:
		roll -= table[key]
		if roll < 0.0:
			return key
	return table.keys()[0]


func _place(piece: String, p: Vector2, angle: float, size: float, sink := 0.0, tone := Color.WHITE) -> void:
	var chunk := Vector2i(((p - WorldPlan.RECT.position) / (G * WorldData.CHUNK)).floor())
	var key := "%d,%d/%s" % [chunk.x, chunk.y, piece]
	var pos := Vector3(p.x, data.height(p) - sink, p.y)
	batches.get_or_add(key, {"piece": piece, "items": []}).items.append([Transform3D(Basis(Vector3.UP, angle).scaled(Vector3.ONE * size), pos), tone])


func _solid(piece: String, p: Vector2, angle: float, size: float) -> void:
	var solid: Variant = WorldSites.SOLID.get(piece)
	if solid is float:
		data.trunks.append(Vector3(p.x, p.y, solid * size))
	elif solid is Vector2:
		# 상자는 원기둥 자리에 넣을 수 없어 z를 음수로 적고 다음 칸에 반쪽 크기와 각도를 쓴다.
		data.trunks.append(Vector3(p.x, p.y, -1.0))
		data.trunks.append(Vector3(solid.x * size, solid.y * size, angle))


func _scatter() -> void:
	var taken: Array[Vector3] = []
	for id in WorldPlan.PLACES:
		var middle: Vector2 = WorldPlan.PLACES[id].pos
		var items: Array = WorldSites.SITES[id].duplicate()
		items.push_front(["waystone", WorldPlan.PLACES[id].stone.x, WorldPlan.PLACES[id].stone.y, 0])
		for item: Array in items:
			var p := middle + Vector2(item[1], item[2])
			var angle := deg_to_rad(item[3])
			var solid: Variant = WorldSites.SOLID.get(item[0])
			var wide: float = maxf(solid.x, solid.y) if solid is Vector2 else solid if solid is float else 0.6
			if solid and not item[0] in ["campfire", "well", "hero_plinth", "name_stone"] and not String(item[0]).begins_with("gate_"):
				p = _nudge(p, wide, taken)
			_place(item[0], p, angle, 1.0, 0.04)
			_solid(item[0], p, angle, 1.0)
			if not data.spots.has("%s/%s" % [id, item[0]]):
				data.spots["%s/%s" % [id, item[0]]] = p
			taken.append(Vector3(p.x, p.y, wide))
			if _walk_at(p) < -1.5 or solid and _road_gap(p) < 1.0 and not item[0] in ["campfire", "well"] and not String(item[0]).begins_with("gate_"):
				print("자리 확인: ", id, " ", item, " %.1f %.1f" % [_walk_at(p), _road_gap(p)])
	# 나중에 돌아올 것들의 자리를 비워 둔다.
	for region in WorldSites.GROWTH:
		var plan := WorldSites.GROWTH[region]
		var rows := []
		for item: Array in plan.pieces:
			var solid: Variant = WorldSites.SOLID.get(item[0])
			var wide: float = maxf(solid.x, solid.y) if solid is Vector2 else solid if solid is float else 0.6
			var p: Vector2 = WorldPlan.PLACES[plan.place].pos + Vector2(item[1], item[2])
			if solid:
				p = _nudge(p, wide, taken)
			rows.append([item[0], p, deg_to_rad(item[3])])
			taken.append(Vector3(p.x, p.y, wide))
			if _walk_at(p) < 0.0 or solid and _road_gap(p) < wide + 0.4:
				print("돌아올 자리 확인: ", region, " ", item, " %.1f %.1f" % [_walk_at(p), _road_gap(p)])
		data.growth[region] = rows
	for id in WorldPlan.POOLS:
		var middle: Vector2 = WorldPlan.PLACES[id].pos + WorldPlan.POOLS[id].at
		taken.append(Vector3(middle.x, middle.y, WorldPlan.POOLS[id].radius))
	var clear := func(p: Vector2, gap: float) -> bool:
		return taken.all(func(t: Vector3) -> bool: return p.distance_to(Vector2(t.x, t.y)) > t.z + gap)
	# 막힌 언덕의 나무와 바위
	var step := 3.7
	for y in int(WorldPlan.RECT.size.y / step):
		for x in int(WorldPlan.RECT.size.x / step):
			var p := WorldPlan.RECT.position + (Vector2(x, y) + Vector2(rng.randf_range(0.1, 0.9), rng.randf_range(0.1, 0.9))) * step
			var open := data.openness(p)
			var tall := data.height(p)
			if tall < WorldPlan.SEA + 0.3 or open < -26.0:
				continue
			var grows := GROWS[_biome(p)]
			var tone := Color.WHITE.darkened(rng.randf() * 0.16)
			if open < -1.6:
				if rng.randf() > (0.86 if open > -14.0 else 0.5) or not clear.call(p, 1.4):
					continue
				# 카메라와 길 사이에는 키 큰 것을 드물게 둔다.
				var screens := data.openness(p - TOWARD_CAMERA * 5.0) > 0.0
				var piece := _choose(grows.low if screens and rng.randf() < 0.75 or open > -2.6 else grows.tall)
				_place(piece, p, rng.randf() * TAU, rng.randf_range(0.85, 1.35), 0.12, tone)
				taken.append(Vector3(p.x, p.y, 0.8))
			elif open < 1.8 and rng.randf() < 0.4 and _road_gap(p) > 3.0 and clear.call(p, 1.2):
				var piece := _choose(grows.low)
				var size := rng.randf_range(0.7, 1.05)
				_place(piece, p, rng.randf() * TAU, size, 0.08, tone)
				if String(piece).begins_with("boulder"):
					_solid(piece, p, 0.0, size)
				taken.append(Vector3(p.x, p.y, 0.7))
			elif open > 4.0 and rng.randf() < 0.05 and _road_gap(p) > 5.0 and clear.call(p, 2.4) and _outside(p):
				var piece := _choose(grows.tall)
				var size := rng.randf_range(0.85, 1.1)
				_place(piece, p, rng.randf() * TAU, size, 0.1, tone)
				_solid(piece, p, 0.0, size)
				taken.append(Vector3(p.x, p.y, 1.0))
	# 풀은 무리지어 난다.
	step = 1.15
	for y in int(WorldPlan.RECT.size.y / step):
		for x in int(WorldPlan.RECT.size.x / step):
			var p := WorldPlan.RECT.position + (Vector2(x, y) + Vector2(rng.randf(), rng.randf())) * step
			var open := data.openness(p)
			if open < -7.0 or data.height(p) < WorldPlan.SEA + 0.5:
				continue
			var grows := GROWS[_biome(p, 5.0)]
			var patch := fine.get_noise_2d(p.x * 0.9, p.y * 0.9) * 0.9 + 0.35
			if rng.randf() > grows.lush * clampf(patch * 1.6, 0.03, 1.0) * (1.0 if open > 0.0 else 0.55) or _road_gap(p) < 1.7 or not _off_plaza(p) or not clear.call(p, 0.1):
				continue
			_place(_choose(grows.grass), p, rng.randf() * TAU, rng.randf_range(0.8, 1.35), 0.02, Color.WHITE.darkened(rng.randf() * 0.25))
	for key: String in batches:
		var batch: Dictionary = batches[key]
		var buffer := PackedFloat32Array()
		var box := AABB(batch.items[0][0].origin, Vector3.ZERO)
		for item: Array in batch.items:
			var t: Transform3D = item[0]
			var c: Color = item[1]
			buffer.append_array(PackedFloat32Array([t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y, t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z, c.r, c.g, c.b, 1.0, 0.0, t.origin.y, 1.0, 0.0]))
			box = box.expand(t.origin)
		data.scatter.append([WorldSites.mesh_name(batch.piece), batch.items.size(), buffer, box.grow(9.0 if batch.piece.begins_with("gate_") else 5.5), not batch.piece in NO_SHADOW])


func _outside(p: Vector2) -> bool:
	for id in WorldPlan.PLACES:
		if p.distance_to(WorldPlan.PLACES[id].pos) < WorldPlan.PLACES[id].radius + 1.0:
			return false
	return not glades.any(func(g: Array) -> bool: return p.distance_to(g[0]) < WorldPlan.GLADE - 1.5)


func _plaza(id: StringName) -> float:
	return {&"guild": 7.5, &"frost_village": 4.6, &"harbour": 4.8, &"ash_inn": 5.0, &"moss": 3.8}.get(id, 0.0)


func _off_plaza(p: Vector2) -> bool:
	for id in WorldPlan.PLACES:
		if p.distance_to(WorldPlan.PLACES[id].pos) < _plaza(id):
			return false
	return true


## 땅의 빛깔. 알파는 길(1)과 풀밭(0)이다.
func _paint() -> void:
	var wide := int(WorldPlan.RECT.size.x / TEXEL)
	var tall := int(WorldPlan.RECT.size.y / TEXEL)
	var image := Image.create(wide, tall, false, Image.FORMAT_RGBA8)
	var chart := Image.create(wide / 2, tall / 2, false, Image.FORMAT_RGB8)
	for y in tall:
		for x in wide:
			var p := WorldPlan.RECT.position + (Vector2(x, y) + Vector2(0.5, 0.5)) * TEXEL
			var warp := p + Vector2(noise.get_noise_2d(p.x * 2.4, p.y * 2.4 + 300.0), noise.get_noise_2d(p.x * 2.4 + 700.0, p.y * 2.4)) * 9.0 + Vector2(fine.get_noise_2dv(p * 3.0), fine.get_noise_2dv(p * 3.0 + Vector2(99, 0))) * 3.0
			var weights := {}
			var total := 0.0
			for id in WorldPlan.PLACES:
				var gap: float = maxf(warp.distance_to(WorldPlan.PLACES[id].pos) - WorldPlan.PLACES[id].radius * 0.8, 0.0)
				var pull := 1.0 / pow(gap + 2.0, 6.0)
				weights[WorldPlan.PLACES[id].biome] = weights.get(WorldPlan.PLACES[id].biome, 0.0) + pull
				total += pull
			var a := Color(0, 0, 0)
			var b := Color(0, 0, 0)
			var path := Color(0, 0, 0)
			var rock := Color(0, 0, 0)
			for biome: StringName in weights:
				var share: float = weights[biome] / total
				if share < 0.004:
					continue
				a += TONES[biome].a * share
				b += TONES[biome].b * share
				path += TONES[biome].path * share
				rock += TONES[biome].rock * share
			var blot := smoothstep(-0.3, 0.45, fine.get_noise_2d(p.x * 0.8, p.y * 0.8) + 0.4 * fine.get_noise_2d(p.x * 4.0, p.y * 4.0))
			var color := a.lerp(b, blot)
			var open := data.openness(p)
			var h := data.height(p)
			var slope := Vector2(data.height(p + Vector2(1, 0)) - data.height(p - Vector2(1, 0)), data.height(p + Vector2(0, 1)) - data.height(p - Vector2(0, 1))).length() * 0.5
			color = color.lerp(rock, smoothstep(0.42, 0.72, slope + fine.get_noise_2d(p.x * 3.0, p.y * 3.0) * 0.16))
			# 물가의 모래
			color = color.lerp(Color(0.6, 0.55, 0.42), (1.0 - smoothstep(0.2, 1.5, h - WorldPlan.SEA)) * 0.9)
			color = color.darkened(clampf(-open / 40.0, 0.0, 0.22))
			var ragged := fine.get_noise_2d(p.x * 5.0, p.y * 5.0) * 0.5
			var way := 1.0 - smoothstep(1.15, 2.0, _road_gap(p) + ragged) if open > -1.0 else 0.0
			for id in WorldPlan.PLACES:
				var ring := _plaza(id)
				if ring > 0.0:
					way = maxf(way, 1.0 - smoothstep(ring - 0.8, ring + 0.3, p.distance_to(WorldPlan.PLACES[id].pos) + ragged * 1.6))
			color = color.lerp(path, way * 0.92)
			image.set_pixel(x, y, Color(color.r, color.g, color.b, way))
			if x % 2 == 0 and y % 2 == 0:
				# 지도에는 물과 언덕의 그늘을 함께 그린다.
				var shade := clampf(1.0 + (data.height(p + Vector2(-1.5, -1.5)) - data.height(p + Vector2(1.5, 1.5))) * -0.16, 0.6, 1.35)
				var ink := color * shade if h > WorldPlan.SEA else Color(0.14, 0.25, 0.3).lerp(Color(0.3, 0.43, 0.45), smoothstep(-3.0, 0.0, h - WorldPlan.SEA))
				if open < -0.5:
					ink = ink.darkened(0.3)
				chart.set_pixel(x / 2, y / 2, Color(ink.r, ink.g, ink.b, 1.0))
	DirAccess.make_dir_recursive_absolute("res://assets/world")
	image.save_png("res://assets/world/world_color.png")
	chart.save_png("res://assets/world/world_chart.png")
