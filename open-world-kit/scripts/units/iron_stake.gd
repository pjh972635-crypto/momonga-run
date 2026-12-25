class_name IronStake
extends Node3D
## 사슬잡이의 쇠말뚝. 이은 적이 멀어지면 도로 당기고 묶인 동안 갉아먹는다.

const TICK := 0.5
const TICK_POWER := 0.16
const LEASH := 0.55

var _player: Player
var _attack: AttackData
var _left := 5.0
var _tick := 0.0
var _caught: Array[Combatant] = []
var _stake: MeshInstance3D


static func drive(player: Player, attack: AttackData, pos: Vector3, seconds: float) -> IronStake:
	for old in player.get_parent().get_children():
		if old is IronStake:
			old.queue_free()
	var stake := IronStake.new()
	stake._player = player
	stake._attack = attack
	stake._left = seconds
	player.get_parent().add_child(stake)
	stake.global_position = pos * Vector3(1, 0, 1)
	stake.reset_physics_interpolation()
	stake._catch()
	return stake


func _ready() -> void:
	_stake = RegionProps.node(RegionProps.PREFIX + "a_base_stake", 1.0)
	_stake.position.y = 2.5
	add_child(_stake)
	_stake.create_tween().tween_property(_stake, "position:y", 0.0, 0.09)


func _catch() -> void:
	Vfx.explosion(global_position, _attack.aoe_radius * 0.6, _attack.trail_color)
	Vfx.dust(global_position, 14)
	Events.camera_shake.emit(_attack.shake)
	for target in MeleeQuery.targets_in_circle(get_world_3d(), global_position, _attack.aoe_radius, MeleeQuery.ENEMY):
		if not MeleeQuery.has_line_of_sight(get_world_3d(), global_position, target.global_position):
			continue
		_strike(target, 1.0, false)
		if target.is_dead:
			continue
		_caught.append(target)
		_player.kit.bind(target, 0.4)
		ChainLine.stretch(self, target, "a_base_link", _left, Color.WHITE, 0.35)


func _strike(target: Combatant, share: float, soft: bool) -> void:
	var info := DamageInfo.from_attack(_attack, _player, target.global_position)
	info.kind = DamageInfo.Kind.AREA
	info.amount *= share
	info.is_proc = soft
	if soft:
		info.poise_damage = 2.0
		info.hitstop = 0.0
	target.receive_hit(info)


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0 or not is_instance_valid(_player) or _player.is_dead:
		Vfx.dust(global_position, 8)
		queue_free()
		return
	_tick += delta
	var beat := _tick >= TICK
	if beat:
		_tick -= TICK
	# 사라진 적은 형이 있는 배열에서 erase로 지울 수 없어 걸러 낸다.
	_caught = _caught.filter(func(foe: Variant) -> bool: return is_instance_valid(foe) and not foe.is_dead)
	for target in _caught:
		var way: Vector3 = (global_position - target.global_position) * Vector3(1, 0, 1)
		var limit := _attack.aoe_radius * LEASH
		if way.length() > limit:
			target.push(way.normalized() * minf(5.0, (way.length() - limit) * 6.0) * (0.35 if target.statuses.resists_control else 1.0))
		if beat:
			_strike(target, TICK_POWER, true)
