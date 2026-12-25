class_name Angling
## 심연 낚시: 한 판에 한 번, 미끼를 걸고 다음 판에 가져갈 것을 건진다.
## 건진 것은 다음 판의 첫머리에 풀린다. 확률은 화면에 모두 적는다.

const SOULS := 20
## 확률은 앞에서부터 작은 미끼, 핏빛 미끼, 별빛 미끼의 백분율이다. 세로로 더하면 100.
const TABLE: Dictionary[StringName, Dictionary] = {
	&"empty": {"name": "빈 바늘", "note": "아무것도 물지 않았다", "tier": 0, "odds": [35.0, 12.0, 0.0], "color": Color(0.6, 0.6, 0.66), "icon": preload("res://assets/icons/vortex.svg")},
	&"souls": {"name": "혼 한 줌", "note": "혼 +20으로 시작한다", "tier": 1, "odds": [25.0, 22.0, 10.0], "color": Color(0.55, 0.75, 1.0), "icon": preload("res://assets/icons/soul.svg")},
	&"dice": {"name": "젖은 주사위", "note": "주사위 +1", "tier": 1, "odds": [16.0, 22.0, 18.0], "color": Color(0.6, 0.9, 0.75), "icon": preload("res://assets/icons/dice.svg")},
	&"room": {"name": "기운 주머니", "note": "칸 +1", "tier": 1, "odds": [10.0, 16.0, 18.0], "color": Color(0.85, 0.72, 0.5), "icon": preload("res://assets/icons/knapsack.svg")},
	&"luck": {"name": "네 잎의 비늘", "note": "운 +1", "tier": 2, "odds": [8.0, 14.0, 22.0], "color": Color(0.5, 0.9, 0.5), "icon": preload("res://assets/icons/clover.svg")},
	&"blessed": {"name": "푸른 비늘", "note": "첫 뽑기는 희귀 이상만 나온다", "tier": 3, "odds": [4.5, 9.0, 18.0], "color": Color(0.4, 0.62, 1.0), "icon": preload("res://assets/icons/fish-scales.svg")},
	&"fate": {"name": "접힌 운명", "note": "오늘의 운명을 한 장 더 편다. 운명이 없는 길에서는 운 +1과 주사위 +1", "tier": 4, "odds": [1.0, 3.5, 9.0], "color": Color(0.75, 0.5, 1.0), "icon": preload("res://assets/icons/star-gate.svg")},
	&"dawn": {"name": "황금 비늘", "note": "첫 뽑기에 전설 이상이 반드시 한 장 나온다", "tier": 5, "odds": [0.5, 1.5, 5.0], "color": Color(1.0, 0.8, 0.35), "icon": preload("res://assets/icons/star-prominences.svg")},
}
const BAITS: Array[Dictionary] = [
	{"name": "작은 미끼", "cost": 100, "color": Color(0.75, 0.72, 0.66)},
	{"name": "핏빛 미끼", "cost": 500, "color": Color(0.95, 0.42, 0.36)},
	{"name": "별빛 미끼", "cost": 2000, "color": Color(0.62, 0.72, 1.0)},
]


## 이번 판을 앞두고 이미 낚시를 했는가.
static func is_spent() -> bool:
	return Profile.angled == Profile.runs


static func can_cast(bait: int) -> bool:
	return not is_spent() and Profile.gold >= BAITS[bait].cost


## 다음 판에 가져갈 것. 없으면 빈 것.
static func held() -> Dictionary:
	var id := StringName(Profile.haul)
	return TABLE[id].merged({"id": id}) if TABLE.has(id) else {}


static func roll(bait: int, value: float) -> StringName:
	var left := value * 100.0
	for id in TABLE:
		left -= TABLE[id].odds[bait]
		if left < 0.0:
			return id
	return &"souls"


## 미끼 값을 치르고 건진다. 보여 주기 전에 적어 두므로 창을 닫아도 결과는 바뀌지 않는다.
static func cast(bait: int, value := randf()) -> StringName:
	if not can_cast(bait):
		return &""
	Profile.gold -= BAITS[bait].cost
	Profile.angled = Profile.runs
	var id := roll(bait, value)
	Profile.haul = "" if id == &"empty" else String(id)
	Profile.tally("casts")
	Profile.save()
	Profile.changed.emit()
	return id


## 판의 첫머리에 건진 것을 푼다.
static func unpack() -> void:
	var haul := held()
	Profile.haul = ""
	if haul.is_empty():
		return
	var fate := Run.fortune
	match haul.id:
		&"souls": fate.gain(SOULS)
		&"dice": fate.dice += 1
		&"room": fate.widen(1)
		&"luck": fate.luck += 1
		&"blessed": fate.blessed += 1
		&"fate":
			if Run.is_descent():
				Run.more_fates = 1
			else:
				fate.luck += 1
				fate.dice += 1
		&"dawn": fate.dry = fate.pity
	fate.changed.emit()
	Events.toast.emit("건져 온 것:  %s   %s" % [haul.name, haul.note], haul.icon, haul.color)
