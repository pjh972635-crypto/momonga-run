extends Node
## 야영지의 화면을 찍는다. AT="x,z;x,z" 설 자리들, WON=돌파한 지역 수, CLASS, NIGHT=밤, OUT=폴더, WHAT=fish,cast,talk,sit,leap,letter,regions

var _stage: CampStage


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.has_environment(key) else fallback


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(3)
	Profile.path = "user://test_camp_shots.json"
	var who := _env("CLASS", "knight")
	Profile.reset(StringName(who))
	Profile.coached = true
	Profile.gold = 2600
	Profile.runs = 9
	for scene in ["prologue", "world", "walk.won", "walk.dawn", "walk.night", "walk.fallen"]:
		Profile.see(scene)
	for region in RegionData.ordered():
		if region.order <= int(_env("WON", "4")):
			Profile.see("%s.won" % region.id)
			Profile.see("%s.after" % region.id)
			Profile.region_clears[String(region.id)] = 1
	Profile.descent = {who: {"runs": 7, "wins": 2, "best": 16, "time": 912}}
	if OS.has_environment("NIGHT"):
		Profile.night = int(_env("NIGHT", "0"))
		Profile.descent[who].deep = Night.MAX
	(func() -> void:
		get_tree().current_scene = null
		reparent(get_tree().root)
		get_tree().change_scene_to_file(Router.HUB)
		await get_tree().scene_changed
		_stage = get_tree().current_scene
		await get_tree().create_timer(3.4).timeout
		var i := 0
		for at in _env("AT", "").split(";", false):
			_stage.player.global_position = Vector3(float(at.get_slice(",", 0)), 0, float(at.get_slice(",", 1)))
			_stage.player.reset_physics_interpolation()
			_stage.camera_rig.snap()
			await get_tree().create_timer(0.7).timeout
			await _snap("at%d" % i)
			i += 1
		for what in _env("WHAT", "").split(",", false):
			await _take(what)
		get_tree().quit()).call_deferred()


func _snap(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var side := get_viewport().get_visible_rect().size
	get_viewport().get_texture().get_image().save_jpg("%s/camp_%s_%d%s.jpg" % [_env("OUT", "."), tag, int(DisplayServer.window_get_size().x), "t" if Controls.touch else ""], 0.92)
	print("SHOT %s %s draws=%d tris=%d" % [tag, side, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _close() -> void:
	if _stage.ui.is_open():
		_stage.ui.modal.close()
	await _wait(0.2)


func _take(what: String) -> void:
	match what:
		"start":
			await _snap(what)
		"fish":
			_stage.open_angling()
			await _wait(0.6)
			await _snap(what)
		"cast":
			_stage.open_angling()
			await _wait(0.3)
			seed(int(_env("LUCK", "5")))
			_stage.ui.modal.cast(2)
			await _wait(1.8)
			await _snap("cast_a")
			await _wait(2.4)
			await _snap("cast_b")
			await _close()
		"talk":
			_stage._talk(_stage.villagers[0])
			await _wait(1.6)
			await _snap(what)
			await _close()
		"regions":
			_stage.open_regions()
			await _wait(0.5)
			await _snap(what)
			await _close()
		"sit":
			_stage._sit()
			await _wait(1.2)
			_stage.ui.modal.next()
			_stage.ui.modal.next()
			await _wait(1.4)
			await _snap(what)
			await _close()
		"letter":
			Profile.letter = SaveMove.letter({"gold": 4210, "shards": 145, "materials": {"rime": 3, "bone_ash": 3}, "lines": PackedStringArray(["나의 터에 놓았던 시설 2가지의 금화와 재료", "마치지 못한 부탁 3가지의 보수", "들로 돌아간 탈것 4마리가 두고 간 조각"])})
			_stage._read_letter()
			for i in 5:
				await _wait(0.4)
				_stage.ui.modal.next()
			await _wait(1.0)
			await _snap(what)
			await _close()
		"quests":
			_stage.ui.show_modal(CodexMenu.new())
			await _wait(0.6)
			await _snap(what)
			await _close()
		"leap":
			_stage.player.global_position = CampStage.JUMP
			_stage.camera_rig.snap()
			await _wait(0.4)
			_stage.leap()
			for i in 4:
				await _wait(0.2)
				await _snap("leap%d" % i)
