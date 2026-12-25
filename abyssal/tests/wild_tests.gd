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
		# 무엇에 얼마나 맞았는지 (싸움마다)
		var pain := {}
		var note := func(from: String, amount: float) -> void: pain[from] = pain.get(from, 0.0) + amount
		Events.hit_landed.connect(func(info: DamageInfo, target: Combatant, _result: int, dealt: float) -> void:
			if target is Player:
				note.call("%s/%s" % [(info.source as Enemy).data.id if info.source is Enemy else "-", info.attack.resource_path.get_file().get_basename() if info.attack else info.label], dealt))
		Events.status_damage.connect(func(target: Combatant, amount: float) -> void:
			if target is Player:
				note.call("상태", amount))
		var times: PackedStringArray = []
		var part_lord := OS.get_environment("LORD") != ""
		var tried := [0, 4, 7, 11, 14]
		for index: int in tried:
			var pack := hub.packs[index]
			if part_lord:
				Profile.hour = 12.0
				while hub.lord:
					hub.lord.sleep() if hub.lord.state == WildPack.State.AWAKE else null
					await get_tree().physics_frame
				Profile.hour = 22.5
				Profile.gathered.clear()
				Profile.runs = index
				for gate: String in ["crypt", "frost", "sunken", "void", "ash"]:
					Profile.region_clears[gate] = 1
				_put(hub, WorldPlan.center(&"guild"))
				while hub.lord == null:
					await get_tree().physics_frame
				pack = hub.lord
				# 그 지역에 닿을 무렵의 차림: 앞 지역에서 주운 것 가운데 나은 것을 입는다.
				var rng := RandomNumberGenerator.new()
				rng.seed = index
				Profile.bag.clear()
				Profile.equipped.clear()
				var from := RegionData.ordered()[maxi(0, pack.region.order - 2)]
				for i in 6 + 3 * pack.region.order:
					var item := ItemFactory.roll(rng, from.luck, 0, from.id)
					Profile.add_item(item)
					if Profile.is_better(item):
						Profile.equip(item)
				hub.player.refresh_stats()
			hub.player.health = hub.player.max_health
			if OS.has_environment("HOUR"):
				Profile.hour = float(OS.get_environment("HOUR"))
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
			if pack.lord:
				times.append(String(pack._mood))
			times.append("%s%s %s %.0f초 체력 %d%%" % [pack.region.id, "(우두머리)" if pack.strong else "", "승" if pack.state == WildPack.State.DONE else "패", clock, roundi(100.0 * hub.player.health / hub.player.max_health)])
			if hub.player.is_dead:
				print("  맞은 것 %s: %s / 최대 %d 방어 %d" % [pack.region.id, pain, hub.player.max_health, hub.player.defense])
			pain.clear()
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
	await _nights(hub)
	await _life(hub)
	await _lords(hub)
	await _walks(hub)
	await _requests(hub)
	await _trails()
	await _halves()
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
	# 길도 터도 아닌 깊은 숲 한 곳
	for i in 24:
		var deep := pack.position + Vector3(20, 0, 0).rotated(Vector3.UP, TAU * i / 24.0)
		if hub.terrain.data.openness(Vector2(deep.x, deep.z)) < -3.0:
			hub.player.global_position = deep
			break
	await _wait(0.6)
	check("숲 너머로 튕기면 되돌아온다", hub.terrain.data.openness(Vector2(hub.player.global_position.x, hub.player.global_position.z)) > -1.0 and hub.terrain.data.openness(Vector2(pack.members[0].global_position.x, pack.members[0].global_position.z)) > -0.5)
	_put(hub, pack.position + Vector3(0, 0, 6))
	await _wait(0.6)
	var gold := Profile.gold
	_strike(hub, pack)
	check("흩으면 금화와 재료를 얻는다", pack.state == WildPack.State.DONE and Profile.gold > gold and Profile.totals.get("wilds", 0) == 1)
	# 날아오던 것들이 가라앉은 뒤에 잰다.
	await _wait(1.5)
	hub.player.health = 10.0
	await _wait(0.5)
	check("싸움이 끝나면 숨을 돌린다", hub.player.health > 10.0)
	check("다음 탐험까지는 비어 있다", pack.is_spent())
	Profile.runs += 1
	check("탐험을 다녀오면 다시 산다", not pack.is_spent())


func _nights(hub: HubStage) -> void:
	Profile.hour = 20.4
	_put(hub, WorldPlan.center(&"guild") + Vector3(3, 0, 5))
	hub._blend_sky(1.0)
	var sun: DirectionalLight3D = hub.get_node("Moon")
	var dusk := sun.light_energy
	await _wait(6.0)
	check("시간이 흐른다", Profile.hour > 20.4 and Profile.hour < 21.0, Profile.hour)
	check("밤에는 등불이 밝아진다", hub.terrain.dark == 1.0 and DayTime.is_night(Profile.hour))
	Profile.hour = 13.0
	hub._blend_sky(1.0)
	check("낮은 밤보다 밝다", sun.light_energy > dusk * 1.3 and hub.terrain.dark == 0.0)
	var smooth := true
	var last := DayTime.at(0.0)
	for i in range(1, 481):
		var now := DayTime.at(i * 0.05)
		smooth = smooth and absf(now.power - last.power) < 0.05 and absf(now.yaw - last.yaw) < 4.0
		last = now
	check("하루가 끊기지 않고 이어진다", smooth and is_equal_approx(DayTime.at(24.0).power, DayTime.at(0.0).power))
	Profile.gathered.clear()
	var hurts: Array[float] = []
	for hour: float in [12.0, 23.0]:
		Profile.hour = hour
		_put(hub, WorldPlan.center(&"guild"))
		await _wait(0.4)
		_put(hub, hub.packs[3].position + Vector3(0, 0, 7))
		await _wait(1.0)
		hurts.append(hub.packs[3].members[0].attack_power)
	check("밤의 무리는 더 사납다", is_equal_approx(hurts[1], hurts[0] * WildPack.NIGHT), hurts)
	_put(hub, hub.terrain.spot(&"guild", "campfire") + Vector3(0, 0, 1.6))
	await _wait(0.4)
	check("모닥불에 앉을 수 있다", hub._near.get("kind", &"") == &"fire", hub._near)
	hub.player.health = 10.0
	hub._near.action.call()
	var story := StoryData.of(Profile.class_id)
	check("짝과 이야기를 나눈다", hub.ui.is_open() and hub.ui.modal.lines[0].text == story.lines("camp.1")[0].text and Profile.has_seen("camp.1"))
	check("깊은 이야기는 아직 꺼내지 않는다", hub._camp_tale() == "")
	Profile.see("crypt.won")
	Profile.see("frost.won")
	check("돌파하면 다음 이야기를 꺼낸다", hub._camp_tale() == "camp.2")
	hub.ui.modal.close()
	await _wait(0.3)
	hub._rest_until(DayTime.MORNING)
	while Router.busy:
		await get_tree().process_frame
	check("쉬면 아침이 오고 몸이 낫는다", absf(Profile.hour - DayTime.MORNING) < 0.3 and hub.player.health >= hub.player.max_health - 0.1, Profile.hour)
	Profile.save()
	var kept := Profile.hour
	Profile.load_from_disk()
	check("시각이 저장된다", absf(Profile.hour - kept) < 0.01)


## 걷다가 짝과 나누는 말: 때와 곳에 맞게, 한 번씩만.
func _walks(hub: HubStage) -> void:
	var talk := hub.ui.hud.subtitles
	hub._after_fight = ""
	var said: PackedStringArray = []
	for moment: Array in [["snow", &"frost_village", 13.0], ["coast", &"harbour", 13.0], ["dust", &"ash_inn", 13.0], ["grove", &"moss", 13.0], ["void", &"void", 13.0], ["night", &"guild", 22.0], ["dawn", &"guild", 7.0]]:
		var scene := "walk.%s" % moment[0]
		Profile.story[String(Profile.class_id)].erase(scene)
		Profile.hour = moment[2]
		_put(hub, WorldPlan.center(moment[1]) + Vector3(3, 0, 4))
		talk.stop()
		hub._quiet = 0.0
		await _wait(0.6)
		if talk.current() != StoryData.of(Profile.class_id).lines(scene)[0].text:
			said.append("%s: %s" % [moment[0], talk.current()])
	check("때와 곳에 맞는 말을 건넨다", said.is_empty(), said)
	talk.stop()
	hub._quiet = 0.0
	await _wait(0.6)
	check("같은 말은 두 번 하지 않는다", not talk.is_talking(), talk.current())
	Profile.hour = 12.0


## 들판의 작은 것들은 다가가면 달아나고, 멀어지면 치워진다.
func _life(hub: HubStage) -> void:
	Profile.hour = 12.0
	_put(hub, WorldPlan.center(&"guild") + Vector3(0, 0, 4))
	var life := hub.life
	life.critters.clear()
	for i in 400:
		life._settle(hub.player.global_position)
	var kinds := {}
	var sunk := 0
	for one in life.critters:
		kinds[one.kind] = true
		if hub.terrain.data.openness(Vector2(one.node.position.x, one.node.position.z)) < 0.3:
			sunk += 1
	check("낮의 들판에 새와 토끼와 나비가 산다", kinds.size() == 3 and sunk == 0, [kinds, sunk])
	var bird: Dictionary = life.critters.filter(func(c: Dictionary) -> bool: return c.kind == &"bird")[0]
	var from: Vector3 = bird.node.position
	_put(hub, from * Vector3(1, 0, 1) + Vector3(2, 0, 0))
	await _wait(1.0)
	check("다가가면 새가 날아오른다", bird.scared and bird.node.position.y > from.y + 1.5)
	_put(hub, WorldPlan.center(&"harbour"))
	await _wait(4.0)
	check("멀어진 것은 치운다", life.critters.size() <= WorldLife.FLOCKS * 3 + 3, life.critters.size())


func _lords(hub: HubStage) -> void:
	Profile.gathered.clear()
	Profile.hour = 12.0
	_put(hub, WorldPlan.center(&"guild") + Vector3(3, 0, 5))
	await _wait(0.6)
	check("낮에는 밤의 군주가 없다", hub.lord == null)
	Profile.hour = 22.0
	await _wait(0.6)
	check("밤이 깊으면 밤의 군주가 자리를 차지한다", hub.lord != null and hub.lord.region.is_open() and hub._seat.hidden and hub.lord.position.distance_to(hub.player.global_position) > WildPack.REST)
	Profile.hour = 8.0
	await _wait(0.6)
	check("해가 뜨면 물러간다", hub.lord == null and not hub.packs.any(func(p: WildPack) -> bool: return p.hidden))
	Profile.hour = 22.0
	await _wait(0.6)
	var lord := hub.lord
	_put(hub, lord.position + Vector3(0, 0, 6))
	await _wait(1.2)
	check("이름난 정예 하나가 선다", lord.members.size() == 1 and lord.members[0].title() == WildPack.LORDS[lord.region.id] and lord.members[0].affix != &"")
	var chief := lord.members[0]
	hub.player.health = hub.player.max_health
	chief.health = chief.max_health * 0.45
	await _wait(1.0)
	check("반쯤 무너지면 밤을 불러들인다", lord.members.size() == 3, lord.members.size())
	hub.player.health = hub.player.max_health
	chief.collapse()
	await _wait(0.2)
	check("불러낸 것까지 흩어야 끝난다", lord.state == WildPack.State.AWAKE)
	var gear := Run.loot.size()
	Settings.values.auto_equip = 0
	var shards := Profile.shards
	_strike(hub, lord)
	check("쓰러뜨리면 귀한 장비와 조각을 얻는다", Profile.totals.get("lords", 0) == 1 and Profile.shards >= shards + 12 and Run.loot.size() == gear + 1 and Run.loot.back().rarity >= 2, [Run.loot, gear])
	await _wait(0.8)
	check("같은 밤에는 다시 오지 않는다", hub.lord == null and not hub._seat)
	Profile.runs += 1
	Profile.hour = 12.0


## 열 직업의 발자취가 모두 닿을 수 있는 자리에 놓이고, 되짚으면 힘이 된다.
func _trails() -> void:
	Profile.requests.clear()
	var bad: PackedStringArray = []
	for id: StringName in Database.table("classes"):
		Profile.select_class(id)
		for scene in ["prologue", "world", "crypt.won", "frost.won", "sunken.won", "void.won", "ash.won", "grove.won", "crypt.after", "frost.after", "sunken.after", "void.after", "ash.after", "grove.after"]:
			Profile.see(scene)
		get_tree().change_scene_to_file(Router.HUB)
		await get_tree().scene_changed
		await _wait(0.2)
		var hub := get_tree().current_scene as HubStage
		var health := hub.player.max_health
		for i in 3:
			if hub.step.is_empty() or hub.step.scene != "trail.%d" % (i + 1):
				bad.append("%s %d 없음" % [id, i])
				break
			var spots := hub.stations.filter(func(s: Dictionary) -> bool: return s.kind == &"trail")
			var spot: Dictionary = spots[0]
			if hub.terrain.data.openness(Vector2(spot.pos.x, spot.pos.z)) < 1.5 or not hub._inside(hub.step.place) and Vector2(spot.pos.x, spot.pos.z).distance_to(WorldPlan.PLACES[hub.step.place].pos) > WorldPlan.PLACES[hub.step.place].radius:
				bad.append("%s %d 자리" % [id, i])
			_put(hub, spot.pos + Vector3(0, 0, 0.6))
			await _wait(0.3)
			if hub._near.get("kind", &"") != &"trail":
				bad.append("%s %d 닿지 않음 %s" % [id, i, hub._near.get("title", "")])
			spot.action.call()
			await _read(hub.ui)
			await _wait(0.1)
		if StoryData.trails() != 3 or hub.player.max_health <= health or hub.stations.any(func(s: Dictionary) -> bool: return s.kind == &"trail"):
			bad.append("%s 끝 %d" % [id, StoryData.trails()])
	check("열 직업의 발자취를 모두 되짚는다", bad.is_empty(), bad)
	Profile.select_class(&"knight")


## 보스가 다음 모습으로 넘어가면 직업마다 다른 말을 주고받는다.
func _halves() -> void:
	Profile.story.clear()
	Run.region_id = &"crypt"
	get_tree().change_scene_to_file(Router.DUNGEON)
	await get_tree().scene_changed
	await _wait(0.5)
	var stage := get_tree().current_scene as DungeonStage
	var room := stage.layout.room_of_type(DungeonLayout.RoomType.BOSS)
	stage.player.global_position = room.center() * Vector3(1, 0, 1)
	var boss: Boss = null
	for i in 600:
		await get_tree().physics_frame
		for enemy in get_tree().get_nodes_in_group(&"enemies"):
			if enemy is Boss:
				boss = enemy
		if boss and boss.state != Enemy.State.SPAWN:
			break
	check("보스가 나타난다", boss != null)
	if boss == null:
		return
	await _wait(1.0)
	boss.health = boss.max_health * 0.4
	for i in 300:
		await get_tree().physics_frame
		stage.player.health = stage.player.max_health
		if stage._told.has("half"):
			break
	var told := stage.ui.hud.subtitles.current()
	check("보스가 반쯤 무너지면 말을 건넨다", told == StoryData.of(Profile.class_id).lines("crypt.half")[0].text, told)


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
