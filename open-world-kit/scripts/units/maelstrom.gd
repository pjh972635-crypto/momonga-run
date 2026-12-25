class_name Maelstrom
extends Node3D
## 해구: 둘레의 적을 빨아들이다가 닫히며 크게 터지는 소용돌이.

const TICK := 0.5
const TICK_POWER := 0.11
const PULL := 5.0
const BOSS_PULL := 0.6

var _attack: AttackData
var _player: Player
var _left := 4.0
var _tick := 0.0


static func dig(player: Player, attack: AttackData, pos: Vector3, seconds: float) -> Maelstrom:
	var pit := Maelstrom.new()
	pit._player = player
	pit._attack = attack
	pit._left = seconds
	player.get_parent().add_child(pit)
	pit.global_position = pos * Vector3(1, 0, 1)
	AbyssMaw.open(player, pos, attack.aoe_radius, seconds, attack.trail_color)
	for i in 5:
		Tentacle.flourish(player, pos + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 5.0) * attack.aoe_radius * 0.8, 1.15, seconds)
	return pit


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player) or _player.is_dead:
		queue_free()
		return
	_left -= delta
	_tick += delta
	var beat := _tick >= TICK
	if beat:
		_tick -= TICK
	for target in MeleeQuery.targets_in_circle(get_world_3d(), global_position, _attack.aoe_radius, MeleeQuery.ENEMY):
		var way := (global_position - target.global_position) * Vector3(1, 0, 1)
		if way.length() > 0.7:
			target.push(way.normalized() * (BOSS_PULL if target.statuses.resists_control else PULL))
		if beat:
			_strike(target, TICK_POWER, true)
	if _left <= 0.0:
		_close()


func _strike(target: Combatant, share: float, soft: bool) -> void:
	var info := DamageInfo.from_attack(_attack, _player, target.global_position)
	info.kind = DamageInfo.Kind.AREA
	info.amount *= share
	info.is_proc = soft
	if soft:
		info.knockback = 0.0
		info.poise_damage = 4.0
		info.hitstop = 0.0
	target.receive_hit(info)


func _close() -> void:
	queue_free()
	Vfx.explosion(global_position, _attack.aoe_radius, _attack.trail_color)
	Vfx.geyser(global_position, _attack.aoe_radius * 0.5, _attack.trail_color)
	Events.camera_shake.emit(_attack.shake)
	Sfx.play(&"explosion", -2.0)
	for target in MeleeQuery.targets_in_circle(get_world_3d(), global_position, _attack.aoe_radius, MeleeQuery.ENEMY):
		_strike(target, 1.0, false)
