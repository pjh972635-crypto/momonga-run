class_name SetData
extends Resource
## 장비 세트. 두 부위면 능력치, 네 부위면 능력치와 고유 효과가 붙는다.
## 지역 세트는 그 지역의 무기, 목걸이, 반지도 부위로 센다. 유물은 세지 않는다.

const SMALL := 2
const FULL := 4

@export var id: StringName
@export var display_name := ""
@export var icon: Texture2D
@export var two: Dictionary[StringName, float] = {}
@export var four: Dictionary[StringName, float] = {}
## 네 부위를 갖추면 켜지는 고유 효과의 설명. SetEffects가 id로 알아본다.
@export var power := ""
@export var order := 0


static func ordered() -> Array[SetData]:
	var list: Array[SetData] = []
	list.assign(Database.table("sets").values())
	list.sort_custom(func(a: SetData, b: SetData) -> bool: return a.order < b.order)
	return list


static func of(item: Dictionary) -> SetData:
	return of_base(ItemFactory.data(item))


static func of_base(base: ItemData) -> SetData:
	if base.slot == "relic":
		return null
	return Database.table("sets").get(base.region if base.region else base.look)


## 입은 장비에서 세트마다 몇 부위인지 센다.
static func count(equipped: Dictionary) -> Dictionary:
	var found := {}
	for slot: String in equipped:
		var kit := of(equipped[slot])
		if kit:
			found[kit.id] = found.get(kit.id, 0) + 1
	return found


static func mods_of(equipped: Dictionary) -> Dictionary:
	var total := {}
	var found := count(equipped)
	for id: StringName in found:
		var kit: SetData = Database.table("sets")[id]
		if found[id] >= SMALL:
			Stats.merge(total, kit.two)
		if found[id] >= FULL:
			Stats.merge(total, kit.four)
	return total


## 네 부위를 갖춘 세트. 없으면 빈 이름.
static func complete(equipped: Dictionary) -> StringName:
	var found := count(equipped)
	for id: StringName in found:
		if found[id] >= FULL:
			return id
	return &""


func color() -> Color:
	return SetProps.color(String(id))


func text(pieces: int) -> String:
	var parts: PackedStringArray = []
	var mods := two if pieces == SMALL else four
	for stat: StringName in mods:
		parts.append(Stats.describe(stat, mods[stat]))
	if pieces == FULL and power:
		parts.append(power)
	return ", ".join(parts)


## 방어구 말고도 부위로 세는 장비가 있는가.
func has_extras() -> bool:
	return Database.table("items").values().any(func(i: ItemData) -> bool: return i.region == id and i.slot != "relic" and i.slot not in PlayerLook.SLOT_PARTS)


## 이 세트의 방어구 네 부위. 도감에서 입혀 보일 때 쓴다.
func armor() -> Dictionary:
	var out := {}
	for item: ItemData in Database.table("items").values():
		if item.look == id and item.slot in PlayerLook.SLOT_PARTS:
			out[item.slot] = item
	return out
