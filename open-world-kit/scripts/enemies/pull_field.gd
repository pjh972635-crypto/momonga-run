class_name PullField
extends Node3D
## 보스 주위로 끌어당기는 소용돌이. 보스를 따라다니다 시간이 지나면 사라진다.

var _user: Enemy
var _radius := 9.0
var _strength := 3.0
var _left := 1.0


static func create(user: Enemy, radius: float, strength: float, seconds: float, color: Color) -> PullField:
	var field := PullField.new()
	field._user = user
	field._radius = radius
	field._strength = strength
	field._left = seconds
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	mesh.mesh = plane
	mesh.material_override = RoomGimmick.zone_material(3, color)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.position.y = 0.08
	field.add_child(mesh)
	field.position = user.position
	Sfx.play(&"gravity", -2.0)
	return field


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0 or not is_instance_valid(_user) or _user.is_dead:
		queue_free()
		return
	global_position = _user.global_position * Vector3(1, 0, 1)
	var player: Player = get_tree().get_first_node_in_group(&"player")
	var to := (global_position - player.global_position) * Vector3(1, 0, 1)
	if to.length() < _radius and to.length() > 1.4:
		player.push(to.normalized() * _strength)
