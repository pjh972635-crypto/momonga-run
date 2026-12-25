class_name RequestData
extends Resource
## 마을 사람의 부탁 하나. 맡으면 Profile.requests에 진행도가 남고, 마치고 돌아가면 갚는다.

## Profile.requests에 적는 값: 0 이상은 진행도, DONE은 끝낸 부탁.
const DONE := -1

@export var id: StringName
@export var order := 0
@export var display_name := ""
@export var giver: StringName
## meet: 사람을 만난다. visit: 곳에 간다. gather: 재료를 모은다. hunt: 지역의 무리를 흩는다.
@export_enum("meet", "visit", "gather", "hunt") var kind := "visit"
@export var target: StringName
@export var amount := 1
## 이 던전을 돌파한 뒤에 나오는 부탁
@export var gate: StringName
@export_multiline var ask := ""
## 만난 이의 말이나 그곳에서 본 것
@export_multiline var there := ""
@export_multiline var done := ""
@export var gold := 0
@export var shards := 0


static func all() -> Array[RequestData]:
	var out: Array[RequestData] = []
	out.assign(Database.table("requests").values())
	out.sort_custom(func(a: RequestData, b: RequestData) -> bool: return a.order < b.order)
	return out


## 맡아 둔 부탁들.
static func active() -> Array[RequestData]:
	return all().filter(func(r: RequestData) -> bool: return r.is_active())


static func finished() -> int:
	return Profile.requests.values().count(DONE)


## 이 사람이 지금 부탁할 것.
static func offered(npc: StringName) -> RequestData:
	for request in all():
		if request.giver == npc and request.is_open():
			return request
	return null


func is_active() -> bool:
	return Profile.requests.get(String(id), DONE) >= 0


func is_open() -> bool:
	return not Profile.requests.has(String(id)) and (gate == &"" or Profile.region_clears.get(String(gate), 0) > 0)


func progress() -> int:
	if kind == "gather":
		return mini(Profile.materials.get(String(MaterialData.of_region(target).id), 0), amount)
	return mini(Profile.requests.get(String(id), 0), amount)


func is_ready() -> bool:
	return is_active() and progress() >= amount


func accept() -> void:
	Profile.requests[String(id)] = 0
	Profile.save()


## 한 걸음 나아간다. 이번에 다 채웠으면 true.
func advance() -> bool:
	if not is_active() or progress() >= amount:
		return false
	Profile.requests[String(id)] += 1
	Profile.save()
	return is_ready()


func finish() -> void:
	Profile.requests[String(id)] = DONE
	if kind == "gather":
		Profile.add_material(MaterialData.of_region(target).id, -amount)
	Profile.gold += gold
	Profile.shards += shards
	Profile.save()
	Profile.changed.emit()


func giver_data() -> NpcData:
	return Database.table("npcs")[giver]


## 지금 어디로 가야 하는가. 재료와 사냥은 그 지역의 문 둘레를 가리킨다.
func goal_place() -> StringName:
	if is_ready():
		return giver_data().place
	match kind:
		"meet":
			return Database.table("npcs")[target].place
		"visit":
			return target
	return WorldPlan.gate_of(target)


## 할 일 한 줄.
func task() -> String:
	if is_ready():
		return "%s에게 돌아가기" % giver_data().display_name
	match kind:
		"meet":
			return "%s 만나기" % UiStyle.particle(Database.table("npcs")[target].display_name, "을", "를")
		"visit":
			return "%s에 가 보기" % WorldPlan.PLACES[target].name
		"gather":
			return "%s  %d / %d" % [MaterialData.of_region(target).display_name, progress(), amount]
	return "%s의 무리 흩기  %d / %d" % [Database.region(target).display_name, progress(), amount]
