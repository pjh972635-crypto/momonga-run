class_name WatchMark
extends MeshInstance3D
## 응시당한 적의 머리 위에 뜨는 작은 눈.

static var _ball: SphereMesh
static var _paint: ShaderMaterial

var _target: Combatant
var _kit: ClassKit


static func put(target: Combatant, _seconds: float) -> void:
	if _ball == null:
		_ball = SphereMesh.new()
		_ball.radius = 0.16
		_ball.height = 0.32
		_ball.radial_segments = 12
		_ball.rings = 7
		_paint = ShaderMaterial.new()
		_paint.shader = preload("res://shaders/abyss_eye.gdshader")
	var mark := WatchMark.new()
	mark._target = target
	mark._kit = (target.get_tree().get_first_node_in_group(&"player") as Player).kit
	mark.mesh = _ball
	mark.material_override = _paint
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.position.y = 2.35 + target.lift
	target.add_child(mark)


func _process(_delta: float) -> void:
	if _target.is_dead or not _kit.is_gazed(_target):
		queue_free()
		return
	var camera := get_viewport().get_camera_3d()
	if camera:
		global_basis = camera.global_basis
