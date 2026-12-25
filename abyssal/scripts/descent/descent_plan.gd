class_name DescentPlan
extends WavePlan
## 이어지는 한 판의 한 걸음. 시드와 걸음, 고른 문만으로 정해지므로 시험할 수 있다.
## 막 셋을 내려간다. 한 막은 싸움 넷과 그곳의 주인 하나이고, 맨 아래에 끝의 목소리가 있다.
## 그 아래로도 갈 수 있다. 거기부터는 끝나는 곳이 없다.

const ACTS: Array[Array] = [[&"crypt", &"frost"], [&"sunken", &"void", &"ash"], [&"grove", &"ink"]]
const FIGHTS := 4
const PACE := FIGHTS + 1
## 끝의 목소리가 있는 걸음.
const LAST := 3 * PACE + 1
const LAST_PLACE := &"origin"

## 걸음마다 적이 얼마나 단단하고(체력) 아픈가(공격). 막의 첫 걸음마다 한 번씩 껑충 뛴다.
## 뽑은 능력은 2막에서 가장 빨리 늘어난다. 고른 비율로 올렸을 때는 2막이 싱겁고 3막 끝이 절벽이었다.
const TOUGH: Array[float] = [1.3, 1.5, 1.85, 2.2, 2.6, 4.2, 5.0, 6.0, 7.0, 7.7, 8.8, 10.2, 11.8, 13.0, 13.8, 17.0]
const SHARP: Array[float] = [1.15, 1.28, 1.45, 1.65, 1.95, 2.8, 3.05, 3.25, 3.4, 3.5, 3.55, 3.7, 3.82, 3.9, 3.95, 4.0]
## 끝을 지나면 한 걸음마다 이만큼씩 더해 간다.
const TOUGH_BEYOND := 1.31
const SHARP_BEYOND := 1.1
const CURSE := Vector2(1.35, 1.25)
const FINAL := Vector2(1.3, 1.08)
## 정예. 1막에서는 덧붙는 세기 없이 정예 자신만 나온다. 카드 서너 장으로 만나기 때문이다.
const GUARD := Vector2(1.25, 1.1)
const GUARD_FIRST := Vector2(1.0, 0.9)
## 둘이 내려가면 무리마다 하나씩 더 오고, 이만큼 더 세다. 적의 체력에는 Coop.TOUGH도 곱해진다.
## 처음 몇 걸음은 서로 나눌 능력이 적으니 가볍게 시작해 2막의 가운데에 다 찬다.
const PAIR_FIRST := Vector2(1.2, 1.35)
const PAIR := Vector2(2.0, 1.9)
const PAIR_FULL := 8

var act := 0
## 이 막에서 몇 번째인가. 1부터.
var place := 1
var elite := false
var cursed := false
## 적마다 떨구는 혼에 곱한다. 적이 더 와도 혼은 늘지 않게 할 때 쓴다.
var bounty := 1.0
## 이 걸음에 홀로 겨루는 그늘. 없으면 빈 이름.
var shade: StringName = &""


## 이번 판에 지날 세 지역.
static func route(run_seed: int) -> Array[StringName]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, "route"])
	var picked: Array[StringName] = []
	for places in ACTS:
		picked.append(places[rng.randi() % places.size()])
	return picked


static func act_of(step: int) -> int:
	return (step - 1) / PACE if step < LAST else 3 if step == LAST else 4 + (step - LAST - 1) / PACE


static func place_of(step: int) -> int:
	return (step - 1) % PACE + 1 if step < LAST else PACE if step == LAST else (step - LAST - 1) % PACE + 1


## 그 지역의 주인이 기다리는 걸음인가.
static func is_lord(step: int) -> bool:
	return place_of(step) == PACE


static func region_of(step: int, run_seed: int) -> RegionData:
	var act_index := act_of(step)
	if act_index < 3:
		return Database.region(route(run_seed)[act_index])
	if act_index == 3:
		return Database.region(LAST_PLACE)
	return theme_of((act_index - 4) * BOSS_EVERY + 1, run_seed)


static func toughness(step: int) -> float:
	return TOUGH[clampi(step, 1, LAST) - 1] * pow(TOUGH_BEYOND, maxi(0, step - LAST))


static func sharpness(step: int) -> float:
	return SHARP[clampi(step, 1, LAST) - 1] * pow(SHARP_BEYOND, maxi(0, step - LAST))


static func plan_step(step: int, run_seed: int, hard := false, curse := false, pair := false) -> DescentPlan:
	var plan := DescentPlan.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, "step", step])
	plan.number = step
	plan.act = act_of(step)
	plan.place = place_of(step)
	plan.theme = region_of(step, run_seed)
	plan.health = toughness(step)
	plan.attack = sharpness(step)
	plan.boss = is_lord(step)
	plan.elite = hard and not plan.boss
	plan.cursed = curse and not plan.boss
	if plan.cursed:
		plan.health *= CURSE.x
		plan.attack *= CURSE.y
	if plan.elite:
		var guard := GUARD_FIRST if plan.act == 0 else GUARD
		plan.health *= guard.x
		plan.attack *= guard.y
	if pair:
		var both := PAIR_FIRST.lerp(PAIR, clampf((step - 1.0) / (PAIR_FULL - 1.0), 0.0, 1.0))
		plan.health *= both.x
		plan.attack *= both.y
	if plan.boss:
		plan.health *= plan.theme.boss_health * (FINAL.x if step == LAST else 1.0)
		plan.attack *= FINAL.y if step == LAST else 1.0
		plan._add_encounter("boss", rng)
		return plan
	plan.affix_chance = 0.5 if plan.cursed else 0.35 if plan.elite else 0.0 if step <= 2 else 0.12
	if plan.elite:
		plan._add_encounter("elite", rng)
		plan._reinforce(rng)
	elif plan.place >= 3 and rng.randf() < 0.5:
		# 가끔은 그 지역의 것과 다른 지역의 것이 섞여, 성격이 뚜렷한 싸움이 온다.
		plan.kind = rng.randi_range(1, Kind.size() - 1) as Kind
		plan.number = plan.act * 4 + plan.place
		plan._add_hordes(rng, 0)
		plan.number = step
	else:
		plan._add_encounter("combat", rng)
		for i in mini(1 + plan.act, 2):
			plan._reinforce(rng)
	if pair:
		for group in plan.groups:
			var common := group.filter(func(e: EnemyData) -> bool: return e.rank < EnemyData.Rank.ELITE)
			if common:
				group.append(common[rng.randi() % common.size()])
	plan._add_places_gimmicks(rng)
	return plan


## 무리 대신 그늘 하나와 겨룬다.
func haunt(id: StringName) -> void:
	shade = id
	kind = Kind.HORDE
	groups = [[Foil.data_of(id)]]
	gimmicks.clear()
	affix_chance = 0.0


func _add_encounter(sort: String, rng: RandomNumberGenerator) -> void:
	for wave: Array in EncounterData.pick(sort, place if act < 4 else PACE, rng, [], theme.id).waves():
		groups.append(wave.duplicate())


## 뒤이어 오는 무리.
func _reinforce(rng: RandomNumberGenerator) -> void:
	var local := monsters(theme.id, EnemyData.Rank.NORMAL, EnemyData.Rank.ENHANCED)
	var late: Array = []
	for i in 3 + mini(act / 2, 2):
		late.append(local[rng.randi() % local.size()])
	groups.append(late)


func _add_places_gimmicks(rng: RandomNumberGenerator) -> void:
	var options: Array[StringName] = []
	for index in maxi(theme.stages, 1):
		for id: StringName in theme.gimmicks_of(index):
			if not options.has(id):
				options.append(id)
	var count := (0 if number <= 2 else 1) + int(kind == Kind.STORM) + int(act >= 4)
	while gimmicks.size() < count and options:
		gimmicks.append(options.pop_at(rng.randi() % options.size()))
	var others := RoomGimmick.KINDS.keys()
	while gimmicks.size() < count:
		var id: StringName = others[rng.randi() % others.size()]
		if not gimmicks.has(id):
			gimmicks.append(id)


## 막의 이름.
static func act_name(index: int) -> String:
	return "%d막" % (index + 1) if index < 3 else "끝" if index == 3 else "끝 아래 %d층" % (index - 3)


func title() -> String:
	if boss:
		return theme.boss_title
	if shade:
		return StoryData.of(shade).foil
	var line: String = TITLES[kind] if kind != Kind.HORDE else "정예가 길을 막는다" if elite else theme.room_name(DungeonLayout.RoomType.COMBAT)
	return "저주  ·  " + line if cursed else line
