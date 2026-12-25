class_name BoonData
extends Resource
## 레벨업 능력. mods는 능력치, effect는 BoonEffects가 해석하는 특수 효과다.

## 직업 전용 능력은 공용 능력보다 자주 나온다.
const CLASS_WEIGHT := 2.2

enum Tier { COMMON, UNCOMMON, RARE, LEGENDARY, MYTHIC }

const TIER_NAMES: Array[String] = ["일반", "고급", "희귀", "전설", "신화"]
const TIER_COLORS: Array[Color] = [Color(0.72, 0.76, 0.84), Color(0.42, 0.88, 0.52), Color(0.38, 0.64, 1.0), Color(1.0, 0.66, 0.24), Color(1.0, 0.32, 0.52)]
const EARLY_ODDS: Array[float] = [40.0, 34.0, 23.0, 3.0, 0.0]
const LATE_ODDS: Array[float] = [14.0, 28.0, 38.0, 16.0, 4.0]
## 전설을 못 본 선택마다 전설과 신화가 나올 무게가 이만큼 늘어난다.
const DRY_STEP := 0.3

@export var id: StringName
@export var display_name := ""
@export_multiline var description := ""
@export var icon: Texture2D
## 빌드 계열. 같은 계열을 가지고 있으면 더 자주 제시된다.
@export var tags: Array[StringName] = []
@export var max_stacks := 1
@export var weight := 1.0
## 이 효과를 이미 가지고 있어야 등장한다.
@export var requires: StringName
@export var classes: Array[StringName] = []
@export var mods: Dictionary[StringName, float] = {}
@export var effect: StringName
## 지정하면 이 스킬의 단계를 올린다.
@export var skill: StringName
## 유물 전용 효과. 레벨업이나 전설 장비에서는 나오지 않는다.
@export var relic := false
@export var tier := Tier.COMMON


func color() -> Color:
	return TIER_COLORS[tier]


static func standalone_effects() -> Array[StringName]:
	var found: Array[StringName] = []
	for id: StringName in Database.table("boons"):
		var boon := Database.boon(id)
		if boon.effect and boon.tier <= Tier.RARE and not boon.requires and not boon.classes and not boon.relic:
			found.append(id)
	found.sort()
	return found


## 이 레벨에서 고르는 능력은 모두 이 등급 이상이다. 약속이 없는 레벨은 COMMON.
static func promised(level: int) -> Tier:
	if level < 5 or level % 5 != 0:
		return Tier.COMMON
	return Tier.RARE if level == 5 else Tier.MYTHIC if level % 10 == 0 and level >= 20 else Tier.LEGENDARY


static func next_promise(level: int) -> int:
	return (level / 5 + 1) * 5


## 레벨이 오를수록, 전설을 오래 못 봤을수록 높은 등급이 자주 나온다.
static func odds(level: int, dry := 0) -> PackedFloat32Array:
	var late := clampf((level - 2) / 18.0, 0.0, 1.0)
	var out: PackedFloat32Array = []
	for tier in Tier.size():
		out.append(lerpf(EARLY_ODDS[tier], LATE_ODDS[tier], late))
	out[Tier.LEGENDARY] *= 1.0 + DRY_STEP * dry
	out[Tier.MYTHIC] *= 1.0 + DRY_STEP * dry
	return out


## 현재 빌드에 맞춰 서로 다른 능력을 고른다. 최소 하나는 특수 효과를 포함하려 한다.
## least보다 낮은 등급은 남은 것이 모자랄 때만 나온다.
static func offer(owned: Dictionary, effects: Dictionary, player_class: StringName, rng: RandomNumberGenerator, count := 3, level := 1, least := Tier.COMMON, dry := 0) -> Array[BoonData]:
	var tags := {}
	for id: StringName in owned:
		for tag in Database.boon(id).tags:
			tags[tag] = true
	var pool: Array[BoonData] = []
	for boon: BoonData in Database.table("boons").values():
		if boon.relic or owned.get(boon.id, 0) >= boon.max_stacks:
			continue
		if boon.requires and not effects.has(boon.requires):
			continue
		if boon.classes and not boon.classes.has(player_class):
			continue
		pool.append(boon)
	var chances := odds(level, dry)
	var picks: Array[BoonData] = []
	while picks.size() < count and pool:
		var floor_tier: int = mini(least, pool.map(func(b: BoonData) -> int: return b.tier).max())
		var candidates := pool.filter(func(b: BoonData) -> bool: return b.tier >= floor_tier)
		if picks.is_empty():
			var special := candidates.filter(func(b: BoonData) -> bool: return b.effect != &"")
			if special:
				candidates = special
		# 등급을 먼저 정하고, 그 등급 안에서 빌드에 맞는 것을 고른다.
		var by_tier: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0, 0.0]
		for boon: BoonData in candidates:
			by_tier[boon.tier] = chances[boon.tier]
		var tier := rng.rand_weighted(by_tier)
		candidates = candidates.filter(func(b: BoonData) -> bool: return b.tier == tier)
		var weights: PackedFloat32Array = []
		for boon: BoonData in candidates:
			var affinity := 2.2 if boon.tags.any(func(t: StringName) -> bool: return tags.has(t)) else 1.0
			if boon.classes:
				affinity *= CLASS_WEIGHT
			weights.append(boon.weight * affinity)
		var chosen: BoonData = candidates[rng.rand_weighted(weights)]
		picks.append(chosen)
		pool.erase(chosen)
	return picks
