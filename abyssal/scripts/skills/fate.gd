class_name Fate
extends RefCounted
## 뽑기의 규칙과 확률. 게임의 화면과 만 판 모의(tests/fate_sim)가 같은 것을 쓴다.
## 여기 적힌 확률은 모두 화면에 그대로 보여 준다. 몰래 바꾸는 확률은 없다.

const CARDS := 3
const LUCK_MAX := 10
## 운 0과 운 10에서 등급이 나올 무게(%). 사이는 고르게 잇는다.
const LOW: Array[float] = [50.0, 32.0, 15.0, 2.7, 0.3]
const HIGH: Array[float] = [14.0, 25.0, 41.0, 16.0, 4.0]
## 전설 없이 이만큼 뽑으면 다음 뽑기에 전설 이상이 한 장 반드시 있다.
const PITY := 10
## 걸기가 성공해 한 등급 오를 확률. 신화는 걸 수 없다.
const RAISE: Array[float] = [0.6, 0.45, 0.3, 0.12]
## 운 하나가 걸기와 대박에 더하는 확률.
const LUCKY := 0.01
## 같은 등급 몇 개를 합쳐 한 등급 위 하나를 만드는가.
const MERGE := 3
## 합성이 두 등급을 뛸 확률.
const LEAP := 0.1
## 뽑기 값: 처음, 그리고 뽑을 때마다 오르는 만큼.
const DRAW_FIRST := 24
const DRAW_STEP := 6
## 녹이면 돌아오는 혼. 걸다가 깨지면 절반만 남는다.
const WORTH: Array[int] = [8, 14, 24, 60, 150]
## 운을 다루는 증강 (계열 fate)의 값.
const UPSIDE := 3.0
const WHEEL := 2.0
const WHEEL_TOP := 0.95
const HOPE := 4
const NET := 0.5
const MIMIC := 0.3
const SPARE := 0.3
## 증강을 담는 칸. 쌓인 것은 쌓인 만큼 센다.
const ROOM := 12


static func odds(luck: int) -> PackedFloat32Array:
	var t := clampf(float(luck) / LUCK_MAX, 0.0, 1.0)
	var out: PackedFloat32Array = []
	for tier in LOW.size():
		out.append(lerpf(LOW[tier], HIGH[tier], t))
	return out


## 이번 판에서 done번 뽑은 뒤 다음 뽑기의 값.
static func draw_cost(done: int, step := DRAW_STEP, rate := 1.0) -> int:
	return ceili((DRAW_FIRST + done * step) * rate)


static func luck_cost(luck: int) -> int:
	return 50 + luck * 30


## 한 장만 다시 굴리는 값. 같은 판에서 거듭할수록 비싸진다.
static func redraw_cost(price: int, times: int) -> int:
	return ceili(price * 0.9 * pow(1.7, times))


static func raise_chance(tier: int, luck: int) -> float:
	return RAISE[tier] + LUCKY * luck if tier < RAISE.size() else 0.0


static func leap_chance(luck: int) -> float:
	return LEAP + LUCKY * luck


static func shard(tier: int) -> int:
	return WORTH[tier] / 2


## 세 장의 색이 모두 같은가.
static func is_jackpot(cards: Array[BoonData]) -> bool:
	return cards.size() >= CARDS and cards.all(func(b: BoonData) -> bool: return b.tier == cards[0].tier)


## 두 장이 같은 색일 때, 남은 한 장이 그 색으로 나올 확률.
static func jackpot_chance(tier: int, luck: int) -> float:
	return odds(luck)[tier] / 100.0


static func units(owned: Dictionary) -> int:
	var total := 0
	for id: StringName in owned:
		total += owned[id]
	return total


## 이 등급에서 새로 얻을 수 있는 것들.
static func pool(owned: Dictionary, effects: Dictionary, player_class: StringName, except: Array[BoonData] = []) -> Array[BoonData]:
	var found: Array[BoonData] = []
	for boon: BoonData in Database.table("boons").values():
		if boon.relic or owned.get(boon.id, 0) >= boon.max_stacks or except.has(boon):
			continue
		if boon.requires and not effects.has(boon.requires) or boon.asks and not Run.fortune.grants(boon.asks):
			continue
		if boon.classes and not boon.classes.has(player_class):
			continue
		found.append(boon)
	return found


## 등급을 먼저 정하고, 그 등급 안에서 지금 빌드에 맞는 것을 조금 더 자주 고른다. 남은 것이 없으면 null.
static func roll(from: Array[BoonData], owned: Dictionary, chances: PackedFloat32Array, rng: RandomNumberGenerator, least := 0) -> BoonData:
	if from.is_empty():
		return null
	var top: int = from.map(func(b: BoonData) -> int: return b.tier).max()
	var bar := mini(least, top)
	var weights: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0, 0.0]
	for boon in from:
		if boon.tier >= bar:
			weights[boon.tier] = chances[boon.tier]
	if weights == PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0]):
		# 이 운으로는 나오지 않는 등급만 남았다.
		weights[bar] = 1.0
		for tier in range(bar, 5):
			if from.any(func(b: BoonData) -> bool: return b.tier == tier):
				weights = [0.0, 0.0, 0.0, 0.0, 0.0]
				weights[tier] = 1.0
				break
	return fit(from, rng.rand_weighted(weights), owned, rng)


## 그 등급 하나.
static func fit(from: Array[BoonData], tier: int, owned: Dictionary, rng: RandomNumberGenerator, tag := &"") -> BoonData:
	var tags := {}
	for id: StringName in owned:
		for one in Database.boon(id).tags:
			tags[one] = true
	var some: Array[BoonData] = []
	var weights: PackedFloat32Array = []
	for boon in from:
		if boon.tier != tier or tag and not boon.tags.has(tag):
			continue
		var affinity := 2.2 if boon.tags.any(func(t: StringName) -> bool: return tags.has(t)) else 1.0
		some.append(boon)
		weights.append(boon.weight * affinity * (BoonData.CLASS_WEIGHT if boon.classes else 1.0))
	return some[rng.rand_weighted(weights)] if some else null


## 세 장을 편다. sure가 참이면 한 장은 전설 이상이다.
static func deal(owned: Dictionary, effects: Dictionary, player_class: StringName, rng: RandomNumberGenerator, luck: int, sure := false, count := CARDS, bar := 0, lift := 0) -> Array[BoonData]:
	var cards: Array[BoonData] = []
	var seat := rng.randi() % count if sure else -1
	for i in count:
		var card := roll(pool(owned, effects, player_class, cards), owned, odds(luck), rng, BoonData.Tier.LEGENDARY if i == seat else bar)
		if card and lift:
			card = raised(card, owned, effects, player_class, rng, lift, cards)
		if card:
			cards.append(card)
	return cards


## 나온 장을 몇 등급 위의 것으로 바꾼다. 위에 남은 것이 없으면 그대로.
static func raised(card: BoonData, owned: Dictionary, effects: Dictionary, player_class: StringName, rng: RandomNumberGenerator, lift: int, except: Array[BoonData] = []) -> BoonData:
	var from := pool(owned, effects, player_class, except)
	for tier in range(mini(card.tier + lift, BoonData.Tier.MYTHIC), card.tier, -1):
		var next := fit(from, tier, owned, rng)
		if next:
			return next
	return card


## bar 아래는 나오지 않고 lift만큼 오를 때, 한 장이 그 등급일 확률(%).
static func shown_odds(luck: int, bar := 0, lift := 0) -> PackedFloat32Array:
	var base := odds(luck)
	var total := 0.0
	for tier in range(bar, base.size()):
		total += base[tier]
	var out: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0, 0.0]
	for tier in range(bar, base.size()):
		out[mini(tier + lift, BoonData.Tier.MYTHIC)] += base[tier] / total * 100.0
	return out


## 같은 등급 셋을 한 등급 위로. 재료의 계열 가운데 하나를 따라간다.
## 돌려주는 것은 새 증강. owned는 재료가 이미 빠진 것이어야 한다.
static func forge(materials: Array[StringName], owned: Dictionary, effects: Dictionary, player_class: StringName, rng: RandomNumberGenerator, luck: int, edge := 0.0) -> BoonData:
	var tier := Database.boon(materials[0]).tier + 1
	if tier < BoonData.Tier.MYTHIC and rng.randf() < leap_chance(luck) + edge:
		tier += 1
	var tags: Array[StringName] = []
	for id in materials:
		tags.append_array(Database.boon(id).tags)
	var from := pool(owned, effects, player_class)
	while tier > BoonData.Tier.COMMON:
		if tags:
			var kin := fit(from, tier, owned, rng, tags[rng.randi() % tags.size()])
			if kin:
				return kin
		var any := fit(from, tier, owned, rng)
		if any:
			return any
		tier -= 1
	return null


## 건 결과. 성공하면 한 등급 위의 것(같은 계열 먼저), 실패하면 null.
static func gamble(card: BoonData, owned: Dictionary, effects: Dictionary, player_class: StringName, rng: RandomNumberGenerator, luck: int, except: Array[BoonData] = [], cast := rng.randf(), edge := 0.0) -> BoonData:
	if cast >= raise_chance(card.tier, luck) + edge:
		return null
	var from := pool(owned, effects, player_class, except)
	for tier in range(card.tier + 1, 5):
		if card.tags:
			var kin := fit(from, tier, owned, rng, card.tags[rng.randi() % card.tags.size()])
			if kin:
				return kin
		var any := fit(from, tier, owned, rng)
		if any:
			return any
	return card


## 손해가 가장 적은 재료 셋: 낮은 등급부터, 깨어난 시너지를 깨지 않는 것부터. 없으면 빈 목록.
static func suggest(owned: Dictionary, builds: Array[BuildData], fusions: Array[FusionData], top := BoonData.Tier.LEGENDARY, need := MERGE) -> Array[StringName]:
	var asked := {}
	for id: StringName in owned:
		if Database.boon(id).requires:
			asked[Database.boon(id).requires] = true
	for tier in range(0, top + 1):
		var left := owned.duplicate()
		var picked: Array[StringName] = []
		while picked.size() < need:
			var best := &""
			var low := INF
			for id: StringName in left:
				var boon := Database.boon(id)
				if left[id] <= 0 or boon.tier != tier:
					continue
				var after := left.duplicate()
				after[id] -= 1
				if after[id] == 0:
					after.erase(id)
				var loss := 0.05 * boon.tags.size()
				if boon.effect and asked.has(boon.effect):
					loss += 5.0
				for build in builds:
					loss += (build.rank(left) - build.rank(after)) * 3.0 + (0.6 if build.count(left) > build.count(after) else 0.0)
				for fusion in fusions:
					loss += 4.0 if fusion.is_awake(left) and not fusion.is_awake(after) else 0.0
				if loss < low:
					low = loss
					best = id
			if best == &"":
				break
			picked.append(best)
			left[best] -= 1
			if left[best] == 0:
				left.erase(best)
		if picked.size() == need:
			return picked
	return []
