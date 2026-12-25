extends "res://tests/run_tests.gd"
## 터치 조작 검증. 실제 화면 터치 이벤트를 넣고 게임이 반응하는지 본다.
## xvfb-run godot --rendering-method mobile --resolution 2340x1080 res://tests/touch_tests.tscn -- --touch
## SHOTS=폴더를 주면 휴대폰 화면을 저장한다.

const PHONE := Vector2(2340, 1080)

var _pad: TouchControls
var _shots := OS.get_environment("SHOTS")


func _ready() -> void:
	seed(5)
	if _shots:
		Settings.values.quality = 0
		Settings.apply()
	Profile.path = "user://test_touch.json"
	Profile.exists = false
	_detach.call_deferred()


func _detach() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	await _run_touch()
	print("TOUCH TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


func _touch(index: int, pos: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = get_viewport().get_screen_transform() * pos
	event.pressed = pressed
	Input.parse_input_event(event)


func _drag(index: int, pos: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = get_viewport().get_screen_transform() * pos
	Input.parse_input_event(event)


func _tap(pos: Vector2, hold := 3) -> void:
	_touch(0, pos, true)
	await _ticks(hold)
	_touch(0, pos, false)
	await _ticks(2)


func _ticks(count: int) -> void:
	for i in count:
		await get_tree().process_frame
		await get_tree().physics_frame


func _spot(id: StringName) -> Vector2:
	var spot := _pad.buttons()[id]
	return Vector2(spot.x, spot.y)


func _snap(tag: String) -> void:
	if _shots:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_shots, tag], 0.9)


## 화면에 보이는 버튼을 실제로 눌러서 고른다.
func _tap_button(text: String) -> bool:
	for button: Button in get_tree().root.find_children("*", "Button", true, false):
		if button.text.begins_with(text) and button.is_visible_in_tree() and not button.is_queued_for_deletion():
			var center := button.get_global_transform_with_canvas() * (button.size * 0.5)
			await _tap(center)
			return true
	return false


## 열린 창이 화면 안에 모두 들어오는지 본다.
func _fits(modal: Modal) -> bool:
	var area := modal.column.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, modal.column.size)
	return get_viewport().get_visible_rect().grow(1.0).encloses(area)


func _wait(type: Script) -> Node:
	for i in 900:
		var scene := get_tree().current_scene
		if scene and is_instance_of(scene, type) and scene.is_node_ready() and not Router.busy:
			await get_tree().create_timer(0.6).timeout
			return scene
		await get_tree().process_frame
	check("씬 전환 " + type.resource_path, false)
	return null


func _modal_shot(modal: Modal, tag: String) -> void:
	await get_tree().create_timer(0.5).timeout
	check("창이 화면 안에 들어옴: %s (배율 %.2f)" % [tag, modal._center.scale.x], _fits(modal))
	await _snap(tag)


func _run_touch() -> void:
	check("터치 모드", Controls.touch)
	# PART로 일부만 돌릴 수 있다 (화면 촬영은 느리다).
	var part := OS.get_environment("PART")
	if part in ["", "menu"]:
		Router.go(Router.MENU)
		await _test_main_menu(await _wait(MainMenu))
		await _test_prologue(await _wait(PrologueStage))
		if part == "":
			Router.go(Router.DUNGEON)
	else:
		Profile.reset(&"mage")
		Router.go(Router.DUNGEON)
	if part in ["", "layout", "combat", "windows"]:
		var stage: DungeonStage = await _wait(DungeonStage)
		_stage = stage
		_player = stage.player
		_pad = stage.ui.pad
		if part in ["", "layout"]:
			await _snap("start")
			await _test_buttons_layout()
			await _test_stick()
		if part in ["", "combat"]:
			await _test_combat(stage)
		if part in ["", "windows"]:
			await _test_menus(stage)
	if part in ["", "hub"]:
		if part == "hub":
			await _wait(DungeonStage)
		Run.finish(false)
		Router.go(Router.HUB)
		await _test_hub(await _wait(HubStage))


func _test_main_menu(menu: MainMenu) -> void:
	await _snap("menu")
	check("메뉴 터치: 설정", await _tap_button("설정"))
	var settings: SettingsMenu = menu.get_node("UI").get_child(-1)
	await _modal_shot(settings, "settings")
	check("설정 닫기 터치", await _tap_button("닫기") and not is_instance_valid(settings))
	check("메뉴 터치: 새 게임", await _tap_button("새 게임"))
	var classes: ClassMenu = menu.get_node("UI").get_child(-1)
	await _modal_shot(classes, "class_intro")
	var overflow: PackedStringArray = []
	for data in ClassMenu.ordered() if not _shots else []:
		await _tap_button(data.display_name)
		for page: String in ["소개", "이야기", "스킬", "빌드"]:
			await _tap_button(page)
			await _ticks(3)
			if classes._center.scale.x < 0.8 or not _fits(classes):
				overflow.append("%s %s" % [data.id, page])
	check("모든 직업의 설명 4쪽이 모두 화면에 들어옴", overflow.is_empty(), overflow)
	await _tap_button("빌드")
	await _modal_shot(classes, "class_build")
	await _tap_button("스킬")
	await _modal_shot(classes, "class_skill")
	await _tap_button(Database.player_class(&"mage").display_name)
	await _tap_button("이 직업으로 시작")
	check("터치로 고른 직업", Profile.class_id == &"mage")


## 첫 이야기: 손가락으로 대화를 넘기고, 메뉴에서 건너뛰어 마을로 간다.
func _test_prologue(stage: PrologueStage) -> void:
	await get_tree().create_timer(0.6).timeout
	await _snap("prologue")
	check("첫 이야기의 대화가 열린다", stage.ui.modal is TalkMenu)
	var turns := 0
	while stage.ui.is_open() and turns < 60:
		turns += 1
		await _tap(Vector2(700, 500))
		await _ticks(3)
	check("손가락으로 대화를 넘긴다", not stage.ui.is_open() and turns > 4, turns)
	await _ticks(20)
	await _tap(_spot_of(stage.ui.pad, &"pause"))
	await get_tree().create_timer(0.5).timeout
	check("메뉴에서 이야기를 건너뛴다", await _tap_button("건너뛰고"))
	var hub: HubStage = await _wait(HubStage)
	await get_tree().create_timer(0.6).timeout
	check("건너뛰면 마을에서 시작한다", hub != null and Profile.has_seen("prologue"))
	while hub.ui.is_open():
		await _tap(Vector2(700, 500))
		await _ticks(3)


func _spot_of(pad: TouchControls, id: StringName) -> Vector2:
	var spot: Vector3 = pad.buttons()[id]
	return Vector2(spot.x, spot.y)


func _test_buttons_layout() -> void:
	var view := get_viewport().get_visible_rect()
	for size_factor: float in [0.8, 1.0, 1.3]:
		Settings.values.touch_size = size_factor
		var spots := _pad.buttons()
		var apart := true
		var inside := true
		for a in spots:
			var one := spots[a]
			inside = inside and view.encloses(Rect2(Vector2(one.x, one.y), Vector2.ZERO).grow(one.z))
			for b in spots:
				if a != b:
					apart = apart and Vector2(one.x, one.y).distance_to(Vector2(spots[b].x, spots[b].y)) > one.z + spots[b].z
		check("버튼이 겹치지 않음 (크기 %.1f)" % size_factor, apart)
		check("버튼이 화면 안 (크기 %.1f)" % size_factor, inside)
	Settings.values.touch_size = 1.0
	check("스킬 버튼 4개", _pad.buttons().has(&"skill_4"))


func _test_stick() -> void:
	var start := _player.global_position
	var origin := Vector2(220, 520)
	_touch(3, origin, true)
	_drag(3, origin + Vector2(0, -80))
	await _ticks(20)
	var moved := _player.global_position - start
	var up := Vector3.FORWARD.rotated(Vector3.UP, get_viewport().get_camera_3d().global_rotation.y)
	check("스틱 위로 = 화면 위로 이동 %.1fm" % moved.length(), moved.length() > 0.8 and moved.normalized().dot(up) > 0.95)
	# 이동하면서 다른 손가락으로 회피
	var before := _player.stamina
	_touch(4, _spot(TouchControls.DODGE), true)
	await _ticks(2)
	check("이동 중 회피 (두 손가락)", _player.state == Player.State.DODGE and _player.stamina < before)
	_touch(4, _spot(TouchControls.DODGE), false)
	_touch(3, origin, false)
	await _ticks(60)
	check("손을 떼면 멈춤", _pad.move == Vector2.ZERO and Vector2(_player.velocity.x, _player.velocity.z).length() < 0.2)


func _spawn_still(offset: Vector3) -> Enemy:
	var enemy := _spawn(&"skeleton_minion", offset)
	for i in 200:
		if enemy.is_targetable():
			break
		await _ticks(1)
	enemy.set_physics_process(false)
	return enemy


func _test_combat(stage: DungeonStage) -> void:
	Run.level = 9
	_player.refresh_stats()
	_player.global_position = stage.layout.room_of_type(DungeonLayout.RoomType.START).center()
	await _ticks(3)
	var right := Vector3.RIGHT.rotated(Vector3.UP, get_viewport().get_camera_3d().global_rotation.y)
	var foe := await _spawn_still(right * 4.0)
	foe.max_health = 9999.0
	foe.health = 9999.0
	await _ticks(3)
	check("자동 조준이 가까운 적을 잡음", _player.input.target == foe)
	_touch(1, _spot(TouchControls.ATTACK), true)
	await _ticks(50)
	await _snap("combat")
	_touch(1, _spot(TouchControls.ATTACK), false)
	await _ticks(40)
	check("공격 버튼 누르고 있기: 자동 조준 명중", foe.health < 9999.0)
	# 공격 버튼을 적의 반대쪽으로 끌면 그쪽을 본다.
	_touch(1, _spot(TouchControls.ATTACK), true)
	_drag(1, _spot(TouchControls.ATTACK) + Vector2(-110, 0))
	await _ticks(6)
	var toward := (_player.input.aim_point - _player.global_position).normalized()
	check("끌어서 직접 조준", toward.dot(-right) > 0.95 and _player.input.target == null)
	await _snap("aim")
	_touch(1, _spot(TouchControls.ATTACK), false)
	await _ticks(50)
	check("손을 떼면 자동 조준으로 돌아옴", _player.input.target == foe)
	for i in 4:
		_player.cooldowns[i] = 0.0
		_player.kit.value = _player.kit.maximum
		_player.stamina = _player.max_stamina
		var id := StringName("skill_%d" % (i + 1))
		_touch(2, _spot(id), true)
		await _ticks(3)
		check("스킬 %d: 누르는 동안은 나가지 않음" % (i + 1), _player.cooldowns[i] <= 0.0)
		_touch(2, _spot(id), false)
		await _ticks(4)
		check("스킬 %d: 떼면 발동" % (i + 1), _player.cooldowns[i] > 0.0 or _player.is_busy())
		await _ticks(80)
	# 지점 폭격을 끌어서 조준
	_player.cooldowns[3] = 0.0
	_player.kit.value = _player.kit.maximum
	_player.stamina = _player.max_stamina
	_touch(2, _spot(&"skill_4"), true)
	_drag(2, _spot(&"skill_4") + Vector2(-70, 0))
	await _ticks(3)
	await _snap("skill_aim")
	_touch(2, _spot(&"skill_4") + Vector2(-70, 0), false)
	await _ticks(12)
	toward = (_player.input.aim_point - _player.global_position).normalized()
	check("스킬을 끌어서 쏜 방향 유지", toward.dot(-right) > 0.95 and _player.cooldowns[3] > 0.0)
	await _ticks(80)
	_player.kit.value = _player.kit.maximum
	var power := _player.kit.value
	await _tap(_spot(TouchControls.SECOND), 4)
	await _ticks(20)
	check("보조 버튼: 비전 파동", _player.kit.value < power)
	foe.queue_free()
	await _ticks(40)


func _test_menus(stage: DungeonStage) -> void:
	await _tap(_spot(&"inventory"))
	check("가방 버튼", stage.ui.is_open() and stage.ui.modal is InventoryMenu)
	await _modal_shot(stage.ui.modal, "inventory")
	Controls._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _ticks(4)
	check("뒤로 가기로 창 닫기", not stage.ui.is_open())
	await _tap(_spot(&"pause"))
	check("일시정지 버튼", stage.ui.is_open() and stage.ui.modal is PauseMenu)
	await _modal_shot(stage.ui.modal, "pause")
	await _tap_button("계속하기")
	check("계속하기 터치", not stage.ui.is_open())
	stage.ui._notification(NOTIFICATION_APPLICATION_PAUSED)
	await _ticks(2)
	check("앱을 내리면 일시정지", stage.ui.is_open() and get_tree().paused)
	stage.ui.modal.close()
	await _ticks(2)
	# 공격 버튼을 누른 채 뽑기 창이 뜬 경우
	_touch(1, _spot(TouchControls.ATTACK), true)
	await _ticks(2)
	Run.fortune.gain(500)
	Run.fortune.waiting = true
	await _tap(_spot(&"draw"))
	var draw := stage.ui.modal as DrawMenu
	check("왼쪽 위 메달을 누르면 뽑기 창", draw != null)
	check("창이 뜨면 누르던 버튼 해제", not _pad.is_held(TouchControls.ATTACK))
	_touch(1, _spot(TouchControls.ATTACK), false)
	await _tap(_middle(draw.primary_button))
	check("막 열린 창은 잘못 눌리지 않음", is_instance_valid(draw) and draw.cards.is_empty())
	await _modal_shot(draw, "draw")
	await _tap(_middle(draw.primary_button))
	check("뽑기 단추 터치", draw.cards.size() == 3)
	await _tap(_middle(draw.cards[0]))
	check("뜸 들일 때 만지면 바로 뒤집힌다", not draw._dealing and draw.cards.size() == 3)
	Run.fortune.board.assign([&"kn_judge", &"burn", &"vigor"].map(func(id: StringName) -> BoonData: return Database.boon(id) if Database.table("boons").has(id) else Database.table("boons").values()[0]))
	draw._lay_cards(true)
	draw.refresh()
	await _ticks(3)
	await _tap(_middle(draw.cards[1]))
	check("카드를 만지면 고른다", draw.picked == 1)
	await _modal_shot(draw, "draw_pick")
	await _tap(_middle(draw.primary_button))
	check("가진다 단추 터치", draw.cards.is_empty() and Run.boons.size() > 0)
	draw.open_forge()
	await _ticks(3)
	await _modal_shot(draw, "forge")
	draw.close_forge()
	draw.close()
	await _ticks(4)
	# 이동 엄지를 댄 채 창을 열고 닫아도 스틱이 이어진다.
	_touch(5, Vector2(220, 520), true)
	await _ticks(2)
	_drag(5, Vector2(220, 450))
	await _ticks(2)
	stage.ui.show_modal(PauseMenu.new())
	await _ticks(3)
	check("창이 떠 있는 동안에는 이동하지 않음", _pad.move == Vector2.ZERO)
	stage.ui.modal.close()
	await _ticks(3)
	check("창을 닫으면 밀고 있던 방향으로 이어짐", _pad.move.y < -0.8)
	_touch(5, Vector2(220, 450), false)
	await _ticks(2)
	stage.ui.open_result(Run.finish(true))
	await _modal_shot(stage.ui.modal, "result")


func _test_hub(hub: HubStage) -> void:
	_player = hub.player
	_pad = hub.ui.pad
	check("거점에서는 스킬 버튼 숨김", not _pad.buttons().has(&"skill_1"))
	# 길드의 다섯 시설, 던전 문 하나, 길목석 하나, 사람 하나를 실제로 눌러 본다.
	var picked: Array = hub.stations.slice(0, 5)
	for title: String in [Database.region(&"crypt").display_name, "길목석"]:
		picked.append(hub.stations.filter(func(s: Dictionary) -> bool: return s.title.contains(title))[0])
	picked.append(hub.stations.filter(func(s: Dictionary) -> bool: return s.kind == &"npc")[0])
	for station: Dictionary in picked:
		# 사람이 곁에 서 있을 수 있으니 이름이 뜰 때까지 둘레를 돈다.
		for turn in 8:
			_player.global_position = station.pos + Vector3(0, 0, minf(station.reach - 0.4, 1.9)).rotated(Vector3.UP, TAU * turn / 8.0)
			_player.velocity = Vector3.ZERO
			await _ticks(20)
			if hub.ui.hud.prompt == station.title:
				break
		check("안내 버튼: " + station.title, hub.ui.hud.prompt == station.title)
		await _snap("hub_" + station.title)
		await _tap(hub.ui.hud.prompt_rect().get_center() + hub.ui.hud.position)
		check("안내 버튼 터치: " + station.title, hub.ui.is_open())
		if hub.ui.is_open():
			await _modal_shot(hub.ui.modal, "open_" + station.title)
			hub.ui.modal.close()
			await _ticks(3)
	var rng := RandomNumberGenerator.new()
	Profile.bag.append(ItemFactory.roll(rng))
	var worn := Profile.equipped.size()
	await _tap(_spot(&"inventory"))
	await get_tree().create_timer(0.5).timeout
	var menu: InventoryMenu = hub.ui.modal
	var first: Button = menu.body.get_node("Row").get_child(0).find_children("*", "ItemButton", true, false).filter(func(b: Button) -> bool: return b.get_child_count() > 0)[0]
	await _tap(first.get_global_transform_with_canvas() * (first.size * 0.5))
	check("장비를 눌러도 바로 해제되지 않음", Profile.equipped.size() == worn)
	await _snap("inventory_detail")
	await _tap_button("해제")
	check("해제 버튼", Profile.equipped.size() == worn - 1)
	var bag: Button = menu.body.get_node("Row").get_child(1).find_children("*", "ItemButton", true, false)[Profile.bag.size() - 1]
	await _tap(bag.get_global_transform_with_canvas() * (bag.size * 0.5))
	await _tap_button("장착")
	check("장착 버튼", Profile.equipped.size() == worn)
	await _snap("inventory_hub")


func _middle(node: Control) -> Vector2:
	return node.get_global_transform_with_canvas() * (node.size * 0.5)
