extends Node3D
## 탈것을 늘어놓아 찍는다. OUT=파일 GAIT=0~1 TURN=도 RIDE=1이면 태운다. KINDS=직업,직업

func _ready() -> void:
	var ids := OS.get_environment("KINDS").split(",") if OS.has_environment("KINDS") else PackedStringArray(SteedBody.PLANS.keys())
	var cam := Camera3D.new()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var cols := mini(5, ids.size())
	var rows := ceili(ids.size() / float(cols))
	cam.size = maxf(rows * 3.1, cols * 3.0 * 9.0 / 16.0)
	cam.position = Vector3(0, 14, 14)
	cam.look_at(Vector3(0, 0.9, 0))
	Ink.add_to(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.36, 0.4, 0.34)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.55
	add_child(world)
	for i in ids.size():
		var id := StringName(ids[i])
		var body := SteedBody.create(id)
		add_child(body)
		body.position = Vector3((i % cols - (cols - 1) * 0.5) * 3.0, 0, 0) - cam.basis.y * (i / cols - (rows - 1) * 0.5) * 3.0
		body.rotation_degrees.y = float(OS.get_environment("TURN")) if OS.has_environment("TURN") else 55.0
		body.gait = float(OS.get_environment("GAIT")) if OS.has_environment("GAIT") else 0.0
		body._phase = float(OS.get_environment("PHASE")) if OS.has_environment("PHASE") else 1.0
		if OS.has_environment("RIDE"):
			var data := Database.player_class(id)
			var visual := CharacterVisual.new()
			body.add_child(visual)
			visual.dress(data, Database.item(data.start_items[0]))
			visual.loop(&"m/ride_go" if body.gait > 0.4 else &"m/ride_sit")
			var hold := func() -> void:
				visual.position = body.seat() - Vector3.UP * Steed.HIPS * data.height
				visual.rotation.x = body.trunk.rotation.x
			get_tree().process_frame.connect(hold)
	for i in 14:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OS.get_environment("OUT"), 0.93)
	get_tree().quit()
