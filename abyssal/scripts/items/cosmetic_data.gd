class_name CosmeticData
extends Resource
## 능력치와 무관한 겉모습 하나.

const SLOTS := {"outfit": "의상", "head": "머리", "back": "등", "weapon": "무기 빛", "aura": "기운"}

@export var id: StringName
@export var display_name := ""
@export var note := ""
@export_enum("outfit", "head", "back", "weapon", "aura") var slot := "outfit"
## 비어 있으면 모든 직업이 쓴다.
@export var class_id: StringName
@export var order := 0
@export var rarity := 0

@export_group("Look")
@export var texture: Texture2D
@export var piece := ""
@export var offset := Vector3.ZERO
@export var scale := 1.0
@export var base := Color.WHITE
@export var trim := Color.WHITE
@export var glow := 0.0
## 먹과 종이로만 그린 몸이 된다.
@export var sketch := false

@export_group("Unlock")
@export var goal: StringName = &"free"
@export var goal_target: StringName
@export var goal_amount := 1


static func options(slot_name: String, player_class: StringName) -> Array[CosmeticData]:
	var list: Array[CosmeticData] = []
	for entry: CosmeticData in Database.table("cosmetics").values():
		if entry.slot == slot_name and (not entry.class_id or entry.class_id == player_class):
			list.append(entry)
	list.sort_custom(func(a: CosmeticData, b: CosmeticData) -> bool: return a.order < b.order)
	return list


func current() -> int:
	return Goals.progress(goal, goal_target, class_id)


func is_unlocked() -> bool:
	return current() >= goal_amount


func condition() -> String:
	return Goals.describe(goal, goal_amount, goal_target, class_id)


## 지금 저장 상태에서 열려 있는 모든 외형.
static func unlocked_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for entry: CosmeticData in Database.table("cosmetics").values():
		if entry.is_unlocked():
			ids.append(entry.id)
	return ids
