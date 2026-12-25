class_name WorldTerrain
extends Node3D
## 구워 둔 세계를 무대에 세운다: 땅, 바다, 나무와 집, 부딪히는 테두리.

const PATH := "res://resources/world/world.res"

var data: WorldData
var layout: WorldLayout
## 가져온 모델(통, 상자, 장작)의 먹칠
var ink := ShaderMaterial.new()
## 나중에 세운 것들의 자리: x, z, 반지름
var later: Array[Vector3] = []
var _paint := RegionProps.material(0.75)
var _lights: Array[OmniLight3D] = []
var _clock := 0.0
## 등불이 필요한 정도 (0~1)
var dark := 0.0:
	set(value):
		if absf(value - dark) > 0.01 or (value != dark and value in [0.0, 1.0]):
			dark = value
			_paint.set_shader_parameter(&"lantern", lerpf(0.75, 2.4, dark))


func _init() -> void:
	data = load(PATH)
	layout = WorldLayout.new(data)


func _ready() -> void:
	# 던전의 어둠에 맞춘 소품을 하늘 아래에서도 알아볼 만큼 밝힌다.
	_paint.set_shader_parameter(&"enchant", Vector3(1.55, 1.5, 1.45))
	var grain := _grain()
	_ground(grain)
	_water(grain)
	_props()
	_solids()
	_lamps()


static func _grain() -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	noise.fractal_octaves = 4
	var texture := NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	texture.generate_mipmaps = true
	texture.noise = noise
	return texture


func _ground(grain: Texture2D) -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/world.gdshader")
	material.set_shader_parameter(&"cobble", preload("res://assets/world/cobble.png"))
	material.set_shader_parameter(&"color_map", preload("res://assets/world/world_color.png"))
	material.set_shader_parameter(&"grain", grain)
	var rect := WorldPlan.RECT
	material.set_shader_parameter(&"rect", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
	for chunk: Array in data.ground:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = chunk[0]
		arrays[Mesh.ARRAY_NORMAL] = chunk[1]
		arrays[Mesh.ARRAY_INDEX] = data.ground_index
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.set_meta(&"grounded", true)
		add_child(node)


func _water(grain: Texture2D) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(90, WorldPlan.RECT.size.y + 60)
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.position = Vector3(WorldPlan.RECT.position.x + 28, WorldPlan.SEA, WorldPlan.RECT.get_center().y)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/water.gdshader")
	material.set_shader_parameter(&"grain", grain)
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _props() -> void:
	ink.shader = DungeonBuilder.SHADER
	ink.set_shader_parameter(&"albedo_tex", DungeonBuilder.TEXTURE)
	ink.set_shader_parameter(&"tint", Color(0.86, 0.84, 0.8))
	ink.set_shader_parameter(&"saturation", 0.8)
	var grass := ShaderMaterial.new()
	grass.shader = preload("res://shaders/grass.gdshader")
	var sparse: bool = Settings.values.quality == 0
	for batch: Array in data.scatter:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.use_custom_data = true
		multi.mesh = DungeonBuilder.load_mesh(batch[0])
		multi.instance_count = batch[1]
		multi.buffer = batch[2]
		# 낮은 화질에서는 풀을 반만 심는다.
		if sparse and WorldSites.is_grass(batch[0]):
			multi.visible_instance_count = ceili(batch[1] * 0.5)
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.custom_aabb = batch[3]
		node.material_override = grass if WorldSites.is_grass(batch[0]) else _paint if RegionProps.is_generated(batch[0]) else ink
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if batch[4] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


func _solids() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = MeleeQuery.WORLD
	body.collision_mask = 0
	add_child(body)
	var rim := ConcavePolygonShape3D.new()
	rim.backface_collision = true
	rim.set_faces(data.fence)
	var fence := CollisionShape3D.new()
	fence.shape = rim
	body.add_child(fence)
	var i := 0
	while i < data.trunks.size():
		var spot := data.trunks[i]
		var shape := CollisionShape3D.new()
		shape.position = Vector3(spot.x, 1.5, spot.y)
		if spot.z > 0.0:
			var trunk := CylinderShape3D.new()
			trunk.radius = spot.z
			trunk.height = 3.0
			shape.shape = trunk
		else:
			i += 1
			var box := BoxShape3D.new()
			box.size = Vector3(data.trunks[i].x * 2.0, 3.0, data.trunks[i].y * 2.0)
			shape.shape = box
			shape.rotation.y = data.trunks[i].z
		body.add_child(shape)
		i += 1


## 등불과 모닥불, 던전 입구의 빛.
func _lamps() -> void:
	for id in WorldPlan.PLACES:
		var place := WorldPlan.PLACES[id]
		for item: Array in WorldSites.SITES[id]:
			if item[0] in ["lamp_post", "campfire", "brazier"]:
				var way := Basis(Vector3.UP, deg_to_rad(item[3])) * Vector3(0.55, 0, 0) if item[0] == "lamp_post" else Vector3.ZERO
				_light(WorldPlan.flat(place.pos + Vector2(item[1], item[2])) + way + Vector3.UP * (2.1 if item[0] == "lamp_post" else 1.0), Color(1.0, 0.72, 0.4), 2.2, 7.5)
		_light(WorldPlan.stone(id) + Vector3(0, 2.4, 0), Color(0.5, 0.75, 1.0), 1.6, 5.0)


func _light(pos: Vector3, color: Color, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos + Vector3.UP * layout.height_at(pos)
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.distance_fade_enabled = true
	light.distance_fade_begin = 34.0
	light.distance_fade_length = 8.0
	light.set_meta(&"base", energy)
	add_child(light)
	_lights.append(light)


func _process(delta: float) -> void:
	_clock += delta
	var burn := lerpf(0.55, 1.5, dark)
	for i in _lights.size():
		_lights[i].light_energy = _lights[i].get_meta(&"base") * burn * (1.0 + sin(_clock * 7.0 + i * 2.1) * 0.06 + sin(_clock * 17.0 + i * 5.3) * 0.04)


## 굽는 도구가 비켜 놓은 자리까지 셈한 조각의 자리.
func spot(id: StringName, piece: String) -> Vector3:
	return WorldPlan.flat(data.spots["%s/%s" % [id, piece]])


## 나무와 집에 겹치지 않는 자리인가.
func is_clear(pos: Vector2, gap: float) -> bool:
	for spot in later:
		if pos.distance_to(Vector2(spot.x, spot.y)) < spot.z + gap:
			return false
	var i := 0
	while i < data.trunks.size():
		var trunk := data.trunks[i]
		var wide := trunk.z
		if wide < 0.0:
			i += 1
			wide = maxf(data.trunks[i].x, data.trunks[i].y)
		if pos.distance_to(Vector2(trunk.x, trunk.y)) < wide + gap:
			return false
		i += 1
	return true
