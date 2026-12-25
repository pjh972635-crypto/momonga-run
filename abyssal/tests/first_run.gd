extends Node
## 처음 켠 사람의 길을 실제 입력으로 따라간다: 새 게임 → 직업 → 직업마다의 첫 이야기 → 첫걸음 안내 → 첫 전투.
## 환경 변수: CLASS, OUT(사진 폴더). "-- --touch"로 휴대폰 조작을 본다.

var _passed := 0
var _failed := 0
var _shots := 0


func check(label: String, ok: bool, detail: Variant = "") -> void:
	if ok:
		_passed += 1
		print("  ok    ", label)
	else:
		_failed += 1
		print("  FAIL  ", label, "  ", detail)


func _ready() -> void:
	Profile.path = "user://test_first_%s_%s.json" % [OS.get_environment("CLASS"), Controls.touch]
	for leftover in [Profile.path, Profile.path + ".bak"]:
		if FileAccess.file_exists(leftover):
			DirAccess.remove_absolute(leftover)
	Profile.load_from_disk()
	DungeonStage.forced_seed = 5
	(func() -> void:
		get_tree().current_scene = null
		reparent(get_tree().root)
		_run()).call_deferred()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _snap() -> void:
	if OS.has_environment("OUT"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/f_%s%d.jpg" % [OS.get_environment("OUT"), "t" if Controls.touch else "p", _shots], 0.9)
		_shots += 1


func _mouse(button: MouseButton, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	event.position = get_viewport().get_visible_rect().size * Vector2(0.6, 0.4)
	Input.parse_input_event(event)


func _key(action: StringName, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = Controls.key_of(action) as Key
	event.pressed = pressed
	Input.parse_input_event(event)


func _touch(index: int, pos: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = get_viewport().get_screen_transform() * pos
	event.pressed = pressed
	Input.parse_input_event(event)


## 안내가 시키는 대로만 누른다.
func _obey(stage: DungeonStage, id: StringName) -> void:
	var hold := 0.9 if id in [&"move", &"attack", &"secondary"] else 0.15
	if Controls.touch:
		if id == &"move":
			_touch(0, Vector2(220, 520), true)
			var drag := InputEventScreenDrag.new()
			drag.position = get_viewport().get_screen_transform() * Vector2(300, 520)
			Input.parse_input_event(drag)
			await _wait(hold)
			_touch(0, Vector2(300, 520), false)
			return
		var spot: Vector3 = stage.ui.pad.buttons()[id]
		_touch(1, Vector2(spot.x, spot.y), true)
		await _wait(hold)
		_touch(1, Vector2(spot.x, spot.y), false)
		return
	match id:
		&"attack", &"secondary":
			var button := MOUSE_BUTTON_LEFT if id == &"attack" else MOUSE_BUTTON_RIGHT
			_mouse(button, true)
			await _wait(hold)
			_mouse(button, false)
		_:
			var action: StringName = &"move_right" if id == &"move" else id
			_key(action, true)
			await _wait(hold)
			_key(action, false)


func _run() -> void:
	check("처음에는 저장본이 없다", not Profile.exists and not Profile.coached)
	get_tree().change_scene_to_file(Router.MENU)
	await get_tree().scene_changed
	await _wait(0.3)
	var menu := get_tree().current_scene as MainMenu
	menu._start(StringName(OS.get_environment("CLASS")))
	await get_tree().scene_changed
	while Router.busy:
		await get_tree().process_frame
	var stage := get_tree().current_scene as PrologueStage
	check("새 게임은 직업의 이야기에서 시작한다", stage != null and stage.region.display_name == PrologueStage.SETS[Profile.class_id].name)
	while not stage.ui.is_open():
		await get_tree().process_frame
	await _wait(0.5)
	await _snap()
	# 대화도 실제 입력으로 넘긴다.
	var turns := 0
	while stage.ui.is_open() and turns < 60:
		turns += 1
		if Controls.touch:
			_touch(0, Vector2(600, 600), true)
			await _wait(0.05)
			_touch(0, Vector2(600, 600), false)
		else:
			_mouse(MOUSE_BUTTON_LEFT, true)
			_mouse(MOUSE_BUTTON_LEFT, false)
		await _wait(0.1)
	check("누르기만 해도 대화가 넘어간다", not stage.ui.is_open() and turns > 4, turns)
	var coach := stage.ui.hud.coach
	check("새 모험가에게 안내가 붙는다", is_instance_valid(coach))
	var seen: Array[StringName] = []
	var limit := 40
	while limit > 0:
		limit -= 1
		await _wait(0.4)
		var id := coach.wanted()
		if id == &"":
			continue
		if id == &"leave":
			break
		if id not in seen:
			seen.append(id)
			await _snap()
		await _obey(stage, id)
	var wanted: Array[StringName] = [&"move", &"attack", &"dodge", &"skill_1"]
	if stage.player.class_data.guards:
		wanted.append(&"secondary")
	check("시키는 대로 누르면 끝까지 간다", seen == wanted and coach.wanted() == &"leave", [seen, coach.wanted()])
	check("안내가 싸움을 시작시키지 않는다", not stage.in_combat)
	await _snap()
	# 첫 전투 방으로 들어선다.
	var room: DungeonLayout.Room = stage.layout.rooms.filter(func(r: DungeonLayout.Room) -> bool: return r.locks())[0]
	stage.player.global_position = room.center()
	for i in 240:
		await get_tree().physics_frame
		if stage.in_combat:
			break
	await _wait(0.6)
	check("싸움이 시작되면 예고를 읽는 법을 알린다", stage.in_combat and coach.current_title().contains("붉은 바닥"), coach.current_title())
	await _snap()
	# 방이 끝나고 장비를 얻으면 갈아입는 법까지 알리고 물러난다.
	stage.player.heal(999)
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.collapse()
	Events.room_cleared.emit(room)
	stage.in_combat = false
	while stage.ui.hud.banner_left() > 0.0:
		await get_tree().process_frame
	var item := ItemFactory.create(Database.player_class(Profile.class_id).start_items[0], 1, RandomNumberGenerator.new())
	Run.add_item(item)
	await _wait(0.5)
	check("첫 장비에서 모험가 창을 알린다", is_instance_valid(coach) and coach.current_title().contains("새 장비"), "")
	await _snap()
	Run.fortune.waiting = true
	if stage.ui.is_open():
		stage.ui.modal.close()
	while stage.ui.hud.banner_left() > 0.0:
		await get_tree().process_frame
	coach._tip_left = 0.05
	await _wait(0.4)
	check("한 번 마친 안내는 저장된다", Profile.coached and not is_instance_valid(coach))
	Profile.load_from_disk()
	check("다시 켜도 안내를 되풀이하지 않는다", Profile.coached)
	print("TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)
