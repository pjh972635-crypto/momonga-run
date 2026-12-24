extends "res://tests/road_tests.gd"
## 지난날의 그늘. CLASSES="knight mage"만 본다. PART=duel 이면 봇이 끝까지 겨룬다. SHOT=폴더.



func _ripe(id: StringName) -> void:
	Profile.reset(id)
	Profile.coached = true
	Profile.runs = 9
	for scene in ["prologue", "world", "trail.1", "trail.2", "trail.3"]:
		Profile.see(scene)
	for region in RegionData.ordered():
		if region.order <= 6:
			Profile.see("%s.won" % region.id)
			Profile.see("%s.after" % region.id)
			Profile.region_clears[String(region.id)] = 1
	# 여섯 지역을 돌파할 무렵의 차림
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var from := RegionData.ordered()[4]
	for i in 26:
		var item := ItemFactory.roll(rng, from.luck, 0, from.id)
		Profile.add_item(item)
		if Profile.is_better(item):
			Profile.equip(item)


func _run() -> void:
	var ids := OS.get_environment("CLASSES").replace(",", " ").split(" ", false)
	for id in ids:
		if OS.get_environment("PART") == "duel":
			await _duel(StringName(id))
		else:
			await _tale(StringName(id))
	print("TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


func _tale(id: StringName) -> void:
	_ripe(id)
	var hub := await _hub()
	var foil := hub.foil
	check("%s: 그늘이 선다" % id, foil != null and hub.step.get("foil", false) and hub.stations.has(foil.station))
	if foil == null:
		return
	var home := Vector2(foil.position.x, foil.position.z)
	check("%s: 겨룰 만큼 트인 자리" % id, hub.terrain.data.openness(home) > 2.5, [home, hub.terrain.data.openness(home)])
	_put(hub, foil.position + Vector3(1.3, 0, 1.3))
	await _wait(0.6)
	check("%s: 말하기 전에는 덤비지 않는다" % id, foil.state == WildPack.State.ASLEEP and hub._near.get("kind", &"") == &"foil", hub._near.get("title", ""))
	foil.meet()
	await _wait(0.3)
	if OS.get_environment("SHOT"):
		hub.ui.modal.next()
		hub.ui.modal.next()
		hub.ui.modal.next()
		await _snap("foil_%s_talk" % id)
	await _answer_all(hub)
	await _wait(1.6)
	check("%s: 말이 끝나면 겨룬다" % id, foil.state == WildPack.State.AWAKE and foil.members.size() == 1 and not hub.stations.has(foil.station))
	var enemy := foil.members[0]
	var names := enemy.data.attacks.map(func(a: AttackData) -> StringName: return a.id)
	var list := enemy.visual._anim.get_animation_list()
	var lost := enemy.data.attacks.filter(func(a: AttackData) -> bool: return a.anim and not list.has(String(a.anim)))
	check("%s: 다섯 기술과 그 동작" % id, names.size() == 5 and lost.is_empty(), lost.map(func(a: AttackData) -> StringName: return a.anim))
	hub.player.health = hub.player.max_health
	await _wait(2.0)
	await _snap("foil_%s_fight" % id)
	enemy.health = enemy.max_health * 0.45
	await _wait(0.4)
	check("%s: 반쯤 무너지면 흔들린다" % id, enemy.phase == 1 and hub.ui.hud.subtitles.is_talking())
	await _snap("foil_%s_half" % id)
	# 진다
	hub.player.health = 1.0
	hub.player.take_status_damage(999.0) if hub.player.has_method("take_status_damage") else hub.player.receive_hit(_blow(enemy))
	await _wait(3.6)
	check("%s: 지면 다시 기다린다" % id, not hub.player.is_dead and foil.state == WildPack.State.ASLEEP and foil.hidden and hub.stations.has(foil.station) and foil._figure.visible, [hub.player.is_dead, foil.state])
	# 다시 만나면 바로 겨룬다
	_put(hub, foil.position + Vector3(1.3, 0, 1.3))
	await _wait(0.4)
	foil.meet()
	await _wait(1.6)
	check("%s: 두 번째는 긴말이 없다" % id, foil.state == WildPack.State.AWAKE and not hub.ui.is_open())
	var health := hub.player.max_health
	var shards := Profile.shards
	_strike(hub, foil)
	await _wait(3.0)
	check("%s: 이기면 마지막 이야기가 열린다" % id, hub.ui.modal is TalkMenu)
	await _answer_all(hub)
	await _wait(0.3)
	check("%s: 힘과 보상을 얻고 사라진다" % id, hub.foil == null and hub.step.is_empty() and Profile.has_seen("foil.won") and Profile.shards >= shards + 30 and hub.player.max_health > health and Goals.progress(&"foils") >= 1)
	hub = await _hub()
	check("%s: 두 번 다시 나타나지 않는다" % id, hub.foil == null)


func _blow(from: Combatant) -> DamageInfo:
	var info := DamageInfo.from_attack(load("res://resources/attacks/king_slam.tres"), from, from.global_position)
	info.amount = 9999.0
	info.blockable = false
	return info


func _duel(id: StringName) -> void:
	_ripe(id)
	var hub := await _hub()
	var bot := WildBot.new()
	bot.skill = int(OS.get_environment("SKILL")) if OS.has_environment("SKILL") else 1
	hub.player.input.free()
	hub.player.input = bot
	hub.player.add_child(bot)
	Profile.see("foil.meet")
	var out: PackedStringArray = []
	for again in 3:
		var foil := hub.foil
		_put(hub, foil.position + Vector3(1.7, 0, 1.7))
		await _wait(0.4)
		hub.player.health = hub.player.max_health
		bot.goal = foil.position
		foil.meet()
		var time := 0.0
		while time < 120.0 and not hub.player.is_dead and foil.state != WildPack.State.DONE:
			await get_tree().physics_frame
			time += 1.0 / 60.0
			if foil.members:
				bot.goal = foil.members[0].global_position
			if time > 90.0 and fmod(time, 5.0) < 0.017 and foil.members:
				var foe := foil.members[0]
				print("  길어짐 %.0f초 나 %s 상태 %d 그늘 %s 상태 %d 체력 %d%% 보임 %s" % [time, hub.player.global_position - foil.position, hub.player.state, foe.global_position - foil.position, foe.state, foe.health / foe.max_health * 100.0, MeleeQuery.has_line_of_sight(hub.get_world_3d(), hub.player.global_position, foe.global_position)])
		if foil.members.is_empty() and not hub.player.is_dead and foil.state != WildPack.State.DONE:
			print("  시작 못함: 상태 %d 숨음 %s 거리 %.1f 멈춤 %s 창 %s" % [foil.state, foil.hidden, foil.position.distance_to(hub.player.global_position), get_tree().paused, hub.ui.modal])
		out.append("%s %.0f초 남은체력 %d%%" % ["승" if foil.state == WildPack.State.DONE else "패" if hub.player.is_dead else "시간", time, hub.player.health / hub.player.max_health * 100.0])
		if foil.state == WildPack.State.DONE:
			# 보상 이야기를 건너뛰고 다시 세운다
			hub = await _hub()
			hub.player.input.free()
			bot = WildBot.new()
			bot.skill = int(OS.get_environment("SKILL")) if OS.has_environment("SKILL") else 1
			hub.player.input = bot
			hub.player.add_child(bot)
		else:
			await _wait(3.4)
	print("DUEL %-10s 공격 %.0f 체력 %.0f | %s" % [id, hub.player.attack_power, hub.player.max_health, ", ".join(out)])
