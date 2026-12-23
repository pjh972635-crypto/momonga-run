class_name RingWave
extends Node3D
## 바깥으로 퍼지는 고리. 회피로 뚫고 지나가거나 안쪽으로 파고든다.

const THICK := 0.75

var _attack: AttackData
var _source: Combatant
var _ratio := 0.0
var _element := AttackData.Element.NONE
var _radius := 1.0
var _reach := 10.0
var _speed := 7.0
var _done := false
var _material: ShaderMaterial
var _delay := 0.0


## attack이 있으면 시전자의 공격력으로, 없으면 최대 체력 비율로 때린다.
static func launch(host: Node, center: Vector3, reach: float, speed: float, color: Color, delay := 0.0, attack: AttackData = null, source: Combatant = null, ratio := 0.12, element := AttackData.Element.NONE) -> RingWave:
	var wave := RingWave.new()
	wave._attack = attack
	wave._source = source
	wave._ratio = ratio
	wave._element = element
	wave._reach = reach
	wave._speed = speed
	wave._delay = delay
	wave._material = RoomGimmick.zone_material(8, color)
	host.add_child(wave)
	wave.global_position = center * Vector3(1, 0, 1)
	return wave


func _ready() -> void:
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * _reach * 2.0
	mesh.mesh = plane
	mesh.material_override = _material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.position.y = 0.14
	_material.set_shader_parameter(&"flow", Vector2(THICK / _reach, 0))
	_material.set_shader_parameter(&"power", 0.0)
	add_child(mesh)


func _physics_process(delta: float) -> void:
	if _delay > 0.0:
		_delay -= delta
		return
	if _attack and (not is_instance_valid(_source) or _source.is_dead):
		queue_free()
		return
	_radius += _speed * delta
	_material.set_shader_parameter(&"power", _radius / _reach)
	if _radius >= _reach:
		queue_free()
		return
	var player: Player = get_tree().get_first_node_in_group(&"player")
	if _done or player == null or player.is_dead:
		return
	var gap := ((player.global_position - global_position) * Vector3(1, 0, 1)).length() - _radius
	if absf(gap) > THICK * 0.6 or not MeleeQuery.has_line_of_sight(get_world_3d(), global_position, player.global_position):
		return
	var info: DamageInfo
	if _attack:
		info = DamageInfo.from_attack(_attack, _source, player.global_position)
		info.kind = DamageInfo.Kind.AREA
	else:
		info = Hazard.info(player, _ratio, global_position, 5.0, _element, 0.5)
	if player.receive_hit(info) != DamageInfo.Result.EVADED:
		_done = true
