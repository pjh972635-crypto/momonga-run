extends "res://tests/camp_case.gd"
## 심연의 맹약과 다시 찾은 지역의 이야기.


func _dungeon(region: StringName, room_type: int) -> DungeonStage:
	Run.region_id = region
	DungeonStage.forced_seed = 7
	get_tree().change_scene_to_file(Router.DUNGEON)
	await get_tree().scene_changed
	var stage := get_tree().current_scene as DungeonStage
	await _wait(0.4)
	if room_type >= 0:
		var room := stage.layout.room_of_type(room_type)
		stage.player.global_position = room.center() + Vector3(0, 0, 3)
		stage.player.reset_physics_interpolation()
		await _wait(3.0)
	return stage


func _run() -> void:
	Profile.coached = true
	Profile.runs = 3
	check("무게의 합은 스물둘", Vow.heaviest() == 22, Vow.heaviest())
	Profile.vows.assign(Vow.TABLE.keys())
	var stage := await _dungeon(&"crypt", -1)
	check("돌파하지 않은 곳에는 맹약이 내리지 않는다", Run.vows.is_empty() and is_equal_approx(stage.player.mending, 1.0) and Run.fortune.dice == Fortune.DICE)
	var full := stage.player.max_health
	var waves: int = stage.combat_rooms.values().filter(func(c: CombatRoom) -> bool: return c.encounter.kind == "combat")[0]._waves.size()
	Run.active = false

	Profile.region_clears["crypt"] = 1
	Profile.story.get_or_add("knight", {})["crypt.won"] = 1
	Profile.save()
	Profile.vows.clear()
	Profile.load_from_disk()
	check("고른 맹약은 저장된다", Profile.vows.size() == Vow.TABLE.size())
	stage = await _dungeon(&"crypt", -1)
	check("돌파한 곳에는 맹약이 내린다", Run.vows.size() == Vow.TABLE.size() - 1 and Vow.weight() == 19)
	check("가장 깊은 곳에서는 깊은 부름이 걸리지 않는다", not Run.vows.has(&"call"))
	check("금 간 등불: 최대 체력이 줄고 가득 찬 채 시작한다", absf(stage.player.max_health - full * 0.7) < 1.5 and is_equal_approx(stage.player.health, stage.player.max_health), stage.player.max_health / full)
	check("좁은 길: 다시 뽑을 수 없다", Run.fortune.dice == 0)
	stage.player.health = 1.0
	stage.player.heal(20.0)
	check("마른 샘: 회복이 절반", absf(stage.player.health - 11.0) < 0.1, stage.player.health)
	var rooms: Array = stage.combat_rooms.values().filter(func(c: CombatRoom) -> bool: return c.encounter.kind == "combat")
	check("그치지 않는 물결: 한 무리가 더 온다", rooms[0]._waves.size() == waves + 1, rooms[0]._waves.size())
	for room: CombatRoom in rooms:
		room.awaken()
	await _wait(0.3)
	check("이름난 적: 전투방마다 특수 정예가 하나", rooms.all(func(c: CombatRoom) -> bool: return c.members().filter(func(e: Enemy) -> bool: return e.affix != &"").size() == 1))
	var one: Enemy = rooms[0].members()[0]
	check("급한 발: 빠르고 덜 쉰다", is_equal_approx(one.stride, 1.2) and one.pause_scale < 0.8)
	var plain: Enemy = CombatRoom.ENEMY_SCENE.instantiate()
	plain.setup(one.data, null)
	plain.scale_to(rooms[0].room.depth, Run.region())
	check("단단한 밤과 날 선 어둠", is_equal_approx(one._health_scale, plain._health_scale * 1.25) and is_equal_approx(one._attack_scale, plain._attack_scale * 1.3), [one._health_scale, plain._health_scale])
	plain.free()
	await _wait(3.5)
	check("처음 맹약을 건 날의 이야기", Profile.has_seen("vow.take") and not Profile.has_seen("crypt.again") and stage.ui.hud.subtitles.is_talking())
	Run.fortune.gift(1)
	stage.ui.open_draw()
	var table: DrawMenu = stage.ui.modal
	await _wait(0.3)
	table.draw()
	table.hurry()
	table.pick(0)
	check("좁은 길: 두 장만 나오고 다시 굴릴 수 없다", table.cards.size() == 2 and not Run.fortune.can_redraw(0) and not Run.fortune.is_jackpot())
	table.take()
	table.close()
	await _wait(0.3)
	var gold := Run.gold
	Run.add_gold(100)
	check("금화가 무게만큼 는다", Run.gold - gold == roundi(100 * Run.region().gold_mult * (1.0 + 19 * Vow.GOLD)), Run.gold - gold)
	Run.active = false

	stage = await _dungeon(&"crypt", DungeonLayout.RoomType.BOSS)
	var boss: Boss
	for i in 400:
		boss = get_tree().get_first_node_in_group(&"enemies") as Boss
		for foe in get_tree().get_nodes_in_group(&"enemies"):
			if foe is Boss:
				boss = foe
		if boss:
			break
		await get_tree().process_frame
	check("왕의 격노: 다른 왕의 기술 셋을 빌린다", boss != null and boss.data.attacks.filter(func(a: AttackData) -> bool: return String(a.id).ends_with("_borrowed")).size() == 3)
	await _pinned(stage, boss)
	# 가만히 선 기사가 무게 19의 왕 앞에서 먼저 쓰러지면 돌파를 잴 수 없다.
	stage.player._iframes = 60.0
	await _wait(3.0)
	check("다시 찾은 날의 이야기", Profile.has_seen("crypt.again"))
	var shards := Profile.shards
	stage.player.health = stage.player.max_health
	var info := DamageInfo.new()
	info.source = stage.player
	info.amount = 1e7
	info.breaks_armor = true
	for i in 30:
		if not is_instance_valid(boss) or boss.is_dead:
			break
		boss.receive_hit(info)
		await _wait(0.5)
	await _wait(1.0)
	check("왕이 쓰러지고, 짐을 내리는 이야기", boss == null or not is_instance_valid(boss) or boss.is_dead)
	check("맹약을 지킨 이야기가 남는다", Profile.has_seen("vow.kept"))
	var before := Profile.shards
	var result := Run.finish(true)
	check("돌파하면 조각을 얻고 무게가 새겨진다", Profile.shards - before == 76 and Profile.vow_best.get("crypt", 0) == 19 and result.vow_shards == 76, Profile.shards - shards)
	check("업적과 기운이 열린다", Database.table("achievements")[&"vow_best_12"].is_done() and Database.table("cosmetics")[&"aura_vow"].is_unlocked())
	stage.ui.open_result(result)
	await _wait(0.3)
	check("정산 화면에 무게가 적힌다", stage.ui.modal.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.begins_with("맹약의 무게 19")))

	var hub := await _camp()
	var menu := RegionMenu.new()
	hub.ui.show_modal(menu)
	await _wait(0.3)
	menu.pick(Database.region(&"crypt"))
	menu._vow_button.pressed.emit()
	await _wait(0.1)
	menu._toggle(&"wrath")
	check("지도에서 맹약을 풀 수 있다", not Profile.vows.has(&"wrath") and menu._vow_button.text.contains("16"), menu._vow_button.text)
	Profile.region_clears["ink"] = 1
	menu.pick(Database.region(&"frost"))
	check("돌파하지 않은 곳에는 단추가 없다", not menu._vow_button.visible)
	menu.close()
	for region in RegionData.ordered():
		Profile.region_clears[String(region.id)] = 1
	Profile.vows.assign([&"call"])
	stage = await _dungeon(&"crypt", -1)
	var room: CombatRoom = stage.combat_rooms.values().filter(func(c: CombatRoom) -> bool: return c.encounter.kind == "combat")[0]
	room.awaken()
	await _wait(0.2)
	var deep: Enemy = room.members()[0]
	check("깊은 부름: 지하묘지의 적이 깊은 곳의 힘을 갖는다", Vow.weight() == 3 and deep._health_scale > 9.0 and deep._attack_scale > 4.0, [deep._health_scale, deep._attack_scale])
	check("깊은 부름: 금화도 깊은 곳을 따른다", Vow.reward_region().id == &"ink")
	Run.active = false


## 왕이 구석 기둥 뒤에 끼어도 싸움이 이어진다. 실제로 났던 자리다.
func _pinned(stage: DungeonStage, boss: Boss) -> void:
	while boss.state == Enemy.State.SPAWN:
		await get_tree().process_frame
	var room := stage.layout.room_of_type(DungeonLayout.RoomType.BOSS)
	var lair := stage.combat_rooms[room.id]
	var speed := boss.data.move_speed
	var corner := Vector3.INF
	for cell in stage.layout.cells_of(room):
		var post := DungeonLayout.to_world(cell)
		var out := (post - room.center()).normalized()
		if stage.layout.is_corner(cell) and not MeleeQuery.has_line_of_sight(stage.get_world_3d(), post + out * 1.3, post - out * 1.9):
			corner = post
	if not corner.is_finite():
		check("왕의 방에 기둥이 선 구석이 있다", false)
		return
	var way := (corner - room.center()).normalized()
	stage.player.global_position = corner - way * 1.9
	boss.set_physics_process(false)
	boss.global_position = corner + way * 1.3
	await _wait(0.2)
	var hidden := not MeleeQuery.has_line_of_sight(stage.get_world_3d(), boss.global_position, stage.player.global_position)
	await _wait(CombatRoom.SEEP + 1.5)
	check("구석에 낀 왕이 보이는 자리로 나온다", hidden and MeleeQuery.has_line_of_sight(stage.get_world_3d(), boss.global_position, stage.player.global_position) and stage.layout.chunk_at(boss.global_position) == room.id, [hidden, boss.global_position, corner, speed, lair.state])
	boss.set_physics_process(true)
