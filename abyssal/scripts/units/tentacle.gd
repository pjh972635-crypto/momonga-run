class_name Tentacle
extends Node3D
## 심연술사의 촉수. 자리에 박혀 가까운 적을 후려친다. 한 덩어리의 관을 셰이더가 구부린다.

const INTERVAL := 1.15
const WINDUP := 0.24
const STRUCK_RADIUS := 1.35
const SIDES := 9
const RINGS := 16

static var _tube: ArrayMesh

var _attack: AttackData
var _player: Player
var _left := 8.0
var _wait := 0.35
var _swing := -1.0
var _aim := Vector3.ZERO
var _size := 1.0
var _show := false
var _grow := 0.0
var _curl := 0.5
var _material := ShaderMaterial.new()


static func plant(player: Player, attack: AttackData, pos: Vector3, seconds: float) -> Tentacle:
	return _make(player, attack, pos, seconds, 1.0)


## 때리지 않고 모습만 솟았다 사라지는 촉수.
static func flourish(player: Player, pos: Vector3, size: float, seconds: float) -> void:
	var one := _make(player, null, pos, seconds, size)
	one._show = true
	one._curl = -0.8


static func _make(player: Player, attack: AttackData, pos: Vector3, seconds: float, size: float) -> Tentacle:
	var one := Tentacle.new()
	one._player = player
	one._attack = attack
	one._left = seconds
	one._size = size
	player.get_parent().add_child(one)
	one.global_position = pos * Vector3(1, 0, 1)
	one.rotation.y = randf() * TAU
	one.reset_physics_interpolation()
	return one


static func tube() -> ArrayMesh:
	if _tube:
		return _tube
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in RINGS + 1:
		for i in SIDES + 1:
			tool.set_uv(Vector2(float(i) / SIDES, float(r) / RINGS))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3(cos(TAU * i / SIDES) * 0.2, 2.6 * r / RINGS, sin(TAU * i / SIDES) * 0.2))
	for r in RINGS:
		for i in SIDES:
			var a := r * (SIDES + 1) + i
			for k: int in [a, a + SIDES + 1, a + 1, a + 1, a + SIDES + 1, a + SIDES + 2]:
				tool.add_index(k)
	_tube = tool.commit()
	return _tube


func _ready() -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = tube()
	mesh.custom_aabb = AABB(Vector3(-3, -0.5, -3), Vector3(6, 4, 6))
	mesh.scale = Vector3.ONE * _size
	_material.shader = preload("res://shaders/tentacle.gdshader")
	_material.set_shader_parameter(&"seed", randf() * 9.0)
	_material.set_shader_parameter(&"grow", 0.0)
	mesh.material_override = _material
	add_child(mesh)
	Vfx.dust(global_position, 8, Color(0.1, 0.4, 0.42, 0.5))
	Vfx.explosion.call_deferred(global_position, 1.0, _player.class_data.fx_color)


func reach() -> float:
	return _attack.aoe_radius * _player.kit.reach_bonus()


func wither() -> void:
	_left = minf(_left, 0.3)


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0 or not is_instance_valid(_player) or not _player.can_process():
		queue_free()
		return
	_grow = move_toward(_grow, clampf(_left / 0.3, 0.0, 1.0), delta * 4.0)
	_material.set_shader_parameter(&"grow", _grow)
	var goal := 0.35
	if _swing >= 0.0:
		_swing += delta
		goal = -1.5 if _swing < WINDUP * 0.7 else 2.1
		if _swing >= WINDUP and _swing - delta < WINDUP:
			_lash()
		if _swing > WINDUP + 0.2:
			_swing = -1.0
	elif _show:
		goal = -1.0 if _left > 0.4 else 1.6
	elif not _player.is_dead:
		_wait -= delta
		if _wait <= 0.0:
			_seek()
	_curl = lerpf(_curl, goal, 1.0 - exp(-18.0 * delta))
	_material.set_shader_parameter(&"curl", _curl)


func _seek() -> void:
	_wait = 0.12
	var best := INF
	for target in MeleeQuery.targets_in_circle(get_world_3d(), global_position, reach(), MeleeQuery.ENEMY):
		var gap := target.global_position.distance_to(global_position)
		if gap < best:
			best = gap
			_aim = target.global_position
	if best == INF:
		return
	_swing = 0.0
	_wait = INTERVAL / _player.kit.reach_bonus() - WINDUP
	var way := _aim - global_position
	if way.length() > 0.1:
		rotation.y = atan2(way.x, way.z)
	_material.set_shader_parameter(&"reach", clampf(best * 1.25, 2.2, 4.6))


func _lash() -> void:
	Sfx.play(&"swing_heavy", -13.0, 0.2)
	var struck: Array[Combatant] = []
	for target in MeleeQuery.targets_in_circle(get_world_3d(), _aim, STRUCK_RADIUS, MeleeQuery.ENEMY):
		var info := DamageInfo.from_attack(_attack, _player, target.global_position)
		info.kind = DamageInfo.Kind.AREA
		info.is_proc = true
		info.amount *= _player.kit.lash_power(target)
		info.direction = ((target.global_position - global_position) * Vector3(1, 0, 1)).normalized()
		target.receive_hit(info)
		struck.append(target)
	Vfx.dust(_aim, 5, Color(0.15, 0.5, 0.5, 0.4))
	_player.kit.on_lash(self, struck)
