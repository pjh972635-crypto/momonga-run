class_name Soul
extends Node3D
## 떠도는 혼이나 튀어 나간 뼛조각. 목표가 있으면 날아가 물고, 없으면 주인에게 돌아온다.

const SPEED := 11.0

var _player: Player
var _target: Combatant
var _ratio := 0.0
var _age := 0.0
var _side := 1.0
var _piece := ""


static func fly(player: Player, from: Vector3, target: Combatant, ratio: float, piece := "a_bone_wisp") -> void:
	var soul := Soul.new()
	soul._player = player
	soul._target = target
	soul._ratio = ratio
	soul._piece = piece
	soul._side = 1.0 if randf() < 0.5 else -1.0
	player.get_parent().add_child(soul)
	soul.global_position = from * Vector3(1, 0, 1)
	soul.reset_physics_interpolation()


func _ready() -> void:
	var wisp := RegionProps.node(RegionProps.PREFIX + _piece, 0.8 if _is_wisp() else 1.3)
	wisp.material_override = RegionProps.material(0.3, true)
	wisp.position.y = 1.1
	wisp.rotation.x = PI * 0.5
	wisp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wisp)


func _is_wisp() -> bool:
	return _piece == "a_bone_wisp"


func _physics_process(delta: float) -> void:
	_age += delta
	var hunting := _ratio > 0.0
	if not is_instance_valid(_player) or _player.is_dead or _age > 3.0 or hunting and (not is_instance_valid(_target) or _target.is_dead):
		queue_free()
		return
	var goal := _target.global_position if hunting else _player.global_position
	var way := (goal - global_position) * Vector3(1, 0, 1)
	if way.length() < 0.5:
		if hunting:
			_player.boon_effects.strike(_target, _ratio, AttackData.Element.NONE, 0.0, &"" if _is_wisp() else &"l_bones")
			if _is_wisp():
				Vfx.explosion(global_position, 1.0, _player.class_data.fx_color)
			else:
				Vfx.hit(_target.global_position + Vector3.UP, way.normalized(), false, CardProps.BONE)
		queue_free()
		return
	# 처음에는 옆으로 부풀었다가 점점 곧게 파고든다.
	var curve := way.normalized().rotated(Vector3.UP, _side * maxf(0.0, 1.1 - _age * 2.0))
	global_position += curve * minf(SPEED * delta * minf(1.0, 0.4 + _age * 1.5), way.length())
	rotation.y = atan2(curve.x, curve.z)
