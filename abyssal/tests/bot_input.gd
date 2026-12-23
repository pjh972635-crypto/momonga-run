class_name BotInput
extends PlayerInput
## 자동 플레이 봇. 사람과 똑같이 이동/조준/버튼만 사용한다.
## skill 0 = 초보(연타만), 1 = 보통(느린 반응, 회피 위주), 2 = 숙련(빠른 반응, 완벽 방어)

var skill := 1
var stage: DungeonStage

var _seen: Dictionary[Enemy, float] = {}
var _strafe := 1.0
var _guard_time := 0.0
var _last_pos := Vector3.ZERO
var _stuck := 0.0
var _escape := 0.0
var _escape_dir := Vector3.ZERO


func poll(player: Player) -> void:
	attack_pressed = false
	attack_held = false
	dodge_pressed = false
	guard_pressed = false
	skill_pressed = -1
	move = Vector3.ZERO
	var delta := get_physics_process_delta_time()
	_guard_time = maxf(0.0, _guard_time - delta)
	guard_held = _guard_time > 0.0
	var foes: Array[Enemy] = []
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if not enemy.is_dead and (stage == null or stage.in_combat or enemy.state != Enemy.State.PATROL):
			foes.append(enemy)
	if foes.is_empty():
		_walk(player, _next_goal(player))
		aim_point = player.global_position + move * 4.0
		_unstick(player, delta)
		return
	foes.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return a.global_position.distance_squared_to(player.global_position) < b.global_position.distance_squared_to(player.global_position))
	var target := foes[0]
	aim_point = target.global_position
	if skill > 0 and _react(player, foes, delta):
		return
	var distance := target.global_position.distance_to(player.global_position) - target.body_radius
	if distance > 1.8:
		_walk(player, target.global_position)
		_unstick(player, delta)
	elif target.is_targetable():
		attack_held = true
	if distance < 3.0 and target.is_targetable() and not player.is_busy():
		for i in player.cooldowns.size():
			if player.skill_unlocked(i) and player.cooldowns[i] <= 0.0 and player.stamina > 55.0:
				skill_pressed = i
				break


## 다음 목적지: 가까운 미탐험 방 -> 체력이 부족하면 휴식 -> 보스 -> 귀환문
func _next_goal(player: Player) -> Vector3:
	for drop in stage.get_children():
		if drop is ItemDrop and drop.visible and drop._age > 0.6 and Profile.bag.size() < Profile.BAG_SIZE:
			return drop.global_position
	for portal in stage.get_children():
		if portal is ExitPortal:
			return portal.global_position
	var best: DungeonLayout.Room = null
	var best_cost := INF
	for room in stage.layout.rooms:
		if stage.cleared.has(room.id) or room.type in [DungeonLayout.RoomType.START, DungeonLayout.RoomType.REST]:
			continue
		var cost := room.center().distance_to(player.global_position) + room.depth * 20.0
		if room.type == DungeonLayout.RoomType.BOSS:
			cost += 10000.0
		if cost < best_cost:
			best_cost = cost
			best = room
	if best and best.type == DungeonLayout.RoomType.BOSS and player.health < player.max_health * 0.9:
		var rest := stage.layout.room_of_type(DungeonLayout.RoomType.REST)
		for child in stage.dungeon.chunks[rest.id].get_children():
			if child is RestShrine and not child.used:
				return rest.center()
	return best.center() if best else player.global_position


func _react(player: Player, foes: Array[Enemy], delta: float) -> bool:
	var here := player.global_position
	for node in player.get_parent().get_children() + _room_children():
		if node is GroundBlast:
			var away: Vector3 = (here - node.global_position) * Vector3(1, 0, 1)
			if away.length() < node.attack.aoe_radius + 0.5 and node.time_left() < (0.55 if skill == 1 else 0.8):
				move = away.normalized() if away.length() > 0.1 else Vector3.RIGHT
				dodge_pressed = node.time_left() < 0.25
				return true
		elif node is Projectile and node._mask == MeleeQuery.PLAYER and not node.is_queued_for_deletion():
			var to: Vector3 = (here - node.global_position) * Vector3(1, 0, 1)
			var eta: float = to.length() / node._attack.projectile_speed
			if eta < 0.14 and node._direction.angle_to(to) < 0.4:
				if skill == 2 and player.stamina > 25.0:
					aim_point = node.global_position
					guard_held = true
					_guard_time = 0.2
				else:
					move = node._direction.cross(Vector3.UP)
					dodge_pressed = true
				return true
	var reaction := 0.42 if skill == 1 else 0.24
	for enemy in foes:
		if enemy.state != Enemy.State.WINDUP:
			_seen.erase(enemy)
			continue
		_seen[enemy] = _seen.get(enemy, 0.0) + delta
		var attack := enemy._attack
		if _seen[enemy] < reaction or attack.kind != AttackData.Kind.MELEE:
			continue
		var offset := (here - enemy.global_position) * Vector3(1, 0, 1)
		var remaining := attack.windup - enemy._time
		if offset.length() > attack.reach + attack.lunge + 0.6 or remaining > 0.13:
			continue
		if skill == 2 and player.stamina > 45.0:
			aim_point = enemy.global_position
			guard_held = true
			_guard_time = 0.2
			return true
		_strafe *= -1.0
		move = (offset.normalized().cross(Vector3.UP) * _strafe + offset.normalized() * 0.4).normalized()
		dodge_pressed = true
		return true
	return false


func _room_children() -> Array[Node]:
	var nodes: Array[Node] = []
	for room: CombatRoom in stage.combat_rooms.values():
		if room.state == CombatRoom.State.FIGHTING:
			nodes.append_array(room.get_children())
	return nodes


func _walk(player: Player, to: Vector3) -> void:
	var map := player.get_world_3d().navigation_map
	for point in NavigationServer3D.map_get_path(map, player.global_position, to, true):
		var step := (point - player.global_position) * Vector3(1, 0, 1)
		if step.length() > 0.45:
			move = step.normalized()
			return
	var direct := (to - player.global_position) * Vector3(1, 0, 1)
	if direct.length() > 0.2:
		move = direct.normalized()


## 사람이 모서리에 걸렸을 때 옆으로 비비는 것과 같은 동작.
func _unstick(player: Player, delta: float) -> void:
	_stuck = _stuck + delta if player.global_position.distance_to(_last_pos) < 0.02 and move.length() > 0.1 else 0.0
	_last_pos = player.global_position
	if _stuck > 0.5:
		_escape = 0.4
		_escape_dir = move.rotated(Vector3.UP, [PI * 0.5, -PI * 0.5].pick_random())
		_stuck = 0.0
	_escape -= delta
	if _escape > 0.0:
		move = _escape_dir
