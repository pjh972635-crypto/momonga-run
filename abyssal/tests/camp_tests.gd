extends "res://tests/camp_case.gd"
## 등불 야영지: 자리, 불가의 이야기, 낚시, 뛰어내리기, 저장본 옮기기. PART=places|tales|angling|leap|move


func _run() -> void:
	match OS.get_environment("PART"):
		"places": await _places()
		"tales": await _tales()
		"angling": await _angling()
		"leap": await _leap()
		"move": await _move()
		_:
			await _places()
			await _tales()
			await _angling()
			await _leap()
			await _move()


func _places() -> void:
	print("[자리]")
	Profile.coached = true
	var camp := await _camp()
	check("야영지에 선다", camp != null and camp.player.global_position.distance_to(CampStage.START) < 1.0)
	check("여섯 사람이 산다", camp.villagers.size() == 6)
	var walk := _reach(camp)
	var bad := []
	for station in camp.stations:
		# 모든 자리까지 걸어서 닿고, 그 앞에서 바로 이 자리의 이름이 뜬다.
		var spot := Vector3.INF
		for at: Vector3 in walk:
			if at.distance_squared_to(station.pos) < spot.distance_squared_to(station.pos):
				spot = at
		if spot.distance_to(station.pos) > station.reach - 0.2:
			bad.append([station.title, "길", spot.distance_to(station.pos)])
			continue
		_put(camp, spot)
		await _wait(0.15)
		if camp._near.get("title", "") != station.title:
			# 이웃한 자리와 겹치면 둘레의 어딘가에서는 떠야 한다.
			var found := false
			for turn in 12:
				_put(camp, station.pos + Vector3(0, 0, station.reach * 0.7).rotated(Vector3.UP, TAU * turn / 12.0))
				await _wait(0.1)
				if camp._near.get("title", "") == station.title:
					found = true
					break
			if not found:
				bad.append([station.title, "가림", camp._near.get("title", "")])
	check("모든 자리에 걸어서 닿고 이름이 뜬다", bad.is_empty(), bad)
	for chip: Button in camp.bar.get_children().slice(1, 7):
		chip.pressed.emit()
		await get_tree().process_frame
		var opened := camp.ui.is_open()
		check("바로 가기: " + chip.text, opened)
		if opened:
			camp.ui.modal.close()
			await _wait(0.1)
	# 절벽 밖으로는 나갈 수 없다.
	for way: Vector3 in [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 0, -1)]:
		_put(camp, Vector3(9.0, 0, 11.4) if way.z > 0 else Vector3(11.0, 0, 5.4) if way.x > 0 else Vector3(-10.4, 0, 2.6) if way.x < 0 else Vector3(2.6, 0, -11.0))
		camp.player.input.move = way
		for i in 90:
			camp.player.velocity = way * 7.0
			camp.player.move_and_slide()
			await get_tree().physics_frame
		var at := camp.player.global_position
		check("절벽 끝에서 멈춘다 %s" % way, absf(at.x) < 14.2 and absf(at.z) < 14.2 and at.y > -0.5, at)
	# 구덩이에도 걸어서는 빠지지 않는다.
	_put(camp, CampStage.JUMP)
	for i in 90:
		camp.player.velocity = Vector3(-5, 0, -5)
		camp.player.move_and_slide()
		await get_tree().physics_frame
	check("걸어서는 구덩이에 빠지지 않는다", camp.player.global_position.y > -0.5 and camp.player.global_position.x > -1.0, camp.player.global_position)


## 첫자리에서 걸어서 닿는 곳들(반 걸음 간격).
func _reach(camp: CampStage) -> Dictionary[Vector3, bool]:
	const STEP := 0.5
	var space := camp.get_world_3d().direct_space_state
	var body := CylinderShape3D.new()
	body.radius = 0.42
	body.height = 1.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = camp.player.collision_mask
	query.exclude = [camp.player.get_rid()]
	var first := CampStage.START.snapped(Vector3.ONE * STEP)
	var out: Dictionary[Vector3, bool] = {first: true}
	var line: Array[Vector3] = [first]
	while line:
		var at: Vector3 = line.pop_back()
		for way: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			var next := at + way * STEP
			if out.has(next) or absf(next.x) > 16.0 or absf(next.z) > 16.0:
				continue
			query.transform.origin = next + Vector3.UP * 0.9
			if space.intersect_shape(query, 1).is_empty():
				out[next] = true
				line.append(next)
	return out


func _tales() -> void:
	print("[이야기]")
	for id: StringName in Database.table("classes"):
		Profile.reset(id)
		Profile.coached = true
		_win(8)
		var story := StoryData.of(id)
		var told: PackedStringArray = []
		for i in 12:
			var tale := CampStage.next_tale()
			if tale.is_empty():
				break
			if story.lines(tale.scene).size() < 3:
				told.append("짧음 " + tale.scene)
			Profile.see(tale.scene)
			told.append(tale.scene)
		check("%s: 불가의 이야기 여섯" % id, told.size() == 6 and StoryData.trails() == 3, told)
	Profile.reset(&"knight")
	Profile.coached = true
	var camp := await _camp()
	check("첫날에는 첫 이야기가 있다", CampStage.next_tale().get("scene") == "camp.1" and camp._fire_tag.text.ends_with("!"))
	_put(camp, CampStage.FIRE + Vector3(-1.4, 0, -1.4))
	await _wait(0.3)
	check("불가에 다가가면 앉을 수 있다", camp._near.get("kind") == &"fire", camp._near.get("title"))
	camp._sit()
	await _answer_all(camp)
	await _wait(0.1)
	check("듣고 나면 남는다", Profile.has_seen("camp.1") and CampStage.next_tale().is_empty() and not camp._fire_tag.text.ends_with("!"))
	_win(1)
	var before := camp.player.max_health
	var shards := Profile.shards
	camp._sit()
	await _answer_all(camp)
	await _wait(0.1)
	check("지난 하루를 되짚으면 강해진다", Profile.has_seen("trail.1") and camp.player.max_health > before and Profile.shards == shards + 8, [before, camp.player.max_health])
	var firsts := []
	for villager in camp.villagers.slice(0, 6):
		camp._talk(villager)
		if not camp.ui.modal is TalkMenu:
			firsts.append(villager.data.id)
			continue
		await _answer_all(camp)
		await _wait(0.05)
	check("여섯 사람 모두와 이야기한다", firsts.is_empty(), firsts)
	var opened := []
	for villager in camp.villagers.slice(0, 6):
		if villager.data.service:
			camp._talk(villager)
			await _answer_all(camp, 0)
			await _wait(0.1)
			if not camp.ui.is_open() or camp.ui.modal is TalkMenu:
				opened.append(villager.data.id)
			else:
				camp.ui.modal.close()
				await _wait(0.1)
	check("말끝에 저마다의 일을 열어 준다", opened.is_empty(), opened)
	Profile.region_clears["crypt"] = 1
	camp = await _camp()
	var trophy := camp.stations.filter(func(s: Dictionary) -> bool: return s.kind == &"trophy")
	check("돌파하면 전리품이 놓인다", trophy.size() == 1)
	trophy[0].action.call()
	await _answer_all(camp)
	await _wait(0.1)
	check("전리품의 이야기는 한 번뿐이다", Profile.has_seen("home.crypt") and not camp.stations.any(func(s: Dictionary) -> bool: return s.kind == &"trophy"))


func _angling() -> void:
	print("[낚시]")
	for bait in Angling.BAITS.size():
		var sum := 0.0
		for id in Angling.TABLE:
			sum += Angling.TABLE[id].odds[bait]
		check("%s의 확률은 모두 더해 100" % Angling.BAITS[bait].name, is_equal_approx(sum, 100.0), sum)
		var got := {}
		const TIMES := 40000
		var rng := RandomNumberGenerator.new()
		rng.seed = 77 + bait
		for i in TIMES:
			var id := Angling.roll(bait, rng.randf())
			got[id] = got.get(id, 0) + 1
		var off := []
		for id in Angling.TABLE:
			var want: float = Angling.TABLE[id].odds[bait]
			var real: float = got.get(id, 0) * 100.0 / TIMES
			if absf(real - want) > 0.35 + want * 0.03:
				off.append([id, want, real])
		check("%s: 적힌 확률대로 나온다" % Angling.BAITS[bait].name, off.is_empty(), off)
	Profile.reset(&"knight")
	Profile.coached = true
	Profile.gold = 99
	check("금화가 모자라면 던지지 못한다", Angling.cast(0, 0.4) == &"" and Profile.gold == 99)
	Profile.gold = 700
	var camp := await _camp()
	check("건진 것이 이름표에 남는다", Angling.cast(1, 0.4) == &"dice" and Profile.gold == 200, Profile.haul)
	camp.refresh_catch()
	check("이름표에 적는다", camp._fish_tag.text.contains("젖은 주사위"))
	check("한 판에 한 번뿐이다", Angling.is_spent() and Angling.cast(0, 0.4) == &"" and Profile.gold == 200)
	Profile.load_from_disk()
	check("저장본에 남는다", Profile.haul == "dice" and Angling.is_spent())
	Profile.runs += 1
	check("한 판을 다녀오면 다시 던진다", Angling.can_cast(0))
	var dice := Fortune.new().dice
	for id: StringName in Angling.TABLE:
		Profile.haul = String(id)
		var stage := await _descent(1, 31)
		var fate := Run.fortune
		var base := Fortune.new()
		var ok: bool = {&"empty": true, &"souls": fate.souls == base.souls + Angling.SOULS, &"dice": fate.dice == dice + 1, &"room": fate.room == base.room + 1, &"luck": fate.luck == base.luck + 1, &"blessed": fate.blessed == base.blessed + 1, &"fate": Run.more_fates == 1, &"dawn": fate.dry == fate.pity}[id]
		check("다음 판에 풀린다: " + Angling.TABLE[id].name, ok and Profile.haul == "", [fate.souls, fate.dice, fate.room, fate.luck, fate.blessed, fate.dry, Run.more_fates])
		Run.active = false
		if stage.ui.is_open():
			stage.ui.modal.close()
	Run.more_fates = 0


func _leap() -> void:
	print("[뛰어내리기]")
	Profile.reset(&"knight")
	Profile.coached = true
	DescentStage.first_step = 1
	DescentStage.forced_destiny = &"none"
	var camp := await _camp()
	_put(camp, CampStage.JUMP)
	await _wait(0.3)
	check("널빤지 끝에서 이름이 뜬다", camp._near.get("title") == "심연으로 뛰어내린다")
	camp._near.action.call()
	await _wait(0.4)
	check("뛰는 동안에는 다른 것을 열 수 없다", camp.leaping and camp._near.is_empty())
	check("이어지는 한 판이 시작된다", await _until(func() -> bool: return get_tree().current_scene is DescentStage and not Router.busy, 12.0) and Run.is_descent() and Run.active)
	var stage := get_tree().current_scene as DescentStage
	stage.player.input.move = Vector3.ZERO
	Bookmark.write(stage, false)
	Run.active = false
	camp = await _camp()
	check("내려가던 길을 할 일로 적는다", camp.objective().begins_with("내려가던 길 잇기"), camp.objective())
	camp.descend()
	await _wait(0.2)
	check("이을지 새로 갈지 묻는다", camp.ui.modal is ResumeMenu and not camp.leaping)
	Bookmark.clear()
	Profile.descent = {"knight": {"runs": 3, "wins": 1, "best": 16, "deep": 2}}
	Profile.night = 1
	camp = await _camp()
	camp.descend()
	await _wait(0.2)
	var nights := camp.ui.modal as NightMenu
	check("해 본 이에게는 어느 밤인지 묻는다", nights != null and not camp.leaping and nights.picked == 1)
	nights.pick(9)
	check("열린 밤까지만 고른다", nights.picked == 2)
	nights.pick(-4)
	check("맨 아래는 이야기", nights.picked == Night.STORY)
	nights.pick(2)
	nights.leave()
	await _wait(0.2)
	check("고르면 뛰어내린다", camp.leaping and Profile.night == 2)
	check("고른 밤으로 시작한다", await _until(func() -> bool: return get_tree().current_scene is DescentStage and not Router.busy, 12.0) and Run.night == 2)
	(get_tree().current_scene as DescentStage).player.input.move = Vector3.ZERO
	Run.active = false
	Bookmark.clear()
	Profile.descent.clear()
	Profile.night = 0


func _write(data: Dictionary) -> void:
	for leftover: String in ["", ".bak", ".v1", ".v2"]:
		if FileAccess.file_exists(Profile.path + leftover):
			DirAccess.remove_absolute(Profile.path + leftover)
	FileAccess.open(Profile.path, FileAccess.WRITE).store_string(JSON.stringify(data))


func _move() -> void:
	print("[저장본 옮기기]")
	Profile.reset(&"mage")
	Profile.save()
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Profile.path))
	for key: String in ["haul", "angled", "letter"]:
		old.erase(key)
	old.merge({"version": 2, "gold": 1000, "shards": 50, "runs": 14, "wins": 6, "region_clears": {"crypt": 3, "frost": 2}, "materials": {"rime": 2},
		"home": {"hearth": 1, "dummy": 1}, "fare": "glow_tea", "requests": {"scarf": 2, "turnip": -1, "lamp_oil": -1, "grave_road": -1}, "found": ["a", "b", "c", "d", "e", "f", "g", "h", "i", "j"],
		"totals": {"wilds": 12, "home_works": 2, "foils": 1}, "claimed": ["wilds_10", "home_work_1"], "hour": 13.5, "world_at": [3, 4], "gathered": {},
		"story": {"mage": {"prologue": 1, "world": 1, "crypt.won": 1, "steed.tame": 1, "trail.1": 1}, "knight": {"prologue": 1, "steed.tame": 1}}}, true)
	var text := JSON.stringify(old)
	_write(old)
	check("옛 저장본이 열린다", Profile.load_from_disk() and Profile.class_id == &"mage" and Profile.runs == 14)
	# 터 300+500, 채비 140, 부탁 90, 의뢰(명소 열 곳 300, 부탁 셋 200, 탈것 하나 150)
	check("세계에 쓴 금화가 돌아온다", Profile.gold == 1000 + 300 + 500 + 140 + 90 + 300 + 200 + 150, Profile.gold)
	check("조각이 돌아온다", Profile.shards == 50 + 5 + 40 + 12 + 10 + 5, Profile.shards)
	check("재료가 돌아온다", Profile.materials == {"rime": 5, "bone_ash": 3}, Profile.materials)
	check("옛 저장본은 그대로 남는다", FileAccess.file_exists(Profile.path + ".v2") and FileAccess.get_file_as_string(Profile.path + ".v2") == text)
	check("이야기와 기록은 그대로다", Profile.has_seen("trail.1") and Profile.region_clears.crypt == 3 and Profile.totals.foils == 1)
	Profile.save()
	var gold := Profile.gold
	Profile.load_from_disk()
	check("두 번 돌려주지 않는다", Profile.gold == gold and Profile.letter != "")
	Profile.coached = true
	var camp := await _camp()
	check("하론이 편지를 읽어 준다", await _until(func() -> bool: return camp.ui.modal is TalkMenu, 4.0) and (camp.ui.modal as TalkMenu).lines.size() >= 6)
	await _answer_all(camp)
	await _wait(0.2)
	Profile.load_from_disk()
	check("편지는 한 번뿐이다", Profile.letter == "")
	_write({"version": 1, "class": "knight", "gold": 40, "runs": 3, "wins": 2, "loadouts": {}, "bag": []})
	check("첫 판의 저장본도 열린다", Profile.load_from_disk() and Profile.gold == 40 and Profile.region_clears == {"crypt": 2} and Profile.letter == "" and FileAccess.file_exists(Profile.path + ".v1"), [Profile.gold, Profile.region_clears])
	_write({"version": 2, "class": 5, "gold": "많이", "home": [1], "requests": "x", "found": 3, "claimed": {}, "story": [2], "totals": null, "fare": {"a": 1}})
	check("깨진 값이 섞여도 멈추지 않는다", Profile.load_from_disk() and Database.player_class(Profile.class_id) != null)
	Profile.reset(&"knight")
