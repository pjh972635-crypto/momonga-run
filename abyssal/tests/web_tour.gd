extends Node
## 실제 웹 빌드에서 지역을 차례로 돌며 봇이 싸운다: 첫 방들 → 보스 방. 화면 갱신 속도와 오류도 적는다.
## 실행 인자: "-- tour=crypt,frost class=mage". tour=descent from=4 steps=3이면 이어지는 한 판을 그만큼 내려간다. 표시 글 "TOUR"가 나올 때마다 브라우저 쪽에서 사진을 찍는다.

var _options := {"tour": "crypt", "class": "knight"}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if "=" in arg:
			_options[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	Profile.path = "user://test_tour.json"
	Profile.reset(StringName(_options["class"]))
	Profile.coached = true
	for region in RegionData.ordered():
		Profile.record_clear(region.id)
	(func() -> void:
		get_tree().current_scene = null
		reparent(get_tree().root)
		get_tree().change_scene_to_file(Router.HUB)
		await get_tree().scene_changed
		for id: String in _options.tour.split(","):
			if id == "descent":
				await _descend(int(_options.get("from", "4")), int(_options.get("steps", "3")))
			else:
				await _visit(StringName(id))
		print("TOUR end")).call_deferred()


func _visit(id: StringName) -> void:
	Run.region_id = id
	DungeonStage.forced_seed = 7
	var before := Time.get_ticks_msec()
	Router.go(Router.ENDLESS if id == Run.ENDLESS else Router.DUNGEON)
	await get_tree().scene_changed
	while Router.busy:
		await get_tree().process_frame
	print("TOUR %s enter %d ms" % [id, Time.get_ticks_msec() - before])
	var stage: DungeonStage = get_tree().current_scene
	var bot := BotInput.new()
	bot.stage = stage
	stage.player.add_child(bot)
	stage.player.input = bot
	await _fight(stage, 14.0)
	print("TOUR %s rooms kills=%d" % [id, Run.stats.kills])
	await get_tree().create_timer(1.2).timeout
	if id != Run.ENDLESS:
		stage.player.global_position = stage.layout.room_of_type(DungeonLayout.RoomType.BOSS).center() + Vector3(0, 0, 5)
		stage.player.reset_physics_interpolation()
		stage.camera_rig.snap()
	await _fight(stage, 9.0)
	var bosses := get_tree().get_nodes_in_group(&"enemies").filter(func(e: Enemy) -> bool: return e is Boss)
	print("TOUR %s boss %s" % [id, ("%s %d%%" % [bosses[0].data.display_name, bosses[0].health * 100.0 / bosses[0].max_health]) if bosses else "-"])
	await get_tree().create_timer(1.2).timeout


## 게임 시간으로 싸운다. 봇은 다치지 않는다.
func _fight(stage: DungeonStage, seconds: float) -> void:
	var frames := 0
	var start := Time.get_ticks_msec()
	var worst := 0
	while seconds > 0.0:
		var tick := Time.get_ticks_msec()
		await get_tree().process_frame
		worst = maxi(worst, Time.get_ticks_msec() - tick)
		frames += 1
		stage.player.safe = true
		if stage.ui.is_open():
			if stage.ui.modal is DrawMenu:
				FateBot.step(stage.ui.modal)
			elif stage.ui.modal is EventMenu:
				stage.ui.modal._pick(stage.event.choices[-1])
			continue
		seconds -= get_process_delta_time()
	print("SPEED %.1f fps, 가장 긴 틀 %d ms" % [frames * 1000.0 / (Time.get_ticks_msec() - start), worst])


## 이어지는 한 판. 걸음을 옮길 때 무대를 다시 짓느라 가장 오래 멈춘 틀을 적는다. 적은 빨리 쓰러뜨린다.
func _descend(from: int, steps: int) -> void:
	DescentStage.first_step = from
	DescentStage.forced_destiny = &"none"
	DungeonStage.forced_seed = 7
	Run.region_id = Run.DESCENT
	Router.go(Router.DESCENT)
	await get_tree().scene_changed
	while Router.busy:
		await get_tree().process_frame
	var stage: DescentStage = get_tree().current_scene
	var bot := BotInput.new()
	bot.stage = stage
	stage.player.add_child(bot)
	stage.player.input = bot
	var wave := 0
	var worst := 0
	var frames := 0
	var since := Time.get_ticks_msec()
	while stage.wave < from + steps and is_instance_valid(stage):
		var tick := Time.get_ticks_msec()
		await get_tree().process_frame
		worst = maxi(worst, Time.get_ticks_msec() - tick)
		frames += 1
		stage.player.safe = true
		if stage.ui.is_open() and stage.ui.modal is DrawMenu:
			FateBot.step(stage.ui.modal)
		for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
			if not enemy.is_dead and enemy.health > enemy.max_health * 0.05 and frames % 90 == 0:
				enemy.health = enemy.max_health * 0.05
		if stage.wave != wave:
			wave = stage.wave
			var spent := Time.get_ticks_msec() - since
			print("TOUR descent%d rooms 가장 긴 틀 %d ms, %.1f fps" % [wave, worst, frames * 1000.0 / maxi(spent, 1)])
			worst = 0
			frames = 0
			since = Time.get_ticks_msec()
	print("TOUR descent_end rooms wave=%d" % stage.wave)
