extends Node
## 이어지는 한 판의 화면을 찍는다. WHAT=destiny,doors,fight,lord,end,result,menu OUT=폴더 CLASS STEP=걸음 SEED

var _stage: DescentStage


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.has_environment(key) else fallback


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(3)
	Profile.path = "user://test_descent_shots.json"
	Profile.reset(StringName(_env("CLASS", "knight")))
	Profile.coached = true
	Profile.descent = {_env("CLASS", "knight"): {"runs": 7, "wins": 2, "best": 16, "time": 912, "fate:gambler": 1, "fate:clover": 1}}
	DungeonStage.forced_seed = int(_env("SEED", "11"))
	(func() -> void:
		get_tree().current_scene = null
		reparent(get_tree().root)
		for what in _env("WHAT", "doors").split(","):
			await _take(what)
		get_tree().quit()).call_deferred()


func _open(step: int, fate := &"none") -> void:
	Router.busy = false
	get_tree().paused = false
	Run.region_id = Run.DESCENT
	DescentStage.first_step = step
	DescentStage.forced_destiny = fate
	get_tree().change_scene_to_file(Router.DESCENT)
	await get_tree().scene_changed
	_stage = get_tree().current_scene
	_stage.player.safe = true
	await get_tree().create_timer(0.5).timeout


func _snap(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var side := get_viewport().get_visible_rect().size
	get_viewport().get_texture().get_image().save_jpg("%s/ds_%s_%d%s.jpg" % [_env("OUT", "."), tag, int(DisplayServer.window_get_size().x), "t" if Controls.touch else ""], 0.92)
	print("SHOT %s %s draws=%d" % [tag, side, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])


func _quiet() -> void:
	Run.fortune.free = 0
	Run.fortune.souls = 0
	Run.fortune.board.clear()
	if _stage.ui.is_open():
		_stage.ui.modal.close()
	_stage.ui.hud.clear_banner()


func _take(what: String) -> void:
	var step := int(_env("STEP", "1"))
	match what:
		"destiny":
			await _open(1, &"")
			while not _stage.ui.is_open():
				await get_tree().process_frame
			await get_tree().create_timer(1.0).timeout
			await _snap("destiny")
			_stage.ui.modal.close()
		"doors":
			await _open(step, &"gambler" if step > 1 else &"none")
			_quiet()
			Run.stats.rooms = step
			_stage.wave = step
			_stage._open_doors(Doors.offer(step + 1, Run.run_seed))
			_stage.rest_left = 99.0
			await get_tree().create_timer(1.4).timeout
			_quiet()
			await get_tree().create_timer(0.3).timeout
			await _snap("doors%d" % step)
			_stage.doors[0].held = 0.5
			_stage.player.global_position = _stage.doors[0].global_position + Vector3(0.7, 0, 0.7)
			await get_tree().create_timer(0.12).timeout
			await _snap("doors%d_near" % step)
		"votes":
			# 표식의 모습만 본다. 실제로 이어진 두 기기의 규칙은 coop_run이 확인한다.
			await _open(step)
			_quiet()
			_stage._open_doors(Doors.offer(step + 1, Run.run_seed))
			_stage.rest_left = 99.0
			await get_tree().create_timer(1.6).timeout
			_quiet()
			Coop.friend = {"class": "mage"}
			_stage.doors[0].show_votes(true, false)
			_stage.doors[2].show_votes(false, true)
			for i in [0, 2]:
				_stage.doors[i].set_physics_process(false)
				_stage.doors[i].held = 0.4
			_stage.player.global_position = _stage.doors[0].global_position + Vector3(0.6, 0, 0.6)
			await get_tree().create_timer(0.3).timeout
			await _snap("votes")
			Coop.friend = {}
		"resume":
			Router.busy = false
			get_tree().change_scene_to_file(Router.MENU)
			await get_tree().scene_changed
			var page := FileAccess.get_file_as_string(_env("BOOK", ""))
			Profile.bookmark = page
			await get_tree().create_timer(1.0).timeout
			get_tree().current_scene.show_main()
			get_tree().current_scene._descend()
			await get_tree().create_timer(0.8).timeout
			await _snap("resume")
		"pause":
			await _open(step)
			_quiet()
			await get_tree().create_timer(0.6).timeout
			_quiet()
			Bookmark.write(_stage, false)
			_stage.ui.open_pause()
			await get_tree().create_timer(0.5).timeout
			await _snap("pause")
			_stage.ui.modal.close()
		"fight":
			await _open(step)
			_quiet()
			_stage.rest_left = 0.1
			await get_tree().create_timer(3.4).timeout
			_quiet()
			await _snap("fight%d" % step)
			await get_tree().create_timer(2.5).timeout
			_quiet()
			await _snap("fight%d_b" % step)
		"end":
			await _open(DescentPlan.LAST, &"clover")
			_quiet()
			_stage.wave = DescentPlan.LAST
			_stage.rest_left = 99.0
			_stage.won = true
			_stage._open_doors([{"id": &"home", "elite": false}, {"id": &"deeper", "elite": false}] as Array[Dictionary])
			await get_tree().create_timer(1.4).timeout
			_quiet()
			await get_tree().create_timer(0.3).timeout
			await _snap("end")
		"result":
			await _open(DescentPlan.LAST, &"clover")
			_quiet()
			for boon: BoonData in Database.table("boons").values():
				if not boon.relic and (not boon.classes or boon.classes.has(Profile.class_id)) and Run.boons.size() < 19 and hash(boon.id) % 4 == 0:
					Run.add_boon(boon.id)
			Run.stats.merge({"rooms": 16, "rooms_total": 16, "kills": 162, "time": 874.0, "best_hit": 1432.0}, true)
			Run.gold = 2210
			for i in 7:
				Run.add_item(ItemFactory.roll(Run.rng, 1.0, 1, &"grove"))
			_stage.won = true
			_stage.ui.open_result(Run.finish(true))
			await get_tree().create_timer(0.8).timeout
			await _snap("result")
		"menu":
			Router.busy = false
			get_tree().paused = false
			get_tree().change_scene_to_file(Router.MENU)
			await get_tree().scene_changed
			await get_tree().create_timer(1.5).timeout
			await _snap("menu")
