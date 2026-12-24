@tool
extends Node3D
## 왼손의 활. 시위와 화살이 오른손을 따라가 실제로 당기는 것처럼 보인다.

const HALF := 0.72
const PULL_MAX := 0.62

@export var wood := Color(0.42, 0.24, 0.12)
@export var trim := Color(0.75, 0.6, 0.3)
## 활대에 덧대는 장식(WeaponProps).
@export var limbs := ""

var _string := MeshInstance3D.new()
var _line := ImmediateMesh.new()
var _string_material := StandardMaterial3D.new()
var _skeleton: Skeleton3D
var _hand := -1
var _anim: AnimationPlayer


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = wood
	material.roughness = 0.7
	var gold := StandardMaterial3D.new()
	gold.albedo_color = trim
	gold.metallic = 0.5
	gold.roughness = 0.4
	var points: Array[Vector3] = []
	for i in 13:
		var t := i / 6.0 - 1.0
		# 가운데가 앞으로 나오고 끝이 살짝 되휘는 모양.
		points.append(Vector3(0, t * HALF, 0.26 * (1.0 - t * t) - 0.1 + 0.1 * pow(absf(t), 6.0)))
	for i in 12:
		var a := points[i]
		var b := points[i + 1]
		var limb := MeshInstance3D.new()
		var box := BoxMesh.new()
		var thick := lerpf(0.095, 0.05, absf(i - 5.5) / 5.5)
		box.size = Vector3(thick, a.distance_to(b) * 1.12, thick * 1.1)
		box.material = gold if i in [0, 5, 6, 11] else material
		limb.mesh = box
		limb.position = (a + b) * 0.5
		limb.rotation.x = atan2(b.z - a.z, b.y - a.y)
		add_child(limb)
	if limbs:
		add_child(RegionProps.node(RegionProps.PREFIX + limbs, 1.0, 0.35))
	_string.mesh = _line
	_string.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_string_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_string_material.albedo_color = Color(0.9, 0.88, 0.8)
	_string_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	add_child(_string)
	var node := get_parent()
	while node and node is not Skeleton3D:
		node = node.get_parent()
	_skeleton = node
	if _skeleton:
		_hand = _skeleton.find_bone("handslot.r")
		_anim = _skeleton.get_node_or_null(^"../../AnimationPlayer")


## 직접 만든 활 동작에서는 화살을 놓는 순간까지 당긴다. 나머지는 손의 자리로 짐작한다.
func _process(_delta: float) -> void:
	var nock := Vector3(0, 0, -0.1)
	if _skeleton and _hand >= 0:
		var slot := get_parent() as Node3D
		var hand := _skeleton.global_transform * _skeleton.get_bone_global_pose(_hand).origin
		var clip := _anim.assigned_animation if _anim else &""
		if String(clip).begins_with("m/"):
			var motion := _anim.get_animation(clip)
			var drawing: bool = motion.has_meta(&"draw") and _anim.current_animation_position <= motion.get_meta(&"hit")
			# 활대는 손이 쥔 방향 그대로 두고, 배가 겨누는 쪽을 보게 돌린다.
			var aim := slot.global_position - hand if drawing else _skeleton.global_basis.z
			var local := slot.global_basis.inverse() * aim
			rotation = Vector3(0, atan2(local.x, local.z), 0)
			if drawing:
				var pull := to_local(hand)
				nock = Vector3(pull.x, pull.y, clampf(pull.z, -PULL_MAX, -0.1))
		else:
			# 들고 다닐 때는 옆구리에 눕히고, 겨누는 자세(손의 Z축이 위를 향한다)에서는 세운다.
			var up := slot.global_basis.z.normalized().dot(Vector3.UP)
			rotation = Vector3(smoothstep(0.15, 0.75, up) * PI * 0.5, 0, 0)
			var near := to_local(hand)
			if near.z < 0.0 and near.z > -1.1 and absf(near.y) < 0.5 and absf(near.x) < 0.5:
				nock = Vector3(near.x * 0.5, near.y * 0.5, maxf(near.z, -PULL_MAX))
	_line.clear_surfaces()
	_line.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _string_material)
	for tip: Vector3 in [Vector3(0, HALF, -0.0), Vector3(0, -HALF, -0.0)]:
		for side: Vector3 in [Vector3(0.012, 0, 0), Vector3(0, 0, 0.012)]:
			for point: Vector3 in [tip - side, tip + side, nock + side, tip - side, nock + side, nock - side]:
				_line.surface_add_vertex(point)
	_line.surface_end()
