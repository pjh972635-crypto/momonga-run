extends "res://tests/road_tests.gd"
## 마을 습격. PART=duel CLASSES="knight mage" 이면 봇이 싸운다. SHOT=폴더.


func _grown(upto: int) -> void:
	Profile.region_clears.clear()
	for region in RegionData.ordered():
		if region.order <= upto and region.id != Run.ENDLESS:
			Profile.region_clears[String(region.id)] = 1


func _run() -> void:
	Profile.coached = true
	if OS.get_environment("PART") == "duel":
		for id in OS.get_environment("CLASSES").split(" ", false):
			await _duel(StringName(id))
		get_tree().quit()
		return
	Profile.runs = 1
	_grown(8)
	var hub := await _hub()
	check("첫 탐험 전후에는 열리지 않는다", hub.siege == null)
	Profile.runs = 5
	_grown(0)
	hub = await _hub()
	check("되살아난 마을이 없으면 열리지 않는다", hub.siege == null)
	_grown(8)
	for i in 5:
		Profile.runs = 10 + i
		hub = await _hub()
		if hub.siege == null:
			check("균열이 열린다 %d" % i, false)
			continue
		var at := Vector2(hub.siege.position.x, hub.siege.position.z)
		check("%s: 트인 자리에 열린다" % hub.siege.place, hub.terrain.data.openness(at) > 2.0 and hub.terrain.is_clear(at, 1.4) and hub.siege.foes.size() == 12 and hub.stations.has(hub.siege.station), at)
	await _tale(hub)
	print("TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


func _tale(_old: HubStage) -> void:
	Profile.runs = 15
	Profile.fare = ""
	var hub := await _hub()
	var siege := hub.siege
	_put(hub, siege.position + Vector3(1.4, 0, 1.4))
	await _wait(0.6)
	check("손대기 전에는 잠잠하다", siege.state == WildPack.State.ASLEEP and hub.is_safe() and hub._near.get("kind", &"") == &"siege")
	if OS.get_environment("SHOT"):
		_put(hub, siege.position + Vector3(3.4, 0, 3.4))
		await _wait(1.0)
		await _snap("siege_shut")
	siege.begin()
	await _wait(2.0)
	check("마을 안에서도 싸울 수 있다", siege.state == WildPack.State.AWAKE and siege.members.size() == 4 and not hub.is_safe() and hub.fighting() and hub.player.skills_enabled and hub.ui.hud.subtitles.is_talking())
	await _snap("siege_wave")
	hub.player.drain(9999.0)
	await _wait(0.3)
	while hub.player.is_dead or Router.busy:
		await get_tree().process_frame
	await _wait(0.4)
	check("쓰러지면 다시 닫힌 채 기다린다", siege.state == WildPack.State.ASLEEP and siege.members.is_empty() and hub.stations.has(siege.station) and hub.is_safe())
	_put(hub, siege.position + Vector3(1.4, 0, 1.4))
	await _wait(0.3)
	siege.begin()
	var seen := []
	for i in 3:
		await _wait(3.6)
		seen.append([siege.wave, siege.members.size(), siege.members.filter(func(e: Enemy) -> bool: return e.data.rank == EnemyData.Rank.ELITE).size()])
		if i == 2:
			await _snap("siege_last")
		var shards := Profile.shards
		_strike(hub, siege)
		await _wait(0.3)
		if i < 2:
			check("물결 사이에도 끝나지 않는다", siege.state == WildPack.State.AWAKE and hub.fighting())
		else:
			check("마을을 지키면 보답이 있다", hub.siege == null and Profile.shards == shards + 8 and Profile.fare != "" and Profile.totals.get("sieges", 0) == 1, Profile.fare)
	check("세 물결, 마지막에 정예", seen == [[0, 4, 0], [1, 4, 0], [2, 4, 1]], seen)
	await _wait(2.0)
	check("균열이 사라지고 마을이 평온하다", not is_instance_valid(siege) and hub.is_safe() and Profile.has_seen("walk.siege") and Profile.has_seen("walk.saved"))
	hub = await _hub()
	check("같은 날 다시 열리지 않는다", hub.siege == null)


func _duel(id: StringName) -> void:
	for upto: int in [2, 5, 8]:
		Profile.reset(id)
		Profile.coached = true
		Profile.runs = 9 + upto
		_grown(upto)
		Profile.see("walk.siege")
		Profile.see("walk.saved")
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var from := RegionData.ordered()[mini(upto, 7) - 1]
		for i in 26:
			var item := ItemFactory.roll(rng, from.luck, 0, from.id)
			Profile.add_item(item)
			if Profile.is_better(item):
				Profile.equip(item)
		var hub := await _hub()
		var bot := WildBot.new()
		bot.skill = int(OS.get_environment("SKILL")) if OS.has_environment("SKILL") else 1
		hub.player.input.free()
		hub.player.input = bot
		hub.player.add_child(bot)
		var siege := hub.siege
		for turn in 12:
			var way := Vector3(2.6, 0, 0).rotated(Vector3.UP, TAU * turn / 12.0)
			var spot := Vector2(siege.position.x + way.x, siege.position.z + way.z)
			if hub.terrain.is_clear(spot, 0.7) and hub.terrain.data.openness(spot) > 1.0:
				_put(hub, siege.position + way)
				bot.goal = siege.position
				break
		await _wait(0.3)
		hub.player.health = hub.player.max_health
		siege.begin()
		var time := 0.0
		while time < 150.0 and not hub.player.is_dead and hub.siege != null:
			await get_tree().physics_frame
			time += 1.0 / 60.0
			if hub.siege and siege.members:
				bot.goal = siege.members[0].global_position
		print("SIEGE %-9s 지역 %d %s %.0f초 물결 %d 남은체력 %d%%" % [id, upto, "승" if hub.siege == null else "패" if hub.player.is_dead else "시간", time, siege.wave + 1 if is_instance_valid(siege) else 3, hub.player.health / hub.player.max_health * 100.0])
