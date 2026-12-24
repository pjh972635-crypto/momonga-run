extends Node
## 효과를 처음 쓸 때와 두 번째 쓸 때 걸린 시간을 견준다. WARM=1이면 미리 그려 둔 뒤에 잰다.


func _ready() -> void:
	Profile.path = "user://test_hitch.json"
	Profile.reset(StringName(OS.get_environment("CLASS")) if OS.has_environment("CLASS") else &"mage")
	(func() -> void:
		get_tree().current_scene = null
		reparent(get_tree().root)
		get_tree().change_scene_to_file(Router.HUB)
		await get_tree().scene_changed
		for i in 6:
			await get_tree().process_frame
		var player := (get_tree().current_scene as Stage).player
		var at := player.global_position
		if OS.has_environment("WARM"):
			await Vfx.warm_up(at, player.class_data)
		for i in 4:
			await get_tree().process_frame
		var steps := {
			"타격": func() -> void: Vfx.hit(at + Vector3.UP, Vector3.BACK, true),
			"베기": func() -> void: Vfx.slash(player.visual, AttackData.new(), 2.0),
			"예고": func() -> void: Vfx.telegraph(null, at, Vfx.GroundShape.CIRCLE, Vector2(3, 3), 360.0, 0.3),
			"번개": func() -> void: Vfx.lightning(at + Vector3(-1, 1, 0), at + Vector3(1, 1, 0)),
			"파편": func() -> void: Vfx.shatter(at, Color.WHITE),
			"뼈": func() -> void: Vfx.bones(at, Vector3.UP),
			"문양": func() -> void: Vfx.sigil(at, player.class_data, 0.3),
			"폭발": func() -> void: Vfx.explosion(at, 2.0, Color.WHITE),
		}
		for floor_shader: String in ["trial_floor", "tentacle", "abyss_eye"]:
			steps[floor_shader] = func() -> void: _paint(at, floor_shader)
		for id: String in steps:
			var spent: Array[int] = []
			for lap in 2:
				steps[id].call()
				var worst := 0
				for i in 3:
					var before := Time.get_ticks_usec()
					await get_tree().process_frame
					worst = maxi(worst, Time.get_ticks_usec() - before)
				spent.append(worst / 1000)
				for i in 8:
					await get_tree().process_frame
			print("HITCH %s 처음 %d ms, 다음 %d ms" % [id, spent[0], spent[1]])
		get_tree().quit()).call_deferred()


func _paint(at: Vector3, shader: String) -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = PlaneMesh.new()
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/%s.gdshader" % shader)
	mesh.material_override = material
	get_tree().current_scene.add_child(mesh)
	mesh.global_position = at + Vector3.UP * 0.1
	get_tree().create_timer(0.1).timeout.connect(mesh.queue_free)
