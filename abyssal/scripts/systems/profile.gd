extends Node
## 영구 저장 데이터: 금화, 장비, 숙련도, 도감. user://profile.json에 보관한다.

signal changed()

## 1: 지역과 유물이 없던 저장본. _apply가 빈 값을 채워 읽는다.
const VERSION := 2
const BAG_SIZE := 40
const MASTERY_STEP := 150
const HISTORY_SIZE := 12

var path := "user://profile.json"
var exists := false
var class_id: StringName = &"knight"
var gold := 0
var bag: Array[Dictionary] = []
## 현재 직업의 장비. loadouts[class_id]와 같은 사전을 가리킨다.
var equipped: Dictionary = {}
var loadouts: Dictionary = {}
var mastery: Dictionary = {}
var codex: Dictionary = {}
var runs := 0
var wins := 0
## 지역 id -> 돌파 횟수
var region_clears: Dictionary = {}
## 찾은 기록 조각 id
var pages: Array[String] = []
## 직업 id -> {외형 슬롯: 외형 id}
var looks: Dictionary = {}
## 한 번이라도 손에 넣은 유물 id
var relics_found: Array[String] = []
## 업적용 누적 횟수: secrets, events, parries, specials, dismantled, upgrades, flawless
var totals: Dictionary = {}
## 보상을 받은 의뢰 id
var claimed: Array[String] = []
## 최근 탐험 기록. 새것이 앞에 온다.
var history: Array[Dictionary] = []
## 끝없는 심연 기록. 직업 id -> {wave, kills, time}
var endless: Dictionary = {}
## 장비를 분해해 얻는 조각.
var shards := 0


func _ready() -> void:
	load_from_disk()


func reset(first_class: StringName = &"knight") -> void:
	exists = true
	class_id = first_class
	gold = 0
	bag.clear()
	loadouts = {}
	_open_loadout()
	mastery = {}
	codex = {}
	runs = 0
	wins = 0
	region_clears = {}
	pages.clear()
	looks = {}
	relics_found.clear()
	totals = {}
	claimed.clear()
	history.clear()
	endless = {}
	shards = 0
	save()
	changed.emit()


## 직업을 바꾼다. 가방과 금화는 공유하고, 장비와 숙련도는 직업마다 따로 둔다.
func select_class(id: StringName) -> void:
	if id == class_id or Database.player_class(id) == null:
		return
	class_id = id
	_open_loadout()
	save()
	changed.emit()


## 처음 고른 직업에는 시작 장비를 준다.
func _open_loadout() -> void:
	if not loadouts.has(String(class_id)):
		var kit := {}
		for base in Database.player_class(class_id).start_items:
			kit[Database.item(base).slot] = ItemFactory.create(base, 0, RandomNumberGenerator.new())
		loadouts[String(class_id)] = kit
	equipped = loadouts[String(class_id)]


## 임시 파일에 쓴 뒤 교체하고 직전 저장본을 .bak으로 남긴다.
func save() -> bool:
	var data := {"version": VERSION, "class": class_id, "gold": gold, "bag": bag, "loadouts": loadouts, "mastery": mastery, "codex": codex, "runs": runs, "wins": wins, "region_clears": region_clears, "pages": pages, "shards": shards, "looks": looks, "relics": relics_found, "totals": totals, "claimed": claimed, "history": history, "endless": endless}
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_error("저장 실패: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(temp, path) == OK


func load_from_disk() -> bool:
	exists = false
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(candidate)) == OK and json.data is Dictionary and _apply(json.data):
			exists = true
			changed.emit()
			return true
		push_warning("저장 파일을 읽을 수 없음: %s" % candidate)
	return false


func _apply(data: Dictionary) -> bool:
	var version := int(data.get("version", 0))
	if version < 1 or version > VERSION:
		return false
	class_id = StringName(data.get("class", "knight"))
	if Database.player_class(class_id) == null:
		class_id = &"knight"
	gold = int(data.get("gold", 0))
	runs = int(data.get("runs", 0))
	wins = int(data.get("wins", 0))
	mastery = _ints(data.get("mastery", {}))
	codex = _ints(data.get("codex", {}))
	region_clears = _ints(data.get("region_clears", {}))
	# 지역이 하나뿐이던 때의 승리는 모두 지하묘지 돌파다.
	if version == 1 and wins > 0:
		region_clears = {"crypt": wins}
	shards = int(data.get("shards", 0))
	pages.clear()
	for page: Variant in data.get("pages", []):
		pages.append(String(page))
	totals = _ints(data.get("totals", {}))
	relics_found.clear()
	for relic: Variant in data.get("relics", []):
		relics_found.append(String(relic))
	claimed.clear()
	for done: Variant in data.get("claimed", []):
		claimed.append(String(done))
	history.clear()
	for entry: Dictionary in data.get("history", []):
		history.append({"region": String(entry.get("region", "crypt")), "class": String(entry.get("class", "knight")), "victory": bool(entry.get("victory", false)), "time": int(entry.get("time", 0)), "kills": int(entry.get("kills", 0)), "gold": int(entry.get("gold", 0)), "level": int(entry.get("level", 1)), "wave": int(entry.get("wave", 0))})
	endless = {}
	var records: Dictionary = data.get("endless", {})
	for owner_class: String in records:
		endless[owner_class] = _ints(records[owner_class])
	looks = {}
	var saved_looks: Dictionary = data.get("looks", {})
	for owner_class: String in saved_looks:
		looks[owner_class] = {}
		for slot: String in saved_looks[owner_class]:
			if Database.table("cosmetics").has(StringName(saved_looks[owner_class][slot])):
				looks[owner_class][slot] = String(saved_looks[owner_class][slot])
	bag.clear()
	for raw: Dictionary in data.get("bag", []):
		var item := _clean_item(raw)
		if item:
			bag.append(item)
	loadouts = {}
	# 직업이 하나뿐이던 저장본은 equipped만 가지고 있다.
	var saved: Dictionary = data.get("loadouts", {String(class_id): data.get("equipped", {})})
	for owner_class: String in saved:
		loadouts[owner_class] = {}
		for slot: String in saved[owner_class]:
			var item := _clean_item(saved[owner_class][slot])
			if item and ItemFactory.SLOTS.has(slot):
				loadouts[owner_class][slot] = item
	_open_loadout()
	return true


## JSON은 정수를 실수로 바꾸므로 되돌리고, 사라진 아이템은 버린다.
func _clean_item(raw: Dictionary) -> Dictionary:
	if Database.item(raw.get("base", "")) == null:
		return {}
	var effect: String = raw.get("effect", "")
	# 실수 파싱 오차를 없애기 위해 생성할 때와 같은 단위로 맞춘다.
	var affixes := {}
	for stat: String in raw.get("affixes", {}):
		affixes[stat] = snappedf(raw.affixes[stat], 0.001)
	return {"uid": raw.uid, "base": raw.base, "rarity": clampi(int(raw.rarity), 0, 5), "upgrade": int(raw.get("upgrade", 0)), "affixes": affixes, "effect": effect if Database.boon(effect) else "", "fav": bool(raw.get("fav", false))}


func _ints(raw: Dictionary) -> Dictionary:
	var out := {}
	for key: String in raw:
		out[key] = int(raw[key])
	return out


# --- 외형과 기록 ---

func looks_of(id: StringName) -> Dictionary:
	return looks.get(String(id), {})


## 외형을 고른다. null이면 그 자리를 비운다. 잠긴 외형은 고를 수 없다.
func set_look(id: StringName, slot: String, pick: CosmeticData) -> bool:
	if pick and (not pick.is_unlocked() or pick.slot != slot or (pick.class_id and pick.class_id != id)):
		return false
	var worn: Dictionary = looks.get_or_add(String(id), {})
	if pick:
		worn[slot] = String(pick.id)
	else:
		worn.erase(slot)
	changed.emit()
	return true


func tally(key: String, amount := 1) -> void:
	totals[key] = totals.get(key, 0) + amount


## 끝낸 의뢰의 보상을 받는다.
func claim(goal: AchievementData) -> bool:
	if not goal.is_done() or goal.is_claimed():
		return false
	claimed.append(String(goal.id))
	gold += goal.gold
	shards += goal.shards
	save()
	changed.emit()
	return true


func record_run(entry: Dictionary) -> void:
	history.push_front(entry)
	history.resize(mini(history.size(), HISTORY_SIZE))


# --- 장비 ---

func add_item(item: Dictionary) -> bool:
	if bag.size() >= BAG_SIZE:
		return false
	bag.append(item)
	if ItemFactory.data(item).slot == "relic" and not relics_found.has(item.base):
		relics_found.append(item.base)
	changed.emit()
	return true


func slot_for(item: Dictionary) -> String:
	var slot := ItemFactory.data(item).slot
	if slot != "ring":
		return slot
	return "ring_2" if equipped.has("ring_1") and not equipped.has("ring_2") else "ring_1"


func can_equip(item: Dictionary) -> bool:
	return ItemFactory.usable_by(ItemFactory.data(item), class_id)


func equip(item: Dictionary) -> void:
	var index := bag.find(item)
	if index < 0 or not can_equip(item):
		return
	var slot := slot_for(item)
	bag.remove_at(index)
	if equipped.has(slot):
		bag.insert(index, equipped[slot])
	equipped[slot] = item
	changed.emit()


func unequip(slot: String) -> bool:
	if not equipped.has(slot) or bag.size() >= BAG_SIZE:
		return false
	bag.append(equipped[slot])
	equipped.erase(slot)
	changed.emit()
	return true


## 가방과 모든 직업의 장비를 통틀어 가지고 있는가.
func owns(base: StringName) -> bool:
	if bag.any(func(item: Dictionary) -> bool: return item.base == String(base)):
		return true
	return loadouts.values().any(func(kit: Dictionary) -> bool:
		return kit.values().any(func(item: Dictionary) -> bool: return item.base == String(base)))


func dismantle(item: Dictionary) -> int:
	var index := bag.find(item)
	if index < 0 or item.get("fav", false):
		return 0
	bag.remove_at(index)
	var gained := ItemFactory.shard_value(item)
	shards += gained
	tally("dismantled")
	changed.emit()
	return gained


func reroll(item: Dictionary) -> bool:
	var cost := ItemFactory.reroll_cost(item)
	if shards < cost or item.affixes.is_empty():
		return false
	shards -= cost
	ItemFactory.reroll(item, RandomNumberGenerator.new())
	changed.emit()
	return true


func sell(item: Dictionary) -> bool:
	var index := bag.find(item)
	if index < 0 or item.get("fav", false):
		return false
	bag.remove_at(index)
	gold += ItemFactory.sell_price(item)
	changed.emit()
	return true


## 입고 있는 장비가 실제로 놓인 자리. 반지는 두 자리라 직접 찾는다.
func worn_slot(item: Dictionary) -> String:
	for slot: String in equipped:
		if equipped[slot].uid == item.uid:
			return slot
	return ""


## 지금 그 자리의 장비보다 나은가. 비어 있으면 무엇이든 낫다.
func is_better(item: Dictionary) -> bool:
	if not can_equip(item):
		return false
	var worn: Dictionary = equipped.get(slot_for(item), {})
	return worn.is_empty() or ItemFactory.score(item) > ItemFactory.score(worn)


## 한꺼번에 분해해도 되는 장비.
func junk(max_rarity: int) -> Array[Dictionary]:
	return bag.filter(func(item: Dictionary) -> bool:
		return item.rarity <= max_rarity and not item.get("fav", false) and item.upgrade == 0 and ItemFactory.data(item).slot != "relic" and not is_better(item))


## mode: rarity, score, slot. 같은 값이면 전투력이 높은 것이 앞에 온다.
func sort_bag(mode: String) -> void:
	var order := ["weapon", "helmet", "armor", "gloves", "boots", "necklace", "ring", "relic"]
	var key := func(item: Dictionary) -> float:
		var score := ItemFactory.score(item)
		match mode:
			"rarity": return item.rarity * 100000.0 + score
			"slot": return -order.find(ItemFactory.data(item).slot) * 100000.0 + score
		return score
	bag.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return key.call(a) > key.call(b))
	changed.emit()


func upgrade(item: Dictionary) -> bool:
	var cost := ItemFactory.upgrade_cost(item)
	if gold < cost or item.upgrade >= ItemFactory.MAX_UPGRADE:
		return false
	gold -= cost
	item.upgrade += 1
	tally("upgrades")
	changed.emit()
	return true


# --- 숙련도와 도감 ---

func add_mastery(amount: int) -> void:
	mastery[String(class_id)] = mastery.get(String(class_id), 0) + amount


func mastery_level(id := class_id) -> int:
	# 필요 경험치가 단계마다 MASTERY_STEP씩 늘어난다.
	var left: int = mastery.get(String(id), 0)
	var rank := 1
	while left >= MASTERY_STEP * rank:
		left -= MASTERY_STEP * rank
		rank += 1
	return rank


## 다음 숙련도까지 (모은 양, 필요한 양).
func mastery_progress() -> Vector2i:
	var left: int = mastery.get(String(class_id), 0)
	var rank := mastery_level()
	return Vector2i(left - MASTERY_STEP * rank * (rank - 1) / 2, MASTERY_STEP * rank)


func record_clear(region: StringName) -> void:
	region_clears[String(region)] = region_clears.get(String(region), 0) + 1


func record_kill(enemy_id: StringName) -> void:
	codex[String(enemy_id)] = codex.get(String(enemy_id), 0) + 1


## 장비와 숙련도에서 오는 능력치 합.
func permanent_mods() -> Dictionary:
	var total := {}
	for slot: String in equipped:
		Stats.merge(total, ItemFactory.mods(equipped[slot]))
	var rank := mastery_level() - 1
	Stats.merge(total, {&"max_health": 4.0, &"attack": 0.5}, rank)
	return total


func add_page(id: StringName) -> void:
	if not pages.has(String(id)):
		pages.append(String(id))
		save()


# --- 끝없는 심연 ---

func best_wave(id: StringName = &"") -> int:
	if id:
		return endless.get(String(id), {}).get("wave", 0)
	var best := 0
	for record: Dictionary in endless.values():
		best = maxi(best, record.get("wave", 0))
	return best


## 새 기록이면 true. 같은 물결이면 처치 수로 겨룬다.
func record_endless(wave: int, kills: int, time: int) -> bool:
	var old: Dictionary = endless.get(String(class_id), {})
	if wave < old.get("wave", 0) or (wave == old.get("wave", 0) and kills <= old.get("kills", 0)):
		return false
	endless[String(class_id)] = {"wave": wave, "kills": kills, "time": time}
	return wave > 0
