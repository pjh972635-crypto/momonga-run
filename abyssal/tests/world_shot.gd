extends Node
## 열린 세계를 찍는다. AT="곳" 또는 "x,z"를 빈칸으로 여럿, OUT=폴더, WHAT=map|talk|"" CLASS, FOUND=all


func _env(key: String, fallback: Variant) -> Variant:
	return OS.get_environment(key) if OS.has_environment(key) else fallback


func _ready() -> void:
	Profile.path = "user://world_shot_%s.json" % _env("TAG", "a")
	Profile.reset(StringName(_env("CLASS", "knight")))
	Settings.values.quality = int(_env("QUALITY", "2"))
	Profile.see("prologue")
	Profile.see("world")
	Profile.hour = float(_env("HOUR", "13"))
	if _env("FOUND", "all") == "all":
		for id in WorldPlan.PLACES:
			Profile.discover(id)
	if OS.has_environment("ASKED"):
		for request in RequestData.all().slice(0, 4):
			Profile.requests[String(request.id)] = 0
		Profile.materials[String(MaterialData.of_region(&"crypt").id)] = 3
	for id: String in ["crypt", "frost", "sunken", "void", "ash", "grove", "origin", "ink"].slice(0, int(_env("WON", "0"))):
		Profile.see(id + ".won")
		Profile.see(id + ".after")
		Profile.region_clears[id] = 1
	if _env("HOME_WORKS", ""):
		for work in Homestead.WORKS:
			Profile.home[String(work)] = 1
		Profile.see("home.first")
		Profile.see("home.full")
		for who in FellowData.all():
			Profile.see(who.key("meet"))
	for id in HeroStatue.ORDER.slice(0, int(_env("STATUES", "0"))):
		Profile.story.get_or_add(String(id), {})["foil.won"] = 1
	(func() -> void:
		get_tree().current_scene = null
		reparent(get_tree().root)
		_run()).call_deferred()


func _run() -> void:
	get_tree().change_scene_to_file(Router.HUB)
	await get_tree().scene_changed
	var hub := get_tree().current_scene as HubStage
	if _env("FELLOW", ""):
		Profile.fellows = {String(Profile.class_id): _env("FELLOW", "")}
		hub.gather_fellows()
	hub.camera_rig.zoom = float(_env("ZOOM", "1.25"))
	for at: String in String(_env("AT", "guild")).split(" "):
		var pos := WorldPlan.center(StringName(at)) + Vector3(1.5, 0, 3.0) if WorldPlan.PLACES.has(StringName(at)) else Vector3(float(at.get_slice(",", 0)), 0, float(at.get_slice(",", 1)))
		hub.player.global_position = pos
		hub.player.reset_physics_interpolation()
		hub.camera_rig.snap()
		hub._blend_sky(1.0)
		for i in 14:
			await get_tree().process_frame
		match String(_env("WHAT", "")):
			"nook":
				# AT 대신 WITH에 적은 이의 자리로 간다.
				var home: Vector2 = hub.nooks[StringName(at)]
				hub.player.global_position = WorldPlan.flat(home) + Vector3(2.4, 0, 0.6)
				hub.camera_rig.snap()
				for i in 40:
					await get_tree().process_frame
			"fellow":
				var who: FellowSpot = hub.spots.filter(func(f: FellowSpot) -> bool: return f.fellow.id == StringName(_env("WITH", "mage")))[0]
				who.meet()
				for i in int(_env("LINES", "0")):
					hub.ui.modal.next()
					hub.ui.modal.next()
			"map":
				hub._open_map()
			"talk":
				hub._talk(hub.villagers[int(_env("WHO", "0"))])
			"offer":
				hub._offer(hub.villagers[0], RequestData.all()[2])
			"lord":
				hub.player.global_position = hub.lord.position + Vector3(-1.0, 0, float(_env("FAR", "5")))
				hub.camera_rig.snap()
				for i in int(_env("LOOK", "130")):
					await get_tree().process_frame
				if hub.lord.members:
					hub.lord.members[0].health *= float(_env("HURT", "0.48"))
				for i in int(_env("WAIT", "45")):
					hub.player.health = hub.player.max_health
					await get_tree().process_frame
			"life":
				seed(5)
				while hub.life.critters.size() < 11:
					hub.life._settle(hub.player.global_position, 3.0)
					for one in hub.life.critters:
						if one.node.position.distance_to(hub.player.global_position) > 9.0:
							one.node.position = hub.player.global_position + (one.node.position - hub.player.global_position).normalized() * randf_range(5.0, 8.0)
				for i in 30:
					await get_tree().process_frame
			"trail":
				var spot: Dictionary = hub.stations.filter(func(e: Dictionary) -> bool: return e.kind == &"trail")[0]
				hub.player.global_position = spot.pos + Vector3(-1.5, 0, 1.5)
				hub.camera_rig.snap()
			"camp":
				hub._sit(hub.terrain.spot(&"guild", "campfire"))
			"regions":
				hub._open_regions()
		for i in 12:
			await get_tree().process_frame
		if hub.ui.is_open() and hub.ui.modal is TalkMenu:
			hub.ui.modal.next()
		await RenderingServer.frame_post_draw
		print("draws=%d prims=%d objs=%d" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)])
		get_viewport().get_texture().get_image().save_jpg("%s/w_%s.jpg" % [_env("OUT", "."), at.replace(",", "_")], 0.9)
	get_tree().quit()
