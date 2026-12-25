extends "res://tests/run_tests.gd"
## 지역별 검증. REGION 환경변수로 지역을 고른다. PART=place|mobs|boss로 나눠 돌릴 수 있다.
## 실행: REGION=frost PART=mobs godot --headless --fixed-fps 60 res://tests/region_tests.tscn

var _region: RegionData
var _hurt := 0.0


func _ready() -> void:
	seed(11)
	_region = Database.region(StringName(OS.get_environment("REGION")))
	Profile.path = "user://test_region_%s_%s.json" % [_region.id, OS.get_environment("PART")]
	Profile.reset(&"knight")
	Run.region_id = _region.id
	_detach.call_deferred()


func _detach() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	var part := OS.get_environment("PART")
	if part in ["", "place"]:
		test_region_data()
		test_migration()
	await _open_stage()
	_use_stub()
	# 방에 원래 있는 적이 시험에 끼어들지 않게 한다.
	for room: CombatRoom in _stage.combat_rooms.values():
		room.state = CombatRoom.State.CLEARED
	Events.hit_landed.connect(func(_i: DamageInfo, target: Combatant, _r: int, dealt: float) -> void:
		if target == _player:
			_hurt += dealt)
	if part in ["", "place"]:
		test_doorways()
		await test_gimmicks()
		await test_secret()
		await test_events()
	if part in ["", "mobs"]:
		await test_monsters()
		await test_affixes()
		await test_relics()
	if part in ["", "boss"]:
		await test_boss()
	print("%s/%s TESTS passed=%d failed=%d" % [_region.id, part, _passed, _failed])
	get_tree().quit(1 if _failed else 0)


# --- 데이터 ---

func test_region_data() -> void:
	print("[지역 자료]")
	var foes := Database.table("enemies").values().filter(func(e: EnemyData) -> bool: return e.region == _region.id)
	check("몬스터 4종 이상", foes.size() >= 5, foes.size())
	check("정예와 보스가 있음", foes.any(func(e: EnemyData) -> bool: return e.rank == EnemyData.Rank.ELITE) and foes.any(func(e: EnemyData) -> bool: return e.rank >= EnemyData.Rank.BOSS))
	var bad: PackedStringArray = []
	var seals := 0
	for layout_seed in 300:
		var layout := DungeonLayout.generate(layout_seed + 1, _region)
		var problems := layout.validate()
		if problems:
			bad.append("%d %s" % [layout_seed + 1, problems])
		if layout.seal_edge():
			seals += 1
	check("던전 300개에 막힌 길이 없음", bad.is_empty(), bad.slice(0, 3))
	check("던전마다 숨겨진 방이 하나", seals == 300, seals)
	var rng := RandomNumberGenerator.new()
	for kind in ["combat", "elite", "boss", "rare"]:
		var ok := true
		for depth in range(1, 8):
			var entry := EncounterData.pick(kind, depth, rng, [], _region.id)
			for wave in entry.waves():
				ok = ok and wave.all(func(e: EnemyData) -> bool: return e != null and (e.region == _region.id or (_region.stages > 1 and Database.region(e.region).order < _region.order)))
		check("전투 구성 %s" % kind, ok)
	check("기록 조각 3개", PageData.of_region(_region.id).size() == 3)
	for track in [_region.music_ambient, _region.music_combat, _region.music_boss]:
		check("음악 파일 %s" % track, ResourceLoader.exists("res://audio/%s.ogg" % track) or ResourceLoader.exists("res://audio/%s.wav" % track))
	if _region.id != &"crypt":
		var gear := Database.table("items").values().filter(func(i: ItemData) -> bool: return i.region == _region.id)
		check("지역 장비 10종 이상", gear.size() >= 10, gear.size())


## 지역이 없던 저장본(버전 1)을 읽는다.
func test_migration() -> void:
	print("[저장 호환]")
	Profile.reset(&"mage")
	Profile.gold = 77
	Profile.add_item(ItemFactory.create(&"mail", 2, RandomNumberGenerator.new()))
	Profile.wins = 3
	Profile.save()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Profile.path))
	data.version = 1
	for key in ["region_clears", "pages", "shards"]:
		data.erase(key)
	for item: Dictionary in data.bag:
		item.erase("fav")
	var file := FileAccess.open(Profile.path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	check("이전 저장본을 읽음", Profile.load_from_disk())
	check("금화·가방·직업 유지", Profile.gold == 77 and Profile.bag.size() == 1 and Profile.class_id == &"mage")
	check("예전 승리는 지하묘지 돌파로", Profile.region_clears.get("crypt", 0) == 3)
	check("다음 지역이 열림", Database.region(&"frost").is_open())
	Profile.save()
	check("새 형식으로 다시 저장", Profile.load_from_disk() and Profile.region_clears.get("crypt", 0) == 3)
	Profile.reset(&"knight")
	check("새 게임은 첫 지역만 열림", RegionData.ordered().filter(func(r: RegionData) -> bool: return r.is_open()).size() == 1)


# --- 장소 ---

func _combat_room() -> CombatRoom:
	for room: CombatRoom in _stage.combat_rooms.values():
		if room.room.type == DungeonLayout.RoomType.COMBAT:
			return room
	return null


func test_gimmicks() -> void:
	print("[환경 장치]")
	var combat := _combat_room()
	var center := combat.room.center()
	combat.state = CombatRoom.State.FIGHTING
	combat.set_physics_process(false)
	for others: Array in _stage.gimmicks.values():
		for other: RoomGimmick in others:
			other.queue_free()
	var kinds := _region.gimmicks.keys()
	for table in _region.stage_gimmicks:
		for id: StringName in table:
			if not kinds.has(id):
				kinds.append(id)
	for id in kinds:
		_reset_player()
		_player.global_position = center
		var gimmick := RoomGimmick.create(id, _stage, combat, _stage.layout, _player, 3)
		await ticks(2)
		await call("_check_" + id, gimmick, center)
		gimmick.queue_free()
		_player.statuses = StatusEffects.new(_player)
		await ticks(2)
	combat.set_physics_process(true)
	combat.state = CombatRoom.State.CLEARED
	_reset_player()


func _check_slippery_ice(gimmick: RoomGimmick, center: Vector3) -> void:
	var stops := []
	var dry := func(at: Vector3) -> bool: return gimmick._patches.all(func(p: Vector4) -> bool: return Vector2(at.x - p.x, at.z - p.z).length() > p.w + 0.4)
	for spot in [center, Vector3(gimmick._patches[0].x, 0, gimmick._patches[0].z)]:
		_player.global_position = spot
		_player.velocity = Vector3.ZERO
		var way := Vector3.RIGHT
		for i in 8:
			way = Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 8.0)
			# 마른 바닥을 잴 때는 걷다가 빙판에 들어서지 않는 쪽을 고른다.
			if Ground.strolls(spot, spot + way * 3.0, 0.5) and (spot != center or (dry.call(spot + way) and dry.call(spot + way * 2.0))):
				break
		_player.input.move = way
		await ticks(12)
		_player.input.move = Vector3.ZERO
		var from := _player.global_position
		await ticks(20)
		stops.append(from.distance_to(_player.global_position))
	check("빙판에서 더 미끄러짐", stops[1] > stops[0] * 1.5, stops)


## 장치의 단단한 것이 입구를 막지 않는다.
func test_doorways() -> void:
	var bad := 0
	var tight := 0
	var tried := 0
	for number in 30:
		var layout := DungeonLayout.generate(number + 1, _region)
		for room in layout.rooms:
			var gimmick := RoomGimmick.new()
			gimmick.layout = layout
			gimmick.room = room
			gimmick.rng = RandomNumberGenerator.new()
			gimmick.rng.seed = number
			for pos in gimmick.spots(4):
				tried += 1
				var cell := layout.cell_at(pos)
				for dir in DungeonLayout.NEIGHBORS:
					if layout.cells.has(cell + dir) and not room.has(cell + dir) and layout.passable(cell, dir):
						bad += 1
					elif not layout.cells.has(cell + dir) or not layout.passable(cell, dir):
						# 가운데가 벽면에서 2m는 떨어져야 돌기둥과 벽 사이로 사람이 지나간다.
						var out := (pos - DungeonLayout.to_world(cell)).dot(Vector3(dir.x, 0, dir.y))
						tight += 1 if out > -0.6 and layout.cells.has(cell - dir) and layout.passable(cell, -dir) else 0
			gimmick.free()
	check("장치 자리 %d곳이 입구를 막지 않음" % tried, tried > 100 and bad == 0, bad)
	check("벽과의 틈에 끼는 자리가 없음", tight == 0, tight)


func _check_cold_wave(gimmick: RoomGimmick, center: Vector3) -> void:
	_player.global_position = center if not gimmick.is_warm(center) else center + Vector3(5, 0, 5)
	_hurt = 0.0
	gimmick.time_left = 0.05
	await ticks(6)
	check("한파가 피해와 냉기를 줌", _hurt > 0.0 and _player.statuses.chill > 0.3, [_hurt, _player.statuses.chill])
	_player.statuses = StatusEffects.new(_player)
	_player._iframes = 0.0
	# 화로는 벽 가까이에도 선다. 던전 안쪽인 곁을 고른다.
	var beside: Vector3 = gimmick.braziers[0]
	for way: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		if Ground.layout.cells.has(Ground.layout.cell_at(gimmick.braziers[0] + way * 1.6)):
			beside = gimmick.braziers[0] + way * 1.6
			print("    화로 곁: ", way, " / 오른쪽 칸 있음: ", Ground.layout.cells.has(Ground.layout.cell_at(gimmick.braziers[0] + Vector3.RIGHT * 1.6)))
			break
	_player.global_position = beside
	_hurt = 0.0
	gimmick.time_left = 0.05
	await ticks(6)
	check("화로 곁에서는 피함", _hurt == 0.0 and _player.statuses.chill < 0.1, _hurt)


func _check_icicle_fall(gimmick: RoomGimmick, center: Vector3) -> void:
	_player.global_position = center
	_hurt = 0.0
	gimmick.time_left = 0.0
	await ticks(40)
	check("고드름은 예고가 먼저", _hurt == 0.0)
	await ticks(50)
	check("고드름이 피해를 줌", _hurt > 0.0)


func _check_current(gimmick: RoomGimmick, _center: Vector3) -> void:
	var middle: Vector2 = gimmick._rect.get_center()
	_player.global_position = Vector3(middle.x, 0, middle.y)
	var from := _player.global_position
	await ticks(30)
	var moved := _player.global_position - from
	check("해류가 떠밂", moved.dot(gimmick.direction) > 0.5, moved)
	var before: Vector3 = gimmick.direction
	gimmick.time_left = 0.01
	await ticks(3)
	check("해류 방향이 뒤집힘", gimmick.direction == -before)


func _check_pressure_vent(gimmick: RoomGimmick, _center: Vector3) -> void:
	var next: int = (gimmick._next + 1) % gimmick.vents.size()
	_player.global_position = gimmick.vents[next]
	var foe := _spawn(_mob(), Vector3(0.9, 0, 0))
	await ticks(70)
	foe.set_physics_process(false)
	foe.global_position = gimmick.vents[next] + Vector3(0.9, 0, 0)
	_player.global_position = gimmick.vents[next]
	_player._iframes = 0.0
	_hurt = 0.0
	var health := foe.health
	gimmick._next = next - 1
	gimmick.time_left = 0.0
	await ticks(85)
	check("분출구가 플레이어를 침", _hurt > 0.0)
	check("분출구가 적도 침", foe.health < health)
	await _clear_enemies()


func _check_flood(gimmick: RoomGimmick, center: Vector3) -> void:
	var speeds := []
	for i in 2:
		_player.global_position = center
		_player.input.move = Vector3.RIGHT
		await ticks(15)
		speeds.append(_player.velocity.length())
		_player.input.move = Vector3.ZERO
		gimmick.time_left = 0.01
		await ticks(120)
	check("물이 차면 느려짐", speeds[1] < speeds[0] * 0.85, speeds)


func _check_warp_pads(gimmick: RoomGimmick, _center: Vector3) -> void:
	check("발판이 한 쌍", gimmick.pads.size() == 2)
	_player.global_position = gimmick.pads[0]
	await ticks(4)
	check("밟으면 반대편으로", _player.global_position.distance_to(gimmick.pads[1]) < 1.5)
	await ticks(130)
	check("서 있는 동안 되돌아가지 않음", _player.global_position.distance_to(gimmick.pads[1]) < 1.5)
	gimmick.combat.state = CombatRoom.State.CLEARED
	_player.global_position = gimmick.pads[0]
	gimmick._armed = true
	await ticks(4)
	check("전투가 끝나면 꺼짐", _player.global_position.distance_to(gimmick.pads[0]) < 1.5)
	gimmick.combat.state = CombatRoom.State.FIGHTING


func _check_gravity_well(gimmick: RoomGimmick, _center: Vector3) -> void:
	var inside := NavigationServer3D.map_get_closest_point(_stage.get_world_3d().navigation_map, gimmick.center + Vector3(3.5, 0, 0)) * Vector3(1, 0, 1)
	_player.global_position = inside
	gimmick.time_left = 0.01
	var before := _player.global_position.distance_to(gimmick.center)
	await ticks(60)
	check("중심으로 끌려감", _player.global_position.distance_to(gimmick.center) < before - 0.6, [before, _player.global_position.distance_to(gimmick.center)])
	# 걸어서 벗어날 수 있어야 한다.
	var start := _player.global_position.distance_to(gimmick.center)
	_player.input.move = ((_player.global_position - gimmick.center) * Vector3(1, 0, 1)).normalized()
	await ticks(25)
	check("걸어서 벗어날 수 있음", _player.global_position.distance_to(gimmick.center) > start)
	_player.input.move = Vector3.ZERO


func _check_rift_burst(gimmick: RoomGimmick, center: Vector3) -> void:
	_player.global_position = center
	_hurt = 0.0
	gimmick.time_left = 0.0
	await ticks(50)
	check("균열은 예고가 먼저", _hurt == 0.0)
	await ticks(60)
	check("균열이 터짐", _hurt > 0.0)


func _check_scorch(gimmick: RoomGimmick, center: Vector3) -> void:
	check("그늘이 둘", gimmick.shades.size() == 2)
	_player.global_position = center if not gimmick.in_shade(center) else center + Vector3(5, 0, 5)
	var from := _player.global_position
	await ticks(60)
	check("햇볕에서 열기가 쌓임", _player.statuses.heat > 0.02, _player.statuses.heat)
	gimmick.time_left = 0.01
	_hurt = 0.0
	for i in 330:
		_player.global_position = from
		await ticks(1)
	check("태양이 타오르면 몸에 불이 붙음", _hurt > 0.0 or _player.statuses.is_burning(), _player.statuses.heat)
	_player.statuses = StatusEffects.new(_player)
	_player.statuses.add_heat(0.6)
	_player.global_position = gimmick.shades[0]
	await ticks(60)
	check("그늘에서 식음", _player.statuses.heat < 0.3, _player.statuses.heat)
	gimmick.combat.state = CombatRoom.State.CLEARED
	_player.statuses.add_heat(0.4)
	_player.global_position = from
	await ticks(150)
	check("전투가 끝나면 식음", _player.statuses.heat < 0.15, _player.statuses.heat)
	gimmick.combat.state = CombatRoom.State.FIGHTING


func _check_lava_flow(gimmick: RoomGimmick, _center: Vector3) -> void:
	check("용암 웅덩이", gimmick.pools.size() >= 2)
	var spot: Vector3 = gimmick.pools[0].global_position + Vector3(2.0, 0, 0)
	_player.global_position = spot
	_hurt = 0.0
	await ticks(60)
	check("가라앉아 있을 때는 곁이 안전", _hurt == 0.0)
	var foe := _spawn(_mob(), Vector3(4, 0, 0))
	await ticks(70)
	foe.set_physics_process(false)
	foe.global_position = gimmick.pools[0].global_position
	var health := foe.health
	gimmick.time_left = 0.01
	await ticks(70)
	check("부풀면 넓어짐", gimmick.pools[0].radius > 2.4, gimmick.pools[0].radius)
	check("부푼 용암이 태움", _hurt > 0.0 or _player.statuses.is_burning() or _player.health < _player.max_health)
	check("용암이 적도 태움", foe.health < health or foe.data.immune.has(AttackData.Element.FIRE))
	await _clear_enemies()


func _check_ash_storm(gimmick: RoomGimmick, center: Vector3) -> void:
	_player.global_position = center
	var from := _player.global_position
	gimmick.time_left = 0.01
	await ticks(60)
	check("재폭풍이 떠밂", (_player.global_position - from).dot(gimmick.direction) > 0.4, _player.global_position - from)
	check("앞이 흐려짐", _stage.get_world_3d().environment.fog_density > _region.fog_density * 1.5)
	await ticks(400)
	check("폭풍이 그침", not gimmick.is_blowing() and _stage.get_world_3d().environment.fog_density < _region.fog_density * 1.3)


func _check_spore_pods(gimmick: RoomGimmick, center: Vector3) -> void:
	check("포자 주머니", gimmick.pods.size() >= 3 and is_instance_valid(gimmick.pods[0].pod))
	_player.global_position = center + Vector3(9, 0, 0)
	var foe := _spawn(_mob(), Vector3(0, 0, 0))
	await ticks(70)
	foe.set_physics_process(false)
	foe.global_position = gimmick.pods[0].pos + Vector3(1.2, 0, 0)
	foe.statuses.immunities.clear()
	gimmick.pods[0].pod.receive_hit(_enemy_hit(DamageInfo.Kind.MELEE, 10.0))
	await ticks(5)
	check("한 번 치면 터짐", not is_instance_valid(gimmick.pods[0].pod) or gimmick.pods[0].pod.is_dead)
	await ticks(60)
	check("독안개가 적을 중독시킴", foe.statuses.poison_stacks > 0)
	_player.global_position = gimmick.pods[0].pos
	await ticks(60)
	check("독안개가 플레이어도 중독시킴", _player.statuses.poison_stacks > 0)
	gimmick.pods[0].wait = 0.0
	await ticks(3)
	check("다시 자람", is_instance_valid(gimmick.pods[0].pod))
	await _clear_enemies()


func _check_grasping_vines(gimmick: RoomGimmick, center: Vector3) -> void:
	_player.global_position = center
	_hurt = 0.0
	gimmick.time_left = 0.0
	await ticks(50)
	check("덩굴은 예고가 먼저", _hurt == 0.0)
	var held := false
	for i in 40:
		_player.global_position = center
		await ticks(1)
		held = held or _player.statuses.is_held()
	check("덩굴이 묶음", _hurt > 0.0 and held, [_hurt, held])


func _check_living_ground(gimmick: RoomGimmick, _center: Vector3) -> void:
	gimmick.time_left = 0.0
	await ticks(110)
	check("땅이 솟음", gimmick.mounds.size() >= 1, gimmick.mounds.size())
	if gimmick.mounds:
		var mound: Node3D = gimmick.mounds[0]
		var from := mound.global_position
		var to := from + Vector3(3, 0, 0)
		check("솟은 땅이 시야를 막음", not MeleeQuery.has_line_of_sight(_stage.get_world_3d(), from - Vector3(3, 0, 0), to))
		await ticks(60)
		check("기어서 움직임", mound.global_position.distance_to(from) > 0.4)
	gimmick.time_left = 99.0
	await ticks(400)
	check("가라앉음", gimmick.mounds.is_empty())


func _check_orbit_rifts(gimmick: RoomGimmick, center: Vector3) -> void:
	_hurt = 0.0
	_player.global_position = center
	await ticks(110)
	check("한가운데는 안전", _hurt == 0.0)
	var before: float = gimmick.angle
	_player.global_position = gimmick._links[1].global_position * Vector3(1, 0, 1)
	_player._iframes = 0.0
	for i in 380:
		_player.global_position = center + Vector3(4, 0, 0)
		await ticks(1)
	check("사슬이 돎", absf(gimmick.angle - before) > 0.5)
	check("사슬에 닿으면 아픔", _hurt > 0.0)


func _check_elemental_tide(gimmick: RoomGimmick, center: Vector3) -> void:
	var turns := []
	for i in 3:
		_player.global_position = center + Vector3(4, 0, 0)
		_player._iframes = 0.0
		_hurt = 0.0
		turns.append(gimmick.turn)
		gimmick.time_left = 0.01
		for j in 130:
			_player.global_position = center + Vector3(4, 0, 0)
			await ticks(1)
		check("고리 %d이 닿음" % i, _hurt > 0.0)
	check("원소가 바뀜", turns[0] != turns[1] and turns[1] != turns[2], turns)


func test_secret() -> void:
	print("[숨겨진 방]")
	var seal := _stage.seal
	check("봉인이 있고 닫혀 있음", seal != null and not seal.is_open)
	var room := _stage.layout.room_of_type(DungeonLayout.RoomType.SECRET)
	var front := seal.global_transform * Vector3(0, 0, 1.5)
	var map := _stage.get_world_3d().navigation_map
	_stage._enter_chunk(_stage.layout.chunk_at(front))
	_player.global_position = front
	match seal.kind:
		RegionData.Seal.FLOODGATE:
			await ticks(5)
			check("문 앞에 서도 열리지 않음", not seal.is_open)
			_stage.dungeon.reveal(_stage.valve.room.id)
			_player.global_position = _stage.valve.global_position + Vector3(1, 0, 0)
			await ticks(20)
			check("전투 전에는 밸브가 안 돌아감", not _stage.valve.is_turned)
			_stage.cleared[_stage.valve.room.id] = true
			await ticks(100)
		RegionData.Seal.ILLUSION:
			await ticks(5)
		_:
			_player.input.aim_point = seal.global_position
			for i in 12:
				_player.input.attack_pressed = true
				await ticks(1)
				_player.input.attack_pressed = false
				await ticks(35)
	check("봉인이 열림", seal.is_open and _stage.layout.secret_open)
	check("발견 횟수 기록", Run.stats.secrets == 1, Run.stats)
	var path := NavigationServer3D.map_get_path(map, front, room.center(), true)
	check("숨겨진 방까지 걸어갈 수 있음", path.size() > 0 and path[-1].distance_to(room.center()) < 2.5, path.slice(-1))
	_reset_player()


func test_events() -> void:
	print("[사건]")
	var altar := _stage.altar
	var room := _stage.layout.room_of_type(DungeonLayout.RoomType.EVENT)
	check("사건방에 제단이 있음", altar != null and _stage.event != null)
	_stage.dungeon.reveal(room.id)
	_player.global_position = room.center() + Vector3(3, 0, 0)
	# 뽑기 창이 열려 멈추지 않게 전투 중으로 둔다.
	_stage.in_combat = true
	Run.fortune = Fortune.new()
	var count := 0
	for data: EventData in Database.table("events").values():
		if data.region and data.region != _region.id:
			continue
		_stage.event = data
		for choice in data.options():
			count += 1
			Run.gold = 500
			_player.health = _player.max_health * 0.8
			var before := _event_state()
			_stage.in_combat = true
			_stage.apply_event(choice)
			await ticks(2)
			if choice.get("ambush", false):
				await ticks(60)
				var foes := _stage.combat_rooms[room.id].members()
				check("%s: 특수 정예 등장" % data.id, foes.size() > 0 and foes[0].affix != &"", [foes.size(), _stage.combat_rooms[room.id].state, get_tree().paused, _stage.ui.is_open(), _player.is_dead])
				for foe in foes:
					foe.collapse()
				# 방이 정리되면 전투가 풀리므로 뽑기 창이 뜨지 않게 붙잡아 둔다.
				for i in 40:
					_stage.in_combat = true
					Run.fortune = Fortune.new()
					await ticks(1)
			elif not choice.has("label") or choice.size() > 3 or choice.keys().any(func(k: String) -> bool: return k not in ["label", "note", "say"]):
				check("%s/%s 결과가 적용됨" % [data.id, choice.label], _event_state() != before or choice.has("odds") or choice.has("page"))
			Run.fortune = Fortune.new()
	check("사건 선택지를 모두 확인", count >= 6, count)
	await _answers()
	_stage.in_combat = true
	for child in _stage.get_children():
		if child is ItemDrop:
			child.queue_free()
	Run.pacts.clear()
	_player.refresh_stats()
	_reset_player()


## 직업마다의 답: 모두 갖추었는지, 창에 뜨는지, 고르면 말하고 기억하는지.
func _answers() -> void:
	var broken: PackedStringArray = []
	var labels := {}
	for who: StringName in Database.table("classes"):
		var story := StoryData.of(who)
		for data: EventData in Database.table("events").values():
			var own := AnswerData.of(data.id, who)
			if own.is_empty() or own.note == "" or own.say == "" or story.lines(own.own).size() != 2 or own.has("mods") and not own.has("pact"):
				broken.append("%s %s" % [who, data.id])
			labels[own.get("label", "")] = true
			for key: Variant in own.get("mods", {}):
				if not Stats.INFO.has(StringName(key)):
					broken.append("%s %s %s" % [who, data.id, key])
	check("열 직업이 모든 사건에 저만의 답을 갖고 있다", broken.is_empty() and labels.size() == Database.table("classes").size() * Database.table("events").size(), [broken, labels.size()])
	var bare: PackedStringArray = []
	for data: EventData in Database.table("events").values():
		var altar := EventAltar.create(_region, data)
		altar.position = Vector3(0, -80, 0)
		_stage.add_child(altar)
		var prop := altar.scene.get_child(0) as MeshInstance3D
		if prop.mesh == null or prop.mesh.get_surface_count() == 0 or EventAltar.PEOPLE.has(data.id) != (altar.scene.find_child("AnimationPlayer", true, false) != null):
			bare.append(data.id)
		altar.queue_free()
	check("사건마다 제 모습이 있다", bare.is_empty(), bare)
	var event: EventData = Database.table("events").values().filter(func(e: EventData) -> bool: return e.region == _region.id or e.region == &"")[0]
	Profile.story.get_or_add(String(Profile.class_id), {}).erase("answer." + event.id)
	Profile.totals.erase("answers")
	var menu := EventMenu.new()
	menu.event = event
	menu.chosen.connect(_stage.apply_event)
	_stage.event = event
	_stage.ui.show_modal(menu)
	await ticks(3)
	var own := AnswerData.of(event.id)
	var shown := menu.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check("창에 내 답이 따로 뜬다", shown.has(own.label) and shown.has(StoryData.of(Profile.class_id).hero + "  !"), own.label)
	menu._pick(own)
	await ticks(3)
	check("고르면 말하고, 처음 한 번만 센다", _stage.ui.hud.subtitles.is_talking() and Profile.has_seen(own.own) and Profile.totals.get("answers") == 1)
	AnswerData.remember(own)
	check("같은 답은 다시 세지 않는다", Profile.totals.answers == 1 and Goals.progress(&"answers", &"") == 1)
	Run.fortune = Fortune.new()


func _event_state() -> Array:
	return [Run.gold, snappedf(_player.health, 0.1), Run.fortune.free, Run.fortune.souls, Run.pacts.size(), _stage.get_children().filter(func(n: Node) -> bool: return n is ItemDrop).size()]


# --- 몬스터 ---

func _mob() -> StringName:
	for data: EnemyData in Database.table("enemies").values():
		if data.region == _region.id and data.rank == EnemyData.Rank.NORMAL:
			return data.id
	return &""


## 전투방에서 사방 4m가 평평한 자리.
func _flat_spot() -> Vector3:
	var room := _combat_room().room
	for cell in _stage.layout.cells_of(room):
		var pos := DungeonLayout.to_world(cell)
		if range(8).all(func(i: int) -> bool:
			var to := pos + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0) * 3.5
			return Ground.walkable(pos, to) and is_equal_approx(Ground.height(pos), Ground.height(to)) and MeleeQuery.has_line_of_sight(_stage.get_world_3d(), pos, to)):
			return pos
	return room.center()


## 각 공격을 직접 시켜 예고 -> 피해 -> 마무리까지 도는지 본다.
func _try_attack(foe: Enemy, attack: AttackData) -> void:
	# 앞 공격이 남긴 장판과 균열이 모두 끝나 1.5초 동안 아프지 않을 때 시작한다.
	var calm := 0
	for i in 600:
		if not is_instance_valid(foe):
			return
		foe._pause = 9.0
		_hurt = 0.0
		_player.health = _player.max_health
		await ticks(1)
		_hurt = maxf(_hurt, _player.max_health - _player.health - 0.5)
		calm = calm + 1 if _hurt == 0.0 and foe.state == Enemy.State.ENGAGE else 0
		if calm >= 90:
			break
	var here := _player.global_position
	_hurt = 0.0
	_player.health = _player.max_health
	_player.statuses = StatusEffects.new(_player)
	foe.director.release(foe)
	foe._pause = 0.0
	foe._target = _player
	var near := maxf(foe.body_radius + 0.9, minf(attack.reach * 0.6, 3.0) + attack.lunge * 0.6) if attack.kind == AttackData.Kind.MELEE else (minf(3.2, attack.aoe_radius * 0.7) if attack.special == &"detonate" else 3.2)
	# 낭떠러지나 벽이 끼지 않은 쪽에 세운다.
	var side := Vector3.FORWARD
	for i in 16:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0)
		if Ground.strolls(here, here + way * near, foe.body_radius) and MeleeQuery.has_line_of_sight(_stage.get_world_3d(), here, here + way * (near + 0.5)):
			side = way
			break
	foe.global_position = here + side * near
	# 2층에서 옮겨 왔으면 떨어져 비틀거리므로 바닥에 바로 세운다.
	foe._floor = Ground.height(foe.global_position)
	foe._fall = 0.0
	foe._raise(foe._floor - foe.lift)
	foe.face_direction(-side)
	foe._start_attack(attack)
	var early := 0.0
	var limit := int((attack.windup + attack.active + attack.recovery + 4.0) * 60.0)
	var windup := int(minf(attack.windup, 0.3) * 60.0)
	for i in limit:
		_player.global_position = here
		# 장판처럼 타격 없이 깎는 피해도 센다.
		_hurt = maxf(_hurt, _player.max_health - _player.health - 0.5)
		_player.health = _player.max_health
		_player._iframes = 0.0
		# 지정한 공격만 재도록, 끝난 뒤 스스로 다음 공격을 시작하지 못하게 한다.
		foe._pause = 9.0
		await ticks(1)
		if not is_instance_valid(foe) or foe.is_dead:
			break
		if i < windup:
			early = _hurt
		if _hurt > 0.0 and foe.state in [Enemy.State.ENGAGE, Enemy.State.RECOVER]:
			break
	check("%s/%s 피할 틈이 있음" % [foe.data.id, attack.id], early == 0.0)
	check("%s/%s 맞음" % [foe.data.id, attack.id], _hurt > 0.0 or attack.special in [&"blink", &"ice_walls", &"counter", &"eggs"], [_hurt, Enemy.State.keys()[foe.state], here, foe.global_position, side, near, Ground.height(here), Ground.height(foe.global_position)])
	if foe.is_dead:
		check("스스로 터지는 공격만 쓰러짐", attack.special == &"detonate")
		return
	foe._cancel_attack()
	foe._enter(Enemy.State.ENGAGE)
	_player.statuses = StatusEffects.new(_player)
	for node in _stage.get_children():
		if node is GroundBlast or node is Projectile or node is PullField or node is Breakable or node is LingerZone:
			node.queue_free()
	# 바닥에 예약된 폭발이 다음 시험에 섞이지 않게 기다린다.
	await ticks(2)
	if attack.special:
		await ticks(190)


func test_monsters() -> void:
	print("[몬스터]")
	for data: EnemyData in Database.table("enemies").values():
		if data.region != _region.id or data.rank >= EnemyData.Rank.BOSS:
			continue
		_reset_player()
		_player.global_position = _flat_spot()
		var foe := _spawn(data.id, Vector3(0, 0, -3))
		await ticks(80)
		check("%s 등장" % data.id, (foe.is_targetable() or foe.buried) and foe.visual != null)
		foe.set_meta(&"free", true)
		for attack in data.attacks:
			await _try_attack(foe, attack)
			if attack.special == &"counter":
				await _check_counter(foe, attack)
			if attack.special == &"burrow":
				await _check_slow_burrow(foe, attack)
		if not is_instance_valid(foe) or foe.is_dead:
			await ticks(150)
			await _clear_enemies()
			continue
		var info := _enemy_hit(DamageInfo.Kind.MELEE, 99999.0)
		info.source = _player
		foe.receive_hit(info)
		check("%s 쓰러짐" % data.id, foe.is_dead)
		await ticks(150)
		check("%s 시체 정리" % data.id, not is_instance_valid(foe) or foe.is_queued_for_deletion() or foe.is_dead)
		await _clear_enemies()


## 느려진 적은 폭발이 끝난 뒤에야 솟는다. 그래도 폭발한 자리로 올라와야 한다.
func _check_slow_burrow(foe: Enemy, attack: AttackData) -> void:
	foe._target = _player
	foe._start_attack(attack)
	var spot := foe.blast_spot
	for i in int((attack.windup * 3.0 + 1.0) * 60.0):
		foe.statuses.chill = 0.5
		_player.health = _player.max_health
		foe._pause = 9.0
		await ticks(1)
		if not foe.buried:
			break
	check("%s 느려져도 폭발한 자리로 솟음" % foe.data.id, not foe.buried and Vector2(foe.global_position.x - spot.x, foe.global_position.z - spot.z).length() < 1.0, [foe.buried, foe.global_position, spot])
	foe._cancel_attack()
	foe._enter(Enemy.State.ENGAGE)
	await ticks(60)


## 받아치는 자세를 때리면 곧바로 반격한다.
func _check_counter(foe: Enemy, attack: AttackData) -> void:
	foe._start_attack(attack)
	await ticks(20)
	var info := _enemy_hit(DamageInfo.Kind.MELEE, 10.0)
	info.source = _player
	foe.receive_hit(info)
	await ticks(2)
	check("%s 받아치기" % foe.data.id, foe._attack == attack.follow_up, foe._attack.id)
	foe._cancel_attack()
	foe._enter(Enemy.State.ENGAGE)


func test_affixes() -> void:
	print("[특수 정예]")
	for affix: StringName in EliteAffix.TABLE:
		_reset_player()
		_player.global_position = _combat_room().room.center()
		var director := CombatDirector.new()
		_stage.add_child(director)
		var foe: Enemy = CombatRoom.ENEMY_SCENE.instantiate()
		foe.setup(Database.enemy(_mob()), director)
		foe.affix = affix
		foe.position = _player.global_position + Vector3(0, 0, -2)
		_stage.add_child(foe)
		await ticks(80)
		var table: Dictionary = EliteAffix.TABLE[affix]
		check("%s 체력과 이름" % affix, foe.max_health > foe.data.max_health * 1.4 and foe.title().begins_with(table.name), [foe.max_health, foe.title()])
		foe.set_physics_process(false)
		if affix == &"vampiric":
			foe.health = foe.max_health * 0.4
			var before := foe.health
			foe.on_landed(_player, 10.0)
			check("흡혈로 회복", foe.health > before)
		elif affix == &"frigid":
			foe.on_landed(_player, 10.0)
			check("서리가 냉기를 남김", _player.statuses.chill > 0.0)
			_player.statuses = StatusEffects.new(_player)
		elif affix == &"volatile":
			_player.global_position = foe.global_position + Vector3(1.2, 0, 0)
			_hurt = 0.0
			foe.set_physics_process(true)
			foe.collapse()
			await ticks(20)
			check("폭발은 예고가 먼저", _hurt == 0.0)
			_player._iframes = 0.0
			await ticks(50)
			check("쓰러진 뒤 폭발", _hurt > 0.0)
		await _clear_enemies()


# --- 유물 ---

func _relic_foe(offset := Vector3(0, 0, 2)) -> Enemy:
	var foe := _spawn(_mob(), offset)
	await ticks(70)
	foe.set_physics_process(false)
	foe.max_health = 9000.0
	foe.health = 9000.0
	foe.global_position = _player.global_position + offset
	return foe


func _wear(effect: StringName) -> void:
	_player.effects.clear()
	_player.effects[effect] = 1
	_player.relics.waits.clear()


func _deal(foe: Enemy, amount := 100.0, crit := false) -> float:
	var before := foe.health
	var info := _enemy_hit(DamageInfo.Kind.MELEE, amount)
	info.source = _player
	info.is_crit = crit
	foe.receive_hit(info)
	return before - foe.health


func test_relics() -> void:
	print("[유물]")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var relic := ItemFactory.roll_relic(rng, _region.id)
	check("지역 유물이 나옴", not relic.is_empty() and ItemFactory.data(relic).slot == "relic", relic)
	if relic:
		Profile.bag.clear()
		Profile.add_item(relic)
		Profile.equip(relic)
		_player.refresh_stats()
		check("장착하면 효과가 켜짐", _player.relics.has(Database.boon(relic.effect).effect), _player.effects)
		Profile.unequip("relic")
		_player.refresh_stats()
		check("벗으면 꺼짐", not _player.relics.has(Database.boon(relic.effect).effect))
	_reset_player()
	_player.global_position = _combat_room().room.center()
	var foe := await _relic_foe()
	match _region.id:
		&"crypt":
			_wear(&"relic_crown")
			_player.health = _player.max_health * 0.31
			var before := foe.health
			_player.receive_hit(_enemy_hit(DamageInfo.Kind.MELEE, _player.max_health * 0.1))
			await ticks(5)
			check("왕관: 위기에 폭발", foe.health < before)
			_wear(&"relic_lantern")
			var weak := await _relic_foe(Vector3(2.5, 0, 2))
			weak.health = 5.0
			before = foe.health
			_deal(weak)
			await ticks(20)
			check("등불: 영혼이 옮겨붙음", foe.health < before)
		&"frost":
			_wear(&"relic_frostheart")
			_deal(foe)
			check("서리심장: 냉기를 남김", foe.statuses.chill > 0.0)
			check("서리심장: 추가 피해", _player.relics.against(foe) > 1.0)
			_wear(&"relic_horn")
			var before := foe.health
			var dealt := _deal(foe, 10.0, true)
			await ticks(5)
			check("뿔: 치명타가 얼음 폭발", before - foe.health > dealt)
			_wear(&"relic_ember")
			await ticks(2)
			_player.statuses.add_chill(0.5)
			check("불씨: 냉기 면역", _player.statuses.chill == 0.0)
		&"sunken":
			_wear(&"relic_pearl")
			await ticks(3)
			check("진주: 막이 생김", _player.relics.pearl_ready)
			check("진주: 피해 감소", _player.relics.absorb(100.0) < 50.0 and not _player.relics.pearl_ready)
			_wear(&"relic_anchor")
			await ticks(30)
			check("닻: 멈춰 서면 강해짐", _player.relics.damage_multiplier() > 1.1 and _player.relics.taken_multiplier() < 0.9)
			_wear(&"relic_conch")
			for i in 5:
				_deal(foe, 5.0)
			await ticks(2)
			check("소라: 다섯 번째에 파도", _stage.get_children().any(func(n: Node) -> bool: return n is Projectile))
		&"void":
			_wear(&"relic_eye")
			foe.set_physics_process(true)
			foe.global_position = _player.global_position + Vector3(0, 0, 5)
			_player.relics.on_skill()
			await ticks(20)
			check("눈: 적을 끌어당김", foe.global_position.distance_to(_player.global_position) < 4.6, foe.global_position.distance_to(_player.global_position))
			_wear(&"relic_hourglass")
			_player.health = 5.0
			check("모래시계: 한 번 버팀", _player.relics.cheat_death() and _player.health > 20.0 and not _player.relics.cheat_death())
			_wear(&"relic_echo")
			foe.set_physics_process(false)
			var before := foe.health
			var dealt := 0.0
			for i in 30:
				dealt += _deal(foe, 5.0)
			await ticks(30)
			check("메아리: 되풀이 타격", before - foe.health > dealt + 1.0)
		&"ash":
			_wear(&"relic_sunstone")
			var before := foe.health
			_player.relics.on_skill()
			await ticks(5)
			check("태양 조각: 불길이 번짐", foe.health < before)
			var after := foe.health
			foe.statuses = StatusEffects.new(foe)
			_player.relics.on_skill()
			await ticks(5)
			check("태양 조각: 2.5초 기다림", foe.health == after, after - foe.health)
			_wear(&"relic_gear")
			for i in 12:
				_deal(foe, 1.0)
			check("톱니: 여덟 번까지 쌓임", _player.relics.gear == 8 and is_equal_approx(_player.relics.damage_multiplier(), 1.24), _player.relics.gear)
			await ticks(200)
			check("톱니: 쉬면 풀림", _player.relics.gear == 0)
		&"grove":
			_wear(&"relic_seed")
			_player.health = 50.0
			_player.relics.on_hurt()
			await ticks(120)
			check("씨앗: 맞은 직후에는 멈춤", _player.health <= 50.5, _player.health)
			await ticks(180)
			check("씨앗: 숨을 돌리면 회복", _player.health > 51.5, _player.health)
			_wear(&"relic_fang")
			foe.statuses.immunities.clear()
			_deal(foe, 1.0)
			check("송곳니: 중독시킴", foe.statuses.poison_stacks > 0)
			var near := await _relic_foe(Vector3(2.0, 0, 2))
			near.statuses.immunities.clear()
			_player.relics._on_death(foe, _enemy_hit(DamageInfo.Kind.MELEE, 1.0))
			await ticks(5)
			check("송곳니: 독이 번짐", near.statuses.poison_stacks > 0)
		&"ink":
			_wear(&"relic_stamp")
			var fresh := _player.relics.against(foe)
			foe.health = foe.max_health * 0.4
			check("낙관: 성한 적에게 강함", is_equal_approx(fresh, 1.25) and _player.relics.against(foe) == 1.0, fresh)
			foe.health = foe.max_health
			_wear(&"relic_brush")
			_player.global_position = foe.global_position - Vector3(0, 0, 2)
			var behind := await _relic_foe(Vector3(0, 0, 5))
			behind.set_physics_process(false)
			behind.global_position = foe.global_position + Vector3(0, 0, 3)
			var before := behind.health
			for i in 6:
				_deal(foe, 1.0)
			await ticks(5)
			check("붓: 여섯 번째에 줄을 벰", behind.health < before, before - behind.health)
		&"origin":
			_player.health = _player.max_health
			_wear(&"relic_first_star")
			var before := foe.health
			await ticks(60)
			check("첫 별: 별이 떨어짐", foe.health < before)
			_wear(&"relic_name")
			_player.health = _player.max_health
			check("이름: 온전하면 공격", is_equal_approx(_player.relics.damage_multiplier(), 1.25) and _player.relics.taken_multiplier() == 1.0)
			_player.health = _player.max_health * 0.5
			check("이름: 다치면 방어", _player.relics.damage_multiplier() == 1.0 and _player.relics.taken_multiplier() < 0.9)
			_wear(&"relic_worlds")
			foe.statuses = StatusEffects.new(foe)
			var seen := {}
			for i in 4:
				_deal(foe, 1.0)
				seen[_player.relics._world] = true
				await ticks(2)
			check("세계들: 네 원소가 돎", seen.size() == 4 and foe.statuses.is_burning() and foe.statuses.poison_stacks > 0)
	_player.refresh_stats()
	await _clear_enemies()


# --- 보스 ---

func test_boss() -> void:
	print("[보스]")
	var phases := 0
	for entry: EnemyData in Database.table("enemies").values():
		if entry.region == _region.id and entry.rank >= EnemyData.Rank.BOSS:
			phases += entry.phase_thresholds.size()
			await _fight_boss(entry)
	check("보스 페이즈 전환이 두 번 이상", phases >= 2, phases)


func _fight_boss(data: EnemyData) -> void:
	print("  ", data.display_name)
	await _clear_enemies()
	_reset_player()
	var room := _stage.layout.room_of_type(DungeonLayout.RoomType.BOSS)
	_stage.dungeon.reveal(room.id)
	_stage.combat_rooms[room.id].set_physics_process(false)
	_player.global_position = room.center() + Vector3(0, 0, 3)
	var director := CombatDirector.new()
	_stage.add_child(director)
	var boss: Boss = CombatRoom.BOSS_SCENE.instantiate()
	boss.setup(data, director)
	boss.position = room.center()
	_stage.add_child(boss)
	var summons := [0]
	boss.summon_requested.connect(func(list: Array[EnemyData]) -> void: summons[0] += list.size())
	await ticks(int(Boss.INTRO_TIME * 60.0) + 10)
	check("보스 등장", boss.is_targetable())
	check("페이즈 이름이 페이즈 수만큼", data.phase_titles.size() == data.phase_thresholds.size() and data.phase_thresholds.size() >= 1)
	var seen := {}
	var queue := data.attacks.duplicate()
	while queue:
		var attack: AttackData = queue.pop_front()
		if attack == null or seen.has(attack.id):
			continue
		seen[attack.id] = true
		queue.append(attack.follow_up)
		boss.phase = data.phase_thresholds.size()
		boss.exposed = 0.0
		await _try_attack(boss, attack)
	boss.phase = 0
	for i in data.phase_thresholds.size():
		boss.health = boss.max_health * data.phase_thresholds[i] + 1.0
		var info := _enemy_hit(DamageInfo.Kind.MELEE, 60.0)
		info.source = _player
		_player._iframes = 10.0
		boss.receive_hit(info)
		check("페이즈 %d 전환" % (i + 1), boss.phase == i + 1, boss.phase)
		await ticks(int(Boss.PHASE_TIME * 60.0) + 10)
		check("시련이 열림", boss.trial != null)
		for wait in 1900:
			if boss.trial == null:
				break
			_player._iframes = 10.0
			_player.health = _player.max_health
			await get_tree().physics_frame
		check("시련이 끝남", boss.trial == null)
	check("소환 요청", summons[0] > 0 or data.phase_summon.is_empty(), summons)
	# 땅에 파고든 왕은 맞지 않는다. 솟을 때까지 기다린다.
	for wait in 300:
		if boss.is_targetable():
			break
		await get_tree().physics_frame
	boss.health = 1.0
	var last := _enemy_hit(DamageInfo.Kind.MELEE, 500.0)
	last.source = _player
	boss.receive_hit(last)
	check("보스 처치", boss.is_dead)
	await ticks(30)
