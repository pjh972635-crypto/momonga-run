extends "res://tests/run_tests.gd"
## 끝없는 심연 검증. PART=plan|flow|boss, 또는 BOT=1이면 봇이 실제로 버틴다.
## BOT: CLASS WAVE(시작 물결) LIMIT(초) GEAR(장비 등급) SEED

func _ready() -> void:
	seed(int(_env("SEED", 7)))
	Profile.path = "user://test_endless_%s_%s.json" % [OS.get_environment("PART"), OS.get_environment("CLASS")]
	Profile.reset(StringName(OS.get_environment("CLASS") if OS.has_environment("CLASS") else "knight"))
	_detach.call_deferred()


func _env(key: String, fallback: float) -> float:
	return float(OS.get_environment(key)) if OS.has_environment(key) else fallback


func _detach() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	if OS.has_environment("BOT"):
		await _bot()
		get_tree().quit(0)
		return
	match OS.get_environment("PART"):
		"flow": await test_flow()
		"deep": await test_deep()
		"boss": await test_bosses()
		_: test_plan()
	print("TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


func _open(from := 1) -> void:
	EndlessStage.first_wave = from
	DungeonStage.forced_seed = int(_env("SEED", 5))
	get_tree().change_scene_to_file(Router.ENDLESS)
	await get_tree().scene_changed
	_stage = get_tree().current_scene
	_player = _stage.player
	await ticks(10)


func test_plan() -> void:
	print("[계획]")
	check("마지막 지역을 넘어야 열림", not Database.region(Run.ENDLESS).is_open())
	Profile.region_clears["origin"] = 1
	check("돌파하면 열림", Database.region(Run.ENDLESS).is_open())
	check("지역 목록에는 섞이지 않음", RegionData.ordered().size() == 8)
	var same := WavePlan.build(12, 99)
	var again := WavePlan.build(12, 99)
	check("시드가 같으면 같은 물결", str(same.groups) == str(again.groups) and same.gimmicks == again.gimmicks)
	var themes := {}
	var ok_groups := true
	var bosses := {}
	var last := 0.0
	var rising := true
	for wave in range(1, 81):
		var plan := WavePlan.build(wave, 99, 1)
		themes[plan.theme.id] = true
		rising = rising and WavePlan.health_at(wave) > last
		last = WavePlan.health_at(wave)
		for group in plan.groups:
			ok_groups = ok_groups and group.size() >= 1 and group.size() <= 9
			for enemy: EnemyData in group:
				if enemy.rank >= EnemyData.Rank.BOSS:
					bosses[enemy.id] = true
					ok_groups = ok_groups and WavePlan.is_boss_wave(wave)
	check("여덟 지역이 모두 나옴", themes.size() == 8, themes.keys())
	check("모든 왕이 나옴", bosses.size() == WavePlan.monsters(&"", EnemyData.Rank.BOSS, EnemyData.Rank.FINAL_BOSS).size(), bosses.keys())
	check("무리 크기가 알맞음", ok_groups)
	check("체력이 계속 오름", rising)
	check("환경 장치가 겹침", WavePlan.build(3, 99).gimmicks.size() == 1 and WavePlan.build(19, 99).gimmicks.size() >= 2)
	var twin := WavePlan.build(15, 99)
	check("열다섯 번째부터 왕이 둘", twin.groups[0].size() == 2)
	var origin := Database.enemy(twin.groups[0][0].id)
	check("왕이 남의 기술을 씀", twin.groups[0][0].attacks.size() > origin.attacks.size())
	check("원본 자료는 그대로", twin.groups[0][0] != origin and origin.attacks.all(func(a: AttackData) -> bool: return not String(a.id).ends_with("_borrowed")))
	var laws := {}
	var rng := RandomNumberGenerator.new()
	for i in AbyssLaw.TABLE.size():
		laws[AbyssLaw.pick(laws, rng)] = 1
	check("법칙은 다 모일 때까지 겹치지 않음", laws.size() == AbyssLaw.TABLE.size())
	Profile.record_endless(7, 40, 300)
	check("더 낮은 기록은 남지 않음", not Profile.record_endless(6, 90, 300) and Profile.best_wave() == 7)
	Profile.save()
	Profile.endless = {}
	check("기록이 저장됨", Profile.load_from_disk() and Profile.best_wave(&"knight") == 7)


func _clear_wave() -> void:
	for i in 900:
		if not _stage.in_combat:
			return
		for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
			if not enemy.is_dead and enemy.state != Enemy.State.SPAWN:
				enemy.health = 1.0
				var info := DamageInfo.new()
				info.amount = 9999.0
				info.source = _player
				info.kind = DamageInfo.Kind.MELEE
				info.direction = Vector3.FORWARD
				info.is_proc = true
				if enemy is Boss:
					enemy._transition = 0.0
					enemy.phase = enemy.data.phase_thresholds.size()
				enemy.statuses.immunities.clear()
				enemy.armor = 0.0
				enemy.receive_hit(info)
				if not enemy.is_dead:
					enemy.global_position += Vector3(0.0, 0, 0)
		_player.health = _player.max_health
		await ticks(4)


func _skip_choices() -> void:
	await ticks(3)
	Run.fortune = Fortune.new()
	if _stage.ui.is_open():
		_stage.ui.modal.close()
	await ticks(3)


## 쉬는 시간을 건너뛰고 다음 물결이 시작될 때까지. 무대가 바뀌는 동안도 기다린다.
func _next_wave(number: int) -> void:
	for i in 400:
		if not _stage._falling:
			_stage.rest_left = 0.0
		await ticks(1)
		await get_tree().process_frame
		if _stage.wave == number and _stage.in_combat and _stage.arena.enemies_left() > 0:
			return


## 층을 많이 내려가도 무대마다 싸울 수 있고 쌓이는 것이 없다.
func test_deep() -> void:
	print("[깊이]")
	Profile.region_clears["origin"] = 1
	await _open()
	_player.input = StubInput.new()
	var shapes := {}
	var themes := {}
	var nodes := 0
	var kinds := {}
	for number in range(1, 32):
		await _skip_choices()
		await _next_wave(number)
		if _stage.wave != number:
			check("물결 %d에 닿음" % number, false, _stage.wave)
			return
		themes[_stage.dungeon.region.id] = true
		shapes[_stage.layout.cells.size() * 100 + _stage.layout.raised.size()] = true
		kinds[_stage.plan.kind] = true
		if number == 11:
			nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		await _clear_wave()
	check("서른한 번째 물결까지 끊기지 않음", _stage.wave == 31 and Run.active)
	check("층마다 다른 지역", themes.size() == 7, themes.keys())
	check("무대의 모양이 다양함", shapes.size() >= 7, shapes.size())
	check("성격이 다른 물결", kinds.size() >= 3, kinds)
	# 마지막 싸움의 불꽃이 사그라질 때까지 기다린다.
	await _skip_choices()
	for i in 240:
		await _skip_choices()
		await ticks(1)
	check("멈춘 채로 재지 않음", not get_tree().paused)
	var grown := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - nodes
	var census := {}
	for node in _stage.get_children():
		var key := node.get_class() if node.get_script() == null else String(node.get_script().resource_path.get_file())
		census[key] = census.get(key, 0) + 1
	# 장비는 층을 내려갈 때 거두어지므로 따로 센다. 한 층의 장비가 넘치지 않는지도 본다.
	var drops: int = census.get("item_drop.gd", 0)
	check("무대에 남은 것이 없음", _stage.get_child_count() - drops < 40, census)
	check("장비가 층마다 거두어짐", drops < 40, drops)
	check("노드가 쌓이지 않음", grown < 1200, [grown, census])
	print(census, " ", nodes, " +", grown)


func test_flow() -> void:
	print("[진행]")
	Profile.region_clears["origin"] = 1
	await _open()
	_player.input = StubInput.new()
	check("무대가 하나", _stage.layout.rooms.size() == 1 and _stage is EndlessStage)
	check("시작 전에는 쉼", not _stage.in_combat and _stage.objective().contains("다음 물결"))
	await ticks(300)
	check("첫 물결 시작", _stage.wave == 1 and _stage.in_combat)
	await ticks(60)
	var base: Enemy = get_tree().get_nodes_in_group(&"enemies")[0]
	check("적이 나타남", base != null)
	_player.global_position = Vector3(400, 0, 0)
	await ticks(30)
	check("무대 밖으로 나가면 들어옴", _player.global_position.length() < 40.0, _player.global_position)
	await _clear_wave()
	check("물결을 넘김", not _stage.in_combat and Run.stats.rooms == 1)
	check("기록이 바로 남음", Profile.best_wave() == 1)
	for wave in range(2, 6):
		await _skip_choices()
		await _next_wave(wave)
		check("물결 %d" % wave, _stage.wave == wave and _stage.in_combat)
		if wave == 5:
			check("왕의 자리는 넓고 평평함", _stage.layout.raised.is_empty() and _stage.layout.rooms[0].pillars.is_empty())
			check("왕이 내려옴", get_tree().get_nodes_in_group(&"enemies").any(func(e: Enemy) -> bool: return e is Boss))
			await ticks(170)
		await _clear_wave()
	check("법칙이 하나 늘어남", _stage.laws.size() == 1, _stage.laws)
	check("끝나는 문이 없음", not _stage.get_children().any(func(n: Node) -> bool: return n is ExitPortal) and _stage.destination() == Vector3.INF)
	check("탐험은 이어짐", Run.active and _stage.objective().contains("심연 2층"), _stage.objective())
	var drops := _stage.get_children().filter(func(n: Node) -> bool: return n is ItemDrop).size()
	check("왕의 보상", drops >= 2, drops)
	_stage.laws.clear()
	for id: StringName in AbyssLaw.TABLE:
		_stage.laws[id] = 1
	_stage._prepare()
	await _skip_choices()
	var before := _stage.dungeon
	var bag := Profile.bag.size()
	await _next_wave(6)
	check("더 깊은 층의 새 무대", _stage.wave == 6 and not is_instance_valid(before) and _stage.dungeon.region == _stage.plan.theme)
	check("무대가 하나만 남음", _stage.get_children().filter(func(n: Node) -> bool: return n is DungeonBuilder or n is EndlessRoom).size() == 2)
	check("줍지 못한 보상을 챙겨 옴", Profile.bag.size() + Run.loot.size() > bag, [Profile.bag.size(), bag])
	check("바닥 위에 서 있음", _stage.layout.chunk_at(_player.global_position) == 0)
	var foe: Enemy = get_tree().get_nodes_in_group(&"enemies").filter(func(e: Enemy) -> bool: return not e.is_dead)[0]
	check("법칙이 적에게 걸림", foe.stride > 1.2 and foe.pause_scale < 0.8 and foe.armor > 0.1 and foe.extra_regen > 0.0)
	check("근위대가 섞임", _stage.plan.groups.any(func(g: Array) -> bool: return g.any(func(e: EnemyData) -> bool: return e.rank >= EnemyData.Rank.ELITE)))
	var hurt := [0.0]
	# 보호막이 막아 낸 것도 맞은 것이다.
	var watch := func(_i: DamageInfo, target: Combatant, result: int, _dealt: float) -> void:
		if target == _player and result == DamageInfo.Result.HIT:
			hurt[0] += 1.0
	Events.hit_landed.connect(watch)
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.set_physics_process(false)
	_player.health = _player.max_health
	_player._iframes = 0.0
	for i in 500:
		await ticks(1)
		_player.health = maxf(_player.health, 50.0)
	check("별이 떨어져 맞음", hurt[0] > 0.0)
	Events.hit_landed.disconnect(watch)
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.set_physics_process(true)
	await _clear_wave()
	_stage.player.health = 1.0
	await _skip_choices()
	await _next_wave(7)
	Run.gold = 400
	_player.receive_hit(_death_blow())
	check("쓰러짐", _player.is_dead)
	for i in 500:
		await get_tree().process_frame
		if _stage.ui.is_open() and _stage.ui.modal is ResultMenu:
			break
	check("정산 창", _stage.ui.modal is ResultMenu and _stage.ui.modal.result.wave == 6 and _stage.ui.modal.result.record)
	check("쓰러져도 금화가 모두 남음", _stage.ui.modal.result.gold_kept == _stage.ui.modal.result.gold_found)
	check("지역 돌파로 세지 않음", Profile.wins == 0 and not Profile.region_clears.has("endless"))
	check("탐험 기록에 물결이 남음", Profile.history[0].wave == 6)
	# 여러 번 드나들어도 쌓이지 않는다.
	var nodes := 0
	Router.busy = false
	await _open(12)
	await ticks(330)
	_stage.ui.open_pause()
	await get_tree().process_frame
	_stage.ui.modal._confirm(Router.HUB)
	_stage.ui.modal.close()
	_stage.settle()
	for i in 300:
		await get_tree().process_frame
		if _stage.ui.is_open() and _stage.ui.modal is ResultMenu:
			break
	check("스스로 멈추면 정산", _stage.ui.modal is ResultMenu and not Run.active and _stage.ui.modal.result.victory)
	get_tree().paused = false
	for i in 4:
		Router.busy = false
		await _open(20)
		await ticks(330)
		if i == 1:
			nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	check("다시 들어가도 노드가 쌓이지 않음", int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - nodes < 400, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - nodes)
	check("고아 노드 없음", Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) < 5)


## 둘이 함께 온 왕이 빌린 기술까지 실제로 쓰는지 본다.
func test_bosses() -> void:
	print("[왕]")
	var from := int(_env("WAVE", 15))
	await _open(from)
	_player.input = StubInput.new()
	await _next_wave(from)
	await ticks(260)
	var kings := get_tree().get_nodes_in_group(&"enemies").filter(func(e: Enemy) -> bool: return e is Boss)
	check("왕이 둘", kings.size() == 2, kings.size())
	var used := {}
	for king: Boss in kings:
		for attack: AttackData in king.data.attacks:
			if not String(attack.id).ends_with("_borrowed"):
				continue
			for i in 200:
				if king._attack == null or king.state == Enemy.State.ENGAGE:
					break
				await ticks(1)
			_player.health = _player.max_health
			_player.global_position = king.global_position + Vector3(3, 0, 0) if king.global_position.x < 0 else king.global_position - Vector3(3, 0, 0)
			king.director.release(kings[0])
			king.director.release(kings[1])
			king._start_attack(attack)
			await ticks(1)
			used[attack.id] = king._attack == attack
			for i in 480:
				_player.health = _player.max_health
				await ticks(1)
				if king.state == Enemy.State.ENGAGE:
					break
			check("%s: %s 끝까지" % [king.data.id, attack.id], king.state == Enemy.State.ENGAGE, Enemy.State.keys()[king.state])
	check("빌린 기술이 있음", used.size() >= 3, used)
	kings[0].health = 1.0
	kings[0]._transition = 0.0
	kings[0].phase = 9
	var info := _death_blow()
	info.source = _player
	kings[0].armor = 0.0
	kings[0].receive_hit(info)
	await ticks(5)
	check("하나가 쓰러져도 하나는 남음", kings[0].is_dead and not kings[1].is_dead and _stage.in_combat)


func _bot() -> void:
	Profile.region_clears["origin"] = 1
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var rarity := int(_env("GEAR", 3))
	for i in 60:
		var item := ItemFactory.roll(rng, 1.0, rarity, &"origin")
		item.rarity = mini(item.rarity, rarity)
		item.upgrade = int(_env("PLUS", 5))
		if Profile.is_better(item) or not Profile.equipped.has(Profile.slot_for(item)):
			Profile.bag.append(item)
			Profile.equip(item)
	Profile.bag.clear()
	Profile.add_mastery(int(_env("MASTERY", 4000)))
	await _open(int(_env("WAVE", 1)))
	var bot := BotInput.new()
	bot.skill = int(_env("SKILL", 2))
	bot.stage = _stage
	_player.add_child(bot)
	_player.input = bot
	var clock := 0
	var log: PackedStringArray = []
	var done := [false]
	Events.player_died.connect(func() -> void: done[0] = true)
	Events.room_cleared.connect(func(_r: Variant) -> void: log.append("%d@%.0f hp%d lv%d" % [_stage.wave, Run.stats.time, roundi(100.0 * _player.health / _player.max_health), Run.level]))
	while not done[0] and clock < _env("LIMIT", 600) * 60:
		if _env("GOD", 0) > 0:
			_player.health = _player.max_health
		if _stage.ui.is_open() and _stage.ui.modal is DrawMenu:
			FateBot.step(_stage.ui.modal)
		clock += 1
		await get_tree().physics_frame
	print("RESULT %s wave=%d dead=%s time=%.0f 뽑기=%d kills=%d atk=%.0f hp=%.0f laws=%s | %s" % [Profile.class_id, _stage.wave, done[0], Run.stats.time, Run.level, Run.stats.kills, _player.attack_power, _player.max_health, _stage.laws, ", ".join(log)])
