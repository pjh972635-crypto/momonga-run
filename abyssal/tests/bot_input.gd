class_name BotInput
extends PlayerInput
## 자동 플레이 봇. 사람과 똑같이 이동/조준/버튼만 사용한다.
## skill 0 = 초보(연타만), 1 = 보통(느린 반응, 회피 위주), 2 = 숙련(빠른 반응, 완벽 방어)

var skill := 1
var stage: DungeonStage

var _seen: Dictionary[Enemy, float] = {}
var _strafe := 1.0
var _path: PackedVector3Array = []
var _path_to := Vector3.INF
var _path_until := 0
var _guard_time := 0.0
var _last_pos := Vector3.ZERO
var _stuck := 0.0
var _escape := 0.0
var _trial_seen := 0.0
var _retreat := 0.0
var _retreat_wait := 0.0
var _escape_dir := Vector3.ZERO
## 정한 방은 끝낼 때까지 바꾸지 않는다. 거리가 같은 두 방 사이를 오락가락하지 않게.
var _bound_room := -1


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
		var goal := _next_goal(player)
		if attack_held:
			return
		_walk(player, goal)
		aim_point = player.global_position + move * 4.0
		_unstick(player, delta)
		return
	foes.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return a.global_position.distance_squared_to(player.global_position) < b.global_position.distance_squared_to(player.global_position))
	var target := foes[0]
	aim_point = target.global_position
	if skill > 0 and _react(player, foes, delta):
		return
	if _follow_trial(player, foes, delta):
		return
	if stage is DescentStage and _chase_luck(player, target, delta):
		return
	var distance := target.global_position.distance_to(player.global_position) - target.body_radius
	var clear := MeleeQuery.has_line_of_sight(player.get_world_3d(), player.global_position, target.global_position)
	if target.is_targetable() and not player.is_busy():
		if _use_kit(player, foes, target, distance, clear):
			return
	if player.class_data.combo[0].kind == AttackData.Kind.PROJECTILE:
		_kite(player, target, distance, clear, delta)
		return
	if distance > 1.8 or Ground.apart(player.global_position, target.global_position):
		_walk(player, target.global_position)
		_unstick(player, delta)
	elif target.is_targetable():
		attack_held = true


## 도망치는 상자와 운명의 바퀴. 적이 코앞이 아니면 상자를 쫓고, 다쳤거나 적이 많을 때 바퀴에 선다.
## 마지막 한 대는 꽝이 지나갈 때까지만 참는다.
func _chase_luck(player: Player, target: Enemy, delta: float) -> bool:
	var lucky: LuckyFight = (stage as DescentStage).lucky
	var gap := target.global_position.distance_to(player.global_position)
	if is_instance_valid(lucky.wheel) and not lucky.wheel.spent and not lucky.wheel.spinning and gap > 2.6 and (stage as DescentStage).arena.enemies_left() >= 3 and lucky.wheel.global_position.distance_to(player.global_position) < 9.0:
		if not lucky.wheel.near(player):
			_walk(player, lucky.wheel.global_position)
			_unstick(player, delta)
		return true
	var chest := lucky.chest
	if not is_instance_valid(chest) or chest.is_dead or gap < 3.0:
		return false
	var way := chest.global_position.distance_to(player.global_position)
	var reach := 1.9
	if player.class_data.combo[0].kind == AttackData.Kind.PROJECTILE:
		reach = 8.0
	if way > 11.0:
		return false
	aim_point = chest.global_position
	if way > reach or not MeleeQuery.has_line_of_sight(player.get_world_3d(), player.global_position, chest.global_position):
		_walk(player, chest.global_position)
		_unstick(player, delta)
	elif chest.health > 1.0 or chest.face() != &"blank":
		attack_held = true
	return true


## 보스의 시련: 화면에 뜬 규칙을 사람처럼 조금 늦게 따른다.
func _follow_trial(player: Player, foes: Array[Enemy], delta: float) -> bool:
	var boss: Boss = null
	for foe in foes:
		if foe is Boss and foe.trial:
			boss = foe
	if boss == null:
		_trial_seen = 0.0
		return false
	_trial_seen += delta
	if _trial_seen < [1.1, 0.7, 0.4][skill]:
		return false
	var todo := boss.trial.task()
	if todo.has("go"):
		if player.global_position.distance_to(todo.go) > 0.5:
			_walk(player, todo.go)
			_unstick(player, delta)
			return true
		return false
	var mark: Variant = todo.get("hit")
	if not is_instance_valid(mark):
		return false
	aim_point = mark.global_position
	var gap: float = mark.global_position.distance_to(player.global_position) - mark.body_radius
	var reach := 1.8
	if player.class_data.combo[0].kind == AttackData.Kind.PROJECTILE:
		reach = 7.0
	if gap > reach or not MeleeQuery.has_line_of_sight(player.get_world_3d(), player.global_position, mark.global_position):
		_walk(player, mark.global_position)
		_unstick(player, delta)
	elif mark is Boss and not player.is_busy() and _use_kit(player, foes, mark, gap, true):
		pass
	else:
		attack_held = true
	return true


## 직업 스킬과 우클릭. 사람처럼 화면에 보이는 정보(거리, 자원, 체력)만 보고 고른다.
func _use_kit(player: Player, foes: Array[Enemy], target: Enemy, distance: float, clear: bool) -> bool:
	var data := player.class_data
	var close := foes.filter(func(e: Enemy) -> bool: return e.global_position.distance_to(player.global_position) < 3.4).size()
	var tough := target.data.max_health > 300.0
	for i in player.cooldowns.size():
		var skill := data.skills[i]
		if not player.skill_unlocked(i) or player.cooldowns[i] > 0.0 or not player.can_afford(i) or player.stamina - skill.stamina_cost < 26.0:
			continue
		var attack := skill.attack
		var use := false
		match skill.kind:
			SkillData.Kind.HEAL:
				use = player.health < player.max_health * 0.7
			SkillData.Kind.BUFF:
				use = distance < 4.0 and player.health > player.max_health * 0.4
			SkillData.Kind.DECOY, SkillData.Kind.SUMMON:
				use = distance < 9.0
			SkillData.Kind.CHARGE:
				use = distance < skill.magnitude and clear
			SkillData.Kind.SLAM, SkillData.Kind.WARCRY:
				use = distance < maxf(attack.aoe_radius - 0.8, attack.lunge * 0.8)
			SkillData.Kind.STRIKE:
				use = distance < attack.reach - 0.6
			SkillData.Kind.ZONE, SkillData.Kind.GROUND, SkillData.Kind.TRAP:
				use = distance < 3.0 if attack.aoe_on_self else distance < attack.max_range - 1.0 and clear
				use = use and (foes.size() > 1 or tough)
			SkillData.Kind.KIT:
				use = distance < (2.6 if attack.aoe_on_self else attack.max_range - 1.0) and clear
			_:
				use = distance < attack.max_range - 1.5 and clear
		if use:
			skill_pressed = i
			return true
	if data.guards or not player.kit.can_secondary():
		return false
	var fire := false
	match data.id:
		&"mage": fire = close > 0 and distance < 2.6
		&"rogue": fire = distance < 2.2 and player.kit.value >= player.kit.maximum
		&"ranger": fire = clear and distance < 14.0 and target.health > player.attack_power * 1.5
		&"cleric": fire = close > 0 and player.kit.value > (45.0 if player.health < player.max_health * 0.7 else 65.0)
		&"berserker": fire = close > 0 and player.kit.value >= 95.0
		&"abyssal": fire = clear and distance < 8.0 and (foes.size() > 1 or tough) and player.kit.value > 45.0
		&"warlock": fire = player.kit.wants_reap(player.health < player.max_health * 0.6)
		&"chainer": fire = clear and distance < 8.5 and (distance > 3.0 or player.kit.value > 60.0)
		&"shade": fire = distance < 6.0 and clear and (player.kit.partner() == null or player.kit.partner().left() < 0.6)
	guard_held = fire
	return fire


## 원거리 직업: 붙으면 물러나고, 멀면 다가가고, 그 사이에서는 쏜다.
func _kite(player: Player, target: Enemy, distance: float, clear: bool, delta: float) -> void:
	_retreat = maxf(0.0, _retreat - delta)
	_retreat_wait = maxf(0.0, _retreat_wait - delta)
	if distance < 3.2 and _retreat_wait <= 0.0 and skill > 0:
		_retreat = 0.7
		_retreat_wait = 1.7
	if _retreat > 0.0:
		var away := ((player.global_position - target.global_position) * Vector3(1, 0, 1)).normalized()
		var room := _room_center(player)
		move = (away + (room - player.global_position).limit_length(1.0) * 0.6).normalized()
		_unstick(player, delta)
	elif not clear or distance > player.class_data.combo[0].max_range - 3.0:
		_walk(player, target.global_position)
		_unstick(player, delta)
	elif target.is_targetable():
		attack_held = true


func _room_center(player: Player) -> Vector3:
	var best := player.global_position
	var gap := INF
	for room in stage.layout.rooms:
		var d := room.center().distance_to(player.global_position)
		if d < gap:
			gap = d
			best = room.center()
	return best


## 다음 목적지: 가까운 미탐험 방 -> 체력이 부족하면 휴식 -> 보스 -> 귀환문
func _next_goal(player: Player) -> Vector3:
	if stage is DescentStage:
		return _pick_door(player)
	for drop in stage.get_children():
		if drop is ItemDrop and drop.visible and drop._age > 0.6 and Profile.bag.size() < Profile.BAG_SIZE:
			return drop.global_position
	for portal in stage.get_children():
		if portal is ExitPortal:
			return portal.global_position
	var best: DungeonLayout.Room = null
	var best_cost := INF
	if stage.valve and not stage.valve.is_turned and stage.cleared.has(stage.valve.room.id):
		return stage.valve.global_position
	for room in stage.layout.rooms:
		if room.type == DungeonLayout.RoomType.SECRET and not stage.layout.secret_open:
			continue
		if stage.cleared.has(room.id) or room.type in [DungeonLayout.RoomType.START, DungeonLayout.RoomType.REST]:
			continue
		var cost := room.center().distance_to(player.global_position) + room.depth * 20.0
		if room.type == DungeonLayout.RoomType.BOSS:
			cost += 10000.0
		if room.id == _bound_room:
			cost -= 60.0
		if cost < best_cost:
			best_cost = cost
			best = room
	_bound_room = best.id if best else -1
	# 보스 전에 숨겨진 방을 연다.
	if best and best.type == DungeonLayout.RoomType.BOSS and stage.seal and not stage.seal.is_open and stage.seal.kind != RegionData.Seal.FLOODGATE:
		var from := stage.seal.global_transform * Vector3(0, 0, 1.3)
		if stage.seal.kind == RegionData.Seal.ILLUSION or player.global_position.distance_to(from) > 1.0:
			return from
		aim_point = stage.seal.global_position
		attack_held = true
		return player.global_position
	if best and best.type == DungeonLayout.RoomType.BOSS and player.health < player.max_health * 0.9:
		var rest := stage.layout.room_of_type(DungeonLayout.RoomType.REST)
		for child in stage.dungeon.chunks[rest.id].get_children():
			if child is RestShrine and not child.used:
				return rest.center()
	return best.center() if best else player.global_position


## 이어지는 한 판의 문. 다쳤으면 샘, 아니면 뽑기에 가까운 것. 익숙하면 정예도 마다하지 않는다.
const DOOR_WISH := {&"heal": 0.0, &"draw": 5.0, &"souls": 4.6, &"luck": 4.2, &"fog": 4.0, &"gear": 3.0, &"curse": 3.4, &"bag": 3.2, &"dice": 2.6, &"home": 9.0, &"shade": 20.0}

func _pick_door(player: Player) -> Vector3:
	var best: FateDoor = null
	var high := -INF
	for door: FateDoor in stage.doors:
		var worth: float = DOOR_WISH.get(door.id, 1.0) * (1.6 if door.elite and player.health > player.max_health * 0.6 else 0.7 if door.elite else 1.0) * (1.35 if door.dare else 1.0)
		if door.id == &"heal":
			worth = 12.0 * (1.0 - player.health / player.max_health)
		if worth > high:
			high = worth
			best = door
	if best == null:
		return player.global_position
	# 문이 솟은 자리에 서 있으면 먼저 물러선다.
	return best.global_position if best._stepped.has(player) or not best.near(player) else best.global_position + Vector3(1, 0, 1) * 1.8


func _react(player: Player, foes: Array[Enemy], delta: float) -> bool:
	var here := player.global_position
	for node in player.get_parent().get_children() + _room_children():
		if node is GroundBlast and node.mask == MeleeQuery.PLAYER:
			var away: Vector3 = (here - node.global_position) * Vector3(1, 0, 1)
			if away.length() < node.attack.aoe_radius + 0.5 and node.time_left() < (0.55 if skill == 1 else 0.8):
				move = away.normalized() if away.length() > 0.1 else Vector3.RIGHT
				dodge_pressed = node.time_left() < 0.25
				return true
		elif node is InkStroke and node.time_left() > 0.0 and node.time_left() < (0.6 if skill == 1 else 0.9) and node.covers(here, 0.5):
			var side: Vector3 = (node.to - node.from).normalized().cross(Vector3.UP)
			move = side * (1.0 if (here - node.from).dot(side) >= 0.0 else -1.0)
			dodge_pressed = node.time_left() < 0.2
			return true
		elif node is InkBoard and node == InkBoard.nearest(player.get_parent(), here, 1.0):
			move = ((node.refuge(here) - here) * Vector3(1, 0, 1)).normalized()
			return true
		elif node is Projectile and node._mask == MeleeQuery.PLAYER and not node.is_queued_for_deletion():
			var to: Vector3 = (here - node.global_position) * Vector3(1, 0, 1)
			var eta: float = to.length() / node._attack.projectile_speed
			if eta < 0.14 and node._direction.angle_to(to) < 0.4:
				if skill == 2 and player.class_data.guards and player.stamina > 25.0:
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
		if skill == 2 and player.class_data.guards and player.stamina > 45.0:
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
	# 길이가 비슷한 두 갈래에서 매 틱 마음을 바꾸지 않게, 고른 길을 잠깐 지킨다.
	var now := Engine.get_physics_frames()
	if now >= _path_until or _path_to.distance_to(to) > 0.5:
		_path = NavigationServer3D.map_get_path(map, player.global_position, to, true)
		_path_to = to
		_path_until = now + 20
	while _path.size() > 1 and ((_path[0] - player.global_position) * Vector3(1, 0, 1)).length() <= 0.45:
		_path.remove_at(0)
	for point in _path:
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
