class_name FoeMark
extends MeshInstance3D
## 적에게 걸린 직업 효과를 보여 주는 표시. size가 0을 돌려주면 사라진다.

var _target: Combatant
var _size: Callable
var _shown := 0.0


static func put(target: Combatant, piece: String, size: Callable, low := false) -> void:
	var mark := FoeMark.new()
	mark._target = target
	mark._size = size
	mark.mesh = RegionProps.mesh(RegionProps.PREFIX + piece)
	mark.material_override = RegionProps.material(0.3, true)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.scale = Vector3.ONE * 0.01
	target.add_child(mark)
	mark.position.y = (0.85 if low else 2.35) + target.lift


func _process(delta: float) -> void:
	var goal: float = 0.0 if _target.is_dead or not _size.is_valid() else _size.call()
	_shown = move_toward(_shown, goal, delta * 5.0)
	if _shown <= 0.01 and goal <= 0.0:
		queue_free()
		return
	scale = Vector3.ONE * maxf(_shown, 0.01)
	rotation.y += delta * 2.0
