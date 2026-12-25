class_name DungeonBuilder
extends NavigationRegion3D
## DungeonLayout을 구역(방/통로) 단위의 실제 3D 던전으로 만든다: 메시, 충돌, 조명, 내비게이션.
## 반복되는 조각은 종류별 MultiMesh로 묶어 드로우콜을 줄인다.

const CELL := DungeonLayout.CELL
const SHADER := preload("res://shaders/dungeon.gdshader")
## 셰이더의 reveal 배열 크기와 같아야 한다.
const REVEAL_MAX := 8
const FLAME := preload("res://shaders/flame.gdshader")
const TEXTURE := preload("res://assets/dungeon/dungeon_texture.png")
const DOOR_HALF := 1.0

## 지역의 색을 무시하고 이 색을 쓴다(야영지).
@export var tint := Color.TRANSPARENT

var region: RegionData
var layout: DungeonLayout
## 구역 id -> 시각 요소 묶음. 발견 전에는 숨긴다.
var chunks: Dictionary[int, Node3D] = {}
## 방 id -> 철창들
var gates: Dictionary[int, Array] = {}

var _rng := RandomNumberGenerator.new()
var _batches: Dictionary[String, Array] = {}
var _material := ShaderMaterial.new()
var _prop_material := RegionProps.material()
var _reveal: PackedVector4Array = []
const SHADOW_LIGHTS := 2

var _body: StaticBody3D
## 2층의 낭떠러지. 낮은 쪽에 선 이만 막는다.
var _ledges: StaticBody3D
var _chunk: Node3D
var _lights: Array[OmniLight3D] = []
var _light_base: Array[float] = []
## 그림자를 만들 수 있는 조명과, 지금 만들고 있는 조명.
var _casters: Array[OmniLight3D] = []
var _near: Array[OmniLight3D] = []
var _shadow_wait := 0.0
var _clock := 0.0
var _light_color := Color.WHITE


func build(dungeon_layout: DungeonLayout, build_seed: int, place: RegionData = null) -> void:
	layout = dungeon_layout
	region = place if place else Database.region(&"crypt")
	_rng.seed = build_seed
	_material.shader = SHADER
	_reveal.resize(REVEAL_MAX)
	_material.set_shader_parameter(&"albedo_tex", TEXTURE)
	_material.set_shader_parameter(&"tint", tint if tint.a > 0.0 else region.tint)
	_material.set_shader_parameter(&"saturation", region.saturation)
	_material.set_shader_parameter(&"cover_color", region.cover_color)
	_material.set_shader_parameter(&"cover_amount", region.cover_amount)
	_material.set_shader_parameter(&"glow_kind", region.glow)
	_material.set_shader_parameter(&"glow_color", region.glow_color)
	_material.set_shader_parameter(&"glow_amount", region.glow_amount)
	_body = StaticBody3D.new()
	_body.collision_layer = MeleeQuery.WORLD
	_body.collision_mask = 0
	add_child(_body)
	_ledges = StaticBody3D.new()
	_ledges.collision_layer = MeleeQuery.LEDGE
	_ledges.collision_mask = 0
	add_child(_ledges)
	Ground.use(layout, get_parent())
	var ids: Array[int] = []
	for room in layout.rooms:
		ids.append(room.id)
	for i in layout.corridors.size():
		ids.append(DungeonLayout.CORRIDOR + i)
	for id in ids:
		var chunk := Node3D.new()
		chunk.name = "Chunk%d" % id
		add_child(chunk)
		chunks[id] = chunk
		_begin_chunk(id)
		_build_floor(id)
		_build_edges(id)
		_build_corners(id)
		_build_heights(id)
		_build_pits(id)
		if id < DungeonLayout.CORRIDOR:
			_decorate(layout.rooms[id])
		_flush()
		# 이제부터 이 구역에 놓이는 것은 그 자리의 높이로 올라간다.
		chunk.set_meta(&"ground", true)


## 어두운 지역에 맞춘 소품을 밝은 무대에서도 알아보게 한다.
func brighten(amount: float) -> void:
	_prop_material.set_shader_parameter(&"enchant", Vector3.ONE * amount)


## 지어 둔 방에 손으로 고른 물건을 더 놓는다: [조각, x, z, 각도, 충돌 반경]
func furnish(id: int, pieces: Array) -> void:
	_begin_chunk(id)
	chunks[id].remove_meta(&"ground")
	for item: Array in pieces:
		var pos := _up(Vector3(item[1], 0, item[2]))
		add_prop(item[0], pos, item[3], item[4])
		if item[0] == "candle_triple":
			_flame(pos + Vector3(0.08, 0.98, 0.03), 0.28)
			_light(pos + Vector3.UP * 1.2, 1.1, 4.5)
		elif item[0] == "gen_camp_fire":
			_flame(pos + Vector3(0.0, 1.05, 0.0), 1.7)
			_flame(pos + Vector3(0.24, 0.72, 0.24), 1.05)
			_light(pos + Vector3.UP * 1.9, 3.4, 11.0)
		elif item[0] in ["gen_campfire", "gen_pyre", "gen_lamp_post"]:
			_light(pos + Vector3.UP * 1.4, 1.8, 7.0)
	_flush()
	chunks[id].set_meta(&"ground", true)


## 이후의 배치가 들어갈 구역을 고른다.
func _begin_chunk(id: int) -> void:
	var home := id if id < DungeonLayout.CORRIDOR else layout.corridors[id - DungeonLayout.CORRIDOR].y
	_light_color = region.light_of(layout.rooms[home].stage)
	_chunk = chunks[id]


## 지어 둔 바닥과 벽의 색을 다른 지역의 것으로 바꾼다.
func repaint(place: RegionData, color: Color) -> void:
	_material.set_shader_parameter(&"tint", color)
	_material.set_shader_parameter(&"glow_kind", place.glow)
	_material.set_shader_parameter(&"glow_color", place.glow_color)
	_material.set_shader_parameter(&"glow_amount", place.glow_amount)
	_material.set_shader_parameter(&"cover_color", place.cover_color)


func reveal(id: int) -> bool:
	if chunks[id].visible:
		return false
	chunks[id].visible = true
	return true


func hide_all() -> void:
	for id in chunks:
		chunks[id].visible = false


## 방 종류에 맞는 소품. 문이 있는 중심선은 비워 둔다.
func _decorate(room: DungeonLayout.Room) -> void:
	for cell in room.pillars:
		add_prop(region.pillar, _at(cell), _rng.randi_range(0, 3) * 90.0, 0.8)
	if room.type == DungeonLayout.RoomType.HUB:
		return
	var half := Vector2(room.rect.size) * 0.5 - Vector2(0.52, 0.52)
	var origin := Vector2(room.rect.position) + Vector2(room.rect.size) * 0.5 - Vector2(0.5, 0.5)
	var placed := 0
	for cell in layout.cells_of(room):
		# 좁은 길목이 될 낭떠러지와 계단 둘레에는 소품을 두지 않는다.
		if placed >= 5 or not layout.is_corner(cell) or layout.near_ledge(cell):
			continue
		placed += 1
		var pos := _at(cell)
		var roll := _rng.randf()
		if roll < 0.62 and region.corner_props:
			var props := region.corner_props.keys()
			var prop: String = props[_rng.randi() % props.size()]
			add_prop(prop, pos, _rng.randf_range(0, 360), region.corner_props[prop])
		elif roll < 0.9:
			add_candles(pos)
	if room.type == DungeonLayout.RoomType.BOSS:
		for side: Vector2 in [Vector2(-1, -0.45), Vector2(-1, 0.45), Vector2(-0.45, -1), Vector2(0.45, -1)]:
			var spot := (origin + half * side) * CELL
			add_candles(_up(Vector3(spot.x, 0, spot.y)))
	_scatter(room)


## 문 앞과 중심선은 비워 두고 바닥 장식을 흩뿌린다.
func _scatter(room: DungeonLayout.Room) -> void:
	var middle := room.macro * DungeonLayout.PITCH
	for cell in layout.cells_of(room):
		if layout.ramps.has(cell):
			continue
		for piece: String in region.scatter:
			if _rng.randf() < region.scatter[piece]:
				var offset := Vector3(_rng.randf_range(-1.5, 1.5), 0, _rng.randf_range(-1.5, 1.5))
				if cell.x == middle.x:
					offset.x = signf(offset.x) * 1.7
				if cell.y == middle.y:
					offset.z = signf(offset.z) * 1.7
				_batch(piece, _at(cell) + offset, _rng.randf_range(0, 360))


## 소품 배치 이후에 호출해야 장애물이 길찾기에 반영된다.
func bake() -> void:
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = MeleeQuery.WORLD | MeleeQuery.LEDGE
	mesh.agent_radius = 0.75
	mesh.agent_height = 1.75
	mesh.agent_max_climb = 0.25
	mesh.cell_size = 0.25
	mesh.cell_height = 0.25
	navigation_mesh = mesh
	bake_navigation_mesh(false)


func _process(delta: float) -> void:
	_clock += delta
	for i in _lights.size():
		var flicker := sin(_clock * 9.0 + i * 2.1) * 0.06 + sin(_clock * 23.0 + i * 5.3) * 0.05
		_lights[i].light_energy = _light_base[i] * (1.0 + flicker)
	_choose_shadows(delta)


## 횃불마다 그림자를 그리면 화면을 그리는 일의 반을 넘는다. 플레이어와 가까운 몇 개만 그림자를 만들고, 바뀔 때는 서서히 옅어진다.
func _choose_shadows(delta: float) -> void:
	if _casters.is_empty():
		return
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return
	var from := player.global_position
	_shadow_wait -= delta
	if _shadow_wait <= 0.0:
		_shadow_wait = 0.25
		_near.clear()
		for light in _casters:
			if light.is_visible_in_tree():
				_near.append(light)
		_near.sort_custom(func(a: OmniLight3D, b: OmniLight3D) -> bool:
			return a.global_position.distance_squared_to(from) < b.global_position.distance_squared_to(from))
		_near.resize(mini(_near.size(), SHADOW_LIGHTS))
	for light in _casters:
		light.shadow_opacity = move_toward(light.shadow_opacity, 1.0 if light in _near else 0.0, delta * 3.0)
		light.shadow_enabled = light.shadow_opacity > 0.0


# --- 구조물 ---

func _build_floor(id: int) -> void:
	for cell in layout.cells:
		if layout.cells[cell] != id:
			continue
		var pos := _at(cell)
		_box(DungeonLayout.to_world(cell) + Vector3(0, -0.5, 0), Vector3(CELL, 1.0, CELL), 0.0)
		if layout.ramps.has(cell):
			_stairs(cell)
			continue
		var tile: String = _pick(region.floors)
		if id >= DungeonLayout.CORRIDOR and region.corridor_floor and _rng.randf() < 0.5:
			tile = region.corridor_floor
		if region.under_piece:
			_batch(region.under_piece, pos, _rng.randi_range(0, 3) * 90.0)
		_batch(tile, pos, _rng.randi_range(0, 3) * 90.0)


func _build_edges(id: int) -> void:
	var torch_counter := 0
	for edge in layout.edges:
		if edge.chunk != id:
			continue
		var flat := edge.position()
		var pos := flat + Vector3.UP * layout.base_of(edge.cell)
		var angle := edge.angle()
		if edge.kind == DungeonLayout.EdgeKind.WALL:
			_batch(_pick(region.walls), pos, rad_to_deg(angle), edge.faces_camera)
			_box(flat + Vector3.UP * 2.0, Vector3(CELL, 4.0, 1.0), angle)
			if not edge.faces_camera and id < DungeonLayout.CORRIDOR:
				torch_counter += 1
				if torch_counter % 3 == 1 and region.lamp:
					_torch(pos, angle)
				elif torch_counter % 3 == 2 and region.wall_decor and _rng.randf() < 0.7:
					_batch(_pick(region.wall_decor), pos, rad_to_deg(angle))
			continue
		# 봉인된 문은 SecretSeal이 직접 그린다.
		if edge.kind != DungeonLayout.EdgeKind.SEAL:
			_batch(region.doorway, pos, rad_to_deg(angle), edge.faces_camera)
		var side := (CELL * 0.5 + DOOR_HALF) * 0.5
		for direction in [-1.0, 1.0]:
			var offset := Vector3(side * direction, 2.0, 0).rotated(Vector3.UP, angle)
			_box(flat + offset, Vector3(CELL * 0.5 - DOOR_HALF, 4.0, 1.0), angle)
		if edge.kind == DungeonLayout.EdgeKind.GATE:
			var gate := Gate.new()
			gate.position = flat
			Ground.raise.call_deferred(gate, pos.y)
			gate.rotation.y = angle
			_chunk.add_child(gate)
			gates.get_or_add(id, []).append(gate)


## 벽이 꺾이는 지점에 기둥을 세워 이음새를 가린다.
func _build_corners(id: int) -> void:
	var corners: Dictionary[Vector2i, Array] = {}
	for edge in layout.edges:
		if edge.chunk != id:
			continue
		var along := Vector2i(edge.dir.y, edge.dir.x).abs()
		var center := edge.cell * 2 + edge.dir
		for end in [center - along, center + along]:
			if not corners.has(end):
				corners[end] = []
			corners[end].append(edge)
	for corner in corners:
		var horizontal := false
		var vertical := false
		var front := true
		for edge: DungeonLayout.Edge in corners[corner]:
			horizontal = horizontal or edge.dir.y != 0
			vertical = vertical or edge.dir.x != 0
			front = front and edge.faces_camera
		if horizontal and vertical:
			var tall := {}
			for edge: DungeonLayout.Edge in corners[corner]:
				tall[layout.levels.get(edge.cell, 0)] = true
			for level: int in tall:
				_batch(region.corner_pillar, Vector3(corner.x * CELL * 0.5, level * DungeonLayout.STEP, corner.y * CELL * 0.5), 0.0, front)


## 셀 한가운데의 바닥.
func _at(cell: Vector2i) -> Vector3:
	return DungeonLayout.to_world(cell) + Vector3.UP * layout.base_of(cell)


func _up(flat: Vector3) -> Vector3:
	return flat + Vector3.UP * layout.height_at(flat)


const STAIR_STEPS := 7

## 계단 한 칸: 돌덩이 여럿을 점점 높게 쌓는다.
func _stairs(cell: Vector2i) -> void:
	var up := layout.ramps[cell]
	var way := Vector3(up.x, 0, up.y)
	var angle := atan2(way.x, way.z)
	var deep := CELL / STAIR_STEPS
	var wide := 0.9 if layout.raised.has(cell) else 1.0
	for i in STAIR_STEPS:
		var tall := DungeonLayout.STEP * (i + 0.5) / STAIR_STEPS + 0.05
		var pos := _at(cell) + way * (-CELL * 0.5 + deep * (i + 0.5))
		_block(region.stair_piece, pos, angle, Vector3(wide * 0.99, (tall - 0.05) / 4.0, deep * 0.96))
		_block(region.stair_step, pos + Vector3.UP * tall, angle, Vector3(wide, 1.0, deep / 0.571))
	if region.stair_post and layout.raised.has(cell):
		for side in [-1.0, 1.0]:
			_batch(region.stair_post, _at(cell) - way * CELL * 0.44 + way.cross(Vector3.UP) * side * CELL * 0.44, rad_to_deg(angle))


## 낭떠러지의 벽면과, 낮은 쪽을 막는 얇은 띠.
func _build_heights(id: int) -> void:
	for cell in layout.raised:
		if layout.cells[cell] != id:
			continue
		for dir in DungeonLayout.NEIGHBORS:
			var other := cell + dir
			if layout.cells.get(other, -1) != id or layout.passable(cell, dir):
				continue
			var stair := layout.ramps.has(cell)
			if not stair and layout.raised.has(other) and not layout.ramps.has(other):
				continue
			var out := Vector3(dir.x, 0, dir.y)
			var edge := DungeonLayout.to_world(cell) + out * CELL * 0.5
			var angle := atan2(out.x, out.z)
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(CELL, 4.0, 0.4)
			shape.shape = box
			shape.position = edge - out * 0.2 + Vector3.UP * 2.0
			shape.rotation.y = angle
			_ledges.add_child(shape)
			if stair:
				continue
			var foot := edge - out * 0.24 + Vector3.UP * layout.base_of(other)
			_block(region.stair_piece, foot, angle, Vector3(1.0, (DungeonLayout.STEP - 0.02) / 4.0, 0.5))
			if region.ledge_trim:
				_batch(region.ledge_trim, edge + Vector3.UP * layout.base_of(cell), rad_to_deg(angle))


## 구덩이의 벽과 담긴 것, 가장자리를 막는 띠. 띠는 낭떠러지와 같은 층이라 세게 밀린 적과 도약은 넘어간다.
func _build_pits(id: int) -> void:
	var kind := Pit.style(region.id)
	for area in layout.pit_areas:
		if layout.pits[area.position] != id:
			continue
		var level := layout.base_of(area.position)
		var pit := Pit.create(area, level, region.id)
		_chunk.add_child(pit)
		if kind.light > 0.0:
			_light(pit.position + Vector3.UP * (kind.deep + 0.5), kind.light, 3.5 + 1.5 * maxi(area.size.x, area.size.y))
			_lights.back().light_color = kind.splash
		for y in area.size.y:
			for x in area.size.x:
				var cell := area.position + Vector2i(x, y)
				for dir in DungeonLayout.NEIGHBORS:
					var floor_cell := cell - dir
					if layout.pits.has(floor_cell):
						continue
					var out := Vector3(dir.x, 0, dir.y)
					var edge := DungeonLayout.to_world(floor_cell) + out * CELL * 0.5
					var angle := atan2(out.x, out.z)
					var shape := CollisionShape3D.new()
					var box := BoxShape3D.new()
					box.size = Vector3(CELL, 4.0, 0.4)
					shape.shape = box
					shape.position = edge - out * 0.2 + Vector3.UP * 2.0
					shape.rotation.y = angle
					_ledges.add_child(shape)
					_block(region.stair_piece, edge - out * 0.24 + Vector3.UP * (level - kind.deep - 0.3), angle, Vector3(1.0, (kind.deep + 0.28) / 4.0, 0.5))
					if region.ledge_trim:
						_batch(region.ledge_trim, edge + Vector3.UP * level, rad_to_deg(angle))


## 조각 하나를 눌러서 쌓는다.
func _block(piece: String, pos: Vector3, angle: float, size: Vector3) -> void:
	_batches.get_or_add(piece, []).append([Transform3D(Basis(Vector3.UP, angle).scaled_local(size), pos), false])


func _torch(pos: Vector3, angle: float) -> void:
	var basis_y := Basis(Vector3.UP, angle)
	var mount := pos + basis_y * Vector3(0, 2.1, 0.5)
	_batch(region.lamp, mount, rad_to_deg(angle))
	if region.lamp == "torch_mounted":
		_flame(mount + basis_y * Vector3(0, 0.85, 0.36), 0.75)
	_light(mount + basis_y * Vector3(0, 0.95, 0.75), 3.4, 11.0)


func _flame(pos: Vector3, size: float) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(size * 0.8, size)
	var material := ShaderMaterial.new()
	material.shader = FLAME
	material.set_shader_parameter(&"inner_color", region.flame_inner)
	material.set_shader_parameter(&"outer_color", region.flame_outer)
	quad.material = material
	var mesh := MeshInstance3D.new()
	mesh.mesh = quad
	mesh.position = pos
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_chunk.add_child(mesh)


func _light(pos: Vector3, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = _light_color
	energy *= region.light_energy
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.1
	# 화면 밖의 횃불은 그리지 않는다.
	light.distance_fade_enabled = true
	light.distance_fade_begin = 34.0
	light.distance_fade_shadow = 24.0
	light.distance_fade_length = 8.0
	light.shadow_bias = 0.05
	light.shadow_opacity = 0.0
	# 여섯 면 대신 두 면만 그린다.
	light.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	if reach > 8.0 and Settings.values.quality == 2 and Settings.can_point_shadow():
		_casters.append(light)
	_chunk.add_child(light)
	_lights.append(light)
	_light_base.append(energy)


# --- 소품 ---

func add_prop(piece: String, pos: Vector3, angle_deg: float, radius := 0.0) -> void:
	_batch(piece, pos, angle_deg)
	if radius > 0.0:
		var shape := CollisionShape3D.new()
		var cylinder := CylinderShape3D.new()
		cylinder.radius = radius
		cylinder.height = 3.0
		shape.shape = cylinder
		shape.position = Vector3(pos.x, 1.5, pos.z)
		_body.add_child(shape)


func add_candles(pos: Vector3) -> void:
	_batch("candle_triple", pos, _rng.randf_range(0, 360))
	_flame(pos + Vector3(0.08, 0.98, 0.03), 0.28)
	_light(pos + Vector3.UP * 1.2, 1.1, 4.5)


# --- 공용 ---

func _pick(table: Dictionary) -> String:
	var total := 0.0
	for weight: float in table.values():
		total += weight
	var roll := _rng.randf() * total
	for key: String in table:
		roll -= table[key]
		if roll < 0.0:
			return key
	return table.keys()[0]


func _box(pos: Vector3, size: Vector3, angle: float) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = pos
	shape.rotation.y = angle
	_body.add_child(shape)


func _batch(piece: String, pos: Vector3, angle_deg: float, front := false) -> void:
	if not _batches.has(piece):
		_batches[piece] = []
	_batches[piece].append([Transform3D(Basis(Vector3.UP, deg_to_rad(angle_deg)), pos), front])


func _flush() -> void:
	for piece in _batches:
		var items: Array = _batches[piece]
		var is_floor: bool = region.floors.has(piece) or piece in [region.corridor_floor, region.under_piece]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_custom_data = true
		# 웹의 호환 렌더러는 개체 색을 쓰지 않으면 꼭짓점 색에 검은색을 곱한다.
		multi.use_colors = true
		multi.mesh = load_mesh(piece)
		multi.instance_count = items.size()
		for i in items.size():
			# 바닥은 아주 조금 겹쳐 깐다. 꼭 맞대면 타일 사이로 아래의 어둠이 점선처럼 비친다.
			multi.set_instance_transform(i, items[i][0].scaled_local(Vector3(1.004, 1.0, 1.004)) if is_floor else items[i][0])
			multi.set_instance_color(i, Color.WHITE)
			multi.set_instance_custom_data(i, Color(1.0 if items[i][1] else 0.0, items[i][0].origin.y, 1, 0))
		var node := MultiMeshInstance3D.new()
		node.name = piece
		node.multimesh = multi
		node.material_override = _prop_material if RegionProps.is_generated(piece) else _material
		# 바닥은 그림자를 받기만 한다. 타일끼리 드리울 그림자는 없다.
		# 계단과 난간은 작아서 그림자를 그릴 값이 없다.
		if is_floor or piece in [region.stair_step, region.stair_post, region.ledge_trim]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_chunk.add_child(node)
	_batches.clear()


## 낱개 조각도 같은 재질로 그려야 지역 색과 어울린다.
func single(piece: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = load_mesh(piece)
	node.material_override = _prop_material if RegionProps.is_generated(piece) else _material
	return node


static func load_mesh(piece: String) -> Mesh:
	if RegionProps.is_generated(piece):
		return RegionProps.mesh(piece)
	var scene: Node = load("res://assets/dungeon/%s.glb" % piece).instantiate()
	var mesh: Mesh
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if not node.name.ends_with("_door"):
			mesh = node.mesh
			break
	scene.free()
	return mesh


## 기둥에 가려진 적이 보이도록 셰이더에 위치를 넘긴다.
func reveal_enemies(near: Vector3) -> void:
	var living: Array[Enemy] = []
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if not enemy.is_dead and enemy.global_position.distance_squared_to(near) < 400.0:
			living.append(enemy)
	living.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return a.global_position.distance_squared_to(near) < b.global_position.distance_squared_to(near))
	for i in REVEAL_MAX:
		if i < living.size():
			var body := living[i].get_global_transform_interpolated().origin
			var big: float = living[i].data.model_scale
			_reveal[i] = Vector4(body.x, living[i].lift + 0.9 * big, body.z, 1.25 * big)
		else:
			_reveal[i] = Vector4.ZERO
	_material.set_shader_parameter(&"reveal", _reveal)
	_prop_material.set_shader_parameter(&"reveal", _reveal)
