extends Node
## 열린 세계와 이야기: 모든 곳에 걸어서 닿는가, 시설이 열리는가, 사람이 제 말을 하는가, 이야기가 빠짐없는가.

const REGIONS := ["crypt", "frost", "sunken", "void", "ash", "grove", "origin", "ink"]

var _passed := 0
var _failed := 0


func check(label: String, ok: bool, detail: Variant = "") -> void:
	if ok:
		_passed += 1
		print("  ok    ", label)
	else:
		_failed += 1
		print("  FAIL  ", label, "  ", detail)


func _ready() -> void:
	Profile.path = "user://test_world.json"
	Profile.reset(&"knight")
	(func() -> void:
		get_tree().current_scene = null
		reparent(get_tree().root)
		_run()).call_deferred()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _read(ui: GameUi) -> int:
	var menu := ui.modal as TalkMenu
	var count := 0
	while is_instance_valid(menu) and not menu.is_queued_for_deletion() and count < 300:
		count += 1
		if menu.is_waiting():
			if menu.line().is_empty():
				menu._done()
			else:
				menu.choose(menu.line().options[0])
		else:
			menu.next()
		await get_tree().process_frame
	return count


func _run() -> void:
	_stories()
	_people()
	_reach()
	Profile.see("prologue")
	Profile.see("world")
	get_tree().change_scene_to_file(Router.HUB)
	await get_tree().scene_changed
	await _wait(0.5)
	var hub := get_tree().current_scene as HubStage
	_layout(hub)
	await _stations(hub)
	await _travel(hub)
	await _walk(hub)
	await _tales(hub)
	_book()
	print("TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


## 도감의 이야기 책: 모든 장면이 어느 책갈피엔가 실려 있고, 겪은 것만 읽힌다.
func _book() -> void:
	var lost: PackedStringArray = []
	for id: StringName in Database.table("classes"):
		var story := StoryData.of(id)
		var shown := []
		for one in story.chapters():
			for scene: Array in one.scenes:
				shown.append(scene[0])
		for scene: String in story.scene_names():
			# 던전 안에서만 흐르는 장면은 자료로만 남아 있다.
			if not shown.has(scene) and not scene.get_slice(".", 0) in ["vow", "draft", "pit", "answer"]:
				lost.append("%s %s" % [id, scene])
		for scene: String in shown:
			if not story.has_scene(scene):
				lost.append("%s 없는 %s" % [id, scene])
	check("모든 장면이 이야기 책에 실린다", lost.is_empty(), lost.slice(0, 5))
	Profile.reset(&"knight")
	Profile.see("prologue")
	var story := StoryData.of(&"knight")
	check("겪지 않은 이야기는 가린다", story.is_known("prologue.open") and not story.is_known("crypt.boss") and not story.is_known("ending.light"))
	Profile.see("crypt.won")
	Profile.see("ink.after")
	check("돌파한 지역과 맞은 결말은 열린다", story.is_known("crypt.boss") and not story.is_known("crypt.after") and story.is_known("ending.light") and not story.is_known("ending.dark"))


func _stories() -> void:
	var classes := Database.table("classes")
	var short: PackedStringArray = []
	var choices := 0
	for id: StringName in classes:
		var story := StoryData.of(id)
		if story == null:
			short.append(id)
			continue
		var need := ["prologue.open", "prologue.guide", "prologue.look", "prologue.fight", "prologue.end", "world", "ending.light", "ending.dark"]
		for region in REGIONS:
			for moment in ["arrive", "rest", "boss", "half", "after"]:
				need.append("%s.%s" % [region, moment])
		need.append_array(["camp.1", "camp.2", "camp.3", "trail.1", "trail.2", "trail.3"])
		for place in WorldPlan.TALES:
			need.append("sight." + place)
		for scene: String in need:
			if not story.has_scene(scene) or story.lines(scene).is_empty():
				short.append("%s:%s" % [id, scene])
		for region in REGIONS:
			for line in story.lines(region + ".after"):
				if line.kind == StoryData.CHOICE:
					choices += 1
					if line.options.size() < 2 or line.options.any(func(o: Dictionary) -> bool: return o.reply.is_empty()):
						short.append("%s:%s 선택" % [id, region])
		if story.hero.is_empty() or story.partner_icon == null:
			short.append("%s 무대" % id)
	check("열 직업의 이야기가 빠짐없다", short.is_empty() and classes.size() == 10, short)
	check("지역마다 한 번은 마음을 고른다", choices >= 68, choices)


func _people() -> void:
	var bad: PackedStringArray = []
	var villages := {}
	for npc: NpcData in Database.table("npcs").values():
		villages[npc.place] = true
		if npc.meetings().is_empty() or not WorldPlan.PLACES.has(npc.place):
			bad.append(npc.id)
		for id in npc.to_class:
			if npc.to_lines(npc.to_class[id]).is_empty() or not Database.table("classes").has(id):
				bad.append("%s→%s" % [npc.id, id])
	check("마을마다 사람이 산다", bad.is_empty() and Database.table("npcs").size() >= 12 and villages.size() >= 5, bad)


## 2m 격자를 따라 길드에서 모든 곳까지 걸어서 닿는지 본다.
func _reach() -> void:
	var data: WorldData = load("res://resources/world/world.res")
	var seen := {}
	var queue: Array[Vector2i] = [Vector2i(1, 2)]
	seen[queue[0]] = true
	var solids := []
	var i := 0
	while i < data.trunks.size():
		var trunk := data.trunks[i]
		if trunk.z < 0.0:
			i += 1
			solids.append(Vector3(trunk.x, trunk.y, maxf(data.trunks[i].x, data.trunks[i].y)))
		else:
			solids.append(trunk)
		i += 1
	var walls := {}
	for solid: Vector3 in solids:
		for x in range(floori(solid.x - solid.z - 0.5), ceili(solid.x + solid.z + 0.5) + 1):
			for z in range(floori(solid.y - solid.z - 0.5), ceili(solid.y + solid.z + 0.5) + 1):
				if Vector2(x, z).distance_to(Vector2(solid.x, solid.y)) < solid.z + 0.45:
					walls[Vector2i(x, z)] = true
	while queue:
		var cell: Vector2i = queue.pop_back()
		for dir in DungeonLayout.NEIGHBORS:
			var other := cell + dir
			if seen.has(other) or walls.has(other) or data.openness(Vector2(other)) < 0.45:
				continue
			seen[other] = true
			queue.append(other)
	var lost: PackedStringArray = []
	for id in WorldPlan.PLACES:
		var stone: Vector2 = data.spots["%s/waystone" % id]
		var found := false
		for x in range(-3, 4):
			for z in range(-3, 4):
				found = found or seen.has(Vector2i(stone.round()) + Vector2i(x, z))
		if not found:
			lost.append(id)
	check("모든 곳에 걸어서 닿는다 (%d칸)" % seen.size(), lost.is_empty() and seen.size() > 15000, lost)


func _layout(hub: HubStage) -> void:
	var stuck: PackedStringArray = []
	var space := hub.get_world_3d().direct_space_state
	for station in hub.stations:
		# 서 있을 자리가 하나는 있어야 한다.
		var free := false
		for i in 16:
			var spot: Vector3 = station.pos + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0) * minf(station.reach - 0.3, 1.9)
			var query := PhysicsShapeQueryParameters3D.new()
			var ball := SphereShape3D.new()
			ball.radius = 0.4
			query.shape = ball
			query.transform.origin = spot + Vector3.UP
			query.collision_mask = MeleeQuery.WORLD
			if hub.terrain.data.openness(Vector2(spot.x, spot.z)) > 0.4 and space.intersect_shape(query, 1).is_empty():
				free = true
				break
		if not free:
			stuck.append(station.title)
	check("모든 시설과 사람 앞에 설 자리가 있다", stuck.is_empty() and hub.stations.size() > 50, stuck)
	check("처음에는 등불마을만 안다", Profile.found == ["guild"], Profile.found)
	check("다음 목적지는 지하묘지다", hub.destination() == &"crypt" and hub.objective().contains("찾기"), hub.objective())


func _stations(hub: HubStage) -> void:
	var failed: PackedStringArray = []
	for index in range(0, 5):
		var station := hub.stations[index]
		station.action.call()
		await get_tree().process_frame
		if not hub.ui.is_open():
			failed.append(station.title)
			continue
		hub.ui.modal.close()
		await get_tree().process_frame
	check("길드의 시설이 모두 열린다", failed.is_empty(), failed)
	hub._open_regions(&"frost")
	await get_tree().process_frame
	check("이은 것이 없으면 빈 문이라고 알려 준다", hub.ui.modal is TalkMenu and hub.ui.modal.lines[0].text.contains("gate_opened"))
	hub.ui.modal.close()
	await get_tree().process_frame
	var asked: Array[StringName] = []
	var hear := func(region: StringName) -> void: asked.append(region)
	hub.gate_opened.connect(hear)
	hub._open_regions(&"frost")
	hub._open_regions()
	hub.gate_opened.disconnect(hear)
	check("던전 문은 신호로 알린다", asked == ([&"frost", &"crypt"] as Array[StringName]) and not hub.ui.is_open(), asked)
	# 사람: 직업에게 하는 말이 먼저, 그다음 차례대로.
	var captain: Villager = hub.villagers.filter(func(v: Villager) -> bool: return v.data.id == &"captain")[0]
	check("할 말이 있으면 표시가 뜬다", captain.has_news())
	hub._talk(captain)
	await get_tree().process_frame
	check("기사에게는 아르덴 이야기를 한다", hub.ui.modal.lines[0].text.contains("아르덴"), hub.ui.modal.lines[0].text)
	await _read(hub.ui)
	hub._talk(captain)
	await get_tree().process_frame
	check("두 번째에는 다른 말을 한다", hub.ui.modal.lines[0].text.contains("등불마을"))
	await _read(hub.ui)
	hub._talk(captain)
	await get_tree().process_frame
	await _read(hub.ui)
	check("다 들으면 표시가 사라진다", not captain.has_news())
	Profile.region_clears["crypt"] = 1
	check("던전을 돌파하면 새 이야기가 생긴다", captain.has_news())
	Profile.region_clears.clear()


func _travel(hub: HubStage) -> void:
	var gold := Profile.gold
	hub.player.global_position = WorldPlan.center(&"crypt") + Vector3(0, 0, 4)
	hub.player.reset_physics_interpolation()
	await _wait(0.6)
	check("새로운 곳에 닿으면 알아차린다", Profile.found.has("crypt") and Profile.gold == gold + HubStage.DISCOVERY_GOLD, Profile.found)
	hub._open_map()
	await get_tree().process_frame
	check("세계 지도가 열린다", hub.ui.modal is WorldMapMenu)
	hub.ui.modal.close()
	hub.travel(&"void")
	await _wait(0.3)
	check("모르는 곳으로는 건너뛰지 못한다", not Router.busy and hub.nearest() == &"crypt")
	hub.travel(&"guild")
	while Router.busy:
		await get_tree().process_frame
	check("길목석으로 돌아온다", hub.nearest() == &"guild", hub.player.global_position)
	var find: Array = hub.stations.filter(func(s: Dictionary) -> bool: return s.kind == &"find")
	var before: int = Profile.materials.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	find[0].action.call()
	var after: int = Profile.materials.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	check("길가의 재료를 거둔다", find.size() > 15 and after == before + 1, [find.size(), before, after])
	var sight: Dictionary = hub.stations.filter(func(s: Dictionary) -> bool: return s.title.ends_with("살펴보기"))[0]
	var shards := Profile.shards
	sight.action.call()
	await get_tree().process_frame
	await _read(hub.ui)
	check("명소를 살펴보면 이야기와 조각을 얻는다", Profile.shards == shards + 3)


## 길마다 실제로 걸어 본다. 막히는 곳이 없어야 한다.
func _walk(hub: HubStage) -> void:
	var player := hub.player
	var blocked: PackedStringArray = []
	var longest := 0.0
	for road: Array in WorldPlan.ROADS:
		var path := WorldPlan.road_points(road)
		player.global_position = WorldPlan.flat(path[0]) + Vector3(1.6, 0, 1.6)
		player.reset_physics_interpolation()
		await get_tree().physics_frame
		var index := 1
		var stuck := 0.0
		var dodge := 0.0
		var side := 1.4
		var tries := 0
		var last := player.global_position
		var time := 0.0
		while index < path.size() and stuck < 1.5 and time < 60.0:
			var way := WorldPlan.flat(path[index]) - player.global_position * Vector3(1, 0, 1)
			if way.length() < 2.4:
				index += 1
				continue
			# 우물이나 사람에 부딪히면 사람처럼 옆으로 비켜 간다.
			if stuck > 0.15 and dodge <= 0.0:
				tries += 1
				side = 1.4 if tries % 6 < 3 else -1.4
				dodge = 0.5 + 0.3 * (tries % 3)
			dodge -= 1.0 / 60.0
			_steer(way.normalized().rotated(Vector3.UP, side if dodge > 0.0 else 0.0))
			await get_tree().physics_frame
			time += 1.0 / 60.0
			stuck = stuck + 1.0 / 60.0 if player.global_position.distance_to(last) < 0.02 else 0.0
			last = player.global_position
		_steer(Vector3.ZERO)
		longest = maxf(longest, time)
		# 길의 끝은 광장 한가운데의 우물이나 모닥불일 수 있다.
		if index < path.size() and player.global_position.distance_to(WorldPlan.flat(path[-1])) > 6.5:
			blocked.append("%s→%s %s" % [road[0], road[1], player.global_position])
	check("모든 길이 막히지 않는다 (%d갈래, 가장 긴 길 %.0f초)" % [WorldPlan.ROADS.size(), longest], blocked.is_empty(), blocked)


## 화면 방향으로 바꾸어 조작을 넣는다.
func _steer(way: Vector3) -> void:
	var turn := get_viewport().get_camera_3d().global_rotation.y
	var local := way.rotated(Vector3.UP, -turn)
	for pair: Array in [[&"move_right", local.x], [&"move_left", -local.x], [&"move_down", local.z], [&"move_up", -local.z]]:
		if pair[1] > 0.05:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])


func _tales(hub: HubStage) -> void:
	Profile.see("crypt.won")
	Profile.region_clears["crypt"] = 1
	get_tree().change_scene_to_file(Router.HUB)
	await get_tree().scene_changed
	await _wait(0.6)
	hub = get_tree().current_scene as HubStage
	check("던전을 돌파하고 돌아오면 뒷이야기가 나온다", hub.ui.is_open() and hub.ui.modal is TalkMenu)
	var mind := Profile.mind()
	await _read(hub.ui)
	check("고른 대답이 마음에 남는다", Profile.mind() != mind and Profile.has_seen("crypt.after"))
	get_tree().change_scene_to_file(Router.HUB)
	await get_tree().scene_changed
	await _wait(0.6)
	hub = get_tree().current_scene as HubStage
	check("같은 이야기를 되풀이하지 않는다", not hub.ui.is_open())
	check("다음 목적지가 바뀐다", hub.destination() == &"frost", hub.destination())
	for region in REGIONS:
		Profile.see(region + ".won")
		if region != "ink":
			Profile.see(region + ".after")
	Profile.lean(-20)
	get_tree().change_scene_to_file(Router.HUB)
	await get_tree().scene_changed
	await _wait(0.6)
	hub = get_tree().current_scene as HubStage
	var dark := StoryData.of(&"knight").lines("ending.dark")
	check("마음에 따라 결말이 갈린다", hub.ui.is_open() and hub.ui.modal.lines.back().text == dark.back().text)
	await _read(hub.ui)
	Profile.save()
	Profile.load_from_disk()
	check("이야기와 발견이 저장된다", Profile.has_seen("ink.after") and Profile.found.has("crypt") and Profile.mind() < 0)
