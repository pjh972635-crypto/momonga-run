extends Node3D
## 이야기의 짝 열을 나란히 세워 찍는다. OUT=파일
func _ready() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 0.6, 5.0)
	cam.look_at(Vector3(0, -0.02, 0))
	cam.fov = 24
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 30, 0)
	add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.13, 0.13, 0.17)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.6, 0.65, 0.8)
	add_child(world)
	var cast := ClassMenu.ordered()
	for i in cast.size():
		var node := MeshInstance3D.new()
		node.mesh = Companion.shape(cast[i].id)
		node.material_override = RegionProps.material(0.45, true)
		node.position = Vector3((i % 5 - 2) * 0.75, 0.45 if i < 5 else -0.45, 0)
		node.rotation.y = 0.45
		add_child(node)
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OS.get_environment("OUT"), 0.92)
	get_tree().quit()
