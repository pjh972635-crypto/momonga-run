class_name InkSerpent
extends Node3D
## 먹뱀: 바닥을 기어 표적을 쫓으며 지나간 자리를 터뜨린다. 크게 돌아야 떨쳐 낸다. 방향을 급히 꺾지 못한다.

const SPEED := 5.4
const TURN := 1.55
const GAP := 1.15
const LIFE := 4.2

var _source: Combatant
var _attack: AttackData
var _target: Combatant
var _way := Vector3.FORWARD
var _age := 0.0
var _run := 0.0
var _head: Node3D


static func release(user: Combatant, attack: AttackData, target: Combatant, way: Vector3) -> InkSerpent:
	var one := InkSerpent.new()
	one._source = user
	one._attack = attack
	one._target = target
	one._way = way
	user.get_parent().add_child(one)
	one.global_position = user.global_position * Vector3(1, 0, 1) + way * 1.2
	one.reset_physics_interpolation()
	return one


func _ready() -> void:
	_head = RegionProps.node("gen_draft_serpent", 1.0, 0.2)
	add_child(_head)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > LIFE or not is_instance_valid(_source) or _source.is_dead or not is_instance_valid(_target):
		Vfx.dust(global_position, 8, Color(0.05, 0.05, 0.07, 0.8))
		queue_free()
		return
	var want := (_target.global_position - global_position) * Vector3(1, 0, 1)
	if want.length() > 0.3:
		var by := _way.signed_angle_to(want, Vector3.UP)
		_way = _way.rotated(Vector3.UP, clampf(by, -TURN * delta, TURN * delta))
	var next := global_position + _way * SPEED * delta
	if not Ground.walkable(global_position, next) or not MeleeQuery.has_line_of_sight(get_world_3d(), global_position, next + _way * 0.6):
		_way = _way.rotated(Vector3.UP, PI * 0.6)
		return
	global_position = next
	rotation.y = atan2(_way.x, _way.z) + sin(_age * 11.0) * 0.28
	_head.position.y = Ground.height(global_position) + 0.12
	_run += SPEED * delta
	if _run >= GAP:
		_run -= GAP
		GroundBlast.place(get_parent(), _source, _attack, global_position, 0.62, MeleeQuery.PLAYER, _attack.blast_color)
