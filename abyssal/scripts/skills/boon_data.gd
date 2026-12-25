class_name BoonData
extends Resource
## 증강. mods는 능력치, effect는 BoonEffects가 해석하는 특수 효과다.

## 직업 전용 능력은 공용 능력보다 자주 나온다.
const CLASS_WEIGHT := 3.2

enum Tier { COMMON, UNCOMMON, RARE, LEGENDARY, MYTHIC }

const TIER_NAMES: Array[String] = ["일반", "고급", "희귀", "전설", "신화"]
const TIER_COLORS: Array[Color] = [Color(0.72, 0.76, 0.84), Color(0.42, 0.88, 0.52), Color(0.38, 0.64, 1.0), Color(1.0, 0.66, 0.24), Color(1.0, 0.32, 0.52)]
## 시너지를 셀 때의 무게. 셋을 합쳐 하나로 만들어도 모은 것이 크게 줄지 않는다.
const PULL: Array[int] = [1, 1, 1, 2, 3]

@export var id: StringName
@export var display_name := ""
@export_multiline var description := ""
@export var icon: Texture2D
## 빌드 계열. 같은 계열을 가지고 있으면 더 자주 나온다.
@export var tags: Array[StringName] = []
@export var max_stacks := 1
@export var weight := 1.0
## 이 효과를 이미 가지고 있어야 등장한다.
@export var requires: StringName
## 뽑기의 이 규칙이 살아 있을 때만 등장한다 (Fortune.grants).
@export var asks: StringName
@export var classes: Array[StringName] = []
@export var mods: Dictionary[StringName, float] = {}
@export var effect: StringName
## 지정하면 이 스킬의 단계를 올린다.
@export var skill: StringName
## 유물 전용 효과. 뽑기나 전설 장비에서는 나오지 않는다.
@export var relic := false
@export var tier := Tier.COMMON


func color() -> Color:
	return TIER_COLORS[tier]


static func standalone_effects() -> Array[StringName]:
	var found: Array[StringName] = []
	for id: StringName in Database.table("boons"):
		var boon := Database.boon(id)
		if boon.effect and boon.tier <= Tier.RARE and not boon.requires and not boon.asks and not boon.tags.has(&"fate") and not boon.classes and not boon.relic:
			found.append(id)
	found.sort()
	return found
