extends "res://tests/run_tests.gd"
## 세로 광고 영상용 촬영. 봇이 실제 전투를 하고, 원하는 구간만 화면을 그린다.
## CLASS, REGION, SCENE=boss|combat|elite, START(전투 시작 뒤 초), LEN(초), SEED, LEVEL, OUTFIT
## godot --write-movie out.avi --fixed-fps 30 --resolution 1080x1920 res://tests/reel.tscn
## CUT a b 줄이 원하는 구간의 프레임 번호다.

func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.has_environment(key) else fallback


func _ready() -> void:
	seed(int(_env("SEED", "7")))
	Profile.path = "user://reel_%s_%s_%s.json" % [_env("CLASS", "knight"), _env("REGION", "crypt"), _env("SCENE", "boss")]
	Profile.reset(StringName(_env("CLASS", "knight")))
	Run.region_id = StringName(_env("REGION", "crypt"))
	# 컷마다 끊기지 않도록 음악은 편집할 때 얹는다.
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Music"), true)
	RenderingServer.render_loop_enabled = false
	# 장면을 고를 때는 3D를 흐리게 그려 빨리 찍는다.
	get_viewport().scaling_3d_scale = float(_env("DRAFT", "1.0"))
	_detach.call_deferred()


func _detach() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	get_window().content_scale_size = Vector2i(1080, 1920)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 60:
		Profile.add_item(ItemFactory.roll(rng, 1.5, 0))
	for item in Profile.bag.duplicate():
		var worn: Dictionary = Profile.equipped.get(Profile.slot_for(item), {})
		if Profile.can_equip(item) and (worn.is_empty() or ItemFactory.power(item) > ItemFactory.power(worn)):
			Profile.equip(item)
	if OS.has_environment("LOOK"):
		for id in _env("LOOK", "").split(","):
			var data: CosmeticData = Database.table("cosmetics")[StringName(id)]
			Profile.looks_of(StringName(_env("CLASS", "knight")))[data.slot] = id
	await _open_stage()
	Run.level = int(_env("LEVEL", "8"))
	_player.refresh_stats()
	_player.health = _player.max_health
	var hud := _stage.ui.hud
	hud.self_modulate.a = 0.0
	for child in hud.get_children():
		if child is CanvasItem:
			child.modulate.a = 0.0
	var overlay: Control = preload("res://tests/reel_overlay.gd").new()
	overlay.hud = hud
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.get_parent().add_child(overlay)
	var rig: CameraRig = _stage.find_children("*", "CameraRig", true, false)[0]
	rig.zoom = float(_env("ZOOM", "1.2"))
	var bot := BotInput.new()
	bot.skill = 2
	bot.stage = _stage
	_player.add_child(bot)
	_player.input = bot
	_stage.in_combat = false
	var type: DungeonLayout.RoomType = {"boss": DungeonLayout.RoomType.BOSS, "elite": DungeonLayout.RoomType.ELITE, "combat": DungeonLayout.RoomType.COMBAT, "arena": DungeonLayout.RoomType.BOSS}[_env("SCENE", "boss")]
	var room := _stage.layout.room_of_type(type)
	var arena := _env("SCENE", "boss") == "arena"
	if arena:
		_stage.combat_rooms[room.id].state = CombatRoom.State.CLEARED
	else:
		_stage.combat_rooms[room.id].awaken()
	_stage.dungeon.reveal(room.id)
	_player.global_position = room.center() + Vector3(3, 0, 3)
	_player.reset_physics_interpolation()
	var start := int(float(_env("START", "3")) * 30.0)
	var length := int(float(_env("LEN", "4")) * 30.0)
	var first := 0
	# 타격이 몰린 순간을 골라 편집할 수 있게 적는다.
	var clock := [0]
	Events.hit_landed.connect(func(_i: DamageInfo, target: Combatant, _r: int, dealt: float) -> void:
		if target is Enemy:
			print("HIT %.2f %.0f %d" % [clock[0] / 30.0, dealt, int(target.health <= 0.0)]))
	var kinds: Array[StringName] = []
	for data: EnemyData in Database.table("enemies").values():
		if data.region == Run.region_id and data.rank == EnemyData.Rank.NORMAL:
			kinds.append(data.id)
	if arena:
		_stage.in_combat = true
		_player.kit.value = _player.kit.maximum
	for i in start + length + 10:
		clock[0] = i
		# 마무리 장면: 보스가 나타나면 체력을 HP 비율로 낮춘다.
		if OS.has_environment("HP") and is_instance_valid(_foe(hud)) and not _foe(hud).has_meta(&"cut") and _foe(hud).is_targetable():
			_foe(hud).set_meta(&"cut", true)
			_foe(hud).phase = _foe(hud).data.phase_thresholds.size() + 1
			_foe(hud).health = _foe(hud).max_health * float(_env("HP", "1"))
		if i == start:
			RenderingServer.render_loop_enabled = true
			first = Engine.get_frames_drawn()
		# 트인 보스 방에서 그 지역의 몬스터 무리와 싸운다.
		if arena and i % 45 == 0:
			for k in maxi(0, int(_env("COUNT", "6")) - get_tree().get_nodes_in_group(&"enemies").filter(func(e: Enemy) -> bool: return not e.is_dead).size()):
				_spawn(kinds[(i / 45 + k) % kinds.size()], Vector3(-1, 0, -1).normalized().rotated(Vector3.UP, (k - 2.5) * 0.45) * (5.0 if k < 6 else 3.6))
		# 세로 화면은 좁다. 플레이어와 가장 가까운 적의 가운데를 비춘다.
		var near: Enemy = null
		for foe: Enemy in get_tree().get_nodes_in_group(&"enemies"):
			if not foe.is_dead and (near == null or foe.global_position.distance_to(_player.global_position) < near.global_position.distance_to(_player.global_position)):
				near = foe
		if near and not (_foe(hud) and near != _foe(hud)):
			rig.look_at_event(near, 0.3)
			# 둘을 잇는 선이 화면에서 세로가 되게 천천히 돌리고, 멀어지면 물러난다.
			var line := (_player.global_position - near.global_position) * Vector3(1, 0, 1)
			if line.length() > 2.5:
				var turn := wrapf(atan2(line.x, line.z) - deg_to_rad(45.0), -PI * 0.5, PI * 0.5)
				rig.rotation.y = lerp_angle(rig.rotation.y, deg_to_rad(45.0) + clampf(turn, -0.7, 0.7), 0.05)
			rig.zoom = lerpf(rig.zoom, float(_env("ZOOM", "1.2")) + clampf((line.length() - 5.0) * 0.06, 0.0, 0.5), 0.06)
		if _stage.ui.is_open() and _stage.ui.modal is DrawMenu:
			FateBot.step(_stage.ui.modal)
		if i % 15 == 0 and i >= start:
			print("T %.1f hp %.2f foes %d boss %s" % [float(i - start) / 30.0, _player.health / _player.max_health, get_tree().get_nodes_in_group(&"enemies").size(), _foe(hud).health / _foe(hud).max_health if is_instance_valid(_foe(hud)) else -1.0])
		await get_tree().process_frame
	print("CUT ", start, " ", length, " frames ", Engine.get_process_frames())
	get_tree().quit()


func _foe(hud: Hud) -> Boss:
	return hud._bosses[0].boss if hud._bosses else null
