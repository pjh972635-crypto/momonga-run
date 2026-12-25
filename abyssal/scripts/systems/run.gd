extends Node
## 현재 탐험의 상태(던전 레벨, 능력, 획득품). 던전을 벗어나면 사라진다.

signal leveled_up(level: int)
signal boons_changed()
signal loot_gained(item: Dictionary)
signal gold_changed()

const DEATH_GOLD_LOSS := 0.5
const ENDLESS := &"endless"
const DESCENT := &"descent"
## 한 판에서 빌드를 완성할 수 있게 혼을 넉넉히 준다.
const SOUL_BOOST := 1.35
## 이어지는 한 판은 싸움이 많다. 뽑을 것이 다 떨어지지 않게 조금 덜 준다.
const DESCENT_SOULS := 0.85
## 이어지는 한 판은 싸움이 많아 금화가 쏟아진다. 던전 하나를 다녀온 것보다 조금 많게 맞춘다.
const DESCENT_GOLD := 0.4
const ECHO := {&"attack_pct": 0.03, &"max_health": 8.0}

const NIGHTMARE := 2
## 적의 체력·공격과 얻는 금화·장비의 배율. 가운데가 기준이다. 끝없는 심연은 언제나 가운데로 한다.
const DIFFICULTIES: Array[Dictionary] = [
	{"name": "이야기", "note": "적이 덜 아프고 빨리 쓰러진다. 금화가 조금 적다", "health": 0.8, "attack": 0.6, "gold": 0.85, "luck": 0.0},
	{"name": "모험", "note": "본래의 심연", "health": 1.0, "attack": 1.0, "gold": 1.0, "luck": 0.0},
	{"name": "악몽", "note": "적이 훨씬 단단하고 아프다. 금화와 좋은 장비가 늘어난다", "health": 1.35, "attack": 1.4, "gold": 1.5, "luck": 0.5},
]

var active := false
## 이번 판의 운명 (Destiny.TABLE의 이름). 없으면 빈 이름
var destiny: StringName = &""
## 심연에서 건져 온 덤: 오늘의 운명을 이만큼 더 편다.
var more_fates := 0
## 이번 탐험의 난이도. 들어갈 때 정해져 도중에 바뀌지 않는다.
var difficulty := 1
## 이어지는 한 판의 밤 (Night). 다른 탐험에서는 0이다.
var night := 0
## 오늘의 판이면 그 날짜. 여느 판에서는 비어 있다.
var daily := ""
## 다음 탐험에서 갈 지역. 야영지의 지도에서 고른다.
var region_id: StringName = &"crypt"
var run_seed := 0
## 뽑을 때마다 하나씩 자란다.
var level := 1
var gold := 0
## 혼과 뽑기판, 운.
var fortune := Fortune.new()
var boons: Dictionary[StringName, int] = {}
## 이번 판에서 한 번이라도 가졌던 증강과 깨운 융합 (CardBook의 이름)
var met: Array[String] = []
var loot: Array[Dictionary] = []
## 사건에서 얻은 축복과 저주: {name, mods}
var pacts: Array[Dictionary] = []
## 이번에 모은 재료: id -> 개수
var materials := {}
var stats := {}
## 금화가 어디서 왔는지: 이름 -> 합계
var income := {}
var rng := RandomNumberGenerator.new()

## 탐험을 시작할 때 이미 열려 있던 외형과 끝낸 의뢰.
## 이번 도전 전의 끝없는 심연 최고 물결.
var best_before := 0

var _open_before: Array[StringName] = []
var _done_before: Array[StringName] = []
## 판을 시작할 때 잠겨 있던 것과 고를 수 있던 운명. 판이 도는 동안에는 바뀌지 않는다.
var _sealed_before: Dictionary[StringName, bool] = {}
var open_fates: Array[StringName] = []


## 직업 이야기의 첫 무대인가. 탐험으로 세지 않는다.
var tale := false
## 둘이 함께 떠난 탐험인가. 도중에 헤어져도 그대로다.
var shared := false
## 이번 탐험에 건 맹약 (Vow.TABLE의 이름)
var vows: Array[StringName] = []
## 함께 내려온 다른 주인공. 혼자면 빈 이름
var fellow: StringName = &""


## plan은 협동에서 방을 연 쪽이 정한 것: {difficulty, vows}
func begin(new_seed := 0, plan := {}) -> void:
	active = true
	tale = false
	shared = not plan.is_empty()
	difficulty = 1 if is_endless() else clampi(plan.get("difficulty", Profile.difficulty), 0, DIFFICULTIES.size() - 1)
	night = 0
	if is_descent():
		set_night(Daily.night_of(daily) if daily else plan.get("night", Profile.night_now(shared)))
	else:
		daily = ""
	run_seed = new_seed if new_seed != 0 else randi_range(1, 0x7fffffff)
	rng.seed = run_seed ^ 0x5eed
	level = 1
	gold = 0
	fellow = &"" if is_endless() or is_descent() or plan else FellowData.chosen()
	vows.clear()
	if plan:
		vows.assign(plan.vows)
	elif Vow.can_swear(region_id):
		vows = Vow.fitting(region_id)
	destiny = &""
	more_fates = 0
	fortune = Fortune.new()
	_sealed_before = Unlocks.sealed()
	open_fates = Unlocks.fates()
	# 오늘의 판은 누구에게나 같아야 하므로 잠긴 카드도 섞는다.
	var none: Dictionary[StringName, bool] = {}
	fortune.absent = Deck.missing(run_seed, none if daily else _sealed_before)
	fortune.drew.connect(_grow)
	fortune.hit_jackpot.connect(Coop.on_jackpot)
	if vows.has(&"narrow"):
		fortune.dice = 0
		fortune.seats = 2
	boons.clear()
	met.clear()
	loot.clear()
	pacts.clear()
	income = {}
	materials = {}
	stats = {"kills": 0, "damage_taken": 0.0, "parries": 0, "time": 0.0, "best_hit": 0.0, "rooms": 0, "rooms_total": 0, "secrets": 0, "events": 0, "specials": 0, "flawless": 0, "trials": 0, "counters": 0, "share": {}, "cards": {}, "trail": []}
	best_before = Profile.best_wave(Profile.class_id)
	_open_before = CosmeticData.unlocked_ids()
	_done_before = _done_goals()


func _done_goals() -> Array[StringName]:
	var ids: Array[StringName] = []
	for goal in AchievementData.all():
		if goal.is_done():
			ids.append(goal.id)
	return ids


## 내가 준 피해를 온 곳마다 모은다. 책갈피에 그대로 적히도록 열쇠는 모두 글이다.
func share_damage(origin: StringName, card: StringName, amount: float) -> void:
	stats.share[String(origin)] = stats.share.get(String(origin), 0.0) + amount
	if card:
		stats.cards[String(card)] = stats.cards.get(String(card), 0.0) + amount


## 이어지는 한 판은 난이도 대신 밤을 쓴다. 그 아래 한 칸이 '이야기'다.
func set_night(to: int) -> void:
	night = clampi(to, 0, Night.MAX)
	difficulty = 0 if to < 0 else 1


func rules() -> Dictionary:
	return DIFFICULTIES[difficulty]


func region() -> RegionData:
	return Database.region(region_id)


func add_pact(title: String, mods: Dictionary) -> void:
	pacts.append({"name": title, "mods": mods})
	boons_changed.emit()


## 더 고를 능력이 없으면 남은 힘이 몸에 스민다.
func echo_power(times: int) -> void:
	const NAME := "심연의 잔향"
	for pact in pacts:
		if pact.name == NAME:
			for key: StringName in pact.mods:
				pact.mods[key] += ECHO[key] * times
			boons_changed.emit()
			return
	var mods := {}
	for key: StringName in ECHO:
		mods[key] = ECHO[key] * times
	add_pact(NAME, mods)


func is_endless() -> bool:
	return region_id == ENDLESS


## 세 막을 이어서 내려가는 판인가.
func is_descent() -> bool:
	return region_id == DESCENT


## 쓰러진 적의 혼을 거둔다.
func add_souls(amount: int) -> void:
	if active:
		fortune.gain(roundi(amount * region().xp_mult * SOUL_BOOST * (DESCENT_SOULS if is_descent() else 1.0) * (Vow.CALL_SOULS if Vow.on(&"call") else 1.0) * (1.0 + fortune.sum(&"souls"))))


func _grow() -> void:
	level += 1
	leveled_up.emit(level)


func add_gold(amount: int, source := "사건") -> void:
	var gained := roundi(amount * Vow.reward_region().gold_mult * rules().gold * (DESCENT_GOLD * (1.0 + Night.GOLD * night) if is_descent() else 1.0) * (1.0 + Vow.GOLD * Vow.weight()) * (FellowData.SHARE if fellow else 1.0)) if amount > 0 else amount
	gold += gained
	income[source] = income.get(source, 0) + gained
	gold_changed.emit()


func add_boon(id: StringName) -> void:
	boons[id] = boons.get(id, 0) + 1
	if not met.has(String(id)):
		met.append(String(id))
	for fusion in FusionData.of(Profile.class_id):
		if fusion.is_awake(boons) and not met.has(CardBook.fusion_key(fusion)):
			met.append(CardBook.fusion_key(fusion))
	boons_changed.emit()


func drop_boon(id: StringName) -> void:
	boons[id] -= 1
	if boons[id] <= 0:
		boons.erase(id)
	boons_changed.emit()


## 장비는 줍는 즉시 영구 보관함에 들어간다. 설정에 따라 바로 입거나 분해한다.
func add_item(item: Dictionary) -> bool:
	if _scrap(item):
		return true
	if not Profile.add_item(item):
		return false
	loot.append(item)
	loot_gained.emit(item)
	var empty := not Profile.equipped.has(Profile.slot_for(item))
	if (Settings.values.auto_equip >= 1 and empty and Profile.can_equip(item)) or (Settings.values.auto_equip == 2 and ItemFactory.data(item).slot != "relic" and Profile.is_better(item)):
		Profile.equip(item)
		Events.toast.emit("바로 장착했다", ItemFactory.data(item).icon, Color(0.6, 0.95, 0.7))
	return true


## 재료는 줍는 즉시 보관함에 들어간다.
func add_material(id: StringName, amount: int) -> void:
	materials[String(id)] = materials.get(String(id), 0) + amount
	Profile.add_material(id, amount)


func _scrap(item: Dictionary) -> bool:
	if item.rarity >= Settings.values.auto_dismantle or ItemFactory.data(item).slot == "relic" or Profile.is_better(item):
		return false
	var gained := ItemFactory.shard_value(item)
	Profile.shards += gained
	Profile.tally("dismantled")
	Events.toast.emit("%s 분해   조각 +%d" % [ItemFactory.title(item), gained], ItemFactory.data(item).icon, Color(0.7, 0.75, 0.85))
	return true


## 탐험을 정산하고 결과를 돌려준다. 사망 시 금화 절반을 잃는다.
func finish(victory: bool) -> Dictionary:
	if not active:
		return {}
	active = false
	if tale:
		return {}
	var kept := gold if victory or is_endless() else int(gold * (1.0 - DEATH_GOLD_LOSS))
	var mastery := int(stats.kills) * 4 + int(stats.rooms) * 10 + (120 if victory and not is_endless() else 0)
	Profile.gold += kept
	Profile.add_mastery(mastery)
	Profile.runs += 1
	var wave := int(stats.rooms)
	var reward := 0
	var record := is_endless() and wave > best_before
	var first := false
	var opened := 0
	var official := false
	if is_endless():
		Profile.record_endless(wave, int(stats.kills), int(stats.time))
	if is_descent():
		first = victory and Profile.descent_record().get("wins", 0) == 0
		var before := Profile.open_night(shared)
		record = Profile.record_descent(wave, int(stats.time), victory, destiny, Profile.class_id, Night.STORY if difficulty == 0 or daily else night, shared)
		opened = Profile.open_night(shared) if Profile.open_night(shared) > before else 0
		if not shared:
			Bookmark.clear(daily != "")
		if daily:
			official = Daily.settle(daily, wave, victory, int(stats.time), fortune.tally, stats.trail)
	if victory and not is_endless():
		Profile.wins += 1
		if not is_descent():
			Profile.record_clear(region_id)
		if fellow:
			FellowData.of(fellow).add_win()
			Profile.tally("fellow_wins")
		if vows:
			reward = Vow.weight() * Vow.SHARDS
			Profile.shards += reward
			Profile.record_vow(region_id, Vow.weight())
	for key: String in ["secrets", "events", "parries", "specials", "flawless", "trials", "counters"]:
		if stats[key]:
			Profile.tally(key, int(stats[key]))
	for key: String in ["draws", "redraws", "jackpots", "bets", "bets_won", "forges"]:
		if fortune.tally[key]:
			Profile.tally(key, int(fortune.tally[key]))
	if fortune.tally.bets > fortune.tally.bets_won:
		Profile.tally("bets_lost", int(fortune.tally.bets - fortune.tally.bets_won))
	var held := {}
	for id in boons:
		held[String(id)] = true
	for fusion in FusionData.of(Profile.class_id):
		if fusion.is_awake(boons):
			held[CardBook.fusion_key(fusion)] = true
	var fresh := CardBook.write(met, held, wave if is_descent() else 0, victory and is_descent())
	Profile.record_run({"region": String(region_id), "class": String(Profile.class_id), "victory": victory, "time": int(stats.time), "kills": int(stats.kills), "gold": kept, "level": level, "wave": wave if is_endless() or is_descent() else 0, "difficulty": difficulty, "night": night})
	Profile.save()
	var looks := CosmeticData.unlocked_ids().filter(func(id: StringName) -> bool: return not _open_before.has(id))
	var goals := _done_goals().filter(func(id: StringName) -> bool: return not _done_before.has(id))
	var unsealed := _sealed_before.keys().filter(Unlocks.is_open)
	return {"cards": fresh, "unsealed": unsealed, "daily": daily, "official": official, "looks": looks, "goals": goals, "region": region_id, "difficulty": difficulty, "night": night, "opened": opened, "victory": victory, "gold_found": gold, "gold_kept": kept, "mastery": mastery, "level": level, "fortune": fortune.tally.duplicate(), "luck": fortune.luck, "loot": loot.duplicate(), "materials": materials.duplicate(), "stats": stats.duplicate(), "wave": wave if is_endless() or is_descent() else 0, "record": record, "first": first, "destiny": destiny, "boons": boons.duplicate(), "vow": Vow.weight(), "vow_shards": reward}
