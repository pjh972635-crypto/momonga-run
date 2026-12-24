class_name Demon
extends Node3D
## 흑마법사의 악마. 어깨 옆을 떠다니며 가까운 적에게 불덩이를 던진다. 적의 표적이 되지 않는다.

const INTERVAL := 1.25
const FOLLOW := 5.5

var _player: Player
var _attack: AttackData
var _left := 14.0
var _side := 1.0
var _wait := 0.6
var _age := 0.0
var _throw := 0.0
var _body := Node3D.new()
var _wings: Array[Node3D] = []


static func summon(player: Player, attack: AttackData, seconds: float, index: int) -> Demon:
	var demon := Demon.new()
	demon._player = player
	demon._attack = attack
	demon._left = seconds
	demon._side = 1.0 if index % 2 == 0 else -1.0
	demon._wait = 0.5 + index * 0.4
	player.get_parent().add_child(demon)
	demon.global_position = demon._seat()
	demon.reset_physics_interpolation()
	Vfx.explosion(demon.global_position, 1.6, attack.trail_color)
	return demon


func _ready() -> void:
	add_child(_body)
	_body.position.y = 1.55
	var paint := RegionProps.material(0.45, true)
	var trunk := RegionProps.node(RegionProps.PREFIX + "a_ash_demon", 0.95)
	trunk.material_override = paint
	_body.add_child(trunk)
	for side in [-1.0, 1.0]:
		var wing := RegionProps.node(RegionProps.PREFIX + "a_ash_wing", 0.95)
		wing.position = Vector3(side * 0.16, 0.12, -0.16)
		wing.scale.x *= side
		wing.material_override = paint
		_body.add_child(wing)
		_wings.append(wing)


func _seat() -> Vector3:
	var back := -_player.forward()
	return (_player.global_position + back * 0.5 + back.cross(Vector3.UP) * 1.35 * _side) * Vector3(1, 0, 1)


func leave() -> void:
	_left = 0.0


func _physics_process(delta: float) -> void:
	_left -= delta
	_age += delta
	if _left <= 0.0 or not is_instance_valid(_player) or _player.is_dead:
		if is_instance_valid(_player) and not _player.is_dead:
			_player.kit.on_demon_gone(global_position)
		Vfx.dust(global_position, 12, Color(0.5, 0.15, 0.08, 0.5))
		queue_free()
		return
	global_position = global_position.lerp(_seat(), 1.0 - exp(-FOLLOW * delta))
	_throw = maxf(0.0, _throw - delta * 3.5)
	_body.position.y = 1.55 + sin(_age * 3.2) * 0.12
	_body.rotation.x = -0.5 * _throw
	for i in 2:
		_wings[i].rotation.y = (0.25 + 0.5 * sin(_age * 13.0)) * (1.0 if i == 1 else -1.0)
	_wait -= delta
	var target := _pick()
	var way := target.global_position - global_position if target else _player.forward()
	rotation.y = lerp_angle(rotation.y, atan2(way.x, way.z), 1.0 - exp(-10.0 * delta))
	if target and _wait <= 0.0:
		_wait = INTERVAL
		_throw = 1.0
		_fire(way.normalized())


func _pick() -> Combatant:
	var best: Combatant = null
	var gap := _attack.max_range - 1.0
	for enemy in MeleeQuery.targets_in_circle(get_world_3d(), global_position, gap, MeleeQuery.ENEMY):
		var far := enemy.global_position.distance_to(global_position)
		if far < gap and MeleeQuery.has_line_of_sight(get_world_3d(), _player.global_position, enemy.global_position):
			gap = far
			best = enemy
	return best


func _fire(way: Vector3) -> void:
	var bolt: AttackData = _attack.duplicate()
	bolt.kind = AttackData.Kind.PROJECTILE
	_player.kit.arm_bolt(bolt)
	var shot := Projectile.launch(get_parent(), _player, bolt, null, way * Vector3(1, 0, 1), MeleeQuery.ENEMY)
	shot.is_proc = true
	shot.make_piece("a_ash_drop", 1.1)
	shot.start_at(global_position)
	shot.exploded.connect(func(at: Vector3) -> void: _player.kit.on_demon_blast(at, bolt.explode_radius))
	Sfx.play(&"fire", -12.0, 0.15)
