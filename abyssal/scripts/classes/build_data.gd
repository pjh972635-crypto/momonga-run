class_name BuildData
extends Resource
## 직업의 대표 빌드. 같은 계열(tag) 능력을 THRESHOLD개 모으면 bonus가 켜진다.

const THRESHOLD := 3

@export var id: StringName
@export var display_name := ""
@export_multiline var description := ""
@export var icon: Texture2D
@export var bonus: Dictionary[StringName, float] = {}


## 보유한 능력 중 이 빌드에 속한 것의 수(중첩 포함).
func count(boons: Dictionary) -> int:
	var total := 0
	for boon_id: StringName in boons:
		if Database.boon(boon_id).tags.has(id):
			total += boons[boon_id]
	return total


func bonus_text() -> String:
	var parts: PackedStringArray = []
	for stat in bonus:
		parts.append(Stats.describe(stat, bonus[stat]))
	return ", ".join(parts)
