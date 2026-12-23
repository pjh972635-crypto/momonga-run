class_name PlayerInput
extends Node
## 입력 의도만 담는 계층. 협동 플레이(원격 입력)나 자동 테스트 봇은 이 클래스를 교체한다.

var move := Vector3.ZERO
var aim_point := Vector3.ZERO
var attack_pressed := false
var attack_held := false
var guard_held := false
var guard_pressed := false
var dodge_pressed := false
var walk_held := false
## 이번 틱에 누른 스킬 번호. 없으면 -1.
var skill_pressed := -1


func poll(player: Player) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var raw := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var yaw := camera.global_rotation.y
	move = Vector3(raw.x, 0, raw.y).rotated(Vector3.UP, yaw)
	attack_pressed = Input.is_action_just_pressed(&"attack")
	attack_held = Input.is_action_pressed(&"attack")
	guard_held = Input.is_action_pressed(&"secondary")
	guard_pressed = Input.is_action_just_pressed(&"secondary")
	dodge_pressed = Input.is_action_just_pressed(&"dodge")
	walk_held = Input.is_action_pressed(&"walk")
	skill_pressed = -1
	for i in 4:
		if Input.is_action_just_pressed(StringName("skill_%d" % (i + 1))):
			skill_pressed = i
	aim_point = _mouse_ground_point(camera, player)


func _mouse_ground_point(camera: Camera3D, player: Player) -> Vector3:
	var mouse := get_viewport().get_mouse_position()
	var ray := camera.project_ray_normal(mouse)
	var hit: Variant = Plane(Vector3.UP, player.global_position.y + 0.8).intersects_ray(camera.project_ray_origin(mouse), ray)
	return hit if hit != null else player.global_position + player.forward()
