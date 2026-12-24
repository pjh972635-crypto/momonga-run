extends "res://tests/wild_tests.gd"
## 길 위의 사건: 구하기, 데려다주기, 거래. SHOT=폴더 이면 사진도 남긴다.


func _answer_all(hub: HubStage, last := -1) -> void:
	var menu := hub.ui.modal as TalkMenu
	for i in 400:
		if not is_instance_valid(menu) or menu.is_queued_for_deletion() or hub.ui.modal != menu:
			return
		if menu.is_waiting():
			var entry := menu.line() if menu._index < menu.lines.size() else {}
			if entry.get("options", []):
				menu.choose(entry.options[0])
			else:
				var buttons := menu._options.get_children()
				(buttons[last if last >= 0 else buttons.size() - 1] as Button).pressed.emit()
		else:
			menu.next()
		await get_tree().process_frame


func _snap(name_: String) -> void:
	if OS.get_environment("SHOT"):
		await _wait(0.4)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/road_%s.jpg" % [OS.get_environment("SHOT"), name_])


func _of(hub: HubStage, kind: StringName) -> RoadEvent:
	for event in hub.roads:
		if event.data.kind == kind:
			return event
	return null


func _run() -> void:
	var bad: PackedStringArray = []
	# 탐험 수가 달라도 셋이 모두 서고, 서로 떨어져 있다.
	for runs in 3:
		Profile.reset(&"knight")
		Profile.coached = true
		Profile.runs = runs
		var some := await _hub()
		if some.roads.size() != 3:
			bad.append("%d번째 탐험 뒤 %d명" % [runs, some.roads.size()])
		for event in some.roads:
			if not event.region.is_open() or WorldPlan.PLACES.values().any(func(p: Dictionary) -> bool: return p.pos.distance_to(Vector2(event.position.x, event.position.z)) < p.radius + 5.0):
				bad.append("%s 자리 %s" % [event.data.id, event.position])
	check("탐험마다 길 위에 세 사람이 선다", bad.is_empty(), bad)

	Profile.reset(&"ranger")
	Profile.coached = true
	var hub := await _hub()
	Profile.see("walk.dust")
	var saved := _of(hub, &"save")
	_put(hub, saved.position + Vector3(1.4, 0, 1.4))
	await _wait(1.6)
	check("습격당한 이가 도움을 청한다", saved.in_danger() and saved.pack.state == WildPack.State.AWAKE and hub.ui.hud.subtitles.is_talking() and not hub.stations.has(saved.station))
	await _snap("save")
	_strike(hub, saved.pack)
	await _wait(1.5)
	check("무리를 흩으면 말을 걸 수 있다", not saved.in_danger() and hub.stations.has(saved.station))
	var gold := Profile.gold
	saved.meet()
	await _answer_all(hub)
	await _wait(0.2)
	check("구한 값을 받고 직업의 이야기가 남는다", Profile.gold > gold and Profile.has_seen("road.save") and hub.roads.size() == 2, Profile.gold - gold)

	var lost := _of(hub, &"lost")
	_put(hub, lost.position + Vector3(1.4, 0, 1.4))
	await _wait(0.4)
	await _snap("lost")
	lost.meet()
	await _answer_all(hub, 0)
	check("길 잃은 이가 뒤따른다", lost.state == RoadEvent.State.FOLLOWING)
	var start := lost.position
	for i in 90:
		hub.player.global_position += Vector3(0.09, 0, 0)
		await get_tree().physics_frame
	await _wait(0.5)
	check("걸은 만큼 따라온다", lost.position.distance_to(start) > 4.0 and lost.position.distance_to(hub.player.global_position) < 4.5, lost.position.distance_to(hub.player.global_position))
	var shards := Profile.shards
	hub.travel(&"guild")
	await _wait(2.5)
	check("마을에 닿으면 이야기가 열린다", hub.ui.modal is TalkMenu)
	await _snap("arrive")
	await _answer_all(hub)
	await _wait(0.2)
	check("데려다준 보답을 받는다", Profile.shards >= shards + RoadEvent.LOST_SHARDS and hub.roads.size() == 1)

	var shop := _of(hub, &"trade")
	Profile.gold = 0
	_put(hub, shop.position + Vector3(1.4, 0, 1.4))
	await _wait(0.4)
	shop.meet()
	await _answer_all(hub, 0)
	check("금화가 모자라면 사지 못한다", hub.roads.size() == 1 and Profile.gold == 0)
	Profile.gold = 9000
	var owned := Profile.bag.size()
	shop.meet()
	var menu := hub.ui.modal as TalkMenu
	for i in 60:
		if menu.is_waiting():
			break
		menu.next()
		await get_tree().process_frame
	await _snap("trade")
	await _answer_all(hub, 0)
	await _answer_all(hub)
	await _wait(0.2)
	check("장수에게서 물건을 산다", Profile.gold < 9000 and Profile.bag.size() == owned + 1 and hub.roads.is_empty(), Profile.gold)
	hub = await _hub()
	check("그날의 사건은 되풀이되지 않는다", hub.roads.is_empty())
	Profile.runs += 1
	hub = await _hub()
	check("다녀오면 새 사람이 선다", hub.roads.size() == 3)
	await _long_walk()
	print("TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


## 길 하나를 처음부터 끝까지 걸어 데려다준다. 산길과 다리와 비탈을 지나도 뒤처지지 않아야 한다.
func _long_walk() -> void:
	for index: int in [1, 7, 17]:
		var road := WorldPlan.ROADS[index]
		var points := WorldPlan.road_points(road)
		Profile.runs += 1
		var hub := await _hub()
		var lost := _of(hub, &"lost")
		lost.global_position = WorldPlan.flat(points[points.size() / 2])
		_put(hub, lost.global_position + Vector3(1.0, 0, 1.0))
		lost._lead()
		var worst := 0.0
		var walked := 0.0
		for i in range(points.size() / 2, points.size()):
			var goal := WorldPlan.flat(points[i])
			while is_instance_valid(lost) and lost.state == RoadEvent.State.FOLLOWING and hub.player.global_position.distance_to(goal) > 0.2:
				var before := hub.player.global_position
				hub.player.global_position = before.move_toward(goal, 0.1)
				walked += 0.1
				await get_tree().physics_frame
				if hub.ui.is_open():
					hub.player.global_position = before
					await _answer_all(hub)
				worst = maxf(worst, lost.global_position.distance_to(hub.player.global_position))
			if lost.state != RoadEvent.State.FOLLOWING:
				break
		await _wait(0.5)
		check("%s까지 %dm를 따라온다" % [WorldPlan.PLACES[road[1]].name, walked], walked > 20.0 and lost.state == RoadEvent.State.DONE and worst < 6.0, [worst, lost.state])
