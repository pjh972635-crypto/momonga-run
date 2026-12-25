class_name CardBook
## 패첩: 지금까지 가져 본 증강과 깨워 본 융합. 저장은 Profile.cards가 맡는다.
## 테는 겉모습일 뿐 세기를 바꾸지 않는다.

enum Rim { NONE, SEEN, SILVER, GOLD }

## 이만큼의 판에서 가지면 은테가 된다.
const SILVER_RUNS := 5
const FUSION := "x:"
const RIM_COLORS: Array[Color] = [Color.TRANSPARENT, Color.TRANSPARENT, Color(0.86, 0.92, 1.0), Color(1.0, 0.82, 0.4)]
## 이보다 적게 모은 동안에는 모든 것이 새 카드라 표시하지 않는다.
const SHOW_NEW := 12


static func record(key: String) -> Dictionary:
	return Profile.cards.get(key, {})


static func rim(key: String) -> Rim:
	var mine := record(key)
	if mine.is_empty():
		return Rim.NONE
	return Rim.GOLD if mine.get("wins", 0) > 0 else Rim.SILVER if mine.get("runs", 0) >= SILVER_RUNS else Rim.SEEN


static func is_new(boon: BoonData) -> bool:
	return Profile.cards.size() >= SHOW_NEW and not Profile.cards.has(String(boon.id))


## 뽑기판에 나올 수 있는 모든 증강. 유물의 힘은 카드가 아니다.
static func all() -> Array[BoonData]:
	var list: Array[BoonData] = []
	for boon: BoonData in Database.table("boons").values():
		if not boon.relic:
			list.append(boon)
	return list


## 묶음마다의 카드. 등급이 낮은 것부터.
static func of(bundle: StringName) -> Array[BoonData]:
	var list: Array[BoonData] = []
	for boon in all():
		if bundle_of(boon, bundle):
			list.append(boon)
	list.sort_custom(func(a: BoonData, b: BoonData) -> bool: return a.tier < b.tier if a.tier != b.tier else String(a.id) < String(b.id))
	return list


static func bundle_of(boon: BoonData, bundle: StringName) -> bool:
	match bundle:
		&"fate": return boon.tags.has(ClassData.LUCK.id)
		&"pair": return boon.asks == &"pair"
		&"common": return boon.classes.is_empty() and boon.asks != &"pair" and not boon.tags.has(ClassData.LUCK.id)
	return boon.classes.has(bundle)


static func found(list: Array[BoonData]) -> int:
	return list.filter(func(b: BoonData) -> bool: return Profile.cards.has(String(b.id))).size()


static func fusion_key(fusion: FusionData) -> String:
	return FUSION + String(fusion.id)


static func title(key: String) -> String:
	if key.begins_with(FUSION):
		return Database.table("fusions")[StringName(key.trim_prefix(FUSION))].display_name
	return Database.boon(StringName(key)).display_name


## 테가 이만큼 이상인 증강의 수.
static func count(least: Rim) -> int:
	return all().filter(func(b: BoonData) -> bool: return rim(String(b.id)) >= least).size()


## 한 판을 적는다. 처음 가져 본 것의 이름을 돌려준다.
static func write(met: Array[String], held: Dictionary, step: int, won: bool) -> Array[String]:
	var fresh: Array[String] = []
	for key in met:
		if not Profile.cards.has(key):
			fresh.append(key)
		var mine: Dictionary = Profile.cards.get_or_add(key, {})
		mine.runs = mine.get("runs", 0) + 1
		mine.best = maxi(mine.get("best", 0), step)
		if won and held.has(key):
			mine.wins = mine.get("wins", 0) + 1
	return fresh
