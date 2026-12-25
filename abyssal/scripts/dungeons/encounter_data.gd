class_name EncounterData
extends Resource
## 전투방 구성. 첫 웨이브는 방 안을 순찰하고, 나머지는 전투 중 소환된다.

@export var id: StringName
@export var region: StringName = &"crypt"
@export_enum("combat", "elite", "boss", "rare", "draft") var kind := "combat"
## 이 깊이 이상에서만 등장한다.
@export var min_depth := 0
@export var max_depth := 99
@export var wave_1: Array[EnemyData] = []
@export var wave_2: Array[EnemyData] = []
@export var wave_3: Array[EnemyData] = []


func waves() -> Array[Array]:
	var list: Array[Array] = []
	for wave: Array in [wave_1, wave_2, wave_3]:
		if wave:
			list.append(wave)
	return list


static func pick(encounter_kind: String, depth: int, rng: RandomNumberGenerator, avoid: Array[StringName], place: StringName = &"crypt") -> EncounterData:
	var options: Array[EncounterData] = []
	for entry: EncounterData in Database.table("encounters").values():
		if entry.region == place and entry.kind == encounter_kind and depth >= entry.min_depth and depth <= entry.max_depth:
			options.append(entry)
	options.sort_custom(func(a: EncounterData, b: EncounterData) -> bool: return a.id < b.id)
	var fresh := options.filter(func(e: EncounterData) -> bool: return not avoid.has(e.id))
	if fresh:
		options.assign(fresh)
	return options[rng.randi() % options.size()]
