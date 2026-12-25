extends "res://tests/road_tests.gd"
## 나의 터: 짐을 풀고, 시설을 놓고, 쓰고, 전리품을 올리고, 손님을 맞는다.


func _close(hub: HubStage) -> void:
	if hub.ui.is_open():
		hub.ui.modal.skip()
		hub.ui.modal.skip()
		if is_instance_valid(hub.ui.modal) and hub.ui.is_open():
			hub.ui.modal._done()
	await _wait(0.3)


func _clear(count: int) -> void:
	Profile.region_clears = {}
	var seen: Dictionary = Profile.story.get_or_add(String(Profile.class_id), {})
	var regions := RegionData.ordered().filter(func(r: RegionData) -> bool: return r.id != Run.ENDLESS)
	for i in regions.size():
		seen["%s.after" % regions[i].id] = 1
		if i < count:
			Profile.region_clears[String(regions[i].id)] = 1
			seen["%s.won" % regions[i].id] = 1


func _center() -> Vector3:
	return WorldPlan.center(Homestead.PLACE)


func _run() -> void:
	Profile.coached = true
	Profile.runs = 1
	Profile.story.get_or_add("knight", {})["world"] = 1
	var bare: PackedStringArray = []
	for story: StoryData in Database.table("stories").values():
		if story.home == "":
			bare.append(story.id)
		for entry: Array in Homestead.chapter():
			if story.lines(entry[0]).is_empty():
				bare.append("%s %s" % [story.id, entry[0]])
	check("열 직업 모두 집의 이름과 열네 장면이 있다", bare.is_empty() and Homestead.chapter().size() == 14, bare)
	for piece: String in ["home_plot", "home_hearth", "home_table", "straw_man", "trophy_stand"] + RegionData.ordered().filter(func(r: RegionData) -> bool: return r.id != Run.ENDLESS).map(func(r: RegionData) -> String: return "trophy_" + r.id) + HeroStatue.ORDER.map(func(id: StringName) -> String: return "nook_" + id):
		var mesh := RegionProps.mesh("gen_" + piece)
		if mesh == null or mesh.get_surface_count() == 0:
			bare.append(piece)
	check("살림과 전리품의 모양이 모두 있다", bare.is_empty(), bare)

	_clear(0)
	var hub := await _hub()
	_put(hub, _center())
	await _wait(0.6)
	check("돌파하기 전에는 빈터다", not hub.ui.is_open() and hub.whereabouts() == "서쪽 빈터" and not Homestead.is_open(), hub.whereabouts())
	hub.homestead.use(&"hearth")
	await _wait(0.1)
	check("아직 지을 수 없다고 알려 준다", hub.ui.is_open() and hub.ui.modal.extras.is_empty())
	await _close(hub)

	_clear(1)
	hub = await _hub()
	_put(hub, WorldPlan.center(&"guild") + Vector3(2, 0, 4))
	await _wait(0.4)
	_put(hub, _center() + Vector3(2, 0, -2))
	await _wait(0.6)
	check("첫 던전을 돌파하고 오면 짐을 푼다", hub.ui.is_open() and hub.ui.modal.lines == StoryData.of(&"knight").lines("home.first"))
	await _close(hub)
	check("집에 이름이 붙는다", hub.whereabouts() == "문 없는 집" and Homestead.is_settled() and hub.homestead._built.has(&"nook"), hub.whereabouts())

	Profile.gold = 299
	Profile.materials["bone_ash"] = 3
	hub.homestead.build(&"hearth")
	check("금화가 모자라면 놓지 못한다", not Homestead.has(&"hearth") and Profile.gold == 299)
	Profile.gold = 5000
	_put(hub, _center() + WorldPlan.flat(Homestead.WORKS[&"hearth"].at) + Vector3(1.4, 0, 1.2))
	await _wait(0.4)
	check("빈 자리에 서면 놓을 것을 묻는다", hub._near.get("work") == &"hearth", hub._near.get("title"))
	hub._near.action.call()
	await _wait(0.1)
	hub.ui.modal.skip()
	hub.ui.modal.skip()
	await get_tree().process_frame
	(hub.ui.modal._options.get_child(0) as Button).pressed.emit()
	await _wait(0.4)
	check("값을 치르고 화덕을 놓는다", Homestead.has(&"hearth") and Profile.gold == 4700 and Profile.materials["bone_ash"] == 0, [Profile.gold, Profile.materials])
	check("놓은 날의 말이 흐른다", hub.ui.hud.subtitles.is_talking())
	check("자리의 할 일이 바뀐다", hub.stations.filter(func(s: Dictionary) -> bool: return s.get("work") == &"hearth").size() == 1 and hub.stations.filter(func(s: Dictionary) -> bool: return s.get("work") == &"hearth")[0].title == "집밥 짓기")
	hub.homestead.use(&"hearth")
	await _wait(0.1)
	hub.ui.modal.extras[0][1].call()
	await _close(hub)
	check("집밥은 다음 탐험의 채비가 된다", Profile.fare == "home_meal" and Profile.gold == 4700)
	Profile.fare = ""
	hub.homestead.use(&"hearth")
	await _wait(0.1)
	check("한 번 다녀오기 전에는 또 짓지 못한다", hub.ui.modal.extras.is_empty())
	await _close(hub)
	Profile.runs += 1
	check("다녀오면 다시 지을 수 있다", hub.homestead._is_ready(&"hearth"))

	for id in ["rime", "nacre", "rift_shard"]:
		Profile.materials[id] = 3
	hub.homestead.build(&"garden")
	hub.homestead.use(&"garden")
	await _wait(0.1)
	check("텃밭은 돌파한 지역의 재료만 내준다", hub.ui.modal.extras.size() == 1, hub.ui.modal.extras.size())
	hub.ui.modal.extras[0][1].call()
	await _close(hub)
	check("재료 둘을 거둔다", Profile.materials["bone_ash"] == 2 and not hub.homestead._is_ready(&"garden"))

	hub.homestead.build(&"dummy")
	await _wait(0.4)
	var straw := hub.homestead.straw
	_put(hub, straw.home + Vector3(1.5, 0, 1.5))
	hub.player.face_direction(straw.home - hub.player.global_position)
	await _wait(0.3)
	check("허수아비 앞에서는 기술을 쓸 수 있다", hub.player.skills_enabled and hub._near.is_empty(), hub._near.get("title"))
	var info := DamageInfo.new()
	info.source = hub.player
	info.amount = 40.0
	info.direction = Vector3.FORWARD
	info.knockback = 14.0
	for i in 5:
		straw.receive_hit(info)
		await _wait(0.5)
	check("맞은 만큼을 센다", straw.hits == 5 and straw.total > 100.0 and straw.best > 20.0 and straw.per_second() > 30.0 and straw.per_second() < straw.total, [straw.hits, straw.total, straw.per_second()])
	check("이름표에 초당 피해가 뜬다", straw.tag.text.begins_with("초당"), straw.tag.text)
	check("쓰러지지 않고 제자리에 선다", not straw.is_dead and straw.global_position.distance_to(straw.home) < 0.9 and straw.health == StrawMan.HEALTH, straw.global_position.distance_to(straw.home))
	check("허수아비는 싸움으로 치지 않는다", not hub.fighting())
	await _wait(3.4)
	straw.receive_hit(info)
	check("쉬었다 때리면 새로 센다", straw.hits == 1)

	_clear(8)
	Profile.home = {"hearth": 1, "dummy": 1, "garden": 1}
	Profile.see("home.full")
	for who in FellowData.all():
		Profile.see(who.key("meet"))
	Profile.materials["rift_shard"] = 3
	hub = await _hub()
	check("전리품 여덟이 오른다", Homestead.trophies().size() == 8 and hub.stations.filter(func(s: Dictionary) -> bool: return s.title.ends_with("의 전리품")).size() == 8)
	hub.homestead.admire(Database.region(&"frost"), true)
	await _wait(0.1)
	check("전리품마다 그 직업의 말이 있다", hub.ui.modal.lines == StoryData.of(&"knight").lines("home.frost") and Profile.has_seen("home.frost"))
	await _close(hub)
	check("상을 놓기 전에는 손님이 없다", Homestead.guests().is_empty() and not hub.spots.any(func(s: FellowSpot) -> bool: return s.visiting))
	hub.homestead.build(&"table")
	await _wait(0.4)
	var here := hub.spots.filter(func(s: FellowSpot) -> bool: return s.visiting)
	check("상을 놓으면 두 사람이 온다", here.size() == 2 and hub.spots.size() == 9 and here.all(func(s: FellowSpot) -> bool: return hub.near_place(s.position) == Homestead.PLACE), here.size())
	var first: StringName = here[0].fellow.id
	var shards := Profile.shards
	here[0].meet()
	await _wait(0.1)
	check("손님은 손님의 말을 한다", hub.ui.modal.lines == here[0].fellow.lines("visit") and hub.ui.modal.lines.size() == 2)
	hub.ui.modal._done()
	await _wait(0.3)
	check("선물을 두고 간다", Profile.shards == shards + Homestead.GIFT, Profile.shards - shards)
	here[0]._after()
	check("선물은 한 번이다", Profile.shards == shards + Homestead.GIFT)
	Profile.runs += 1
	check("다녀오면 손님이 바뀐다", not Homestead.guests()[0] == first)
	here[1].ask()
	await _wait(0.4)
	check("손님에게도 함께 가자고 할 수 있다", hub.fellow != null and hub.spots.size() == 8)

	var kept := Profile.home.duplicate()
	Profile.save()
	Profile.home = {}
	Profile.load_from_disk()
	check("시설은 저장된다", Profile.home == kept and kept.size() == 4, Profile.home)
	Profile.select_class(&"mage")
	check("다른 직업은 저마다 짐을 푼다", not Homestead.is_settled() and Homestead.name_of(&"home") == "서쪽 빈터" and Homestead.has(&"hearth"))
	Profile.see("home.first")
	check("집의 이름은 직업마다 다르다", Homestead.name_of(&"home") == "새 서고")
	var open := hub.terrain.data
	var shut: Array = []
	for work in Homestead.WORKS:
		if open.openness(WorldPlan.PLACES[&"home"].pos + Homestead.WORKS[work].at) < 1.0:
			shut.append(work)
	check("시설은 모두 걸을 수 있는 데 선다", shut.is_empty(), shut)
	print("TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)
