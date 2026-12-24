extends Node3D
## 동작을 시각별로 늘어놓아 찍는다. MOTIONS=이름,이름 CLASS=직업 COLS=장수 OUT=파일 SIDE=1이면 옆모습

func _ready() -> void:
	var names := OS.get_environment("MOTIONS").split(",")
	var cols := int(OS.get_environment("COLS")) if OS.has_environment("COLS") else 7
	var cam := Camera3D.new()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = names.size() * 2.75
	cam.position = Vector3(0, 12.0 if true else 0.0, 20)
	cam.look_at(Vector3(0, 0.9, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.2, 0.2, 0.25)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.5
	add_child(world)
	var tilt := cam.basis.y
	for row in names.size():
		var kind := OS.get_environment("CLASS") if OS.has_environment("CLASS") else names[row].get_slice("_", 0)
		var data := Database.player_class(StringName(kind))
		for col in cols:
			var visual := CharacterVisual.new()
			add_child(visual)
			visual.position = Vector3((col - (cols - 1) * 0.5) * 2.5, 0, 0) - tilt * (row - (names.size() - 1) * 0.5) * 2.75
			visual.rotation.y = 1.3 if OS.has_environment("SIDE") else 0.45
			visual.dress(data, Database.item(data.start_items[0]))
			var clip := visual._anim.get_animation("m/" + names[row])
			visual._anim.play("m/" + names[row])
			var hit: float = clip.get_meta(&"hit", 0.0)
			# 가운데 칸이 타격 순간이 되도록 앞뒤를 나눈다.
			var time := clip.length * col / (cols - 1.0)
			if hit > 0.0:
				var middle := (cols - 1) / 2
				time = hit * col / middle if col <= middle else hit + (clip.length - hit) * 0.75 * (col - middle) / (cols - 1.0 - middle)
			visual._anim.seek(time, true)
			visual._anim.pause()
			visual.set_physics_process(false)
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OS.get_environment("OUT"), 0.92)
	get_tree().quit()
