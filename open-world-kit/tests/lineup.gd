extends Node3D
## 직업을 나란히 세워 외형을 본다. MODE=base|gear|frost|outfit0..2|cos0..N, OUT=파일, BACK=1이면 뒷모습
func _ready() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 4.2, 9.4)
	cam.look_at(Vector3(0, 1.1, 0))
	cam.fov = 47 if OS.get_environment("MODE").contains(",") else 31
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 30, 0)
	sun.light_energy = 1.3
	add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.13, 0.13, 0.17)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.75, 0.8, 1.0)
	world.environment.ambient_light_energy = 0.5
	add_child(world)
	Profile.path = "user://lineup.json"
	Profile.reset()
	var modes := OS.get_environment("MODE").split(",")
	# CLASSES="abyssal shade"로 일부만 세운다.
	var cast := ClassMenu.ordered()
	if OS.has_environment("CLASSES"):
		cast.assign(Array(OS.get_environment("CLASSES").split(" ")).map(func(id: String) -> ClassData: return Database.player_class(StringName(id))))
	cam.fov *= maxf(0.5, cast.size() / 6.0) * (float(OS.get_environment("ZOOM")) if OS.has_environment("ZOOM") else 1.0)
	# FOLK="captain smith"은 마을 사람을 세운다.
	if OS.has_environment("FOLK"):
		var folk := OS.get_environment("FOLK").split(" ")
		cam.fov *= folk.size() / float(cast.size())
		for i in folk.size():
			var stood := CharacterVisual.new()
			add_child(stood)
			stood.position = Vector3((i - (folk.size() - 1) * 0.5) * 1.6, 0, 0)
			stood.rotation.y = 0.2
			(Database.table("npcs")[StringName(folk[i])] as NpcData).dress(stood)
		modes = PackedStringArray()
	for z in modes.size():
		for i in cast.size():
			var data: ClassData = cast[i]
			var visual := CharacterVisual.new()
			add_child(visual)
			visual.position = Vector3((i - (cast.size() - 1) * 0.5) * 2.05, 0, (z - (modes.size() - 1) * 0.5) * 3.4)
			visual.rotation.y = PI + 0.4 if OS.has_environment("BACK") else 0.3
			visual.dress(data, null)
			var worn := {"weapon": {"base": String(data.start_items[0])}}
			var looks := {}
			var mode := modes[z]
			if mode == "gear":
				for slot in {"armor": "plate", "helmet": "knight_helm", "gloves": "gauntlets", "boots": "iron_boots"}:
					worn[slot] = {"base": {"armor": "plate", "helmet": "knight_helm", "gloves": "gauntlets", "boots": "iron_boots"}[slot]}
			elif mode in ["mail", "plate", "crypt", "frost", "sunken", "void", "ash", "grove", "origin", "ink"]:
				for slot: String in {"armor": 0, "helm": 0, "gloves": 0, "boots": 0}:
					var base := "%s_%s" % [mode, slot]
					if Database.item(base):
						worn[Database.item(base).slot] = {"base": base}
				if mode in ["mail", "plate"]:
					for slot: String in ["armor", "helmet", "gloves", "boots"]:
						for found: ItemData in Database.table("items").values():
							if found.slot == slot and found.look == StringName(mode):
								worn[slot] = {"base": String(found.id)}
				var weapon := "%s_%s" % [mode, data.id]
				if Database.item(weapon):
					worn.weapon = {"base": weapon}
			elif mode.begins_with("outfit"):
				looks.outfit = String(CosmeticData.options("outfit", data.id)[int(mode.trim_prefix("outfit"))].id)
			elif mode.begins_with("cos"):
				var shift := int(mode.trim_prefix("cos"))
				for slot: String in ["head", "back", "weapon", "aura"]:
					var list := CosmeticData.options(slot, data.id)
					looks[slot] = String(list[(i + shift) % list.size()].id)
			if OS.has_environment("TIER"):
				worn.necklace = {"base": "jade_pendant" if Database.item(&"jade_pendant") else String(Database.table("items").values().filter(func(d: ItemData) -> bool: return d.slot == "necklace")[0].id)}
				worn.relic = {"base": String(Database.table("items").values().filter(func(d: ItemData) -> bool: return d.slot == "relic")[i].id)}
				for slot: String in worn:
					worn[slot].rarity = int(OS.get_environment("TIER"))
					worn[slot].upgrade = int(OS.get_environment("UP")) if OS.has_environment("UP") else 0
			PlayerLook.new(visual, data).refresh(worn, looks)
			visual.loop(data.idle_anim)
			if OS.has_environment("ANIM"):
				# ANIM="Death_A,0.6"처럼 동작의 한순간을 본다.
				var pose := OS.get_environment("ANIM").split(",")
				visual.pose_at(StringName(pose[0]), float(pose[1]))
			if OS.has_environment("BLINK"):
				visual._blink = 9.0 if OS.get_environment("BLINK") == "0" else 0.06
	if OS.has_environment("FACE"):
		# 얼굴을 가까이 본다.
		cam.position = Vector3(0, 1.62, 6.0)
		cam.look_at(Vector3(0, 1.62, 0))
		cam.fov = 12.0
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OS.get_environment("OUT"), 0.92)
	get_tree().quit()
