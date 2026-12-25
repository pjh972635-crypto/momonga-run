class_name FareData
extends Resource
## 되살아난 마을이 싸 주는 채비. 다음 탐험 한 번 동안 힘이 된다.

@export var id: StringName
@export var display_name := ""
@export var note := ""
@export var giver: StringName
@export var gold := 100
@export var icon: Texture2D
@export var mods: Dictionary = {}


static func of_giver(who: StringName) -> Array[FareData]:
	var out: Array[FareData] = []
	for fare: FareData in Database.table("fares").values():
		if fare.giver == who:
			out.append(fare)
	return out


func is_packed() -> bool:
	return Profile.fare == String(id)


func can_take() -> bool:
	return not is_packed() and Profile.gold >= gold


func offer() -> String:
	return "%s   %s   ·   %s" % [display_name, note, "챙겼다" if is_packed() else "금화 %d" % gold if gold else "거저"]
