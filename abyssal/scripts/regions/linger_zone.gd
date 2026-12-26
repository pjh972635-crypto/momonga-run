class_name LingerZone
extends Node3D
## 바닥에 한동안 남는 위험한 자리: 용암, 독안개, 산성 웅덩이, 서리. 적과 플레이어 모두에게 통한다.

const KINDS := {
	&"lava": {"style": 6, "color": Color(1.0, 0.42, 0.1), "damage": 0.035, "element": AttackData.Element.FIRE, "power": 0.5},
	&"poison": {"style": 7, "color": Color(0.55, 0.9, 0.2), "damage": 0.0, "element": AttackData.Element.POISON, "power": 1.0},
	&"acid": {"style": 5, "color": Color(0.75, 0.95, 0.25), "damage": 0.02, "element": AttackData.Element.CORROSION, "power": 1.0},
	&"frost": {"style": 0, "color": Color(0.45, 0.75, 1.0), "damage": 0.0, "element": AttackData.Element.ICE, "power": 0.16},
	&"ink": {"style": 5, "color": Color(0.05, 0.05, 0.07), "damage": 0.03, "element": AttackData.Element.ICE, "power": 0.1},
	&"rift": {"style": 3, "color": Color(0.7, 0.3, 1.0), "damage": 0.05, "element": AttackData.Element.NONE, "power": 0.0},
}
const TICK := 0.6
const FADE := 0.5

var kind: StringName
var radius := 2.0
## 0보다 작으면 스스로 사라지지 않는다.
var left := 4.0
var _tick := 0.35
var _material: ShaderMaterial
var _age := 0.0
var _plane: PlaneMesh


static func place(host: Node, zone: StringName, pos: Vector3, size: float, seconds: float) -> LingerZone:
	var node := LingerZone.new()
	node.kind = zone
	node.radius = size
	node.left = seconds
	host.add_child(node)
	node.global_position = pos * Vector3(1, 0, 1)
	return node


func _ready() -> void:
	add_to_group(&"linger")
	var data: Dictionary = KINDS[kind]
	_material = RoomGimmick.zone_material(data.style, data.color)
	_material.set_shader_parameter(&"round", 1.0)
	_material.set_shader_parameter(&"power", 0.0)
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	_plane = plane
	plane.size = Vector2.ONE * radius * 2.2
	mesh.mesh = plane
	mesh.material_override = _material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 장판이 겹쳐도 깜박이지 않게 높이를 조금씩 다르게 둔다.
	mesh.position.y = 0.05 + (get_instance_id() % 7) * 0.004
	add_child(mesh)
	if kind == &"poison":
		add_child(_mist(data.color))


func _mist(color: Color) -> CPUParticles3D:
	var mist := CPUParticles3D.new()
	mist.mesh = Vfx.soft_mesh()
	mist.amount = 10
	mist.lifetime = 1.6
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	mist.emission_sphere_radius = radius * 0.7
	mist.direction = Vector3.UP
	mist.gravity = Vector3.ZERO
	mist.initial_velocity_min = 0.2
	mist.initial_velocity_max = 0.7
	mist.scale_amount_min = 1.6
	mist.scale_amount_max = 3.4
	mist.color = Color(color, 0.22)
	mist.color_ramp = Vfx.fade_ramp()
	return mist


## 아직 해롭지 않은 상태로 보여 준다.
func rest() -> void:
	set_physics_process(false)
	_material.set_shader_parameter(&"power", 0.85)


func resize(size: float) -> void:
	radius = size
	if _plane:
		_plane.size = Vector2.ONE * size * 2.2


func contains(pos: Vector3) -> bool:
	return Vector2(pos.x - global_position.x, pos.z - global_position.z).length() < radius


func _physics_process(delta: float) -> void:
	_age += delta
	left -= delta
	var fade := minf(_age / 0.25, 1.0)
	if left < FADE:
		fade = minf(fade, maxf(left, 0.0) / FADE)
	_material.set_shader_parameter(&"power", fade)
	if left <= 0.0:
		queue_free()
		return
	_tick -= delta
	if _tick > 0.0 or left < FADE:
		return
	_tick = TICK
	var data: Dictionary = KINDS[kind]
	for target in MeleeQuery.targets_in_circle(get_world_3d(), global_position, radius, MeleeQuery.PLAYER | MeleeQuery.ENEMY):
		if contains(target.global_position) and not target.statuses.immunities.has(data.element):
			touch(target, data)


## 장판이 한 번 스치는 효과. 적에게는 약하게 통한다.
static func touch(target: Combatant, data: Dictionary) -> void:
	var share := 1.0
	if target is Enemy:
		share = 0.08 if target.data.rank >= EnemyData.Rank.BOSS else 0.6
	target.sear(data.damage * share, data.element, data.power)


## 싸움이 끝났다. 때가 되면 사라질 것들을 바로 거둔다. 방에 붙박인 용암은 장치가 스스로 재운다.
static func clear_all(tree: SceneTree) -> void:
	for zone: LingerZone in tree.get_nodes_in_group(&"linger"):
		if is_finite(zone.left):
			zone.left = minf(zone.left, FADE)
