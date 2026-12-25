class_name Deck
## 이번 판의 덱. 공용 증강 가운데 희귀부터 신화까지는 판마다 일부만 섞인다. 무엇이 섞이는지는 시드가 정한다.
## 직업의 카드와 둘이서 쓰는 카드, 일반과 고급은 언제나 모두 있다.

## 등급마다 섞이는 몫.
const SHARE: Array[float] = [1.0, 1.0, 0.6, 0.55, 0.5]


## 이 판에 없는 증강: 이름 -> true. 아직 잠긴 것(sealed)은 섞이지 않고, 그만큼 다른 카드가 남아 덱의 크기는 줄지 않는다.
static func missing(run_seed: int, sealed: Dictionary[StringName, bool] = {}) -> Dictionary[StringName, bool]:
	var out: Dictionary[StringName, bool] = {}
	for id in sealed:
		if Database.boon(id):
			out[id] = true
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, "deck"])
	var tied: Array[BoonData] = []
	for tier in range(BoonData.Tier.RARE, SHARE.size()):
		var shelf: Array[BoonData] = []
		for boon in CardBook.all():
			if boon.tier == tier and is_mixed(boon):
				# 다른 증강이 있어야 쓸모 있는 것은 그 증강을 따라간다.
				(tied if boon.requires else shelf).append(boon)
		shelf.sort_custom(func(a: BoonData, b: BoonData) -> bool: return String(a.id) < String(b.id))
		var left := ceili(shelf.size() * SHARE[tier])
		shelf.assign(shelf.filter(func(b: BoonData) -> bool: return not out.has(b.id)))
		for i in shelf.size() - left:
			out[shelf.pop_at(rng.randi() % shelf.size()).id] = true
	for boon in tied:
		for other in out.keys():
			if Database.boon(other).effect == boon.requires:
				out[boon.id] = true
	return out


## 판마다 섞이거나 빠지는 카드인가.
static func is_mixed(boon: BoonData) -> bool:
	return not boon.relic and boon.classes.is_empty() and boon.asks != &"pair" and boon.tier >= BoonData.Tier.RARE


## 이 판에서 이 직업이 만날 수 있는 그 등급의 카드.
static func of(tier: int, who: StringName) -> Array[BoonData]:
	var list: Array[BoonData] = []
	for boon in CardBook.all():
		if boon.tier == tier and (boon.classes.is_empty() or boon.classes.has(who)) and not Run.fortune.absent.has(boon.id) and (not boon.asks or Run.fortune.grants(boon.asks)):
			list.append(boon)
	list.sort_custom(func(a: BoonData, b: BoonData) -> bool: return a.classes.size() > b.classes.size() if a.classes.size() != b.classes.size() else String(a.id) < String(b.id))
	return list
