extends Node
## 화면 점검용: SHOT 환경변수의 화면을 바로 띄워 OUT 경로에 저장한다.
## menu class level elite boss treasure pause settings result death hub inventory smith codex

const DUNGEON := ["level", "elite", "boss", "treasure", "pause", "settings", "result", "death", "rest", "combat", "event", "eventmenu", "events", "secret", "mobs", "cast", "gimmick", "terrace", "climb", "trial", "draft", "pit"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(5)
	DungeonStage.forced_seed = int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 2
	Profile.path = "user://gallery_%s%s.json" % [OS.get_environment("SHOT"), OS.get_environment("CLASS")]
	Profile.reset(StringName(OS.get_environment("CLASS")) if OS.has_environment("CLASS") else &"knight")
	Profile.coached = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 26:
		Profile.add_item(ItemFactory.roll(rng, 1.5, 0))
	Profile.gold = 1250
	if OS.has_environment("REGION"):
		Run.region_id = StringName(OS.get_environment("REGION"))
	Profile.region_clears = {"crypt": 3, "frost": 1}
	if OS.has_environment("FELLOW"):
		Profile.story[String(Profile.class_id)] = {"world": 1, "prologue": 1}
		for id in Database.table("regions"):
			Profile.see("%s.won" % id)
			Profile.see("%s.again" % id)
		Profile.fellows = {String(Profile.class_id): OS.get_environment("FELLOW")}
	if OS.has_environment("VOWS"):
		Profile.region_clears[String(Run.region_id)] = 1
		Profile.see("%s.won" % Run.region_id)
		Profile.see("%s.again" % Run.region_id)
		Profile.see("vow.take")
		Profile.vows.assign(Array(OS.get_environment("VOWS").split(" ", false)).map(func(v: String) -> StringName: return StringName(v)))
	Profile.save()
	_go.call_deferred()


func _wait(time: float) -> void:
	await get_tree().create_timer(time).timeout


func _go() -> void:
	get_tree().current_scene = null
	var shot := OS.get_environment("SHOT")
	if shot in ["menu", "class", "credits"]:
		get_tree().change_scene_to_file(Router.MENU)
		await _wait(1.5)
		if shot == "credits":
			get_tree().current_scene.get_node("UI").add_child(CreditsMenu.new())
			await _wait(0.6)
		if shot == "class":
			get_tree().current_scene.show_classes()
			await _wait(0.6)
	else:
		if shot != "level":
			for item in Profile.bag.duplicate():
				if not Profile.can_equip(item):
					continue
				var worn: Dictionary = Profile.equipped.get(Profile.slot_for(item), {})
				if worn.is_empty() or ItemFactory.power(item) > ItemFactory.power(worn):
					Profile.equip(item)
		if shot == "endless":
			EndlessStage.first_wave = int(OS.get_environment("WAVE"))
			get_tree().change_scene_to_file(Router.ENDLESS)
			await _wait(1.0)
			var arena: EndlessStage = get_tree().current_scene
			for id: StringName in AbyssLaw.TABLE.keys().slice(0, 3):
				arena.laws[id] = 1
			arena._prepare()
			arena.rest_left = 0.0
			if OS.has_environment("PITS") and not arena.layout.pit_areas.is_empty():
				var hole: Rect2i = arena.layout.pit_areas[0]
				arena.player.global_position = Ground.shore(DungeonLayout.to_world(hole.position))
				arena.camera_rig.snap()
			var left := float(OS.get_environment("AT")) if OS.has_environment("AT") else 6.0
			while left > 0.0:
				arena.player.health = arena.player.max_health * 0.8
				left -= get_process_delta_time()
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(OS.get_environment("OUT"), 0.92)
			print("SHOT endless")
			get_tree().quit()
			return
		get_tree().change_scene_to_file(Router.DUNGEON if shot in DUNGEON else Router.HUB)
		await _wait(0.8)
		await _setup(shot, get_tree().current_scene as Stage)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OS.get_environment("OUT"), 0.92)
	if OS.has_environment("PROBE"):
		await _probe()
	print("SHOT ", shot, " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prims=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()


func _setup(shot: String, stage: Stage) -> void:
	var dungeon := stage as DungeonStage
	match shot:
		"draft":
			# 초고가 ATTACK을 쓰는 순간이나 TRIAL을 여는 순간. AT초 뒤에 찍는다.
			var seat := dungeon.layout.room_of_type(DungeonLayout.RoomType.BOSS)
			stage.player.global_position = seat.center() + Vector3(2.6, 0, 2.6)
			stage.player.reset_physics_interpolation()
			var keep := func(time: float) -> void:
				while time > 0.0:
					stage.player.health = stage.player.max_health
					stage.player._iframes = 1.0
					time -= get_process_delta_time()
					await get_tree().process_frame
			await keep.call(3.4)
			var lord: Boss
			for foe in get_tree().get_nodes_in_group(&"enemies"):
				if foe is Boss:
					lord = foe
			lord._cancel_attack()
			if OS.has_environment("TRIAL"):
				lord.trial = BossTrial.open(StringName(OS.get_environment("TRIAL")), lord)
			elif OS.has_environment("ATTACK"):
				lord._start_attack(load("res://resources/attacks/%s.tres" % OS.get_environment("ATTACK")))
			if OS.has_environment("CIRCLE"):
				# 한 바퀴 도는 중의 모습.
				var start := seat.center()
				var clock := [0.0]
				get_tree().physics_frame.connect(func() -> void:
					clock[0] += 1.0 / 60.0
					stage.player.global_position = start + Vector3(sin(0.8 + clock[0] * 0.85), 0, cos(0.8 + clock[0] * 0.85)) * 4.4)
			await keep.call(float(OS.get_environment("AT")) if OS.has_environment("AT") else 1.0)
		"level":
			Run.fortune.gain(Run.fortune.price())
			await _wait(1.0)
		"elite", "boss", "treasure", "rest", "combat", "event", "secret":
			var type: DungeonLayout.RoomType = {"elite": DungeonLayout.RoomType.ELITE, "boss": DungeonLayout.RoomType.BOSS, "treasure": DungeonLayout.RoomType.TREASURE, "rest": DungeonLayout.RoomType.REST, "combat": DungeonLayout.RoomType.COMBAT, "event": DungeonLayout.RoomType.EVENT, "secret": DungeonLayout.RoomType.SECRET}[shot]
			var room := dungeon.layout.room_of_type(type)
			stage.player.global_position = room.center() + Vector3(3.5, 0, 3.5)
			stage.player.reset_physics_interpolation()
			var time := float(OS.get_environment("AT")) if OS.has_environment("AT") else 2.0
			while time > 0.0:
				stage.player.health = stage.player.max_health * 0.8
				time -= get_process_delta_time()
				await get_tree().process_frame
		"trial":
			# 보스의 시련. TRIAL로 고르고 AT초 뒤를 찍는다. counter면 푸른 빛
			var lair := dungeon.layout.room_of_type(DungeonLayout.RoomType.BOSS)
			stage.player.global_position = lair.center() + Vector3(1.0, 0, 1.5)
			stage.player.reset_physics_interpolation()
			var boss: Boss = null
			for i in 600:
				await get_tree().physics_frame
				boss = get_tree().get_nodes_in_group(&"enemies").filter(func(e: Enemy) -> bool: return e is Boss).pop_front()
				if boss and boss.state != Enemy.State.SPAWN:
					break
			var wanted := OS.get_environment("TRIAL")
			var left := float(OS.get_environment("AT")) if OS.has_environment("AT") else 2.0
			if wanted == "counter":
				boss._start_attack(boss.data.attacks.filter(func(a: AttackData) -> bool: return a.counterable)[0])
			elif wanted == "exposed":
				boss.expose(5.0)
			else:
				boss.trial = BossTrial.open(StringName(wanted), boss)
			while left > 0.0:
				stage.player.health = stage.player.max_health
				left -= get_physics_process_delta_time()
				await get_tree().physics_frame
		"pit":
			# 구덩이가 있는 전투방 곁에 선다. FALL=1이면 적 하나가 떨어지는 순간.
			for id in dungeon.dungeon.chunks:
				dungeon.dungeon.reveal(id)
			var holes := dungeon.layout.pit_areas
			var area: Rect2i = holes[0]
			for one in holes:
				if one.get_area() > area.get_area():
					area = one
			var middle := (Vector2(area.position) + Vector2(area.size) * 0.5 - Vector2(0.5, 0.5)) * DungeonLayout.CELL
			var rim := Vector3(middle.x, 0, middle.y)
			var room_at := dungeon.layout.rooms[dungeon.layout.pits[area.position]].center()
			stage.player.global_position = rim + Vector3(area.size.x * 2.0 + 1.4, 0, 0.4) if room_at.x > rim.x else rim + Vector3(0.4, 0, area.size.y * 2.0 + 1.4)
			stage.player.reset_physics_interpolation()
			stage.camera_rig.snap()
			stage.ui.hud.clear_banner()
			if OS.has_environment("FALL"):
				var guide := CombatDirector.new()
				stage.add_child(guide)
				var victims := []
				for i in 3:
					var foe: Enemy = CombatRoom.ENEMY_SCENE.instantiate()
					foe.setup(Database.enemy(StringName(OS.get_environment("FALL"))), guide)
					foe.position = stage.player.global_position + Vector3(-0.5, 0, -2.2) + Vector3(0.0, 0, -1.4 * i)
					stage.add_child(foe)
					victims.append(foe)
				await _wait(1.2)
				for foe: Enemy in victims:
					foe._stagger(1.0)
					foe.shove(((rim - foe.global_position) * Vector3(1, 0, 1)).normalized() * 16.0)
			var spent := 0.0
			while spent < (float(OS.get_environment("AT")) if OS.has_environment("AT") else 1.5):
				stage.player.health = stage.player.max_health
				stage.player._iframes = 1.0
				spent += get_process_delta_time()
				await get_tree().process_frame
		"terrace", "climb":
			# 2층이 있는 전투방 / 통로의 계단. UP=1이면 위에 선다.
			var layout := dungeon.layout
			for id in dungeon.dungeon.chunks:
				dungeon.dungeon.reveal(id)
			for ramp in layout.ramps:
				if layout.raised.has(ramp) != (shot == "terrace"):
					continue
				var way := layout.ramps[ramp]
				var at := DungeonLayout.to_world(ramp + way) if OS.has_environment("UP") else DungeonLayout.to_world(ramp) - Vector3(way.x, 0, way.y) * (0.0 if shot == "climb" else 3.4)
				stage.player.global_position = at
				if OS.has_environment("FOES"):
					var side := Vector3(way.x, 0, way.y)
					var spots := [at + side.cross(Vector3.UP) * 2.4, at - side * 6.5, at - side * 6.0 + side.cross(Vector3.UP) * 3.0]
					var director := CombatDirector.new()
					stage.add_child(director)
					for i in 3:
						var foe: Enemy = CombatRoom.ENEMY_SCENE.instantiate()
						foe.setup(Database.enemy(StringName(OS.get_environment("FOES").split(",")[i % OS.get_environment("FOES").split(",").size()])), director)
						foe.position = spots[i]
						stage.add_child(foe)
				break
			stage.camera_rig.snap()
			stage.ui.hud.clear_banner()
			if OS.has_environment("WIDE"):
				stage.camera_rig.zoom = float(OS.get_environment("WIDE"))
			var time := float(OS.get_environment("AT")) if OS.has_environment("AT") else 1.5
			while time > 0.0:
				stage.player.health = stage.player.max_health * 0.8
				time -= get_process_delta_time()
				await get_tree().process_frame
		"cast":
			# CLASS의 스킬 SKILL(0~3)을 쓰고 AT초 뒤를 찍는다.
			Run.level = 10
			stage.camera_rig.zoom = 0.62
			if OS.has_environment("SQUIRE"):
				Run.boons = {&"kn_aegis": 1, &"kn_fortress": 1, &"kn_bastion": 1}
				Run.boons_changed.emit()
			if OS.has_environment("BOONS"):
				for id in OS.get_environment("BOONS").split(","):
					Run.boons[StringName(id)] = 2
				Run.boons_changed.emit()
				await _wait(float(OS.get_environment("SETTLE")) if OS.has_environment("SETTLE") else 2.2)
			stage.ui.hud.clear_banner()
			for left in 12:
				await get_tree().physics_frame
			var which := OS.get_environment("SKILL")
			stage.player.stamina = 100.0
			stage.player.kit.gain(100.0)
			if which.begins_with("c"):
				# c0~c3: 기본 공격
				stage.player._start_attack(stage.player.class_data.combo[int(which.substr(1))])
			elif which == "s":
				# 우클릭 공격. PRE가 있으면 그 전에 스킬을 먼저 쓴다.
				stage.player._try_secondary()
			else:
				stage.player._skill_index = int(which)
				stage.player._try_skill()
			await _wait(float(OS.get_environment("AT")))
		"mobs":
			await _parade(dungeon)
		"gimmick":
			await _gimmicks(dungeon)
		"eventmenu":
			dungeon._open_event()
			await _wait(0.6)
		"events":
			# EVENTS에 적은 사건들을 한 방에 늘어놓는다.
			var names := OS.get_environment("EVENTS").split(",")
			var room := dungeon.layout.room_of_type(DungeonLayout.RoomType.EVENT)
			dungeon.enter_chunk(room.id) if dungeon.has_method("enter_chunk") else null
			dungeon.dungeon.reveal(room.id)
			dungeon.altar.hide()
			dungeon.player.global_position = room.center() + Vector3(2.4, 0, 2.4)
			for i in names.size():
				var altar := EventAltar.create(Run.region(), Database.table("events")[StringName(names[i])])
				altar.position = room.center() + Vector3(1, 0, -1) * (i - (names.size() - 1) * 0.5) * 3.4 + Vector3(0.8, 0, 0.8)
				altar.used = true
				dungeon.add_child(altar)
			await _wait(1.6)
		"regions":
			(stage as HubStage)._open_regions()
			await _wait(0.6)
		"pause":
			stage.ui.show_modal(PauseMenu.new())
			await _wait(0.5)
		"settings":
			stage.ui.show_modal(SettingsMenu.new())
			await _wait(0.5)
		"result":
			Run.stats.time = 312.0
			Run.stats.kills = 32
			dungeon._complete()
			await _wait(2.6)
		"death":
			stage.player.receive_hit(_lethal(stage.player))
			await _wait(3.2)
		"inventory":
			var menu := InventoryMenu.new()
			menu.player = stage.player
			stage.ui.show_modal(menu)
			await _wait(0.4)
			menu.show_detail(Profile.bag[0], false)
			await _wait(0.3)
		"smith":
			stage.ui.show_modal(SmithMenu.new())
			await _wait(0.5)
		"codex":
			Profile.record_kill(&"skeleton_minion")
			Profile.record_kill(&"crypt_king")
			stage.ui.show_modal(CodexMenu.new())
			await _wait(0.5)
		_:
			await _wait(0.8)


func _lethal(target: Player) -> DamageInfo:
	var info := DamageInfo.new()
	info.amount = target.max_health * 20.0
	return info


## 이 지역의 모든 몬스터를 한 방에 세운다.
func _parade(dungeon: DungeonStage) -> void:
	var room := dungeon.layout.room_of_type(DungeonLayout.RoomType.BOSS)
	dungeon.combat_rooms.clear()
	dungeon.gimmicks.clear()
	dungeon.player.global_position = room.center() + Vector3(2.6, 0, 2.6)
	dungeon.player.hide()
	dungeon.ui.hud.hide()
	dungeon.player.reset_physics_interpolation()
	var list := Database.table("enemies").values().filter(func(e: EnemyData) -> bool: return e.region == Run.region_id)
	list.sort_custom(func(a: EnemyData, b: EnemyData) -> bool: return a.max_health < b.max_health)
	for i in list.size():
		var visual: CharacterVisual = list[i].body_script.new() if list[i].body_script else CharacterVisual.new()
		dungeon.add_child(visual)
		visual.position = room.center() + Vector3(-1.0, 0, 1.0) * ((i - 1.5) * 1.7 if i < list.size() - 2 else (i - list.size() + 1.5) * 4.2) + Vector3(1, 0, 1) * (3.6 if i < list.size() - 2 else 1.0)
		visual.rotation.y = PI * 0.25
		visual.setup(list[i].model, list[i].hidden_nodes, list[i].right_hand, list[i].left_hand, list[i].rim_color, list[i].model_scale)
		EnemyLook.apply(visual, list[i], {})
		visual.loop(list[i].idle_anim)
	await _wait(1.4)


## 이 지역의 환경 장치를 모두 한 방에 켠다.
func _gimmicks(dungeon: DungeonStage) -> void:
	var room := dungeon.layout.room_of_type(DungeonLayout.RoomType.COMBAT)
	var combat := dungeon.combat_rooms[room.id]
	for old: RoomGimmick in dungeon.gimmicks[room.id]:
		old.queue_free()
	for id: StringName in dungeon.region.gimmicks:
		RoomGimmick.create(id, dungeon.dungeon.chunks[room.id], combat, dungeon.layout, dungeon.player, 4)
	dungeon.player.global_position = room.center() + Vector3(2, 0, 2)
	dungeon.player.reset_physics_interpolation()
	var time := float(OS.get_environment("AT")) if OS.has_environment("AT") else 6.5
	while time > 0.0:
		dungeon.player.health = dungeon.player.max_health
		time -= get_process_delta_time()
		await get_tree().process_frame


func _draws() -> int:
	for i in 3:
		await get_tree().process_frame
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)


## 그리기 호출을 무엇이 쓰는지 하나씩 끄며 잰다.
func _probe() -> void:
	get_tree().paused = true
	var root := get_tree().current_scene
	var last := await _draws()
	print("  전체 ", last)
	var tally := {}
	for mesh: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		if mesh.is_visible_in_tree():
			var who := mesh.get_parent()
			var script: Script = null
			while who and script == null:
				script = who.get_script()
				who = who.get_parent()
			var key := "%s@%s%s" % [mesh.get_class(), script.resource_path.get_file() if script else "", "" if mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else " +그림자"]
			tally[key] = tally.get(key, 0) + 1
	var keys := tally.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return tally[a] > tally[b])
	for key: String in keys.slice(0, 16):
		print("    %4d %s" % [tally[key], key])
	for layer: CanvasLayer in root.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	print("  화면 글자·창 ", last - await _draws())
	last = await _draws()
	for kind: String in ["DirectionalLight3D", "OmniLight3D"]:
		for light: Light3D in root.find_children("*", kind, true, false):
			light.shadow_enabled = false
		print("  그림자 ", kind, " ", last - await _draws())
		last = await _draws()
	last = await _draws()
	for unit: Node3D in get_tree().get_nodes_in_group(&"enemies"):
		unit.visible = false
	print("  적 ", last - await _draws())
	last = await _draws()
	for mesh: GeometryInstance3D in root.find_children("*", "MultiMeshInstance3D", true, false):
		mesh.visible = false
	print("  멀티메시 ", last - await _draws())
	last = await _draws()
	for mesh: Node3D in root.find_children("*", "GPUParticles3D", true, false) + root.find_children("*", "CPUParticles3D", true, false):
		mesh.visible = false
	print("  입자 ", last - await _draws())
	print("  나머지 ", await _draws())
