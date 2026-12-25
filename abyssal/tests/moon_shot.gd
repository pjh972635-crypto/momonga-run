extends Node3D
## 등 뒤의 달 세 가지를 게임의 각도에서 찍는다. OUT=폴더

func _ready() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 30
	cam.position = Vector3(0, 6.5, 9.0)
	cam.look_at(Vector3(0, 0.9, 0))
	Ink.add_to(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 30, 0)
	sun.light_energy = 1.3
	add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.06, 0.055, 0.09)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.6, 0.62, 0.85)
	world.environment.ambient_light_energy = 0.5
	add_child(world)
	var i := 0
	for id: StringName in [&"back_moon_new", &"back_moon_half", &"back_moon_blood"]:
		for turn in 2:
			var data := ClassMenu.ordered()[[0, 1, 4][i]]
			var body := CharacterVisual.new()
			add_child(body)
			body.position = Vector3(i * 2.6 - 2.6, 0, turn * -2.6 + 0.6)
			body.rotation.y = 0.5 if turn == 0 else PI + 0.5
			body.dress(data, null)
			PlayerLook.new(body, data).refresh(Profile.start_kit(data.id), {"back": String(id)})
			body.loop(data.idle_anim)
		i += 1
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/moons.jpg" % OS.get_environment("OUT"), 0.92)
	get_tree().quit()
