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
	print("TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


## 게임 안에 있는 것보다 많은 양을 요구하는 조건이 없어야 한다.
func test_goals_reachable() -> void:
	var count := func(table: String, filter: Callable) -> int: return Database.table(table).values().filter(filter).size()
	var limits := {&"clear_all": RegionData.ordered().size(), &"classes": Database.table("classes").size(), &"species": Database.table("enemies").size(),
		&"pages": Database.table("pages").size(), &"relics": count.call("items", func(i: ItemData) -> bool: return i.slot == "relic")}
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
				var gear := PlayerLook.GEAR.has(item.look if item.look else item.id) or item.show_nodes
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
	Profile.record_run({"region": "frost", "class": "mage", "victory": true, "time": 200, "kills": 30, "gold": 88, "level": 5})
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
