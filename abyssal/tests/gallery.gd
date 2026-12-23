extends Node
## 화면 점검용: SHOT 환경변수의 화면을 바로 띄워 OUT 경로에 저장한다.
## menu class level elite boss treasure pause settings result death hub inventory smith codex

const DUNGEON := ["level", "elite", "boss", "treasure", "pause", "settings", "result", "death", "rest"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(5)
	DungeonStage.forced_seed = 2
	Profile.path = "user://gallery_%s%s.json" % [OS.get_environment("SHOT"), OS.get_environment("CLASS")]
	Profile.reset(StringName(OS.get_environment("CLASS")) if OS.has_environment("CLASS") else &"knight")
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 26:
		Profile.add_item(ItemFactory.roll(rng, 1.5, 0))
	Profile.gold = 1250
	Profile.save()
	_go.call_deferred()


func _wait(time: float) -> void:
	await get_tree().create_timer(time).timeout


func _go() -> void:
	get_tree().current_scene = null
	var shot := OS.get_environment("SHOT")
	if shot in ["menu", "class", "credits"]:
		get_tree().change_scene_to_file(Router.MENU)
		await _wait(1.5)
		if shot == "credits":
			get_tree().current_scene.get_node("UI").add_child(CreditsMenu.new())
			await _wait(0.6)
		if shot == "class":
			get_tree().current_scene.show_classes()
			await _wait(0.6)
	else:
		if shot != "level":
			for item in Profile.bag.duplicate():
				if not Profile.can_equip(item):
					continue
				var worn: Dictionary = Profile.equipped.get(Profile.slot_for(item), {})
				if worn.is_empty() or ItemFactory.power(item) > ItemFactory.power(worn):
					Profile.equip(item)
		get_tree().change_scene_to_file(Router.DUNGEON if shot in DUNGEON else Router.HUB)
		await _wait(0.8)
		await _setup(shot, get_tree().current_scene as Stage)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OS.get_environment("OUT"), 0.92)
	print("SHOT ", shot, " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prims=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()


func _setup(shot: String, stage: Stage) -> void:
	var dungeon := stage as DungeonStage
	match shot:
		"level":
			Run.add_xp(Run.xp_needed())
			await _wait(1.0)
		"elite", "boss", "treasure", "rest":
			var type: DungeonLayout.RoomType = {"elite": DungeonLayout.RoomType.ELITE, "boss": DungeonLayout.RoomType.BOSS, "treasure": DungeonLayout.RoomType.TREASURE, "rest": DungeonLayout.RoomType.REST}[shot]
			var room := dungeon.layout.room_of_type(type)
			stage.player.global_position = room.center() + Vector3(3.5, 0, 3.5)
			stage.player.reset_physics_interpolation()
			var time := float(OS.get_environment("AT")) if OS.has_environment("AT") else 2.0
			while time > 0.0:
				stage.player.health = stage.player.max_health * 0.8
				time -= get_process_delta_time()
				await get_tree().process_frame
		"pause":
			stage.ui.show_modal(PauseMenu.new())
			await _wait(0.5)
		"settings":
			stage.ui.show_modal(SettingsMenu.new())
			await _wait(0.5)
		"result":
			Run.stats.time = 312.0
			Run.stats.kills = 32
			dungeon._complete()
			await _wait(2.6)
		"death":
			stage.player.receive_hit(_lethal(stage.player))
			await _wait(3.2)
		"inventory":
			var menu := InventoryMenu.new()
			menu.player = stage.player
			stage.ui.show_modal(menu)
			await _wait(0.4)
			menu._show_detail(Profile.bag[0], false)
			await _wait(0.3)
		"smith":
			stage.ui.show_modal(SmithMenu.new())
			await _wait(0.5)
		"codex":
			Profile.record_kill(&"skeleton_minion")
			Profile.record_kill(&"crypt_king")
			stage.ui.show_modal(CodexMenu.new())
			await _wait(0.5)
		_:
			await _wait(0.8)


func _lethal(target: Player) -> DamageInfo:
	var info := DamageInfo.new()
	info.amount = target.max_health * 20.0
	return info
