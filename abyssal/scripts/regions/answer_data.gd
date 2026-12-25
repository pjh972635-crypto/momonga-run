class_name AnswerData
extends Resource
## 사건방마다 그 직업만 고를 수 있는 답. tools/answers.txt에서 만든다. 고른 뒤의 말은 이야기의 answer.* 장면이다.

const ICON := preload("res://assets/icons/uncertainty.svg")

@export var id: StringName
## 사건 → EventData.choices와 같은 모양의 선택지
@export var table: Dictionary[StringName, Dictionary] = {}


static func of(event: StringName, who := Profile.class_id) -> Dictionary:
	var data: AnswerData = Database.table("answers").get(who)
	if data == null or not data.table.has(event):
		return {}
	var choice := data.table[event].duplicate()
	choice.own = "answer." + String(event)
	return choice


## 이야기 책의 갈피.
static func chapter() -> Array:
	var events: Array = Database.table("events").values()
	events.sort_custom(func(a: EventData, b: EventData) -> bool: return a.id < b.id)
	return events.map(func(e: EventData) -> Array: return ["answer." + String(e.id), e.title])


## 답하고 난 뒤. 처음이면 이야기 책과 업적에 남긴다.
static func remember(choice: Dictionary) -> void:
	if Profile.has_seen(choice.own):
		return
	Profile.see(choice.own)
	Profile.tally("answers")
