class_name BoonData
extends Resource
## 레벨업 능력. mods는 능력치, effect는 BoonEffects가 해석하는 특수 효과다.

## 직업 전용 능력은 공용 능력보다 자주 나온다.
const CLASS_WEIGHT := 1.7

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


static func standalone_effects() -> Array[StringName]:
	var found: Array[StringName] = []
	for id: StringName in Database.table("boons"):
		var boon := Database.boon(id)
		if boon.effect and not boon.requires and not boon.classes and not boon.relic:
			found.append(id)
	found.sort()
	return found


## 현재 빌드에 맞춰 서로 다른 능력을 고른다. 최소 하나는 특수 효과를 포함하려 한다.
static func offer(owned: Dictionary, effects: Dictionary, player_class: StringName, rng: RandomNumberGenerator, count := 3) -> Array[BoonData]:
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
	var picks: Array[BoonData] = []
	while picks.size() < count and pool:
		var candidates := pool
		if picks.is_empty():
			var special := pool.filter(func(b: BoonData) -> bool: return b.effect != &"")
			if special:
				candidates = special
		var weights: PackedFloat32Array = []
		for boon in candidates:
			var affinity := 2.2 if boon.tags.any(func(t: StringName) -> bool: return tags.has(t)) else 1.0
			if boon.classes:
				affinity *= CLASS_WEIGHT
			weights.append(boon.weight * affinity)
		var chosen := candidates[rng.rand_weighted(weights)]
		picks.append(chosen)
		pool.erase(chosen)
	return picks
