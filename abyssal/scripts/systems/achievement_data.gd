class_name AchievementData
extends Resource
## 의뢰(업적) 하나. 조건은 Goals가 계산하고, 보상은 의뢰 게시판에서 직접 받는다.

const GROUPS := {"fate": "운", "journey": "탐험", "battle": "전투", "collect": "수집", "region": "지역", "endless": "끝없는 심연"}

@export var id: StringName
@export var display_name := ""
@export_enum("fate", "journey", "battle", "collect", "region", "endless") var group := "journey"
@export var order := 0
@export var goal: StringName
@export var goal_target: StringName
@export var goal_amount := 1
@export var gold := 0
@export var shards := 0


static func all() -> Array[AchievementData]:
	var list: Array[AchievementData] = []
	list.assign(Database.table("achievements").values())
	list.sort_custom(func(a: AchievementData, b: AchievementData) -> bool: return a.order < b.order)
	return list


func current() -> int:
	return Goals.progress(goal, goal_target)


func is_done() -> bool:
	return current() >= goal_amount


func is_claimed() -> bool:
	return Profile.claimed.has(String(id))


func condition() -> String:
	return Goals.describe(goal, goal_amount, goal_target)


func reward_text() -> String:
	var parts: PackedStringArray = []
	if gold:
		parts.append("금화 %d" % gold)
	if shards:
		parts.append("조각 %d" % shards)
	return "  ".join(parts)


static func waiting() -> int:
	return all().filter(func(a: AchievementData) -> bool: return a.is_done() and not a.is_claimed()).size()
