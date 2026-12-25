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
## 자동 조준 중인 적. 직접 조준하거나 적이 없으면 null.
var target: Combatant

## 터치 자동 조준이 적을 찾는 거리.
const SEEK_RANGE := 13.0
const CLOSE_RANGE := 3.0


## 창을 보는 동안에는 가만히 선다.
func rest(player: Player) -> void:
	move = Vector3.ZERO
	attack_pressed = false
	attack_held = false
	guard_held = false
	guard_pressed = false
	dodge_pressed = false
	skill_pressed = -1
	aim_point = player.global_position + player.forward() * 4.0


func poll(player: Player) -> void:
	if Modal.holding():
		rest(player)
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var raw := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var yaw := camera.global_rotation.y
	if Controls.pad:
		_poll_touch(player, Controls.pad, raw, yaw)
		return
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


func _poll_touch(player: Player, pad: TouchControls, raw: Vector2, yaw: float) -> void:
	# 블루투스 키보드의 이동 키도 함께 받는다.
	var stick := pad.move if pad.move else raw
	move = Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, yaw)
	attack_pressed = pad.attack_pressed
	attack_held = pad.is_held(TouchControls.ATTACK)
	guard_pressed = pad.secondary_pressed
	guard_held = pad.is_held(TouchControls.SECOND)
	dodge_pressed = pad.dodge_pressed
	walk_held = false
	skill_pressed = pad.skill_pressed
	pad.consume()
	var here := player.global_position
	if pad.aim:
		target = null
		var dir := Vector3(pad.aim.x, 0, pad.aim.y).rotated(Vector3.UP, yaw)
		aim_point = here + dir.normalized() * maxf(1.5, dir.length() * pad.aim_range)
		return
	target = _seek(player)
	aim_point = target.global_position if target else here + (move.normalized() if move else player.forward()) * 4.0


## 가깝고, 가려지지 않았고, 이동하는 쪽에 있는 적을 고른다. 이미 고른 적을 조금 더 쳐줘서 조준이 튀지 않는다.
func _seek(player: Player) -> Combatant:
	var best: Combatant = null
	var best_score := INF
	for enemy: Enemy in player.get_tree().get_nodes_in_group(&"enemies"):
		if enemy.is_dead or not enemy.is_targetable():
			continue
		var offset := (enemy.global_position - player.global_position) * Vector3(1, 0, 1)
		var score := offset.length() - enemy.body_radius
		if score > SEEK_RANGE:
			continue
		# 코앞의 적은 이동 방향과 상관없이 거리로만 고른다. 물러나며 싸울 때 조준이 딴 데로 가지 않는다.
		if move and score > CLOSE_RANGE:
			score -= 0.8 * offset.normalized().dot(move.normalized())
		if enemy == target:
			score -= 0.4
		if score < best_score and MeleeQuery.has_line_of_sight(player.get_world_3d(), player.global_position, enemy.global_position):
			best_score = score
			best = enemy
	var ward := _seek_ward(player, minf(SEEK_RANGE, best_score))
	return ward if ward else best


## 시련의 수호석도 노릴 수 있다. 적보다 가까울 때만 고른다.
func _seek_ward(player: Player, than: float) -> Combatant:
	var best: Combatant = null
	for ward: Combatant in player.get_tree().get_nodes_in_group(&"wards"):
		# 저절로 잡는 조준이 도망치는 상자의 마지막 한 대를 꽝에 쓰지 않는다.
		if ward is RunawayChest and ward.shy():
			continue
		var gap := ward.global_position.distance_to(player.global_position) - ward.body_radius
		if not ward.is_dead and gap < than:
			than = gap
			best = ward
	return best


func _mouse_ground_point(camera: Camera3D, player: Player) -> Vector3:
	var mouse := get_viewport().get_mouse_position()
	var ray := camera.project_ray_normal(mouse)
	var hit := Ground.pick(camera.project_ray_origin(mouse), ray, player.lift)
	return hit if hit != Vector3.INF else player.global_position + player.forward()
