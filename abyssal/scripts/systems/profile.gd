extends Node
## 영구 저장 데이터: 금화, 장비, 숙련도, 도감. user://profile.json에 보관한다.

signal changed()

const VERSION := 1
const BAG_SIZE := 40
const MASTERY_STEP := 150

var path := "user://profile.json"
var exists := false
var class_id: StringName = &"knight"
var gold := 0
var bag: Array[Dictionary] = []
var equipped: Dictionary = {}
var mastery: Dictionary = {}
var codex: Dictionary = {}
var runs := 0
var wins := 0


func _ready() -> void:
	load_from_disk()


func reset() -> void:
	exists = true
	class_id = &"knight"
	gold = 0
	bag.clear()
	equipped = {"weapon": ItemFactory.create(&"iron_sword", 0, RandomNumberGenerator.new())}
	mastery = {}
	codex = {}
	runs = 0
	wins = 0
	save()
	changed.emit()


## 임시 파일에 쓴 뒤 교체하고 직전 저장본을 .bak으로 남긴다.
func save() -> bool:
	var data := {"version": VERSION, "class": class_id, "gold": gold, "bag": bag, "equipped": equipped, "mastery": mastery, "codex": codex, "runs": runs, "wins": wins}
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_error("저장 실패: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(data, "\t", true, true))
	file.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(temp, path) == OK


func load_from_disk() -> bool:
	exists = false
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(candidate)) == OK and json.data is Dictionary and _apply(json.data):
			exists = true
			changed.emit()
			return true
		push_warning("저장 파일을 읽을 수 없음: %s" % candidate)
	return false


func _apply(data: Dictionary) -> bool:
	if int(data.get("version", 0)) != VERSION:
		return false
	class_id = StringName(data.get("class", "knight"))
	gold = int(data.get("gold", 0))
	runs = int(data.get("runs", 0))
	wins = int(data.get("wins", 0))
	mastery = _ints(data.get("mastery", {}))
	codex = _ints(data.get("codex", {}))
	bag.clear()
	for raw: Dictionary in data.get("bag", []):
		var item := _clean_item(raw)
		if item:
			bag.append(item)
	equipped = {}
	var worn: Dictionary = data.get("equipped", {})
	for slot: String in worn:
		var item := _clean_item(worn[slot])
		if item and ItemFactory.SLOTS.has(slot):
			equipped[slot] = item
	return true


## JSON은 정수를 실수로 바꾸므로 되돌리고, 사라진 아이템은 버린다.
func _clean_item(raw: Dictionary) -> Dictionary:
	if Database.item(raw.get("base", "")) == null:
		return {}
	var effect: String = raw.get("effect", "")
	return {"uid": raw.uid, "base": raw.base, "rarity": clampi(int(raw.rarity), 0, 5), "upgrade": int(raw.get("upgrade", 0)), "affixes": raw.get("affixes", {}), "effect": effect if Database.boon(effect) else ""}


func _ints(raw: Dictionary) -> Dictionary:
	var out := {}
	for key: String in raw:
		out[key] = int(raw[key])
	return out


# --- 장비 ---

func add_item(item: Dictionary) -> bool:
	if bag.size() >= BAG_SIZE:
		return false
	bag.append(item)
	changed.emit()
	return true


func slot_for(item: Dictionary) -> String:
	var slot := ItemFactory.data(item).slot
	if slot != "ring":
		return slot
	return "ring_2" if equipped.has("ring_1") and not equipped.has("ring_2") else "ring_1"


func equip(item: Dictionary) -> void:
	var index := bag.find(item)
	if index < 0:
		return
	var slot := slot_for(item)
	bag.remove_at(index)
	if equipped.has(slot):
		bag.insert(index, equipped[slot])
	equipped[slot] = item
	changed.emit()


func unequip(slot: String) -> bool:
	if not equipped.has(slot) or bag.size() >= BAG_SIZE:
		return false
	bag.append(equipped[slot])
	equipped.erase(slot)
	changed.emit()
	return true


func sell(item: Dictionary) -> void:
	var index := bag.find(item)
	if index >= 0:
		bag.remove_at(index)
		gold += ItemFactory.sell_price(item)
		changed.emit()


func upgrade(item: Dictionary) -> bool:
	var cost := ItemFactory.upgrade_cost(item)
	if gold < cost or item.upgrade >= ItemFactory.MAX_UPGRADE:
		return false
	gold -= cost
	item.upgrade += 1
	changed.emit()
	return true


# --- 숙련도와 도감 ---

func add_mastery(amount: int) -> void:
	mastery[String(class_id)] = mastery.get(String(class_id), 0) + amount


func mastery_level(id := class_id) -> int:
	# 필요 경험치가 단계마다 MASTERY_STEP씩 늘어난다.
	var left: int = mastery.get(String(id), 0)
	var rank := 1
	while left >= MASTERY_STEP * rank:
		left -= MASTERY_STEP * rank
		rank += 1
	return rank


func record_kill(enemy_id: StringName) -> void:
	codex[String(enemy_id)] = codex.get(String(enemy_id), 0) + 1


## 장비와 숙련도에서 오는 능력치 합.
func permanent_mods() -> Dictionary:
	var total := {}
	for slot: String in equipped:
		Stats.merge(total, ItemFactory.mods(equipped[slot]))
	var rank := mastery_level() - 1
	Stats.merge(total, {&"max_health": 4.0, &"attack": 0.5}, rank)
	return total
