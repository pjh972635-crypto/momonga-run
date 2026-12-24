extends "res://tests/world_tests.gd"
## 들판의 무리와 마을 사람의 부탁. PART=fight CLASSES="knight mage" 이면 봇이 무리와 싸운다.


class WildBot:
	extends BotInput
	var goal := Vector3.ZERO

	func _next_goal(_player: Player) -> Vector3:
		return goal

	func _room_center(player: Player) -> Vector3:
		return player.global_position

	func _room_children() -> Array[Node]:
		return []


func _ready() -> void:
	Profile.path = "user://test_wild_%s.json" % OS.get_environment("CLASSES").replace(",", "_")
	Profile.reset(&"knight")
	Settings.values.auto_dismantle = 0
	(func() -> void:
		get_tree().current_scene = null
		reparent(get_tree().root)
		if OS.get_environment("PART") == "fight":
			_fights()
		else:
			_run()).call_deferred()


func _hub() -> HubStage:
	for scene in ["prologue", "world"]:
		Profile.see(scene)
	get_tree().change_scene_to_file(Router.HUB)
	await get_tree().scene_changed
	await _wait(0.5)
	return get_tree().current_scene as HubStage


func _put(hub: HubStage, pos: Vector3) -> void:
	hub.player.global_position = pos
	hub.player.reset_physics_interpolation()
	hub.camera_rig.snap()


func _fights() -> void:
	for id in OS.get_environment("CLASSES").replace(",", " ").split(" ", false):
		Profile.reset(StringName(id))
		var hub: HubStage = await _hub()
		var bot := WildBot.new()
		bot.skill = 1
		hub.player.input.free()
		hub.player.input = bot
		hub.player.add_child(bot)
		var wins := 0
		var times: PackedStringArray = []
		var tried := [0, 4, 7, 11, 14]
		for index: int in tried:
			var pack := hub.packs[index]
			hub.player.health = hub.player.max_health
			# 벽 너머에서 시작하지 않게, 무리가 보이는 쪽에서 다가간다.
			var way := Vector3(0, 0, 8)
			for turn in 8:
				way = Vector3(0, 0, 8).rotated(Vector3.UP, TAU * turn / 8.0)
				if MeleeQuery.has_line_of_sight(hub.get_world_3d(), pack.position + way, pack.position):
					break
			_put(hub, pack.position + way)
			bot.goal = pack.position
			var clock := 0.0
			while pack.state != WildPack.State.DONE and not hub.player.is_dead and clock < 60.0:
				await get_tree().physics_frame
				clock += 1.0 / 60.0
			if pack.state == WildPack.State.DONE:
				wins += 1
			elif not hub.player.is_dead:
				print("  남은 것: 나 %s 상태 %d 이동 %s 안전 %s 무리 %d 대기 %d " % [hub.player.global_position - pack.position, hub.player.state, bot.move, hub.is_safe(), pack.state, pack._waiting.size()], pack.members.map(func(e: Enemy) -> String: return "%s %d %s hp%d 보임 %s" % [e.data.id, e.state, e.global_position - pack.position, e.health, MeleeQuery.has_line_of_sight(hub.get_world_3d(), hub.player.global_position, e.global_position)]))
			times.append("%s%s %s %.0f초 체력 %d%%" % [pack.region.id, "(우두머리)" if pack.strong else "", "승" if pack.state == WildPack.State.DONE else "패", clock, roundi(100.0 * hub.player.health / hub.player.max_health)])
			if hub.player.is_dead:
				while hub.player.is_dead or Router.busy:
					await get_tree().process_frame
				check("%s: 쓰러지면 마을에서 깨어난다" % id, hub.is_safe() and hub.player.health == hub.player.max_health)
		print("[%s] " % id, "  /  ".join(times))
		check("%s: 봇이 무리를 흩는다 (%d / %d)" % [id, wins, tried.size()], wins >= 3)
	print("TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


func _run() -> void:
	var hub: HubStage = await _hub()
	var regions := {}
	for pack in hub.packs:
		regions[pack.region.id] = true
	check("세계 곳곳에 무리가 산다 (%d)" % hub.packs.size(), hub.packs.size() >= 16 and regions.size() == 8, regions.keys())
	check("마을 안에서는 스킬을 쉬고 안전하다", hub.is_safe() and not hub.player.skills_enabled)
	await _wake(hub)
	await _defeat(hub)
	await _requests(hub)
	print("TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


func _wake(hub: HubStage) -> void:
	var pack := hub.packs[0]
	_put(hub, pack.position + Vector3(0, 0, 7.5))
	await _wait(1.2)
	check("가까이 가면 무리가 나타난다", pack.state == WildPack.State.AWAKE and pack.members.size() == pack.foes.size(), pack.members.size())
	check("들판에서는 스킬을 쓴다", hub.player.skills_enabled and hub.player.skill_unlocked(0))
	_put(hub, WorldPlan.center(&"guild"))
	await _wait(0.5)
	check("멀어지면 사라진다", pack.state == WildPack.State.ASLEEP or pack.position.distance_to(hub.player.global_position) < WildPack.REST)
	_put(hub, pack.position + Vector3(0, 0, 3))
	await _wait(2.6)
	check("눈에 띄면 덤빈다", hub.fighting())
	check("싸우는 동안은 상호작용이 막힌다", hub._near.is_empty())
	hub.travel(&"guild")
	await _wait(0.2)
	check("싸우는 동안은 길목석이 답하지 않는다", not Router.busy)
	_put(hub, WorldPlan.center(&"guild") + Vector3(3, 0, 5))
	await _wait(0.4)
	check("마을로 뛰면 쫓아오지 못한다", not hub.fighting() and pack.state == WildPack.State.ASLEEP)
	_put(hub, pack.position + Vector3(0, 0, 6))
	await _wait(1.0)
	pack.members[0].global_position = pack.position + Vector3(22, 0, 22)
	hub.player.global_position += Vector3(0, 0, 40)
	await _wait(0.6)
	check("숲 너머로 튕기면 되돌아온다", hub.terrain.data.openness(Vector2(hub.player.global_position.x, hub.player.global_position.z)) > -1.0 and hub.terrain.data.openness(Vector2(pack.members[0].global_position.x, pack.members[0].global_position.z)) > -0.5)
	_put(hub, pack.position + Vector3(0, 0, 6))
	await _wait(0.6)
	var gold := Profile.gold
	_strike(hub, pack)
	check("흩으면 금화와 재료를 얻는다", pack.state == WildPack.State.DONE and Profile.gold > gold and Profile.totals.get("wilds", 0) == 1)
	hub.player.health = 10.0
	await _wait(0.5)
	check("싸움이 끝나면 숨을 돌린다", hub.player.health > 10.0)
	check("다음 탐험까지는 비어 있다", pack.is_spent())
	Profile.runs += 1
	check("탐험을 다녀오면 다시 산다", not pack.is_spent())


func _strike(hub: HubStage, pack: WildPack) -> void:
	for enemy in pack.members.duplicate():
		if is_instance_valid(enemy) and not enemy.is_dead:
			enemy.collapse()


func _defeat(hub: HubStage) -> void:
	_put(hub, hub.packs[1].position + Vector3(0, 0, 4))
	await _wait(1.0)
	var gold := Profile.gold
	hub.player.statuses.poison_stacks = 3
	hub.player.drain(9999.0)
	await _wait(0.2)
	check("쓰러진다", hub.player.is_dead)
	while hub.player.is_dead or Router.busy:
		await get_tree().process_frame
	await _wait(0.5)
	check("가까운 마을에서 깨어나고 잃는 것이 없다", hub.is_safe() and Profile.gold == gold and hub.player.health > hub.player.max_health * 0.9 and hub.player.statuses.poison_stacks == 0)
	var before := hub.player.global_position
	_steer(Vector3(1, 0, 0))
	await _wait(0.4)
	_steer(Vector3.ZERO)
	check("일어나면 다시 움직인다", hub.player.global_position.distance_to(before) > 0.5)


func _person(hub: HubStage, id: StringName) -> Villager:
	return hub.villagers.filter(func(v: Villager) -> bool: return v.data.id == id)[0]


func _requests(hub: HubStage) -> void:
	var broken: PackedStringArray = []
	for request in RequestData.all():
		if not Database.table("npcs").has(request.giver) or request.ask.is_empty() or request.done.is_empty() or request.gold <= 0:
			broken.append(request.id)
		if request.kind == "meet" and not Database.table("npcs").has(request.target) or request.kind == "visit" and not WorldPlan.PLACES.has(request.target):
			broken.append("%s 목표" % request.id)
		if request.kind == "hunt" and hub.packs.filter(func(p: WildPack) -> bool: return p.region.id == request.target).size() < request.amount:
			broken.append("%s 무리 부족" % request.id)
	check("부탁이 모두 온전하다 (%d)" % RequestData.all().size(), broken.is_empty() and RequestData.all().size() == 22, broken)
	var early := RequestData.all().filter(func(r: RequestData) -> bool: return r.is_open()).size()
	check("처음부터 들을 수 있는 부탁이 있다 (%d)" % early, early >= 6 and early < 12)
	for region in REGIONS:
		Profile.region_clears[region] = 1
	var stuck: PackedStringArray = []
	for request in RequestData.all():
		await _fulfil(hub, request, stuck)
	check("모든 부탁을 끝까지 들어줄 수 있다", stuck.is_empty() and RequestData.finished() == 22, stuck)
	check("부탁을 다 들어주면 의뢰가 이루어진다", Goals.progress(&"requests") == 22)
	Profile.save()
	Profile.load_from_disk()
	check("부탁이 저장된다", RequestData.finished() == 22)


func _fulfil(hub: HubStage, request: RequestData, stuck: PackedStringArray) -> void:
	var giver := _person(hub, request.giver)
	if RequestData.offered(request.giver) != request:
		stuck.append("%s 안 나옴" % request.id)
		return
	hub._offer(giver, request)
	await get_tree().process_frame
	var menu := hub.ui.modal as TalkMenu
	while not menu.is_waiting():
		menu.next()
		await get_tree().process_frame
	(menu._options.get_child(0) as Button).pressed.emit()
	await get_tree().process_frame
	if not request.is_active() or hub.ui.is_open():
		stuck.append("%s 맡지 못함" % request.id)
		return
	match request.kind:
		"meet":
			hub._talk(_person(hub, request.target))
			await get_tree().process_frame
			await _read(hub.ui)
		"visit":
			_put(hub, WorldPlan.center(&"guild"))
			await _wait(0.3)
			_put(hub, WorldPlan.center(request.target) + Vector3(3, 0, 3))
			await _wait(0.5)
		"gather":
			Profile.add_material(MaterialData.of_region(request.target).id, request.amount)
		"hunt":
			for pack in hub.packs.filter(func(p: WildPack) -> bool: return p.region.id == request.target).slice(0, request.amount):
				hub._on_pack_cleared(pack)
	var place := request.goal_place()
	if not request.is_ready() or place != giver.data.place:
		stuck.append("%s 진행 안 됨 %d" % [request.id, request.progress()])
		return
	var gold := Profile.gold
	hub._talk(giver)
	await get_tree().process_frame
	await _read(hub.ui)
	if request.is_active() or Profile.gold != gold + request.gold:
		stuck.append("%s 보상 %d" % [request.id, Profile.gold - gold])
