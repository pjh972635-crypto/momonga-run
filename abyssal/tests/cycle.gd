extends Node
## 전체 플레이 사이클 검증: 메인 메뉴 -> 직업 선택 -> 던전 -> 보스 -> 거점 귀환.
## 메뉴는 실제 버튼을 누르고, 던전은 봇이 플레이한다.
## 환경변수: SKILL SEED SHOTS EVERY LIMIT RUNS GOD=1(피해 무시, 화면 점검용)

var _clock := 0.0
var _shots := OS.get_environment("SHOTS")
var _log: PackedStringArray = []
var _shot_index := 0
var _runs := 0
var _entered := false


func _env(key: String, fallback: float) -> float:
	return float(OS.get_environment(key)) if OS.has_environment(key) else fallback


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(int(_env("SEED", 1)))
	DungeonStage.forced_seed = int(_env("SEED", 1))
	Profile.path = "user://test_%s_%s.json" % [OS.get_environment("SKILL"), OS.get_environment("SEED")]
	Profile.exists = false
	Events.room_cleared.connect(func(room: DungeonLayout.Room) -> void:
		var player: Player = get_tree().get_first_node_in_group(&"player")
		_log.append("%s@%.0f lv%d hp%.0f/%.0f" % [["S", "C", "E", "T", "R", "B"][room.type], Run.stats.time, Run.level, player.health, player.max_health]))
	Events.boss_phase.connect(func(_b: Boss, p: int) -> void: _log.append("phase%d@%.0f" % [p, Run.stats.time]))
	Events.boss_engaged.connect(func(_b: Boss) -> void: _log.append("boss@%.0f lv%d" % [Run.stats.time, Run.level]))
	# 씬 전환에도 남도록 루트로 옮긴다.
	_detach.call_deferred()


func _detach() -> void:
	get_tree().current_scene = null
	get_tree().change_scene_to_file(Router.MENU)
	_drive()
	if _shots:
		_capture()


func _capture() -> void:
	while true:
		await get_tree().create_timer(_env("EVERY", 2.0)).timeout
		await snap("")


func snap(tag: String) -> void:
	if not _shots:
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%03d%s.jpg" % [_shots, _shot_index, tag], 0.9)
	_shot_index += 1


func _press(text: String) -> void:
	for i in 300:
		for button: Button in get_tree().root.find_children("*", "Button", true, false):
			if button.text.begins_with(text) and button.is_visible_in_tree() and not button.is_queued_for_deletion():
				button.pressed.emit()
				return
		await get_tree().process_frame
	_fail("버튼을 찾을 수 없음: " + text)


func _wait_scene(type: Script) -> Node:
	for i in 1200:
		var scene := get_tree().current_scene
		if scene and is_instance_of(scene, type) and scene.is_node_ready() and not Router.busy:
			return scene
		await get_tree().process_frame
	_fail("씬 전환 실패")
	return null


func _drive() -> void:
	await get_tree().create_timer(1.2).timeout
	await snap("_menu")
	await _press("새 게임")
	await get_tree().create_timer(0.6).timeout
	await snap("_class")
	await _press("이 직업으로 시작")
	for i in int(_env("RUNS", 1)):
		await _play_run()
	get_tree().quit(0)


func _play_run() -> void:
	var stage: DungeonStage = await _wait_scene(DungeonStage)
	var bot := BotInput.new()
	bot.skill = int(_env("SKILL", 1))
	bot.stage = stage
	stage.player.input = bot
	stage.player.add_child(bot)
	var outcome := {"value": ""}
	Events.run_completed.connect(func() -> void: outcome.value = "WIN", CONNECT_ONE_SHOT)
	Events.player_died.connect(func() -> void: outcome.value = "DEAD", CONNECT_ONE_SHOT)
	var limit := _clock + _env("LIMIT", 600)
	while outcome.value == "":
		if _env("GOD", 0) > 0:
			stage.player.health = stage.player.max_health
		if stage.ui.is_open() and stage.ui.modal is LevelUpMenu:
			await snap("_level")
			if stage.ui.is_open():
				_log.append(stage.ui.modal.choices[0].id if stage.ui.modal.choices else "none")
				stage.ui.modal.choose(0)
		if _clock > limit:
			outcome.value = "TIMEOUT@%s chunk %d state %d" % [stage.player.global_position, stage.chunk, stage.player.state]
		await get_tree().process_frame
	_runs += 1
	var stats := Run.stats
	print("RESULT %s skill=%d seed=%d run=%d time=%.0f lv=%d kills=%d dmg=%.0f parry=%d rooms=%d/%d gold=%d loot=%d | %s" % [outcome.value, bot.skill, Run.run_seed, _runs, stats.time, Run.level, stats.kills, stats.damage_taken, stats.parries, stats.rooms, stats.rooms_total, Run.gold, Run.loot.size(), ", ".join(_log)])
	_log.clear()
	if outcome.value.begins_with("TIMEOUT"):
		get_tree().quit(1)
		return
	await _press("거점으로 귀환")
	var hub: HubStage = await _wait_scene(HubStage)
	await get_tree().create_timer(1.0).timeout
	await snap("_hub")
	print("HUB gold=%d bag=%d mastery=%d save=%s" % [Profile.gold, Profile.bag.size(), Profile.mastery_level(), FileAccess.file_exists(Profile.path)])
	# 더 좋은 장비로 갈아입는다.
	for item in Profile.bag.duplicate():
		var worn: Dictionary = Profile.equipped.get(Profile.slot_for(item), {})
		if worn.is_empty() or ItemFactory.power(item) > ItemFactory.power(worn):
			Profile.equip(item)
	if _shots:
		await get_tree().create_timer(0.3).timeout
		var menu := InventoryMenu.new()
		menu.player = hub.player
		hub.ui.show_modal(menu)
		await get_tree().create_timer(0.5).timeout
		if Profile.bag:
			menu._show_detail(Profile.bag[0], false)
			await get_tree().process_frame
		await snap("_inventory")
		menu.close()
	if _runs < int(_env("RUNS", 1)):
		hub.stations[0].action.call()


func _physics_process(delta: float) -> void:
	_clock += delta


func _fail(reason: String) -> void:
	print("FAIL ", reason)
	get_tree().quit(1)
