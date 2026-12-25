class_name EventData
extends Resource
## 사건방의 선택지. 결과는 DungeonStage.apply_event가 해석한다.
## 결과 키: gold, hp(비율), heal(비율), item(최소 등급), items(개수), boon(횟수), xp, page,
## mods(능력치)와 pact(이름), ambush(true), odds(성공 확률)와 fail(실패했을 때 결과), say(결과 문구)

@export var id: StringName
## 비어 있으면 모든 지역에서 나온다.
@export var region: StringName
@export var title := ""
@export_multiline var text := ""
@export var weight := 1.0
## {label, note, 결과 키들}
@export var choices: Array[Dictionary] = []


## 모두의 선택지에 지금 직업만의 답을 더한 것.
func options() -> Array[Dictionary]:
	var out := choices.duplicate()
	var own := AnswerData.of(id)
	if own:
		out.append(own)
	return out


static func pick(place: StringName, rng: RandomNumberGenerator) -> EventData:
	var options: Array[EventData] = []
	for entry: EventData in Database.table("events").values():
		if not entry.region or entry.region == place:
			options.append(entry)
	options.sort_custom(func(a: EventData, b: EventData) -> bool: return a.id < b.id)
	var weights: PackedFloat32Array = []
	for entry in options:
		# 지역 고유 사건이 더 자주 나온다.
		weights.append(entry.weight * (2.0 if entry.region else 1.0))
	return options[rng.rand_weighted(weights)]


static func affordable(choice: Dictionary) -> bool:
	return Run.gold + int(choice.get("gold", 0)) >= 0
