class_name ItemFactory
## 아이템 인스턴스 생성과 계산. 인스턴스는 저장하기 쉬운 순수 Dictionary다:
## {uid, base, rarity, upgrade, affixes: {stat: value}, effect}

const RARITY_NAMES: Array[String] = ["일반", "고급", "희귀", "영웅", "전설", "신화"]
const RARITY_COLORS: Array[Color] = [
	Color(0.78, 0.78, 0.76), Color(0.45, 0.85, 0.45), Color(0.38, 0.62, 1.0),
	Color(0.75, 0.42, 1.0), Color(1.0, 0.62, 0.18), Color(1.0, 0.27, 0.3),
]
const RARITY_POWER: Array[float] = [1.0, 1.25, 1.55, 1.9, 2.4, 3.0]
const AFFIX_COUNT: Array[int] = [0, 1, 2, 3, 3, 4]
const WEIGHTS: Array[float] = [50.0, 28.0, 14.0, 6.0, 1.7, 0.3]
## 능력치 하나의 가치. 전투력과 요약 순서에 쓴다.
const WORTH := {&"max_health": 0.5, &"attack": 5.0, &"attack_pct": 100.0, &"defense": 0.9, &"crit": 130.0, &"crit_dmg": 45.0, &"haste": 110.0, &"move": 80.0, &"stamina": 0.4, &"stamina_regen": 30.0, &"cdr": 100.0, &"lifesteal": 200.0, &"resource": 40.0, &"skill": 60.0, &"resist": 180.0}
const EFFECT_RARITY := 4
const MAX_UPGRADE := 10
const UPGRADE_STEP := 0.12
const SLOTS: Array[String] = ["weapon", "helmet", "armor", "gloves", "boots", "necklace", "ring_1", "ring_2", "relic"]
const SLOT_NAMES := {"weapon": "무기", "helmet": "투구", "armor": "갑옷", "gloves": "장갑", "boots": "신발", "necklace": "목걸이", "ring_1": "반지", "ring_2": "반지", "relic": "유물"}
## 지역 전용 장비가 나올 가중치.
const REGION_WEIGHT := 2.6
const AFFIXES := {
	&"max_health": [6.0, 14.0], &"attack": [1.0, 2.5], &"defense": [3.0, 7.0], &"crit": [0.02, 0.05],
	&"crit_dmg": [0.06, 0.15], &"haste": [0.02, 0.05], &"move": [0.02, 0.04], &"stamina": [5.0, 12.0],
	&"stamina_regen": [0.05, 0.12], &"cdr": [0.02, 0.05],
}


## luck이 높을수록 낮은 등급의 비중이 줄어든다.
static func roll_rarity(rng: RandomNumberGenerator, luck := 0.0, minimum := 0) -> int:
	var weights: PackedFloat32Array = []
	for i in WEIGHTS.size():
		weights.append(0.0 if i < minimum else WEIGHTS[i] * pow(1.0 + luck, i))
	return rng.rand_weighted(weights)


static func roll(rng: RandomNumberGenerator, luck := 0.0, minimum := 0, region: StringName = &"crypt") -> Dictionary:
	var bases := Database.table("items").keys().filter(func(id: StringName) -> bool:
		var item := Database.item(id)
		return item.slot != "relic" and usable_by(item, Profile.class_id) and (not item.region or item.region == region))
	bases.sort()
	var weights: PackedFloat32Array = []
	for id: StringName in bases:
		weights.append(REGION_WEIGHT if Database.item(id).region else 1.0)
	return create(bases[rng.rand_weighted(weights)], roll_rarity(rng, luck, minimum), rng)


## 그 지역의 유물. 아직 없는 것부터 준다.
static func roll_relic(rng: RandomNumberGenerator, region: StringName) -> Dictionary:
	var bases := Database.table("items").keys().filter(func(id: StringName) -> bool:
		var item := Database.item(id)
		return item.slot == "relic" and item.region == region)
	if bases.is_empty():
		return {}
	bases.sort()
	var fresh := bases.filter(func(id: StringName) -> bool: return not Profile.owns(id))
	var pool := fresh if fresh else bases
	return create(pool[rng.randi() % pool.size()], roll_rarity(rng, 0.4, 2), rng)


static func usable_by(item: ItemData, player_class: StringName) -> bool:
	return item.classes.is_empty() or item.classes.has(player_class)


static func create(base: StringName, rarity: int, rng: RandomNumberGenerator) -> Dictionary:
	var affixes := {}
	var pool := AFFIXES.keys()
	for i in AFFIX_COUNT[rarity]:
		var stat: StringName = pool.pop_at(rng.randi() % pool.size())
		var span: Array = AFFIXES[stat]
		affixes[String(stat)] = snappedf(rng.randf_range(span[0], span[1]) * (1.0 + rarity * 0.12), 0.001)
	var effect := String(Database.item(base).effect)
	if not effect and rarity >= EFFECT_RARITY:
		var effects := BoonData.standalone_effects()
		effect = String(effects[rng.randi() % effects.size()])
	return {"uid": "%x%x" % [Time.get_ticks_usec(), rng.randi()], "base": String(base), "rarity": rarity, "upgrade": 0, "affixes": affixes, "effect": effect, "fav": false, "imprint": ""}


static func data(item: Dictionary) -> ItemData:
	return Database.item(item.base)


static func mods(item: Dictionary) -> Dictionary:
	var total := {}
	Stats.merge(total, data(item).mods, RARITY_POWER[item.rarity] * (1.0 + UPGRADE_STEP * item.upgrade))
	Stats.merge(total, item.affixes)
	if item.get("imprint", ""):
		Stats.merge(total, Database.table("materials")[StringName(item.imprint)].mods)
	return total


static func color(item: Dictionary) -> Color:
	return RARITY_COLORS[item.rarity]


static func title(item: Dictionary) -> String:
	var text := data(item).display_name
	return "%s +%d" % [text, item.upgrade] if item.upgrade > 0 else text


static func describe(item: Dictionary) -> PackedStringArray:
	var lines: PackedStringArray = []
	var all := mods(item)
	for stat: StringName in all:
		lines.append(Stats.describe(stat, all[stat]))
	if item.get("imprint", ""):
		var kind: MaterialData = Database.table("materials")[StringName(item.imprint)]
		lines.append("각인: %s  (%s)" % [kind.display_name, kind.imprint_text()])
	if item.effect:
		lines.append(effect_text(item))
	return lines


## 줍자마자 알아볼 수 있는 한 줄: 큰 능력치 둘과 고유 효과.
static func summary(item: Dictionary) -> String:
	var all := mods(item)
	var stats := all.keys()
	stats.sort_custom(func(a: StringName, b: StringName) -> bool: return all[a] * WORTH[a] > all[b] * WORTH[b])
	var parts: PackedStringArray = []
	for stat: StringName in stats.slice(0, 2):
		parts.append(Stats.describe(stat, all[stat]))
	if item.effect:
		parts.append(Database.boon(item.effect).display_name)
	return ", ".join(parts)


static func effect_text(item: Dictionary) -> String:
	var boon := Database.boon(item.effect)
	return "%s: %s" % ["유물 효과" if boon.relic else "고유 효과 " + boon.display_name, boon.description]


## 장비 비교용 대략적인 점수.
static func power(item: Dictionary) -> int:
	return roundi(score(item))


static func score(item: Dictionary) -> float:
	var total := 25.0 if item.effect else 0.0
	var all := mods(item)
	for stat: StringName in all:
		total += all[stat] * WORTH[stat]
	return total


static func upgrade_cost(item: Dictionary) -> int:
	return int(30 * (1 + item.upgrade) * (1.0 + item.rarity * 0.5))


static func sell_price(item: Dictionary) -> int:
	return int(8 * RARITY_POWER[item.rarity] * RARITY_POWER[item.rarity]) + item.upgrade * 12


# --- 분해 ---

const SHARDS: Array[int] = [1, 2, 4, 9, 20, 45]


static func shard_value(item: Dictionary) -> int:
	return SHARDS[item.rarity] + item.upgrade


static func reroll_cost(item: Dictionary) -> int:
	return SHARDS[item.rarity] * 2


## 등급과 강화는 두고 추가 옵션만 다시 굴린다.
static func reroll(item: Dictionary, rng: RandomNumberGenerator) -> void:
	item.affixes = create(item.base, item.rarity, rng).affixes


# --- 승급과 각인 ---

const PROMOTE_MATERIAL: Array[int] = [4, 7, 11, 16, 24]
const PROMOTE_CORES := 2
const IMPRINT_MATERIAL := 8


## 승급에 쓰는 재료: 그 장비가 나온 지역의 것. 어디서나 나오는 장비는 첫 지역의 것.
static func material_of(item: Dictionary) -> MaterialData:
	return MaterialData.of_region(data(item).region if data(item).region else &"crypt")


## 승급 비용: {gold, materials: {id: 개수}}. 더 오를 수 없으면 비어 있다.
static func promote_cost(item: Dictionary) -> Dictionary:
	if item.rarity >= RARITY_NAMES.size() - 1:
		return {}
	var needs := {String(material_of(item).id): PROMOTE_MATERIAL[item.rarity]}
	if item.rarity == RARITY_NAMES.size() - 2:
		needs["abyss_core"] = PROMOTE_CORES
	return {"gold": 120 * (item.rarity + 1) * (item.rarity + 1), "materials": needs}


## 등급을 하나 올린다. 있던 옵션은 지키며 키우고, 모자라는 만큼 새로 붙인다.
static func promote(item: Dictionary, rng: RandomNumberGenerator) -> void:
	var grow: float = (1.0 + (item.rarity + 1) * 0.12) / (1.0 + item.rarity * 0.12)
	item.rarity += 1
	for stat: String in item.affixes:
		item.affixes[stat] = snappedf(item.affixes[stat] * grow, 0.001)
	var fresh := create(item.base, RARITY_NAMES.size() - 1, rng)
	for stat: String in fresh.affixes:
		if item.affixes.size() >= AFFIX_COUNT[item.rarity]:
			break
		if not item.affixes.has(stat):
			var span: Array = AFFIXES[StringName(stat)]
			item.affixes[stat] = snappedf(rng.randf_range(span[0], span[1]) * (1.0 + item.rarity * 0.12), 0.001)
	if not item.effect and item.rarity >= EFFECT_RARITY:
		item.effect = fresh.effect


static func imprint_cost(item: Dictionary, material: MaterialData) -> Dictionary:
	return {"gold": 80 * (item.rarity + 1), "materials": {String(material.id): IMPRINT_MATERIAL if material.region != &"endless" else 1}}
