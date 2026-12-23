extends Node
## 지역마다 들어가는 데 걸리는 시간과, 처음 방에 들어설 때 가장 오래 걸린 틀을 잰다. 두 번 돌며 메모리도 비교한다.


func _ready() -> void:
	Profile.path = "user://test_load.json"
	Profile.reset(&"knight")
	(func() -> void:
		get_tree().current_scene = null
		reparent(get_tree().root)
		for lap in 2:
			for region: RegionData in RegionData.ordered() + [Database.region(Run.ENDLESS)]:
				await _measure(region.id, lap)
		get_tree().quit()).call_deferred()


func _measure(id: StringName, lap: int) -> void:
	Run.region_id = id
	DungeonStage.forced_seed = 7
	var start := Time.get_ticks_msec()
	get_tree().change_scene_to_file(Router.ENDLESS if id == Run.ENDLESS else Router.DUNGEON)
	await get_tree().scene_changed
	await get_tree().process_frame
	var load_time := Time.get_ticks_msec() - start
	var stage: DungeonStage = get_tree().current_scene
	var worst := 0
	for i in 40:
		if i % 8 == 4 and id != Run.ENDLESS:
			# 방을 차례로 드러내 그때의 멈칫거림을 잰다.
			stage._enter_chunk(stage.layout.rooms[(i / 8) % stage.layout.rooms.size()].id)
		var before := Time.get_ticks_usec()
		await get_tree().process_frame
		worst = maxi(worst, Time.get_ticks_usec() - before)
	print("LOAD %d %-8s 입장 %4d ms   가장 긴 틀 %3d ms   노드 %d   메모리 %.1f MB" % [lap, id, load_time, worst / 1000, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
