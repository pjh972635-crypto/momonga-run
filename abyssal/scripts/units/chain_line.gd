class_name ChainLine
extends MultiMeshInstance3D
## 두 점을 잇는 사슬. 고리를 한 묶음으로 그린다. 양 끝은 노드이거나 좌표다.

const STEP := 0.24
const MOST := 48

var _from: Variant
var _to: Variant
var _left := 0.4
var _slack := 0.0


static func stretch(from: Variant, to: Variant, piece: String, seconds: float, _color := Color.WHITE, slack := 0.0) -> ChainLine:
	var line := ChainLine.new()
	line._from = from
	line._to = to
	line._left = seconds
	line._slack = slack
	# 매 화면 새로 놓으므로 한 박자 늦게 따라오지 않게 한다.
	line.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	line.multimesh = MultiMesh.new()
	line.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	# 호환 렌더러는 색이 없는 묶음을 검게 그린다.
	line.multimesh.use_colors = true
	line.multimesh.mesh = RegionProps.mesh(RegionProps.PREFIX + piece)
	line.multimesh.instance_count = MOST
	for i in MOST:
		line.multimesh.set_instance_color(i, Color.WHITE)
	line.material_override = RegionProps.material(0.3, true)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line.set_meta(&"grounded", true)
	var host: Node = from if from is Node else to
	host.get_parent().add_child(line)
	line.custom_aabb = AABB(Vector3(-60, -3, -60), Vector3(120, 12, 120))
	line._draw_links()
	return line


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0 or not (_from is Vector3 or is_instance_valid(_from)) or not (_to is Vector3 or is_instance_valid(_to)):
		queue_free()
		return
	_draw_links()


func _spot(end: Variant) -> Vector3:
	var at: Vector3 = end if end is Vector3 else end.global_position
	return at * Vector3(1, 0, 1) + Vector3.UP * (Ground.height(at) + 1.05)


func _draw_links() -> void:
	var a := _spot(_from)
	var b := _spot(_to)
	var way := b - a
	var count := clampi(ceili(way.length() / STEP), 1, MOST)
	multimesh.visible_instance_count = count
	if way.length() < 0.05:
		return
	var axis := way.normalized()
	var side := axis.cross(Vector3.UP).normalized() if absf(axis.y) < 0.95 else Vector3.RIGHT
	var up := side.cross(axis)
	for i in count:
		var t := (i + 0.5) / count
		var turn := PI * 0.5 * (i % 2)
		var x := side * cos(turn) + up * sin(turn)
		multimesh.set_instance_transform(i, Transform3D(Basis(x, axis, x.cross(axis)), a + way * t - Vector3.UP * _slack * 4.0 * t * (1.0 - t)))
