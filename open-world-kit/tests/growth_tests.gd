extends "res://tests/road_tests.gd"
## 되살아나는 세계. SHOT=폴더 이면 여덟 곳과 이름의 뜰을 찍는다.


func _clear(region: StringName) -> void:
	Profile.region_clears[String(region)] = 1


func _run() -> void:
	Profile.runs = 5
	Profile.coached = true
	var hub := await _hub()
	check("돌파하기 전에는 아무것도 돌아오지 않는다", hub.growth.grown.is_empty() and hub.villagers.size() == 14, hub.villagers.size())
	check("대좌 열이 비어 있다", hub.stations.filter(func(s: Dictionary) -> bool: return s.kind == &"statue" and s.title == "빈 대좌").size() == 10)
	_clear(&"crypt")
	hub = await _hub()
	check("한 곳을 돌파하면 한 곳만 돌아온다", hub.growth.grown == ([&"crypt"] as Array[StringName]) and hub.villagers.size() == 15 and Profile.gathered.has("growth.crypt"))
	for region in RegionData.ordered():
		_clear(region.id)
	for id in HeroStatue.ORDER:
		Profile.story.get_or_add(String(id), {})["foil.won"] = 1
	hub = await _hub()
	check("여덟 곳이 모두 돌아온다", hub.growth.grown.size() == 8 and hub.villagers.size() == 22 and FareData.of_giver(&"miller").size() == 1)
	check("석상 열이 모두 선다", hub.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is HeroStatue and n.get_child_count() > 0).size() == 10)
	_spacing(hub)
	_words(hub)
	await _fare(hub)
	if OS.get_environment("SHOT"):
		await _shots(hub)
	print("TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


## 돌아온 것끼리, 본래 있던 것과, 사람과 겹치지 않고 모두 걸어서 닿는다.
func _spacing(hub: HubStage) -> void:
	var bad := []
	var things: Array[Vector3] = hub.terrain.later.duplicate()
	var old := hub.terrain.data.trunks
	for a in things.size():
		var at := Vector2(things[a].x, things[a].y)
		for b in range(a + 1, things.size()):
			if at.distance_to(Vector2(things[b].x, things[b].y)) < (things[a].z + things[b].z) * 0.72:
				bad.append(["서로", things[a], things[b]])
		var i := 0
		while i < old.size():
			var wide := old[i].z
			var pos := Vector2(old[i].x, old[i].y)
			if wide < 0.0:
				i += 1
				wide = maxf(old[i].x, old[i].y)
			if at.distance_to(pos) < (things[a].z + wide) * 0.72:
				bad.append(["옛것", things[a], pos, wide])
			i += 1
	for villager in hub.villagers:
		var spot := Vector2(villager.position.x, villager.position.z)
		if hub.terrain.data.openness(spot) < 0.8 or not hub.terrain.is_clear(spot, 0.2):
			bad.append([villager.data.id, spot, hub.terrain.data.openness(spot)])
	for station in hub.stations:
		if station.kind in [&"npc", &"statue"]:
			var near := false
			for k in 12:
				var pos: Vector2 = Vector2(station.pos.x, station.pos.z) + Vector2.from_angle(TAU * k / 12.0) * station.reach * 0.7
				near = near or hub.terrain.is_clear(pos, 0.45) and hub.terrain.data.openness(pos) > 0.6
			if not near:
				bad.append(["닿지 않음", station.title])
	check("겹치지 않고 모두 닿는다", bad.is_empty(), bad)


func _words(hub: HubStage) -> void:
	var bad := []
	for villager in hub.villagers:
		if villager.data.after and (villager.data.to_class.size() < 2 or villager.data.meetings().size() < 3):
			bad.append(villager.data.id)
	for id in HeroStatue.ORDER:
		var statue := HeroStatue.create(id, 0)
		statue.raised = true
		if statue.words().size() != 2 or not statue.title().ends_with("석상"):
			bad.append(id)
		statue.free()
	check("돌아온 사람마다 할 말이 있다", bad.is_empty(), bad)


func _fare(hub: HubStage) -> void:
	var keys := [&"max_health", &"cdr", &"stamina", &"stamina_regen", &"skill", &"resist", &"lifesteal", &"crit", &"attack_pct"]
	var fares: Array = Database.table("fares").values().filter(func(f: FareData) -> bool: return f.id != Homestead.MEAL)
	check("채비 여덟의 힘은 모두 쓰이는 값이다", fares.size() == 8 and fares.all(func(f: FareData) -> bool: return f.icon and hub.villagers.any(func(v: Villager) -> bool: return v.data.id == f.giver) and f.mods.keys().all(func(k: StringName) -> bool: return k in keys)))
	var who: Villager = hub.villagers.filter(func(v: Villager) -> bool: return v.data.id == &"florist")[0]
	_put(hub, who.position + Vector3(0, 0, 1.2))
	await _wait(0.2)
	Profile.gold = 100
	hub._talk(who)
	await _wait(0.2)
	var menu := hub.ui.modal as TalkMenu
	check("꽃 파는 이가 꽃다발을 내민다", menu != null and menu.extras.any(func(e: Array) -> bool: return String(e[0]).contains("꽃다발")))
	hub.ui.modal.close()
	await _wait(0.2)
	hub._take_fare(Database.table("fares")[&"bouquet"], who)
	check("값을 치르고 하나를 챙긴다", Profile.gold == 10 and Profile.fare == "bouquet")
	hub._take_fare(Database.table("fares")[&"ink_charm"], who)
	check("금화가 모자라면 그대로다", Profile.gold == 10 and Profile.fare == "bouquet")
	Profile.save()
	Profile.fare = ""
	Profile.load_from_disk()
	check("저장해도 남는다", Profile.fare == "bouquet")
	var before := hub.player.max_health
	Run.region_id = &"crypt"
	Run.begin(5)
	Run.unpack_fare()
	hub.player.refresh_stats()
	check("탐험이 시작되면 풀려서 힘이 되고 사라진다", hub.player.max_health == before + 25.0 and Profile.fare == "" and Run.pacts.size() == 1, [before, hub.player.max_health])
	Run.active = false
	Run.pacts.clear()


func _shots(hub: HubStage) -> void:
	Profile.hour = float(OS.get_environment("HOUR")) if OS.has_environment("HOUR") else 13.0
	for region: StringName in WorldSites.GROWTH:
		var rows: Array = hub.terrain.data.growth[region]
		var middle := Vector2.ZERO
		for row: Array in rows.slice(0, 1 if region in [&"crypt", &"origin", &"sunken", &"ash", &"grove", &"ink"] else 3):
			middle += row[1] / (1.0 if region in [&"crypt", &"origin", &"sunken", &"ash", &"grove", &"ink"] else 3.0)
		_put(hub, WorldPlan.flat(middle + Vector2(1.6, 2.8)))
		await _wait(1.2)
		await _snap("grow_%s" % region)
	_put(hub, WorldPlan.center(&"heroes") + Vector3(0, 0, 3.0))
	await _wait(1.2)
	await _snap("grow_heroes")
	_put(hub, WorldPlan.center(&"heroes") + Vector3(-4.0, 0, -1.6))
	await _wait(1.2)
	await _snap("grow_statue")
