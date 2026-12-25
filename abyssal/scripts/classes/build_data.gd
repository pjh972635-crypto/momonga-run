class_name BuildData
extends Resource
## 직업의 대표 빌드. 같은 계열(tag) 능력을 THRESHOLD개 모으면 bonus가 켜진다.

const THRESHOLD := 3
## 여기까지 모으면 보너스가 두 배가 된다.
const MASTERY := 6

@export var id: StringName
@export var display_name := ""
@export_multiline var description := ""
@export var icon: Texture2D
@export var bonus: Dictionary[StringName, float] = {}


## 보유한 증강 중 이 빌드에 속한 것의 수(중첩 포함). 전설은 둘, 신화는 셋으로 센다.
func count(boons: Dictionary) -> int:
	var total := 0
	for boon_id: StringName in boons:
		var boon := Database.boon(boon_id)
		if boon.tags.has(id):
			total += boons[boon_id] * BoonData.PULL[boon.tier]
	return total


## 지금 받는 보너스의 배수. 0이면 아직 깨어나지 않았다.
func rank(boons: Dictionary) -> int:
	var have := count(boons)
	return 2 if have >= MASTERY else 1 if have >= THRESHOLD else 0


## "2 / 3", 깨어난 뒤에는 "4 / 6".
func goal(boons: Dictionary) -> int:
	return THRESHOLD if count(boons) < THRESHOLD else MASTERY


func state_text(boons: Dictionary) -> String:
	return ["%d / %d" % [count(boons), THRESHOLD], "발동 중   극의 %d / %d" % [count(boons), MASTERY], "극의"][rank(boons)]


func bonus_text(times := 1) -> String:
	var parts: PackedStringArray = []
	for stat in bonus:
		parts.append(Stats.describe(stat, bonus[stat] * times))
	return ", ".join(parts)
