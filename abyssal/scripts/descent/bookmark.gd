class_name Bookmark
## 이어지는 한 판의 책갈피. 걸음마다 판을 통째로 적어 두어, 꺼졌다 켜도 그 걸음부터 잇는다.
## 형식이 정확히 돌아오도록 글자로 바꿔 저장본 안에 넣는다. 혼자 내려갈 때만 쓴다.

const FORMAT := 1
## 버리고 새로 내려갈 때 돌려주는 금화의 몫. 쓰러졌을 때와 같다.
const FORFEIT := 0.5
## 적지 않는 것: 펴 놓은 카드는 데이터 덩어리라 뽑기 전으로 돌아간다. 덱은 시드에서 다시 나온다.
const SKIP: Array[String] = ["board", "extra", "absent"]


## 지금 걸음을 적는다. at_doors면 싸움을 이기고 문 앞에 서 있다.
static func write(stage: DescentStage, at_doors: bool) -> void:
	if stage.shared or not Run.active or stage.player.is_dead or not Run.fortune.board.is_empty():
		return
	var fate := {}
	for entry in Run.fortune.get_property_list():
		if entry.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and entry.name not in SKIP:
			fate[entry.name] = Run.fortune.get(entry.name)
	var drops := []
	for drop in stage.get_tree().get_nodes_in_group(&"drops"):
		if drop is ItemDrop:
			drops.append(drop.item)
	var page := {
		"format": FORMAT, "daily": Run.daily, "class": Profile.class_id, "difficulty": Run.difficulty, "night": Run.night, "seed": Run.run_seed,
		"wave": stage.wave, "door": stage.door, "at_doors": at_doors, "won": stage.won, "laws": stage.laws,
		"destiny": Run.destiny, "level": Run.level, "gold": Run.gold, "boons": Run.boons, "met": Run.met, "loot": Run.loot, "pacts": Run.pacts,
		"materials": Run.materials, "stats": Run.stats, "income": Run.income, "fate": fate, "drops": drops,
		"body": stage.player.health / stage.player.max_health,
		"dice": [Run.rng.state, stage._loot_rng.state, stage._law_rng.state],
	}
	var text := Marshalls.raw_to_base64(var_to_bytes(page))
	if Run.daily:
		Profile.day_page = text
	else:
		Profile.bookmark = text
	Profile.save()


## 적어 둔 것. 없거나 읽을 수 없으면 빈 것. day면 오늘의 판의 책갈피다. 여느 판의 것과 따로 꽂힌다.
static func read(day := false) -> Dictionary:
	var text := Profile.day_page if day else Profile.bookmark
	if text == "":
		return {}
	var raw := Marshalls.base64_to_raw(text)
	var page: Variant = bytes_to_var(raw) if raw.size() > 8 else null
	if page is not Dictionary or page.get("format", 0) != FORMAT or Database.player_class(page.get("class", &"")) == null:
		return {}
	# 판이 바뀌어 사라진 능력이나 장비가 있으면 그것만 뺀다.
	for id: StringName in page.boons.keys():
		if not Database.table("boons").has(id):
			page.boons.erase(id)
	page.get_or_add("daily", "")
	return page


static func exists(day := false) -> bool:
	return not read(day).is_empty()


## 한 줄로: 어디까지 내려왔는가.
static func line(page: Dictionary) -> String:
	var step: int = page.wave + (0 if page.at_doors else 1)
	var fate: String = "" if page.destiny == &"" else "   ·   " + Destiny.TABLE[page.destiny].name
	var night: int = page.get("night", 0)
	return "%s   ·   %s   %d걸음%s%s" % [Database.player_class(page["class"]).display_name, DescentPlan.act_name(DescentPlan.act_of(step)), step, "" if night == 0 else "   ·   " + Night.title(night), fate]


static func clear(day := false) -> void:
	if day:
		Profile.day_page = ""
	else:
		Profile.bookmark = ""


## 내려가던 길을 버린다. 쓰러진 것과 같이 센다.
static func forfeit(day := false) -> void:
	var page := read(day)
	clear(day)
	if page.is_empty():
		return
	Profile.gold += int(page.gold * (1.0 if page.won else FORFEIT))
	Profile.record_descent(page.wave, int(page.stats.time), page.won, page.destiny, page["class"], Night.STORY if page.difficulty == 0 or page.daily else page.get("night", 0))
	if page.daily:
		Daily.settle(page.daily, page.wave, page.won, int(page.stats.time), page.fate.get("tally", {}), page.stats.get("trail", []))
	var met: Array[String] = []
	met.assign(page.get("met", []))
	CardBook.write(met, {}, page.wave, false)
	Profile.save()


## 적어 둔 대로 판을 되살린다. 몸은 무대가 선 뒤에 restore_body가 맞춘다.
static func open(stage: DescentStage, page: Dictionary) -> void:
	Run.begin(page.seed)
	Run.difficulty = page.difficulty
	Run.night = page.get("night", 0)
	Run.destiny = page.destiny
	Run.level = page.level
	Run.gold = page.gold
	Run.boons.assign(page.boons)
	Run.met.assign(page.get("met", page.boons.keys().map(func(id: StringName) -> String: return String(id))))
	Run.loot.assign(page.loot)
	Run.pacts.assign(page.pacts)
	Run.materials = page.materials
	Run.stats.merge(page.stats, true)
	Run.income = page.income
	for key: String in page.fate:
		if key in Run.fortune and typeof(Run.fortune.get(key)) == typeof(page.fate[key]):
			if page.fate[key] is Array:
				Run.fortune.get(key).assign(page.fate[key])
			elif page.fate[key] is Dictionary:
				# 예전 판에서 적은 것에는 새로 생긴 칸이 없다.
				Run.fortune.get(key).merge(page.fate[key], true)
			else:
				Run.fortune.set(key, page.fate[key])
	Run.rng.state = page.dice[0]
	stage._loot_rng.state = page.dice[1]
	stage._law_rng.state = page.dice[2]
	stage.wave = page.wave
	stage.door = page.door
	stage.won = page.won
	stage.laws.assign(page.laws)


static func restore_body(stage: DescentStage, page: Dictionary) -> void:
	var player := stage.player
	player.mending = pow(0.6, stage.laws.get(&"thirst", 0)) * (Destiny.PACT_MEND if Run.destiny == &"pact" else 1.0)
	player.refresh_stats()
	player.health = maxf(1.0, player.max_health * page.body)
	player.health_changed.emit(player.health, player.max_health)
	for item: Dictionary in page.drops:
		Run.add_item(item)
	Run.fortune.changed.emit()
	Run.boons_changed.emit()
