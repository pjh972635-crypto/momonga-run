class_name Breakable
extends Combatant
## 공격 횟수로 부서지는 벽이나 얼음. 직업의 공격력과 상관없이 같은 횟수를 때려야 한다.

signal broken()


## 몸이 없는 대상도 화상, 냉기 같은 공통 처리를 받을 수 있게 하는 빈 외형.
class Shell extends CharacterVisual:
	func set_frozen(_frozen: bool) -> void:
		pass

	func set_status(_burning: bool, _chill: float, _sick := false) -> void:
		pass

	func flash(_color := Color.WHITE, _strength := 0.6) -> void:
		pass


## 협동에서 한 사람이 부수면 상대의 화면에서도 부서지는가.
var shared := true
var debris := Color(0.6, 0.86, 1.0)
var sound: StringName = &"ice_break"

var _mesh: Node3D


static func create(mesh: Node3D, size: Vector3, hits: int, color: Color, blocks := true) -> Breakable:
	var node := Breakable.new()
	node._mesh = mesh
	node._assemble(size, hits, color, blocks)
	return node


func _assemble(size: Vector3, hits: int, color: Color, blocks: bool) -> void:
	var node := self
	node.debris = color
	node.is_structure = true
	node.max_health = hits
	node.health = hits
	node.body_radius = maxf(size.x, size.z) * 0.42
	node.collision_layer = MeleeQuery.ENEMY
	node.collision_mask = 0
	node.add_to_group(&"breakables")
	node.visual = Shell.new()
	node.add_child(node.visual)
	node.add_child(_mesh)
	node._add_shape(node, size + Vector3(0.0, 0.0, 0.5))
	if blocks:
		# 회피로도 뚫고 지나갈 수 없게 벽 충돌을 따로 둔다.
		var wall := StaticBody3D.new()
		wall.collision_layer = MeleeQuery.WORLD
		wall.collision_mask = 0
		node._add_shape(wall, size)
		node.add_child(wall)


## 독이나 용암 같은 바닥은 벽을 녹이지 않는다.
func is_untouchable() -> bool:
	return true


## 저주처럼 스며드는 피해도 벽을 갉지 못한다. 오직 때린 횟수로만 부서진다.
func drain(_amount: float, _source: Combatant = null) -> void:
	pass


func _add_shape(body: CollisionObject3D, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position.y = size.y * 0.5
	body.add_child(shape)


func receive_hit(info: DamageInfo) -> int:
	if is_dead or info.is_proc:
		return DamageInfo.Result.EVADED
	if info.source and info.source.echo:
		return DamageInfo.Result.ECHO
	health -= 1.0
	Sfx.play(sound, -8.0)
	Vfx.shatter(global_position, debris, 6)
	var tween := create_tween()
	tween.tween_property(_mesh, "position:x", 0.07, 0.04)
	tween.tween_property(_mesh, "position:x", 0.0, 0.08)
	if health <= 0.0:
		if shared:
			Coop.relay("broke", [global_position])
		shatter()
	return DamageInfo.Result.HIT


func shatter() -> void:
	if is_dead:
		return
	is_dead = true
	Sfx.play(sound, 0.0)
	Vfx.shatter(global_position, debris, 34)
	Events.camera_shake.emit(0.3)
	broken.emit()
	queue_free()
