extends Node
## 외형, 의뢰, 저장 호환 검사. 실행: godot --headless res://tests/meta_tests.tscn

var _passed := 0
var _failed := 0


func check(label: String, ok: bool, detail: Variant = "") -> void:
	if ok:
		_passed += 1
		print("  ok    ", label)
	else:
		_failed += 1
		print("  FAIL  ", label, "  ", detail)


func _ready() -> void:
	(func() -> void:
		get_tree().current_scene = null
		reparent(get_tree().root)
		_run()).call_deferred()


func _run() -> void:
	Profile.path = "user://test_meta.json"
	for leftover in [Profile.path, Profile.path + ".bak"]:
		if FileAccess.file_exists(leftover):
			DirAccess.remove_absolute(leftover)
	Profile.reset()
	test_goals_reachable()
	test_unlocks()
	await test_dressing()
	test_claims()
	test_save()
	test_old_save()
	test_run_summary()
	test_bag_tools()
	await test_full_bag()
	await test_comforts()
	test_difficulty()
	print("TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


func test_difficulty() -> void:
	Profile.reset()
	Run.region_id = &"crypt"
	var gains: Array[int] = []
	var hits: Array[float] = []
	var health: Array[float] = []
	for level in 3:
		Profile.difficulty = level
		Run.begin(5)
		# 들어간 뒤에 바꿔도 이번 탐험은 그대로다.
		Profile.difficulty = 1
		Run.add_gold(100)
		gains.append(Run.gold)
		var enemy := preload("res://scenes/enemy.tscn").instantiate() as Enemy
		enemy.setup(Database.enemy(&"skeleton_warrior") if Database.enemy(&"skeleton_warrior") else Database.table("enemies").values()[0], null)
		enemy.scale_to(1, Run.region())
		enemy.empower(Run.rules().health, Run.rules().attack)
		hits.append(enemy._attack_scale)
		health.append(enemy._health_scale)
		enemy.free()
	check("난이도가 오를수록 금화·체력·공격이 커진다", gains[0] < gains[1] and gains[1] < gains[2] and health[0] / health[1] < 0.9 and health[2] / health[1] > 1.2 and hits[0] < hits[1] and hits[1] < hits[2], [gains, health, hits])
	Profile.difficulty = 2
	Run.begin(5)
	Run.finish(true)
	Profile.load_from_disk()
	check("악몽 돌파와 고른 난이도가 저장된다", Profile.difficulty == 2 and Profile.nightmares.get("crypt", 0) == 1 and Profile.history[0].difficulty == 2, [Profile.difficulty, Profile.nightmares])
	Run.region_id = Run.ENDLESS
	Run.begin(5)
	check("끝없는 심연은 난이도를 타지 않는다", Run.difficulty == 1)
	Run.active = false
	Run.region_id = &"crypt"
	Profile.reset()


## 게임 안에 있는 것보다 많은 양을 요구하는 조건이 없어야 한다.
func test_goals_reachable() -> void:
	var count := func(table: String, filter: Callable) -> int: return Database.table(table).values().filter(filter).size()
	var limits := {&"gear": count.call("items", func(i: ItemData) -> bool: return i.slot in PlayerLook.SLOT_PARTS), &"sets": SetData.ordered().size(),
		&"clear_all": RegionData.ordered().size(), &"classes": Database.table("classes").size(), &"species": Database.table("enemies").size(),
		&"pages": Database.table("pages").size(), &"cards": CardBook.all().size(), &"gilded": CardBook.all().size(), &"relics": count.call("items", func(i: ItemData) -> bool: return i.slot == "relic")}
	var bad: Array = []
	var goals: Array = Database.table("achievements").values() + Database.table("cosmetics").values()
	for entry: Resource in goals:
		var limit: int = limits.get(entry.goal, 1 << 30)
		if entry.goal == &"pages" and entry.goal_target:
			limit = PageData.of_region(entry.goal_target).size()
		if entry.goal_amount > limit or Goals.describe(entry.goal, entry.goal_amount, entry.goal_target) == "":
			bad.append(entry.id)
	check("의뢰와 외형 %d개의 조건이 달성 가능" % goals.size(), bad.is_empty(), bad)


func test_unlocks() -> void:
	var ice: CosmeticData = Database.table("cosmetics")[&"head_ice"]
	check("잠긴 외형은 고를 수 없다", not Profile.set_look(&"knight", "head", ice) and not ice.is_unlocked())
	Profile.record_clear(&"frost")
	check("얼어붙은 망각을 돌파하면 만년빙 왕관이 열린다", ice.is_unlocked() and Profile.set_look(&"knight", "head", ice))
	check("다른 자리에는 넣을 수 없다", not Profile.set_look(&"knight", "back", ice))
	var robe: CosmeticData = Database.table("cosmetics")[&"mage_ember"]
	Profile.mastery["mage"] = 100000
	check("다른 직업 의상은 입을 수 없다", robe.is_unlocked() and not Profile.set_look(&"knight", "outfit", robe) and Profile.set_look(&"mage", "outfit", robe))
	check("외형은 능력치를 바꾸지 않는다", Profile.permanent_mods().hash() == _mods_without_look())


func _mods_without_look() -> int:
	var kept := Profile.looks
	Profile.looks = {}
	var value := Profile.permanent_mods().hash()
	Profile.looks = kept
	return value


func test_dressing() -> void:
	for data in ClassMenu.ordered():
		var visual := CharacterVisual.new()
		add_child(visual)
		visual.dress(data, null)
		var look := PlayerLook.new(visual, data)
		var kit := {"weapon": {"base": String(data.start_items[0])}}
		look.refresh(kit, {})
		await get_tree().process_frame
		var plain := visual.find_children("*", "", true, false).size()
		for slot: String in CosmeticData.SLOTS:
			for pick in CosmeticData.options(slot, data.id):
				look.refresh(kit, {slot: String(pick.id)})
		for item: ItemData in Database.table("items").values():
			if ItemFactory.usable_by(item, data.id) and item.slot in ["helmet", "armor", "gloves", "boots"]:
				look.refresh({"weapon": kit.weapon, item.slot: {"base": String(item.id)}}, {})
				var gear := SetProps.TONES.has(String(item.look)) or item.slot == "weapon" or item.slot not in PlayerLook.SLOT_PARTS
				if not gear:
					check("%s의 겉모습" % item.id, false)
		look.refresh(kit, {})
		await get_tree().process_frame
		var after := visual.find_children("*", "", true, false).size()
		check("%s: 모든 외형과 장비를 입었다 벗어도 남는 것이 없다" % data.display_name, after == plain, [plain, after])
		visual.queue_free()


func test_claims() -> void:
	var goal: AchievementData = Database.table("achievements")[&"first_step"]
	var gold := Profile.gold
	check("끝내지 않은 의뢰는 보상이 없다", not Profile.claim(goal))
	Profile.runs = 1
	check("끝낸 의뢰 보상을 한 번만 받는다", Profile.claim(goal) and not Profile.claim(goal) and Profile.gold == gold + goal.gold)


func test_save() -> void:
	Profile.tally("secrets", 3)
	Profile.record_run({"region": "frost", "class": "mage", "victory": true, "time": 200, "kills": 30, "gold": 88, "level": 5, "wave": 0, "difficulty": 1, "night": 0})
	Profile.save()
	var before := [Profile.looks.duplicate(true), Profile.totals.duplicate(), Profile.claimed.duplicate(), Profile.history.duplicate(true)]
	Profile.looks = {}
	Profile.totals = {}
	Profile.claimed.clear()
	Profile.history.clear()
	Profile.load_from_disk()
	var after := [Profile.looks, Profile.totals, Profile.claimed, Profile.history]
	check("외형, 누적 기록, 의뢰, 탐험 기록 저장", str(before) == str(after), [before, after])


func test_old_save() -> void:
	var file := FileAccess.open(Profile.path, FileAccess.WRITE)
	file.store_string('{"version": 1, "class": "knight", "gold": 70, "runs": 4, "wins": 2, "mastery": {"knight": 200}, "codex": {}, "bag": [], "equipped": {"weapon": {"uid": "a", "base": "%s", "rarity": 2, "upgrade": 1, "affixes": {}}}}' % Database.player_class(&"knight").start_items[0])
	file.close()
	check("예전 저장본을 읽는다", Profile.load_from_disk() and Profile.gold == 70 and Profile.region_clears.get("crypt") == 2 and Profile.equipped.weapon.upgrade == 1)
	check("예전 승리로도 외형이 열린다", Database.table("cosmetics")[&"head_bone"].is_unlocked() and Profile.looks.is_empty() and Profile.history.is_empty())


func test_run_summary() -> void:
	Profile.reset()
	Run.region_id = &"frost"
	Run.begin(5)
	Run.stats.secrets = 1
	var result := Run.finish(true)
	check("결과에 새 외형과 의뢰가 나온다", result.looks.has(&"head_ice") and result.goals.has(&"clear_frost") and result.goals.has(&"secret_1"), [result.looks, result.goals])
	check("탐험 기록이 남는다", Profile.history.size() == 1 and Profile.history[0].victory)
	Run.region_id = &"crypt"


func _item(base: StringName, rarity: int) -> Dictionary:
	return ItemFactory.create(base, rarity, RandomNumberGenerator.new())


func test_bag_tools() -> void:
	Profile.reset()
	Profile.equipped.armor = _item(&"plate", 4)
	Profile.add_item(_item(&"mail", 0))
	Profile.add_item(_item(&"mail", 1))
	Profile.add_item(_item(&"mail", 3))
	var kept := _item(&"mail", 0)
	kept.fav = true
	Profile.add_item(kept)
	var honed := _item(&"mail", 0)
	honed.upgrade = 2
	Profile.add_item(honed)
	check("일괄 분해는 잠근 것과 강화한 것을 남긴다", Profile.junk(0).size() == 1 and Profile.junk(1).size() == 2, Profile.junk(1).size())
	check("잠근 장비는 팔거나 분해할 수 없다", not Profile.sell(kept) and Profile.dismantle(kept) == 0 and Profile.bag.has(kept))
	Profile.sort_bag("rarity")
	var ranks := Profile.bag.map(func(i: Dictionary) -> int: return i.rarity)
	check("등급순 정렬", ranks == [3, 1, 0, 0, 0], ranks)
	var before: int = Profile.shards
	for item in Profile.junk(1):
		Profile.dismantle(item)
	check("분해하면 조각이 늘고 누적 횟수가 오른다", Profile.shards == before + 3 and Profile.totals.dismantled == 2, [Profile.shards, Profile.totals])
	var target: Dictionary = Profile.equipped.armor
	Profile.shards = 500
	var power: int = target.rarity
	var old: String = str(target.affixes)
	check("다시 굴리면 옵션만 바뀐다", Profile.reroll(target) and str(target.affixes) != old and target.rarity == power and Profile.shards == 500 - ItemFactory.reroll_cost(target))
	var bad := false
	for item: Dictionary in Profile.bag:
		for line in ItemFactory.describe(item):
			bad = bad or line.contains("+-")
	check("음수 능력치 표기", not bad and Stats.describe(&"move", -0.05) == "이동 속도 -5%", Stats.describe(&"move", -0.05))


## 가방이 차면 장비가 사라지지 않고 바닥에 남으며, 거점에서 미리 알린다.
func test_full_bag() -> void:
	Profile.reset()
	while Profile.bag.size() < Profile.BAG_SIZE:
		Profile.add_item(_item(&"mail", 1))
	var said: PackedStringArray = []
	var hear := func(text: String, _icon: Texture2D, _color: Color) -> void: said.append(text)
	Events.toast.connect(hear)
	get_tree().change_scene_to_file(Router.HUB)
	await get_tree().scene_changed
	await _ticks(100)
	check("거점에서 가득 찬 가방을 알린다", Array(said).any(func(t: String) -> bool: return t.contains("가방 48 / 48")), said)
	get_tree().change_scene_to_file(Router.DUNGEON)
	await get_tree().scene_changed
	await _ticks(5)
	var stage: DungeonStage = get_tree().current_scene
	var there := stage.player.global_position + Vector3(1.5, 0, 0)
	var drop := ItemDrop.drop(stage, _item(&"plate", 4), there, there)
	await _ticks(150)
	check("가득 차면 장비가 바닥에 남는다", is_instance_valid(drop) and Profile.bag.size() == Profile.BAG_SIZE)
	Profile.dismantle(Profile.bag[0])
	await _ticks(150)
	check("자리를 비우면 다시 주워진다", not is_instance_valid(drop) and Run.loot.back().rarity == 4)
	Events.toast.disconnect(hear)


func test_comforts() -> void:
	Profile.reset()
	DungeonStage.forced_seed = 5
	get_tree().change_scene_to_file(Router.DUNGEON)
	await get_tree().scene_changed
	var stage: DungeonStage = get_tree().current_scene
	await _ticks(5)
	var values := Settings.values.duplicate()
	var player := stage.player
	Settings.values.auto_equip = 1
	Run.add_item(_item(&"plate", 1))
	check("빈 자리는 자동으로 장착", Profile.equipped.get("armor", {}).get("base", "") == "plate")
	Run.add_item(_item(&"plate", 4))
	check("빈 자리만 설정에서는 바꿔 입지 않는다", Profile.equipped.armor.rarity == 1)
	Settings.values.auto_equip = 2
	Run.add_item(_item(&"plate", 5))
	check("더 강하면 설정에서는 바꿔 입는다", Profile.equipped.armor.rarity == 5)
	Settings.values.auto_dismantle = 1
	var size := Profile.bag.size()
	var shards: int = Profile.shards
	Run.add_item(_item(&"mail", 0))
	check("약한 일반 장비 자동 분해", Profile.bag.size() == size and Profile.shards == shards + 1)
	Run.add_item(_item(&"mail", 1))
	check("설정보다 높은 등급은 남긴다", Profile.bag.size() == size + 1)
	Settings.values.auto_dismantle = 0
	Settings.values.auto_pickup = false
	var there := player.global_position + Vector3(4, 0, 0)
	var drop := ItemDrop.drop(stage, _item(&"mail", 2), there, there)
	await _ticks(150)
	check("자동 줍기를 끄면 그대로 있다", is_instance_valid(drop))
	Settings.values.auto_pickup = true
	stage.in_combat = true
	await _ticks(60)
	check("전투 중에는 날아오지 않는다", is_instance_valid(drop))
	stage.in_combat = false
	await _ticks(120)
	check("전투가 끝나면 날아와 주워진다", not is_instance_valid(drop) and Run.loot.back().rarity == 2)
	Settings.values = values
	check("할 일 안내", stage.objective().contains("적이 남은 방"), stage.objective())
	player.add_buff(&"x", "시험", 5.0, {})
	player.statuses.add_chill(0.5)
	var names := stage.ui.hud.status_list().map(func(e: Array) -> String: return e[3])
	check("상태 표시에 버프와 냉기가 나온다", names.has("시험") and names.any(func(n: String) -> bool: return n.begins_with("냉기")), names)
	_press(&"map")
	await _ticks(2)
	check("지도 키", stage.ui.modal is MapMenu and get_tree().paused)
	_press(&"map")
	await _ticks(2)
	check("지도 키로 닫기", not stage.ui.is_open() and not get_tree().paused)
	stage.ui.open_pause()
	await _ticks(2)
	(stage.ui.modal as PauseMenu)._confirm(Router.HUB)
	check("포기하기 전에 한 번 더 묻는다", Run.active and stage.ui.modal.column.find_children("*", "Button", true, false).size() == 2)
	stage.ui.modal.close()
	_sharpness()
	Settings.put("ui_scale", 1.2)
	check("화면 글자 크기", is_equal_approx(get_window().content_scale_factor, 1.2))
	Settings.put("ui_scale", 1.0)


func _press(action: StringName) -> void:
	for down in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)


func _ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


## 3D 선명도: 화면의 줄 수를 지키고, 느리면 물러서고, 매끄러우면 되돌린다.
func _sharpness() -> void:
	var values := Settings.values.duplicate()
	Settings.values.quality = 0
	Settings.values.fps_cap = 60
	Settings.relief = 1.0
	check("성긴 화면은 줄여 그리지 않는다", Settings.scale_for(0.6, 412.0) == 1.0 and is_equal_approx(Settings.scale_for(0.6, 900.0), 600.0 / 900.0), [Settings.scale_for(0.6, 412.0), Settings.scale_for(0.6, 900.0)])
	check("촘촘한 화면은 품질대로 낮춘다", is_equal_approx(Settings.scale_for(0.6, 1440.0), 0.6), Settings.scale_for(0.6, 1440.0))
	Settings.relief = 0.05
	check("아무리 느려도 바닥은 지킨다", Settings.scale_for(0.6, 1080.0) * 1080.0 >= Settings.LAST_LINES - 1.0 and Settings.scale_for(0.6, 412.0) == 1.0)
	Settings.relief = 1.0
	Settings.judge(30.0, 3.1)
	check("느리면 한 단계 물러선다", is_equal_approx(Settings.relief, Settings.EASE) or Settings.scale_for(1.0, float(get_window().size.y)) == 1.0, Settings.relief)
	Settings.relief = Settings.EASE
	Settings._setbacks = 0
	Settings._raised = false
	Settings.judge(60.0, 12.1)
	check("한동안 매끄러우면 되돌린다", is_equal_approx(Settings.relief, 1.0), Settings.relief)
	Settings._setbacks = 2
	Settings.relief = Settings.EASE
	Settings.judge(60.0, 12.1)
	check("두 번 되돌아왔으면 그 기기의 한계로 여긴다", is_equal_approx(Settings.relief, Settings.EASE), Settings.relief)
	Settings.values = values
	Settings.relief = 1.0
	Settings._setbacks = 0
	Settings.apply()
