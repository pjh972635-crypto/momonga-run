class_name MaterialData
extends Resource
## 지역에서 얻는 재료. 대장간에서 장비의 등급을 올리거나 각인을 새길 때 쓴다.

@export var id: StringName
@export var display_name := ""
@export_multiline var lore := ""
@export var icon: Texture2D
@export var color := Color.WHITE
## 나오는 지역. 끝없는 심연의 핵은 endless다.
@export var region: StringName
@export var order := 0
## 각인으로 새기면 장비에 붙는 능력치.
@export var mods: Dictionary[StringName, float] = {}


static func ordered() -> Array[MaterialData]:
	var all: Array[MaterialData] = []
	all.assign(Database.table("materials").values())
	all.sort_custom(func(a: MaterialData, b: MaterialData) -> bool: return a.order < b.order)
	return all


static func of_region(place: StringName) -> MaterialData:
	for entry in ordered():
		if entry.region == place:
			return entry
	return null


func imprint_text() -> String:
	var parts: PackedStringArray = []
	for stat in mods:
		parts.append(Stats.describe(stat, mods[stat]))
	return ", ".join(parts)
