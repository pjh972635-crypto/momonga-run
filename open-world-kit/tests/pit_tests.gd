extends "res://tests/terrain_tests.gd"
## 구덩이: 배치 규칙, 걸어서는 못 들어감, 떠밀면 떨어짐, 기어오름, 도약, 화살, 길찾기.
## 실행: REGION=frost godot --headless --fixed-fps 60 res://tests/pit_tests.tscn

var _rim: Vector3
var _way: Vector3
var _inner: Vector3


func _detach() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	test_rules()
	# 고정된 씨앗에 구덩이가 없으면 있는 것을 찾는다.
	var place := Database.region(Run.region_id)
	var pick := 5
	while DungeonLayout.generate(pick, place).pit_areas.is_empty():
		pick += 1
	DungeonStage.forced_seed = pick
	get_tree().change_scene_to_file(Router.DUNGEON)
	await get_tree().scene_changed
	_stage = get_tree().current_scene
	_stage.in_combat = true
	_player = _stage.player
	_player.statuses.immunities = [AttackData.Element.FIRE, AttackData.Element.ICE]
	await ticks(3)
	_use_stub()
	for room in _stage.find_children("*", "CombatRoom", true, false):
		room.state = CombatRoom.State.CLEARED
		room.process_mode = Node.PROCESS_MODE_DISABLED
	for gimmick in _stage.find_children("*", "RoomGimmick", true, false):
		gimmick.process_mode = Node.PROCESS_MODE_DISABLED
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	await ticks(2)
	_layout = _stage.layout
	for cell in _layout.pits:
		for dir in DungeonLayout.NEIGHBORS:
			if not _layout.pits.has(cell - dir) and not _layout.by_pit(cell - dir * 2) and _layout.cells.has(cell - dir * 2):
				_way = Vector3(dir.x, 0, dir.y)
				_rim = DungeonLayout.to_world(cell) - _way * 2.0
				_inner = DungeonLayout.to_world(cell)
	print("    씨앗 %d 가장자리 %s 쪽 %s" % [DungeonStage.forced_seed, _rim, _way])
	await test_walk()
	await test_small()
	await test_big()
	await test_foe_paths()
	await test_born()
	await test_every_class()
	await test_shot()
	await test_jump()
	print("%s PIT TESTS passed=%d failed=%d" % [Run.region_id, _passed, _failed])
	get_tree().quit(1 if _failed else 0)


func test_rules() -> void:
	print("[배치]")
	var place := Database.region(Run.region_id)
	var bad := 0
	var rooms := 0
	var holed := {}
	var blocked := 0
	for i in 200:
		var layout := DungeonLayout.generate(i + 1, place)
		if not layout.validate().is_empty():
			bad += 1
		rooms += layout.rooms.filter(func(r: DungeonLayout.Room) -> bool: return r.type in [DungeonLayout.RoomType.COMBAT, DungeonLayout.RoomType.ELITE]).size()
		for cell in layout.pits:
			var room := layout.rooms[layout.pits[cell]]
			holed["%d-%d" % [i, room.id]] = true
			var middle := room.macro * DungeonLayout.PITCH
			# 문을 잇는 줄, 벽에 닿은 칸, 단과 맞닿은 칸에는 없다.
			var edge := DungeonLayout.NEIGHBORS.any(func(d: Vector2i) -> bool: return not layout.cells.has(cell + d) and not layout.pits.has(cell + d))
			if cell.x == middle.x or cell.y == middle.y or edge or layout.cells.has(cell) or DungeonLayout.NEIGHBORS.any(func(d: Vector2i) -> bool: return layout.raised.has(cell + d)):
				blocked += 1
	check("던전 200개가 모두 온전함", bad == 0, bad)
	check("구덩이가 길을 막지 않음", blocked == 0, blocked)
	var share := float(holed.size()) / rooms
	check("전투방 열에 셋에서 여섯에 구덩이 (%.0f%%)" % (share * 100.0), share > 0.25 and share < 0.65)


func test_walk() -> void:
	print("[걷기]")
	_put(_player, _rim - _way * 1.5)
	await _walk(_way, 90)
	check("걸어서는 들어가지 못함", _layout.cells.has(_layout.cell_at(_player.global_position)) and (_player.global_position - _rim).dot(_way) < 0.0, _player.global_position)
	_put(_player, _rim - _way * 1.2)
	_player.input.move = _way
	_player.input.dodge_pressed = true
	await ticks(2)
	_player.input.dodge_pressed = false
	await ticks(40)
	_player.input.move = Vector3.ZERO
	check("구르거나 밀려도 플레이어는 안에 남음", _layout.cells.has(_layout.cell_at(_player.global_position)), _player.global_position)


func test_small() -> void:
	print("[작은 적]")
	await _clear_enemies()
	_put(_player, _rim - _way * 2.6)
	var foe: Enemy = await _foe(_rim - _way * 0.8)
	foe._pause = 99.0
	for i in 40:
		foe.move_with(_way * 4.0, 1.0 / 60.0)
	check("제 발로는 떨어지지 않음", not foe.is_dead and _layout.cells.has(_layout.cell_at(foe.global_position)))
	_put(foe, _rim - _way * 0.8)
	var before: int = Profile.totals.get("pits", 0)
	var got := []
	var note := func(who: Combatant, info: DamageInfo) -> void: got.append([who, info.source])
	Events.combatant_died.connect(note)
	# 가벼운 타격에는 떨어지지 않는다.
	foe.shove(_way * 3.5)
	await ticks(20)
	check("가볍게 밀면 버팀", not foe.is_dead)
	_put(foe, _rim - _way * 0.8)
	var blow := DamageInfo.new()
	blow.source = _player
	blow.amount = 10.0
	blow.direction = _way
	blow.knockback = 9.0
	blow.breaks_armor = true
	foe.receive_hit(blow)
	await ticks(40)
	check("세게 맞으면 떨어져 쓰러짐", foe.is_dead, foe.global_position)
	check("때린 이의 몫이 됨", got.size() == 1 and got[0][1] == _player, got)
	check("전리품은 바닥 위에", _layout.cells.has(_layout.cell_at(foe.global_position)), foe.global_position)
	check("떨어뜨린 수를 셈", Profile.totals.get("pits", 0) == before + 1)
	check("몸은 구덩이로 사라짐", foe.visual.position.y < -1.5 or not foe.visual.visible, foe.visual.position)
	Events.combatant_died.disconnect(note)


func test_big() -> void:
	print("[큰 적]")
	await _clear_enemies()
	var id: StringName = &""
	for data: EnemyData in Database.table("enemies").values():
		if data.rank == EnemyData.Rank.ELITE and data.body_script == null:
			id = data.id
			break
	var foe := _spawn(id, Vector3.ZERO)
	_put(foe, _rim - _way * 1.0)
	await ticks(70)
	foe._pause = 99.0
	_put(foe, _rim - _way * 1.0)
	var rest := foe.visual.position
	foe.shove(_way * 34.0)
	await ticks(3)
	for i in 30:
		if foe._wary > 0.0:
			break
		await ticks(1)
	var lost := _lost(foe) / foe.max_health
	check("큰 적은 다친 채 기어오름 (%.0f%%)" % (lost * 100.0), not foe.is_dead and lost > 0.1 and lost < 0.25, foe.global_position)
	await ticks(50)
	check("바닥으로 돌아와 제 모습", _layout.cells.has(_layout.cell_at(foe.global_position)) and absf(foe.visual.position.y - rest.y) < 0.2, foe.visual.position)
	var health := foe.health
	_put(foe, _rim - _way * 1.0)
	foe.shove(_way * 34.0)
	await ticks(30)
	check("한동안은 다시 떨어지지 않음", foe.health > health - foe.max_health * 0.05)


func test_foe_paths() -> void:
	print("[길찾기]")
	await _clear_enemies()
	var over := 0
	while _layout.pits.has(_layout.cell_at(_inner + _way * (4.0 * over))):
		over += 1
	var far := _inner + _way * 4.0 * over
	var foe: Enemy = await _foe(_rim - _way * 1.2)
	_put(_player, far)
	_player.max_health = 99999.0
	_player.health = 99999.0
	var reached := false
	for i in 600:
		await ticks(1)
		if foe.is_dead:
			break
		if foe.global_position.distance_to(far) < 3.2 and (foe.global_position - _inner).dot(_way) > 0.0:
			reached = true
			break
	check("건너편의 플레이어에게 돌아서 옴", reached, foe.global_position)
	check("오는 길에 떨어지지 않음", not foe.is_dead)


## 어느 직업이든 제 기술로 가장자리의 적을 떨어뜨릴 수 있어야 한다.
func test_every_class() -> void:
	print("[직업마다 떠미는 기술]")
	await _clear_enemies()
	_put(_player, _rim - _way * 2.6)
	for job: ClassData in Database.table("classes").values():
		var moves: Array[AttackData] = []
		moves.append_array(job.combo)
		if job.get("secondary") is AttackData:
			moves.append(job.get("secondary"))
		for skill in job.skills:
			if skill.attack:
				moves.append(skill.attack)
		var can: Array[String] = []
		for move in moves:
			var foe: Enemy = await _foe(_rim - _way * 0.8)
			foe.max_health = 99999.0
			foe.health = 99999.0
			for i in 6:
				if foe.is_dead:
					break
				_put(foe, _rim - _way * 0.8)
				_put(_player, _rim - _way * 2.6)
				foe._pause = 9.0
				foe.receive_hit(DamageInfo.from_attack(move, _player, foe.global_position))
				await ticks(34)
			if foe.is_dead:
				can.append(String(move.id))
			foe.queue_free()
			await ticks(1)
		check("%s: %s" % [job.display_name, ", ".join(can)], not can.is_empty())


func test_born() -> void:
	print("[구덩이 위에서 태어남]")
	await _clear_enemies()
	var foe := _spawn(&"skeleton_warrior", Vector3.ZERO)
	foe._inside = Vector3.INF
	_put(foe, _inner)
	await ticks(5)
	check("가장 가까운 바닥에서 시작", not foe.is_dead and _layout.cells.has(_layout.cell_at(foe.global_position)), foe.global_position)


func test_shot() -> void:
	print("[시야]")
	await _clear_enemies()
	check("구덩이 너머가 보임", MeleeQuery.has_line_of_sight(_stage.get_world_3d(), _rim - _way, _inner))
	check("곧장 걸을 수는 없음", not Ground.walkable(_rim - _way, _inner + _way * 0.1))


func test_jump() -> void:
	print("[순간이동]")
	_put(_player, _rim - _way * 1.0)
	await ticks(2)
	_player.global_position = _inner
	await ticks(3)
	check("구덩이 위에 내려서면 가장자리로 돌아옴", _layout.cells.has(_layout.cell_at(_player.global_position)), _player.global_position)
