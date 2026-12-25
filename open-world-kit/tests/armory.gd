extends Node3D
## 무기 세트를 표로 세워 본다. KINDS="scepter reaver tome hook" OUT=파일


func _ready() -> void:
	var kinds := OS.get_environment("KINDS").split(" ")
	var cam := Camera3D.new()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = kinds.size() * 2.3
	cam.position = Vector3(0, 0, 12)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.14, 0.14, 0.18)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.75, 0.8, 1.0)
	world.environment.ambient_light_energy = 0.6
	add_child(world)
	var sets := ArsenalProps.SETS.keys()
	for y in kinds.size():
		for x in sets.size():
			var node := RegionProps.node("%sa_%s_%s" % [RegionProps.PREFIX, sets[x], kinds[y]], 1.0, 0.35)
			add_child(node)
			node.position = Vector3((x - 3.5) * 1.35 * kinds.size() * 0.32 * 1.6, ((kinds.size() - 1) * 0.5 - y) * 2.3 - 0.45, 0)
			node.rotation_degrees = Vector3(20 if kinds[y] == "tome" else 0, -25, -12)
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OS.get_environment("OUT"), 0.92)
	get_tree().quit()
