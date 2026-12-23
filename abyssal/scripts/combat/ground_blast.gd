class_name GroundBlast
extends Node3D
## 예고 후 터지는 장판 하나. 시전자와 독립적으로 시간을 잰다.

const COLOR := Color(0.75, 0.2, 1.0)

var attack: AttackData

var _source: Combatant
var _left := 1.0
var _telegraph: MeshInstance3D
var _color := COLOR
## 맞는 쪽. 기본은 플레이어(적의 장판).
var mask := MeleeQuery.PLAYER


static func place(host: Node, source: Combatant, data: AttackData, pos: Vector3, delay: float, target_mask := MeleeQuery.PLAYER, color := COLOR) -> GroundBlast:
	var blast := GroundBlast.new()
	blast.attack = data
	blast._source = source
	blast._left = delay
	blast.mask = target_mask
	blast._color = color
	host.add_child(blast)
	blast.global_position = pos
	blast._telegraph = Vfx.telegraph(null, pos, Vfx.GroundShape.CIRCLE, Vector2.ONE * data.aoe_radius * 2.0, 360, delay, color)
	return blast


func time_left() -> float:
	return _left


func cancel() -> void:
	if is_instance_valid(_telegraph):
		_telegraph.queue_free()
	queue_free()


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	if not is_instance_valid(_source) or _source.is_dead:
		cancel()
		return
	Vfx.explosion(global_position, attack.aoe_radius, _color)
	Sfx.play(attack.release_sound, -5.0)
	Events.camera_shake.emit(attack.shake)
	for target in MeleeQuery.targets_in_circle(get_world_3d(), global_position, attack.aoe_radius, mask):
		var info := DamageInfo.from_attack(attack, _source, target.global_position)
		info.kind = DamageInfo.Kind.AREA
		var away := (target.global_position - global_position) * Vector3(1, 0, 1)
		if away.length() > 0.05:
			info.direction = away.normalized()
		target.receive_hit(info)
	if attack.linger:
		LingerZone.place(get_parent(), attack.linger, global_position, attack.aoe_radius * 0.85, attack.linger_time)
	queue_free()
