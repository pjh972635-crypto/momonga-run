extends Node
## 지역마다 같은 자리를 찍고 밝기를 잰다. 호환 렌더러와 견주어 web_exposure를 정한다. REGIONS=crypt,frost,camp OUT=폴더
func _ready() -> void:
	seed(7)
	Profile.path = "user://light_shots.json"
	Profile.reset(&"knight")
	Profile.coached = true
	_go.call_deferred()

func _go() -> void:
	get_tree().current_scene = null
	load("res://scripts/core/dungeon_stage.gd").set("forced_seed", 11)
	for id: String in OS.get_environment("REGIONS").split(","):
		Router.set("busy", false)
		if id == "camp":
			get_tree().change_scene_to_file("res://scenes/hub.tscn")
		else:
			Run.region_id = StringName(id)
			for scene: String in ["enter", "won"]:
				Profile.see("%s.%s" % [id, scene])
			get_tree().change_scene_to_file(Router.DUNGEON)
		await get_tree().scene_changed
		var stage: Node = get_tree().current_scene
		await get_tree().create_timer(0.8).timeout
		if stage.ui.is_open(): stage.ui.modal.close()
		var spots: Array = [Vector3(-4, 0, 3)] if id == "camp" else stage.combat_rooms.keys().slice(1, 3).map(func(key: int) -> Vector3: return stage.layout.rooms[key].center())
		var n := 0
		var env: Environment = stage.get_node("Environment").environment
		for spot: Vector3 in spots:
			stage.player.global_position = spot + Vector3(1.5, 0, 1.5)
			stage.player.reset_physics_interpolation()
			stage.camera_rig.snap()
			await get_tree().create_timer(2.2).timeout
			if stage.ui.is_open(): stage.ui.modal.close()
			stage.player.health = stage.player.max_health
			var line := ""
			for exposure: float in ([env.tonemap_exposure, 0.75, 0.6] if RenderingServer.get_current_rendering_method() == "gl_compatibility" else [1.0]):
				env.tonemap_exposure = exposure
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var shot := get_viewport().get_texture().get_image()
				if line == "":
					shot.save_jpg("%s/reg_%s_%d.jpg" % [OS.get_environment("OUT"), id, n], 0.9)
				var area := shot.get_region(Rect2i(shot.get_width() / 5, shot.get_height() / 5, shot.get_width() * 3 / 5, shot.get_height() * 3 / 5))
				area.resize(96, 54, Image.INTERPOLATE_BILINEAR)
				var sum := 0.0
				for x in 96:
					for y in 54:
						sum += area.get_pixel(x, y).get_luminance()
				line += " %.2f:%.3f" % [exposure, sum / 96.0 / 54.0]
			env.tonemap_exposure = [0.92, 1.0][int(RenderingServer.get_current_rendering_method() != "gl_compatibility")]
			print("LUM ", id, " ", n, line)
			n += 1
	get_tree().quit()
