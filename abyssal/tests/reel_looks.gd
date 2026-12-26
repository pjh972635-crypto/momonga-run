extends Node3D
## 세로 광고 영상용 인물 장면. MODE=party(6직업) | all(10직업이 세 단으로) | looks(의상을 바꾸며 회전), LEN 초
## godot --write-movie out.avi --fixed-fps 30 res://tests/reel_looks.tscn

var _figures: Array[CharacterVisual] = []


func _ready() -> void:
	get_window().content_scale_size = Vector2i(1080, 1920)
	Profile.path = "user://reel_looks.json"
	Profile.reset()
	var party := OS.get_environment("MODE") == "party"
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 40
	cam.position = Vector3(0, 6.2, 20.0) if party else Vector3(0, 2.3, 8.2)
	cam.look_at(Vector3(0, 4.3, 0) if party else Vector3(0, 1.25, 0))
	_light(Vector3(-40, 28, 0), Color(1.0, 0.93, 0.82), 1.5)
	_light(Vector3(-15, 205, 0), Color(0.45, 0.4, 1.0), 1.6)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.045, 0.035, 0.08)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.6, 0.62, 0.9)
	world.environment.ambient_light_energy = 0.45
	add_child(world)
	var classes := ClassMenu.ordered()
	if OS.get_environment("MODE") == "all":
		# 아래에 자막이 놓일 자리를 비운다.
		cam.position = Vector3(0, 3.0, 17.0)
		cam.look_at(Vector3(0, 1.1, 0))
		var at := 0
		for row: Array in [[3, 0.0, 2.2], [4, 1.35, 0.0], [3, 2.75, -2.2]]:
			for k: int in row[0]:
				var spot := Vector3((k - (row[0] - 1) * 0.5) * 1.62, row[1], row[2])
				_floor(spot)
				_figure(classes[at], {}, spot)
				at += 1
	elif party:
		for i in 6:
			_floor(Vector3((i % 2) * 3.4 - 1.7, 2.95 * (2 - i / 2), 0))
			_figure(classes[i], {}, Vector3((i % 2) * 3.4 - 1.7, 2.95 * (2 - i / 2), 0))
	else:
		_floor(Vector3.ZERO)
	var length := int(float(OS.get_environment("LEN")) * 30.0)
	var step := 16
	for frame in length:
		if OS.get_environment("MODE") == "looks" and frame % step == 0:
			for old in _figures:
				old.queue_free()
			_figures.clear()
			var turn := frame / step
			var data: ClassData = classes[turn % 6]
			var looks := {}
			for slot: String in ["outfit", "head", "back", "weapon", "aura"]:
				var list := CosmeticData.options(slot, data.id)
				looks[slot] = String(list[(turn + turn / 6) % list.size()].id)
			_figure(data, looks, Vector3.ZERO)
		for figure in _figures:
			figure.rotation.y = 0.55 * sin(frame * 0.05) if OS.get_environment("MODE") != "looks" else 0.55 - (frame % step) * 0.07
		await get_tree().process_frame
	get_tree().quit()


func _light(angle: Vector3, color: Color, energy: float) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = angle
	sun.light_color = color
	sun.light_energy = energy
	add_child(sun)


func _floor(at: Vector3) -> void:
	var disc := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.15
	mesh.bottom_radius = 1.25
	mesh.height = 0.16
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.2, 0.17, 0.3)
	mesh.material = paint
	disc.mesh = mesh
	disc.position = at + Vector3.DOWN * 0.08
	add_child(disc)


func _figure(data: ClassData, looks: Dictionary, at: Vector3) -> void:
	var visual := CharacterVisual.new()
	add_child(visual)
	visual.position = at
	visual.dress(data, null)
	PlayerLook.new(visual, data).refresh({"weapon": {"base": String(data.start_items[0])}}, looks)
	visual.loop(data.idle_anim)
	_figures.append(visual)
