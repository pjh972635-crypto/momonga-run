class_name CoopBot
extends BotInput
## 동료를 챙기는 봇: 쓰러진 동료에게 먼저 가고, 방을 연 쪽이 가는 곳으로 함께 간다.


func poll(player: Player) -> void:
	super(player)
	if Modal.holding():
		rest(player)
		return
	if Coop.is_on() and is_instance_valid(Coop.mate) and Coop.mate.is_dead:
		attack_held = false
		skill_pressed = -1
		if player.global_position.distance_to(Coop.mate.global_position) > 1.2:
			_walk(player, Coop.mate.global_position)
			_unstick(player, get_physics_process_delta_time())
		elif not dodge_pressed:
			move = Vector3.ZERO


func _next_goal(player: Player) -> Vector3:
	if stage is DescentStage:
		return super(player)
	if Coop.follows() and is_instance_valid(Coop.mate) and player.global_position.distance_to(Coop.mate.global_position) > 7.0:
		return Coop.mate.global_position
	return super(player)


## MOOD=contrary: 언제나 가장 덜 바라는 문 앞에 선다. MOOD=lone: 문 앞에 가지 않는다. (따라가는 쪽만)
func _pick_door(player: Player) -> Vector3:
	var mood := OS.get_environment("MOOD")
	if not Coop.follows() or mood == "" or stage.doors.size() < 2 and mood != "lone":
		return super(player)
	if mood == "lone":
		return Vector3(0, 0, 5)
	var last: FateDoor = stage.doors[-1]
	return last.global_position if last._stepped.has(player) or not last.near(player) else last.global_position + Vector3(1, 0, 1) * 1.8
