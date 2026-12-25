class_name WorldGrowth
extends Node3D
## 돌파한 던전 곁에 돌아온 것들. 자리는 세계를 구울 때 비워 두었고(WorldData.growth) 여기서 세운다.

const FAR := 52.0
const HUB := Vector3(0, 4.1, 1.72)

var stage: HubStage
## 돌아온 지역들
var grown: Array[StringName] = []
var _paint := RegionProps.material(0.75)
var _blades: Array[Node3D] = []


static func create(hub: HubStage) -> WorldGrowth:
	var node := WorldGrowth.new()
	node.stage = hub
	return node


static func has(region: StringName) -> bool:
	return Profile.region_clears.get(String(region), 0) > 0


func _ready() -> void:
	set_meta(&"grounded", true)
	_paint.set_shader_parameter(&"enchant", Vector3(1.55, 1.5, 1.45))
	var body := StaticBody3D.new()
	body.collision_layer = MeleeQuery.WORLD
	body.collision_mask = 0
	add_child(body)
	for region in WorldSites.GROWTH:
		if has(region):
			grown.append(region)
			for row: Array in stage.terrain.data.growth[region]:
				_raise(row[0], row[1], row[2], body)


func _raise(piece: String, pos: Vector2, angle: float, body: StaticBody3D) -> void:
	var at := WorldPlan.flat(pos)
	at.y = stage.terrain.layout.height_at(at)
	var mesh := _show(piece, at, angle)
	if piece == "windmill":
		var blades := _show("windmill_blades", at + HUB.rotated(Vector3.UP, angle), angle)
		_blades.append(blades)
	if piece == "campfire" or piece == "lamp_post" or piece == "ice_lamp":
		var way := Vector3(0.55, 0, 0).rotated(Vector3.UP, angle) if piece == "lamp_post" else Vector3.ZERO
		stage.terrain._light(WorldPlan.flat(pos) + way + Vector3.UP * (2.1 if piece == "lamp_post" else 1.0), Color(1.0, 0.72, 0.4), 2.2, 7.5)
	var solid: Variant = WorldSites.SOLID.get(piece)
	if solid == null:
		return
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var shape := CollisionShape3D.new()
	if solid is Vector2:
		var box := BoxShape3D.new()
		box.size = Vector3(solid.x * 2.0, 3.0, solid.y * 2.0)
		shape.shape = box
	else:
		var trunk := CylinderShape3D.new()
		trunk.radius = solid
		trunk.height = 3.0
		shape.shape = trunk
	shape.position = Vector3(pos.x, 1.5, pos.y)
	shape.rotation.y = angle
	body.add_child(shape)
	stage.terrain.later.append(Vector3(pos.x, pos.y, maxf(solid.x, solid.y) if solid is Vector2 else solid))


func _show(piece: String, at: Vector3, angle: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var kind := WorldSites.mesh_name(piece)
	node.mesh = DungeonBuilder.load_mesh(kind)
	if RegionProps.is_generated(kind):
		node.material_override = _paint
	else:
		node.material_override = stage.terrain.ink
	node.position = at
	node.rotation.y = angle
	node.visibility_range_end = FAR
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


## 처음 돌아온 날 한 번 알린다.
func announce() -> void:
	for region in grown:
		var key := "growth." + region
		if not Profile.gathered.has(key):
			Profile.gathered[key] = Profile.runs
			Events.toast.emit(WorldSites.GROWTH[region].text, preload("res://assets/icons/seedling.svg"), Color(0.7, 1.0, 0.72))


func _process(delta: float) -> void:
	for blades in _blades:
		blades.rotate_object_local(Vector3.BACK, delta * 0.55)
	_paint.set_shader_parameter(&"lantern", lerpf(0.75, 2.4, stage.terrain.dark))
