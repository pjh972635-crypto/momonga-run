extends Node3D
## 직업별 공격 동작을 타격 순간에 멈춰 가까이서 본다. ROW: combo | secondary | skill0..3
func _ready() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(5.5, 6.5, 9.5)
	cam.look_at(Vector3(0, 1.0, 0))
	cam.fov = 48
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 40, 0)
	add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.2, 0.2, 0.25)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.4
	add_child(world)
	for z in 2:
		for i in 6:
			var data := ClassMenu.ordered()[i]
			var visual := CharacterVisual.new()
			add_child(visual)
			visual.position = Vector3((i - 2.5) * 2.7, 0, z * 3.4 - 1.7)
			visual.rotation.y = 0.35
			visual.dress(data, Database.item(data.start_items[0]))
			var attack := data.combo[0] if z == 0 else data.secondary
			visual.attack(attack)
			get_tree().create_timer(attack.windup, true, true).timeout.connect(visual.set_frozen.bind(true))
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OS.get_environment("OUT"), 0.9)
	get_tree().quit()
