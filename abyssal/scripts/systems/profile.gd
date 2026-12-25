extends Node
## 영구 저장 데이터: 금화, 장비, 숙련도, 도감. user://profile.json에 보관한다.

signal changed()

## 1: 지역과 유물이 없던 저장본. _apply가 빈 값을 채워 읽는다.
## 2: 열린 세계를 걷던 저장본. SaveMove가 세계에 쓴 것을 돌려준다.
const VERSION := 3
const BAG_SIZE := 48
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
## 한 번이라도 얻은 방어구. 세트 도감에 쓴다.
var gear_found: Array[String] = []
## 업적용 누적 횟수: secrets, events, parries, specials, dismantled, upgrades, flawless
## 오늘의 판: 날짜 -> 그날의 첫 판. 하다 만 판의 책갈피. 직업을 빌려 입는 동안 본래의 직업
var daily: Dictionary = {}
var day_page := ""
var own_class := ""
var _fair := {}
var totals: Dictionary = {}
## 보상을 받은 의뢰 id
var claimed: Array[String] = []
## 최근 탐험 기록. 새것이 앞에 온다.
var history: Array[Dictionary] = []
## 끝없는 심연 기록. 직업 id -> {wave, kills, time}
var endless: Dictionary = {}
## 이어지는 한 판의 기록: 직업 -> {runs, wins, best, time}, 그리고 이겨 본 운명 "fate:이름" -> 횟수
var descent: Dictionary = {}
## 내려가던 길 (Bookmark가 읽고 쓴다)
var bookmark := ""
## 패첩 (CardBook): 증강의 이름 -> {runs, wins, best}
var cards: Dictionary = {}
## 첫걸음 안내를 마쳤는가.
var coached := false
## 이어지는 한 판에서 고른 밤 (Night). 직업이 아직 열지 못한 밤이면 연 데까지만 쓴다.
var night := 0
## 옛길에서 고른 난이도. Run.DIFFICULTIES의 순서.
var difficulty := 1
## 악몽으로 돌파한 지역 id -> 횟수
var nightmares: Dictionary = {}
## 장비를 분해해 얻는 조각.
var shards := 0
## 재료 id -> 개수
var materials: Dictionary = {}
## 직업 id -> {본 장면 이름: 1, "mind": 마음의 기울기}. 이어지는 한 판에서 이긴 "지역.won"은 2로 적는다.
var story: Dictionary = {}
## 심연에서 건져 다음 판에 가져갈 것 (Angling.TABLE의 이름)
var haul := ""
## 마지막으로 낚시한 때의 runs. 한 판에 한 번만 던진다.
var angled := -1
## 야영지에 처음 닿은 날 하론이 읽어 줄 글.
var letter := ""
## 직업 -> 그 여정에 함께하는 다른 주인공
var fellows: Dictionary = {}
## 다음 탐험에 걸 맹약. Vow.TABLE의 이름.
var vows: Array[StringName] = []
## 지역 id -> 맹약을 걸고 돌파한 가장 큰 무게
var vow_best: Dictionary = {}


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
	gear_found.clear()
	totals = {}
	claimed.clear()
	history.clear()
	endless = {}
	cards = {}
	descent = {}
	bookmark = ""
	day_page = ""
	daily = {}
	own_class = ""
	shards = 0
	materials = {}
	coached = false
	difficulty = 1
	night = 0
	nightmares = {}
	haul = ""
	angled = -1
	letter = ""
	vows.clear()
	vow_best = {}
	fellows = {}
	story = {}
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


## 오늘의 판: 정해진 직업을 잠깐 빌려 입는다. 끝나면 take_back으로 본래의 직업으로 돌아온다.
func lend(id: StringName) -> void:
	if own_class == "":
		own_class = String(class_id)
	select_class(id)


func take_back() -> void:
	if own_class == "":
		return
	var back := StringName(own_class)
	own_class = ""
	select_class(back)
	save()


## 겨루는 데 쓰는 장비. 오늘의 판에서는 누구나 그 직업의 처음 장비로 겨룬다.
func wielded() -> Dictionary:
	if not (Run.active and Run.daily):
		return equipped
	if _fair.get("class") != class_id:
		_fair = {"class": class_id, "kit": start_kit(class_id)}
	return _fair.kit


## 그 직업의 처음 장비. 언제 만들어도 똑같다.
func start_kit(id: StringName) -> Dictionary:
	var kit := {}
	var rng := RandomNumberGenerator.new()
	for base in Database.player_class(id).start_items:
		rng.seed = hash(base)
		kit[Database.item(base).slot] = ItemFactory.create(base, 0, rng)
	return kit


## 처음 고른 직업에는 시작 장비를 준다.
func _open_loadout() -> void:
	if not loadouts.has(String(class_id)):
		var kit := {}
		for base in Database.player_class(class_id).start_items:
			kit[Database.item(base).slot] = ItemFactory.create(base, 0, RandomNumberGenerator.new())
		loadouts[String(class_id)] = kit
	equipped = loadouts[String(class_id)]


## 임시 파일에 쓰고, 다시 읽어 온전한지 확인한 뒤에만 바꿔 넣는다. 직전 저장본은 .bak으로 남긴다.
func save() -> bool:
	var data := {"version": VERSION, "class": class_id, "gold": gold, "bag": bag, "loadouts": loadouts, "mastery": mastery, "codex": codex, "runs": runs, "wins": wins, "region_clears": region_clears, "pages": pages, "shards": shards, "looks": looks, "relics": relics_found, "gear": gear_found, "totals": totals, "claimed": claimed, "history": history, "endless": endless, "descent": descent, "bookmark": bookmark, "day_page": day_page, "daily": daily, "own_class": own_class, "cards": cards, "materials": materials, "coached": coached, "difficulty": difficulty, "night": night, "nightmares": nightmares, "story": story, "fellows": fellows, "vows": vows, "vow_best": vow_best, "haul": haul, "angled": angled, "letter": letter}
	var temp := path + ".tmp"
	var text := JSON.stringify(data, "\t")
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return _save_failed(FileAccess.get_open_error())
	file.store_string(text)
	file.flush()
	var trouble := file.get_error()
	file.close()
	# 저장 공간이 모자라면 잘린 파일이 남는다. 그대로 바꾸면 기록을 잃는다.
	if trouble != OK or FileAccess.get_file_as_string(temp) != text:
		return _save_failed(trouble if trouble != OK else ERR_FILE_CORRUPT)
	# 지금 파일이 멀쩡할 때만 예비본을 새로 쓴다.
	if FileAccess.file_exists(path) and _read(path):
		DirAccess.copy_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(temp, path) == OK


func _save_failed(error: Error) -> bool:
	push_error("저장 실패: %s" % error_string(error))
	Events.toast.emit("저장하지 못했다. 저장 공간을 확인해 달라", null, Color(1.0, 0.5, 0.4))
	return false


func _read(file_path: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(file_path)) == OK and json.data is Dictionary:
		return json.data
	return {}


func load_from_disk() -> bool:
	exists = false
	for candidate: String in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var data := _read(candidate)
		if data and _apply(data):
			var old := int(data.version)
			if old < VERSION and not FileAccess.file_exists("%s.v%d" % [path, old]):
				# 옮기기 전의 저장본을 그대로 남겨 둔다.
				DirAccess.copy_absolute(candidate, "%s.v%d" % [path, old])
			exists = true
			changed.emit()
			return true
		push_warning("저장 파일을 읽을 수 없음: %s" % candidate)
		# 새 게임이 덮어쓰기 전에 원본을 따로 남겨 되살릴 수 있게 한다.
		DirAccess.copy_absolute(candidate, candidate + ".broken")
	return false


## 앱이 내려가거나 창이 닫힐 때 거점에서 바꾼 것을 잃지 않는다.
func _notification(what: int) -> void:
	if exists and what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST]:
		save()


## 손상된 저장본에서 형식이 다른 값이 나와도 멈추지 않게 한다.
func _map(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _list(value: Variant) -> Array:
	return value if value is Array else []


func _apply(data: Dictionary) -> bool:
	var version := int(data.get("version", 0))
	if version < 1 or version > VERSION:
		return false
	# 오늘의 판을 하다가 꺼졌으면 빌려 입은 직업을 벗고 본래의 직업으로 돌아온다.
	var own := str(data.get("own_class", ""))
	own_class = ""
	class_id = StringName(own if own else str(data.get("class", "knight")))
	if Database.player_class(class_id) == null:
		class_id = &"knight"
	gold = int(data.get("gold", 0))
	runs = int(data.get("runs", 0))
	wins = int(data.get("wins", 0))
	mastery = _ints(_map(data.get("mastery")))
	codex = _ints(_map(data.get("codex")))
	region_clears = _ints(_map(data.get("region_clears")))
	# 지역이 하나뿐이던 때의 승리는 모두 지하묘지 돌파다.
	if version == 1 and wins > 0:
		region_clears = {"crypt": wins}
	# 안내가 생기기 전의 저장본은 이미 해 본 사람의 것이다.
	coached = bool(data.get("coached", runs > 0))
	difficulty = clampi(int(data.get("difficulty", 1)), 0, Run.DIFFICULTIES.size() - 1)
	nightmares = _ints(_map(data.get("nightmares")))
	shards = int(data.get("shards", 0))
	materials = _ints(_map(data.get("materials")))
	haul = str(data.get("haul", ""))
	angled = int(data.get("angled", -1))
	letter = str(data.get("letter", ""))
	vows.clear()
	for vow: Variant in _list(data.get("vows")):
		if Vow.TABLE.has(StringName(str(vow))) and not vows.has(StringName(str(vow))):
			vows.append(StringName(str(vow)))
	vow_best = _ints(_map(data.get("vow_best")))
	fellows = {}
	var walkers := _map(data.get("fellows"))
	for who: Variant in walkers:
		if FellowData.of(StringName(str(walkers[who]))):
			fellows[str(who)] = str(walkers[who])
	story = {}
	var told := _map(data.get("story"))
	for owner_class: String in told:
		story[owner_class] = _ints(_map(told[owner_class]))
	pages.clear()
	for page: Variant in _list(data.get("pages")):
		pages.append(String(page))
	totals = _ints(_map(data.get("totals")))
	relics_found.clear()
	for relic: Variant in _list(data.get("relics")):
		relics_found.append(String(relic))
	gear_found.clear()
	for piece: Variant in _list(data.get("gear")):
		gear_found.append(String(piece))
	claimed.clear()
	for done: Variant in _list(data.get("claimed")):
		claimed.append(String(done))
	history.clear()
	for raw_entry: Variant in _list(data.get("history")):
		var entry := _map(raw_entry)
		history.append({"region": String(entry.get("region", "crypt")), "class": String(entry.get("class", "knight")), "victory": bool(entry.get("victory", false)), "time": int(entry.get("time", 0)), "kills": int(entry.get("kills", 0)), "gold": int(entry.get("gold", 0)), "level": int(entry.get("level", 1)), "wave": int(entry.get("wave", 0)), "difficulty": clampi(int(entry.get("difficulty", 1)), 0, Run.DIFFICULTIES.size() - 1), "night": int(entry.get("night", 0))})
	endless = {}
	var records: Dictionary = _map(data.get("endless"))
	for owner_class: String in records:
		endless[owner_class] = _ints(_map(records[owner_class]))
	bookmark = str(data.get("bookmark", ""))
	day_page = str(data.get("day_page", ""))
	daily = {}
	var days := _map(data.get("daily"))
	for day: String in days:
		var one := _map(days[day]).duplicate()
		var trail := _list(one.get("trail")).map(func(lost: Variant) -> int: return int(lost) if lost is float or lost is int else 0)
		one.erase("trail")
		daily[day] = _ints(one)
		for key: String in ["step", "won", "time", "draws", "jackpots", "best"]:
			daily[day].get_or_add(key, 0)
		daily[day].trail = trail
	descent = {}
	var journeys := _map(data.get("descent"))
	for owner_class: String in journeys:
		descent[owner_class] = _ints(_map(journeys[owner_class]))
	# 밤이 생기기 전에 이긴 직업은 첫째 밤이 열려 있다. '이야기'로 하던 이는 그대로 이야기에서 잇는다.
	if data.has("night"):
		night = clampi(int(data.night), Night.STORY, Night.MAX)
	else:
		night = Night.STORY if difficulty == 0 else 0
		for mine: Dictionary in descent.values():
			if mine.get("wins", 0) > 0:
				mine.deep = 1
	cards = {}
	var pack := _map(data.get("cards"))
	for key: String in pack:
		cards[key] = _ints(_map(pack[key]))
	# 뽑은 횟수를 세기 전의 저장본: 패첩에 적힌 판 수만큼은 뽑은 것이다.
	if not totals.has("draws") and cards:
		totals.draws = cards.values().reduce(func(sum: int, one: Dictionary) -> int: return sum + int(one.get("runs", 0)), 0)
		totals.bets = totals.get("bets_won", 0)
	looks = {}
	var saved_looks: Dictionary = _map(data.get("looks"))
	for owner_class: String in saved_looks:
		looks[owner_class] = {}
		var picks := _map(saved_looks[owner_class])
		for slot: String in picks:
			if Database.table("cosmetics").has(StringName(str(picks[slot]))):
				looks[owner_class][slot] = str(picks[slot])
	bag.clear()
	for raw: Variant in _list(data.get("bag")):
		var item := _clean_item(_map(raw))
		if item:
			bag.append(item)
	loadouts = {}
	# 직업이 하나뿐이던 저장본은 equipped만 가지고 있다.
	var saved: Dictionary = _map(data.get("loadouts", {String(class_id): _map(data.get("equipped"))}))
	for owner_class: String in saved:
		loadouts[owner_class] = {}
		var kit := _map(saved[owner_class])
		for slot: String in kit:
			var item := _clean_item(_map(kit[slot]))
			if item and ItemFactory.SLOTS.has(slot):
				loadouts[owner_class][slot] = item
	_open_loadout()
	if version < VERSION:
		var back := SaveMove.refund(data)
		gold += back.gold
		shards += back.shards
		for id: String in back.materials:
			materials[id] = materials.get(id, 0) + back.materials[id]
		letter = SaveMove.letter(back)
	return true


## JSON은 정수를 실수로 바꾸므로 되돌리고, 사라진 아이템은 버린다.
func _clean_item(raw: Dictionary) -> Dictionary:
	if Database.item(StringName(str(raw.get("base", "")))) == null:
		return {}
	var effect: String = raw.get("effect", "")
	# 실수 파싱 오차를 없애기 위해 생성할 때와 같은 단위로 맞춘다.
	var affixes := {}
	var saved := _map(raw.get("affixes"))
	for stat: String in saved:
		if Stats.INFO.has(StringName(stat)):
			affixes[stat] = snappedf(float(saved[stat]), 0.001)
	var imprint := str(raw.get("imprint", ""))
	return {"uid": str(raw.get("uid", "%x" % randi())), "base": raw.base, "rarity": clampi(int(raw.get("rarity", 0)), 0, 5), "upgrade": int(raw.get("upgrade", 0)), "affixes": affixes, "effect": effect if Database.boon(effect) else "", "fav": bool(raw.get("fav", false)), "imprint": imprint if Database.table("materials").has(StringName(imprint)) else ""}


func _ints(raw: Dictionary) -> Dictionary:
	var out := {}
	for key: String in raw:
		out[key] = int(raw[key])
	return out


# --- 이야기 ---

func has_seen(scene: String, id: StringName = class_id) -> bool:
	return story.get(String(id), {}).get(scene, 0) > 0


func see(scene: String) -> void:
	story.get_or_add(String(class_id), {})[scene] = 1


## 옛길을 걸어서 이긴 지역인가. 이어지는 한 판에서만 이겼으면 그 길의 이야기는 아직 남아 있다.
func has_walked(region: StringName) -> bool:
	return story.get(String(class_id), {}).get("%s.won" % region, 0) == 1


## 이어지는 한 판에서 그 지역의 주인을 이겼다.
func fell_lord(region: StringName) -> void:
	region_clears[String(region)] = region_clears.get(String(region), 0) + 1
	if not has_seen("%s.won" % region):
		story.get_or_add(String(class_id), {})["%s.won" % region] = 2


## 고른 대답이 마음을 기울인다. 0보다 크면 빛, 작으면 어둠이다.
func lean(amount: int) -> void:
	var tale: Dictionary = story.get_or_add(String(class_id), {})
	tale["mind"] = tale.get("mind", 0) + amount


func mind() -> int:
	return story.get(String(class_id), {}).get("mind", 0)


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
	if ItemFactory.data(item).slot in PlayerLook.SLOT_PARTS and not gear_found.has(item.base):
		gear_found.append(item.base)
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


func add_material(id: StringName, amount: int) -> void:
	materials[String(id)] = materials.get(String(id), 0) + amount
	changed.emit()


func can_pay(cost: Dictionary) -> bool:
	return cost and gold >= cost.gold and cost.materials.keys().all(func(id: String) -> bool: return materials.get(id, 0) >= cost.materials[id])


func _pay(cost: Dictionary) -> void:
	gold -= cost.gold
	for id: String in cost.materials:
		materials[id] -= cost.materials[id]


func promote(item: Dictionary) -> bool:
	var cost := ItemFactory.promote_cost(item)
	if not can_pay(cost):
		return false
	_pay(cost)
	ItemFactory.promote(item, RandomNumberGenerator.new())
	tally("promotions")
	changed.emit()
	return true


func imprint(item: Dictionary, material: MaterialData) -> bool:
	var cost := ItemFactory.imprint_cost(item, material)
	if ItemFactory.data(item).slot == "relic" or item.get("imprint", "") == String(material.id) or not can_pay(cost):
		return false
	_pay(cost)
	item.imprint = String(material.id)
	tally("imprints")
	changed.emit()
	return true


func sell(item: Dictionary) -> bool:
	var index := bag.find(item)
	if index < 0 or item.get("fav", false):
		return false
	bag.remove_at(index)
	gold += ItemFactory.sell_price(item)
	tally("sold")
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
		return item.rarity <= max_rarity and not item.get("fav", false) and item.upgrade == 0 and not item.get("imprint", "") and ItemFactory.data(item).slot != "relic" and not is_better(item))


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
	if Run.difficulty == Run.NIGHTMARE:
		nightmares[String(region)] = nightmares.get(String(region), 0) + 1


## 맹약의 무게를 새긴다. 새 기록이면 참.
func record_vow(region: StringName, weight: int) -> bool:
	tally("vows")
	if weight <= vow_best.get(String(region), 0):
		return false
	vow_best[String(region)] = weight
	return true


func record_kill(enemy_id: StringName) -> void:
	codex[String(enemy_id)] = codex.get(String(enemy_id), 0) + 1


## 장비와 숙련도에서 오는 능력치 합.
func permanent_mods() -> Dictionary:
	var total := {}
	var kit := wielded()
	for slot: String in kit:
		Stats.merge(total, ItemFactory.mods(kit[slot]))
	Stats.merge(total, SetData.mods_of(kit))
	if kit != equipped:
		return total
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


func descent_record(id: StringName = class_id) -> Dictionary:
	return descent.get(String(id), {})


func descent_runs() -> int:
	return descent.values().reduce(func(sum: int, one: Dictionary) -> int: return sum + int(one.get("runs", 0)), 0)


func descent_wins() -> int:
	return descent.values().reduce(func(sum: int, one: Dictionary) -> int: return sum + int(one.get("wins", 0)), 0)


## 어느 직업으로든 한 판에 가장 깊이 내려간 걸음.
func descent_depth() -> int:
	return descent.values().reduce(func(best: int, one: Dictionary) -> int: return maxi(best, int(one.get("best", 0))), 0)


## 이겨 본 운명의 가짓수.
func fates_won() -> int:
	var seen := {}
	for one: Dictionary in descent.values():
		for key: String in one:
			if key.begins_with("fate:"):
				seen[key] = true
	return seen.size()


## 이 직업이 고를 수 있는 가장 깊은 밤. 혼자와 둘을 따로 센다.
func open_night(pair := false, whose: StringName = class_id) -> int:
	return mini(descent_record(whose).get("deep2" if pair else "deep", 0), Night.MAX)


## 어느 직업으로든 이겨 본 가장 깊은 밤. 혼자든 둘이든. 본래의 심연까지만 이겼으면 0이다.
func deepest_night() -> int:
	return descent.values().reduce(func(best: int, one: Dictionary) -> int: return maxi(best, maxi(int(one.get("deep", 0)), int(one.get("deep2", 0))) - 1), 0)


## 지금 직업으로 내려가면 맞을 밤.
func night_now(pair := false) -> int:
	return mini(night, open_night(pair))


## 한 판을 적는다. 더 깊이 갔거나 더 빨리 끝냈으면 참.
func record_descent(steps: int, time: int, victory: bool, destiny: StringName, whose: StringName = class_id, on := 0, pair := false) -> bool:
	var mine: Dictionary = descent.get_or_add(String(whose), {})
	var better: bool = steps > mine.get("best", 0) or victory and time < mine.get("time", 1 << 30)
	mine.runs = mine.get("runs", 0) + 1
	mine.best = maxi(mine.get("best", 0), steps)
	if victory:
		mine.wins = mine.get("wins", 0) + 1
		mine.time = mini(mine.get("time", 1 << 30), time)
		var key_deep := "deep2" if pair else "deep"
		mine[key_deep] = maxi(mine.get(key_deep, 0), on + 1)
		if destiny:
			var key := "fate:" + String(destiny)
			mine[key] = mine.get(key, 0) + 1
	return better


## 새 기록이면 true. 같은 물결이면 처치 수로 겨룬다.
func record_endless(wave: int, kills: int, time: int) -> bool:
	var old: Dictionary = endless.get(String(class_id), {})
	if wave < old.get("wave", 0) or (wave == old.get("wave", 0) and kills <= old.get("kills", 0)):
		return false
	endless[String(class_id)] = {"wave": wave, "kills": kills, "time": time}
	return wave > 0
