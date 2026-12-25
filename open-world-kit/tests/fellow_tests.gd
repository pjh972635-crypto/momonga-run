extends "res://tests/road_tests.gd"
## 동행: 다른 직업의 주인공을 만나 함께 던전에 내려간다.


func _dungeon(region: StringName) -> DungeonStage:
	Run.region_id = region
	DungeonStage.forced_seed = 7
	get_tree().change_scene_to_file(Router.DUNGEON)
	await get_tree().scene_changed
	await _wait(0.4)
	return get_tree().current_scene as DungeonStage


func _win(count: int) -> void:
	var seen: Dictionary = Profile.story.get_or_add(String(Profile.class_id), {})
	var regions := RegionData.ordered().filter(func(r: RegionData) -> bool: return r.id != Run.ENDLESS)
	for i in regions.size():
		seen["%s.won" % regions[i].id] = 1 if i < count else 0
		seen["%s.after" % regions[i].id] = 1


func _dummy(stage: DungeonStage, pos: Vector3) -> Enemy:
	var enemy: Enemy = CombatRoom.ENEMY_SCENE.instantiate()
	enemy.setup(Database.table("enemies")[&"skeleton_minion"], CombatDirector.new())
	stage.add_child(enemy.director)
	enemy.position = pos
	stage.add_child(enemy)
	enemy.max_health = 1e7
	enemy.health = 1e7
	return enemy


func _run() -> void:
	Profile.coached = true
	Profile.runs = 1
	Profile.story.get_or_add("knight", {})["world"] = 1
	var all := FellowData.all()
	check("동행할 이는 열 사람", all.size() == 10)
	var missing := []
	for who in all:
		for scene in ["join", "wait", "down", "rise", "win"] + RegionData.ordered().filter(func(r: RegionData) -> bool: return r.id != Run.ENDLESS).map(func(r: RegionData) -> String: return String(r.id)):
			if who.lines(scene).is_empty():
				missing.append([who.id, scene])
		for other in all:
			if other.id != who.id:
				for scene in ["meet", "bond"]:
					var lines := who.lines(scene, other.id)
					var names := lines.map(func(l: Dictionary) -> String: return l.who)
					if lines.size() < 4 or not names.has(who.story().hero) or not names.has(other.story().hero):
						missing.append([who.id, other.id, scene, names])
	check("모든 쌍의 두 장면에 두 사람이 다 나온다", missing.is_empty(), missing)

	_win(0)
	var hub := await _hub()
	check("한 곳도 돌파하지 않으면 아무도 없다", hub.spots.is_empty())
	_win(1)
	hub = await _hub()
	check("하나를 돌파하면 한 사람이 기다린다", hub.spots.size() == 1 and hub.spots[0].fellow.id == &"cleric", hub.spots.map(func(s: FellowSpot) -> StringName: return s.fellow.id))
	_win(8)
	hub = await _hub()
	check("깊이 내려갈수록 아홉 사람이 모두 나타난다", hub.spots.size() == 9 and not hub.spots.any(func(s: FellowSpot) -> bool: return s.fellow.id == Profile.class_id), hub.spots.size())
	check("저마다 트인 자리에 선다", hub.spots.all(func(s: FellowSpot) -> bool: return hub.terrain.data.openness(Vector2(s.position.x, s.position.z)) > 0.5))

	var spot: FellowSpot = hub.spots.filter(func(s: FellowSpot) -> bool: return s.fellow.id == &"mage")[0]
	hub.player.global_position = spot.position + Vector3(1.4, 0, 0)
	await _wait(0.4)
	check("다가가면 말을 걸 수 있다", hub._near.get("kind") == &"fellow", [hub._near.get("title"), hub.player.global_position, spot.position, spot.station, hub.fighting(), get_tree().paused])
	check("새 이야기가 있으면 이름에 표시", spot.tag.text.ends_with("!"))
	hub._near.action.call()
	await get_tree().process_frame
	var menu: TalkMenu = hub.ui.modal
	check("처음 만난 장면이 열린다", menu != null and menu.lines == spot.fellow.lines("meet") and menu.guest.display_name == "세라핀")
	check("상대의 짝도 얼굴이 있다", menu._second_face != null)
	menu.skip()
	menu.skip()
	await get_tree().process_frame
	check("함께 가자고 청할 수 있다", menu.is_waiting(), menu._index)
	(menu._options.get_child(0) as Button).pressed.emit()
	await _wait(0.4)
	check("청하면 곁에 따라온다", hub.fellow != null and hub.fellow.data.id == &"mage" and hub.spots.size() == 8 and FellowData.chosen() == &"mage")
	check("만남은 이야기 책에 남는다", StoryData.of(&"knight").is_known("with.mage.meet") and not StoryData.of(&"knight").is_known("with.mage.bond") and StoryData.of(&"knight").lines("with.mage.meet").size() >= 4)
	hub.player.global_position += Vector3(0, 0, 6)
	await _wait(1.6)
	check("걸으면 따라 걷는다", hub.fellow.global_position.distance_to(hub.player.global_position) < 4.0, hub.fellow.global_position.distance_to(hub.player.global_position))

	Profile.save()
	Profile.fellows = {}
	Profile.load_from_disk()
	check("동행은 저장된다", FellowData.chosen() == &"mage")
	Profile.class_id = &"mage"
	check("다른 직업의 여정에는 따라오지 않는다", FellowData.chosen() == &"")
	Profile.class_id = &"knight"

	var only := OS.get_environment("WHO")
	for who in all:
		if who.id != &"knight" and (only.is_empty() or only == String(who.id)):
			await _fight(who)
	await _fall()

	Profile.fellows = {"knight": "mage"}
	var stage := await _dungeon(&"crypt")
	Run.gold = 0
	Run.add_gold(1000)
	check("금화는 열에 둘을 나눈다", absi(Run.gold - roundi(1000 * Run.region().gold_mult * Run.rules().gold * 0.8)) <= 1, Run.gold)
	await _wait(DungeonStage.ARRIVE_DELAY + 1.0)
	check("들어서면 이야기가 흐른다", stage.ui.hud.subtitles.is_talking())
	Run.finish(true)
	stage = await _dungeon(&"crypt")
	Run.finish(true)
	var mage := FellowData.of(&"mage")
	check("함께 돌파한 횟수를 센다", mage.together() == 2 and Profile.totals.fellow_wins == 2 and mage.next_scene() == "bond", mage.together())
	Profile.fellows = {}
	hub = await _hub()
	spot = hub.spots.filter(func(s: FellowSpot) -> bool: return s.fellow.id == &"mage")[0]
	spot.meet()
	await get_tree().process_frame
	menu = hub.ui.modal
	check("두 번 함께 돌파하면 속마음을 나눈다", menu.lines == mage.lines("bond") and mage.is_bonded())
	menu.close()
	await _wait(0.2)
	spot.ask()
	await _wait(0.3)
	hub._part()
	await _wait(0.3)
	check("헤어지면 제자리로 돌아간다", hub.fellow == null and hub.spots.size() == 9 and FellowData.chosen() == &"")
	Profile.fellows = {"knight": "mage"}
	Run.region_id = Run.ENDLESS
	Run.begin(3)
	check("끝없는 심연은 혼자 내려간다", Run.fellow == &"")
	Run.active = false
	Run.region_id = &"crypt"
	check("의뢰의 셈이 맞는다", Goals.progress(&"fellow_wins", &"") == 2 and Goals.progress(&"fellow_bond", &"") == 1)
	print("TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


## 허수아비 셋 앞에서 때리고 돕는지 본다.
func _fight(who: FellowData) -> void:
	Profile.fellows = {"knight": String(who.id)}
	var stage := await _dungeon(&"crypt")
	var friend := stage.fellow
	if friend == null:
		check("%s 던전에 함께 내려간다" % who.id, false)
		return
	var player := stage.player
	var foes: Array[Enemy] = []
	for i in 3:
		foes.append(_dummy(stage, player.global_position + player.forward() * 3.5 + Vector3((i - 1) * 1.6, 0, 0)))
	await _wait(1.6)
	for foe in foes:
		foe.set_physics_process(false)
	player.safe = true
	friend.safe = true
	player.health = player.max_health * 0.5
	friend._aid_wait = 99.0
	var before := foes.map(func(e: Enemy) -> float: return e.health)
	await _wait(6.0)
	var dealt := 0.0
	for i in 3:
		dealt += before[i] - foes[i].health
	var pace := dealt / 6.0 / player.attack_power
	check("%s 평타로 싸운다" % who.id, pace > 0.1 and pace < 1.7, pace)
	var health := player.health
	var shield := player.shield
	var spots := foes.map(func(e: Enemy) -> Vector3: return e.global_position)
	before = foes.map(func(e: Enemy) -> float: return e.health)
	player._regen_tick = -99.0
	friend._aid_wait = 0.0
	for foe in foes:
		foe.set_physics_process(true)
	await _wait(0.7)
	var worked := false
	match who.id:
		&"cleric": worked = player.health > health + player.max_health * 0.05
		&"berserker": worked = player.buffs.has(&"fellow_roar")
		&"abyssal", &"chainer": worked = foes.any(func(e: Enemy) -> bool: return e.global_position.distance_to(spots[foes.find(e)]) > 0.4) and foes.any(func(e: Enemy) -> bool: return e.statuses.chill > 0.0 or e.statuses.is_held())
		&"warlock": worked = foes.any(func(e: Enemy) -> bool: return e.statuses.poison_stacks > 0)
		&"mage": worked = foes.any(func(e: Enemy) -> bool: return e.statuses.chill > 0.0 or e.statuses.frozen)
		_: worked = foes.any(func(e: Enemy) -> bool: return before[foes.find(e)] - e.health > player.attack_power * 0.9)
	check("%s %s" % [who.id, who.aid_name], friend.aids == 1 and worked, [friend.aids, health, player.health, shield, foes.map(func(e: Enemy) -> Array: return [e.statuses.chill, e.statuses.is_held(), e.global_position.distance_to(spots[foes.find(e)])])])
	Run.active = false


## 쓰러지면 곁에 서서 일으킨다.
func _fall() -> void:
	Profile.fellows = {"knight": "berserker"}
	var stage := await _dungeon(&"crypt")
	var friend := stage.fellow
	var foe := _dummy(stage, stage.player.global_position + stage.player.forward() * 5.0)
	await _wait(1.4)
	foe.set_physics_process(false)
	stage.player.safe = true
	friend.drain(1e9)
	await _wait(0.1)
	check("쓰러지면 표적에서 빠진다", friend.is_dead and not friend.is_in_group(&"allies"))
	stage.player.global_position = friend.global_position - stage.player.forward() * 4.0
	await _wait(3.0)
	check("멀리 있으면 일어나지 못한다", friend.is_dead and friend.lifting == 0.0, friend.lifting)
	stage.player.global_position = friend.global_position + Vector3(0.8, 0, 0)
	await _wait(1.0)
	check("곁에 서면 고리가 찬다", friend.lifting > 0.3 and friend.is_dead, friend.lifting)
	await _wait(1.6)
	check("다 차면 일어선다", not friend.is_dead and friend.health > friend.max_health * 0.5, friend.health)
	friend.drain(1e9)
	foe.queue_free()
	stage.player.global_position += Vector3(0, 0, 4)
	await _wait(2.4)
	check("싸움이 끝나면 스스로 일어난다", not friend.is_dead)
	Run.active = false
