class_name Vow
## 심연의 맹약. 이미 돌파한 던전에 스스로 거는 제약이다. 무거울수록 얻는 것이 많다.

const TABLE := {
	&"iron": {"name": "단단한 밤", "text": "적의 체력 +25%", "weight": 1, "icon": preload("res://assets/icons/abdominal-armor.svg"), "color": Color(0.75, 0.8, 0.95)},
	&"drought": {"name": "마른 샘", "text": "받는 회복이 절반이 된다", "weight": 1, "icon": preload("res://assets/icons/droplets.svg"), "color": Color(0.9, 0.35, 0.5)},
	&"narrow": {"name": "좁은 길", "text": "한 번에 두 장만 나오고, 다시 굴릴 수 없다. 잭팟도 없다", "weight": 1, "icon": preload("res://assets/icons/funnel.svg"), "color": Color(0.6, 0.85, 1.0)},
	&"edge": {"name": "날 선 어둠", "text": "적의 공격 +30%", "weight": 2, "icon": preload("res://assets/icons/serrated-slash.svg"), "color": Color(1.0, 0.4, 0.3)},
	&"haste": {"name": "급한 발", "text": "적이 20% 빠르고, 덜 쉰다", "weight": 2, "icon": preload("res://assets/icons/fire-dash.svg"), "color": Color(0.55, 1.0, 0.6)},
	&"named": {"name": "이름난 적", "text": "전투방마다 특수 정예가 섞인다", "weight": 2, "icon": preload("res://assets/icons/horned-helm.svg"), "color": Color(0.9, 0.7, 1.0)},
	&"more": {"name": "그치지 않는 물결", "text": "전투방마다 한 무리가 더 온다", "weight": 2, "icon": preload("res://assets/icons/wave-strike.svg"), "color": Color(0.45, 0.8, 1.0)},
	&"cracked": {"name": "금 간 등불", "text": "내 최대 체력 -30%", "weight": 2, "icon": preload("res://assets/icons/heart-drop.svg"), "color": Color(1.0, 0.45, 0.45)},
	&"wrath": {"name": "왕의 격노", "text": "이곳의 주인이 다른 왕의 기술 셋을 함께 쓴다. 체력 +20%", "weight": 3, "icon": preload("res://assets/icons/crown.svg"), "color": Color(1.0, 0.8, 0.35)},
	&"draft": {"name": "지워진 초고", "text": "이곳의 주인 대신, 묵영이 그리다 지운 초고가 나선다", "weight": 3, "icon": preload("res://assets/icons/book-cover.svg"), "color": Color(0.95, 0.88, 0.76)},
	&"call": {"name": "깊은 부름", "text": "적과 보상이 내가 돌파한 가장 깊은 곳을 따른다", "weight": 3, "icon": preload("res://assets/icons/vortex.svg"), "color": Color(0.75, 0.5, 1.0)},
}
## 무게 하나마다 늘어나는 것.
const GOLD := 0.08
const LUCK := 0.06
const SHARDS := 4
## 무리가 하나 더 와도 혼이 너무 앞서 가지 않게 한다.
const MORE_SOULS := 0.72
const BORROWED := 3
## 깊은 부름: 두 곳의 배율 차이를 얼마나 얹는가. 얕은 곳은 방이 적어 혼이 덜 모이므로 혼을 더 준다.
const CALL_SHARE := 1.0
const CALL_SOULS := 1.3


## 차례로 돌파해 온 곳 가운데 가장 깊은 곳. 건너뛰어 이긴 곳은 앞이 이어질 때 센다.
static func deepest() -> RegionData:
	var best: RegionData
	for region in RegionData.ordered():
		if Profile.region_clears.get(String(region.id), 0) == 0:
			break
		best = region
	return best


## 이 던전에서 뜻이 있는 맹약인가. 가장 깊은 곳에서는 더 깊은 부름이 없고, 초고는 진짜 주인을 이겨 본 이에게만 보인다.
static func fits(id: StringName, region: StringName) -> bool:
	if id == &"draft":
		return Profile.has_seen("%s.won" % region)
	return id != &"call" or deepest() != null and deepest().order > Database.region(region).order


static func fitting(region: StringName) -> Array[StringName]:
	return Profile.vows.filter(func(id: StringName) -> bool: return fits(id, region))


static func weight_of(list: Array) -> int:
	var total := 0
	for id: StringName in list:
		total += TABLE[id].weight
	return total


static func heaviest() -> int:
	return weight_of(TABLE.keys())


## 이 던전에서 맹약을 걸 수 있는가.
static func can_swear(region: StringName) -> bool:
	return region != Run.ENDLESS and region != Run.DESCENT and Profile.region_clears.get(String(region), 0) > 0


static func on(id: StringName) -> bool:
	return Run.active and Run.vows.has(id)


static func weight() -> int:
	return weight_of(Run.vows)


static func reward_text(total: int) -> String:
	return "금화 +%d%%    좋은 장비 +%d%%    돌파하면 조각 +%d" % [roundi(total * GOLD * 100.0), roundi(total * LUCK * 100.0), total * SHARDS] if total else "맹약이 없다. 걸수록 얻는 것이 늘어난다"


## 얻는 것의 기준이 되는 지역.
static func reward_region() -> RegionData:
	if Run.is_descent():
		return deepest() if deepest() else Database.region(&"crypt")
	return deepest() if on(&"call") else Run.region()


## 태어난 적에게 맹약의 무게를 얹는다.
static func burden(enemy: Enemy) -> void:
	if on(&"call"):
		var here := Run.region()
		var far := deepest()
		enemy.empower(pow(far.enemy_health / here.enemy_health, CALL_SHARE), pow(far.enemy_attack / here.enemy_attack, CALL_SHARE))
	if on(&"iron"):
		enemy.empower(1.25, 1.0)
	if on(&"edge"):
		enemy.empower(1.0, 1.3)
	if on(&"haste"):
		enemy.stride *= 1.2
		enemy.pause_scale *= 0.78
	if on(&"wrath") and enemy is Boss:
		enemy.empower(1.2, 1.0)


## 격노한 주인은 다른 왕의 기술까지 부른다.
static func enrage(boss: EnemyData) -> EnemyData:
	if not on(&"wrath"):
		return boss
	var rng := RandomNumberGenerator.new()
	rng.seed = Run.run_seed ^ 0x40a7
	return WavePlan.mix(boss, WavePlan.monsters(&"", EnemyData.Rank.BOSS, EnemyData.Rank.FINAL_BOSS), rng, BORROWED)
