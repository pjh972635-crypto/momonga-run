class_name StoryData
extends Resource
## 직업 하나의 이야기. 장면마다 대사가 있고, 대사는 script에 줄글로 적는다.
##
## [장면]                 crypt.arrive, crypt.boss, crypt.rest, crypt.after, prologue.open …
## 나: 말                  주인공의 말
## 짝: 말                  곁에서 함께 가는 이의 말
## 이름: 말                다른 이의 말
## > 글                    지문
## ? + 대답 :: 짝: 돌아오는 말      고르는 대답. +는 빛, -는 어둠, =는 기울지 않는다

const SAY := &"say"
const TELL := &"tell"
const CHOICE := &"choice"

const MINE := Color(1.0, 0.87, 0.6)
const OTHERS := Color(0.86, 0.6, 0.55)
const LEAN := {"+": 1, "-": -1, "=": 0}

@export var id: StringName
## 주인공의 이름
@export var hero := ""
@export var epithet := ""
## 직업을 고를 때 보여주는 배경
@export_multiline var background := ""
@export var partner := ""
@export var partner_note := ""
@export var partner_icon: Texture2D
@export var partner_color := Color(0.7, 0.85, 1.0)
@export_multiline var script_text := ""

var _scenes: Dictionary[String, Array] = {}


static func of(class_id: StringName) -> StoryData:
	return Database.table("stories").get(class_id)


func has_scene(scene: String) -> bool:
	_read()
	return _scenes.has(scene)


func scene_names() -> Array:
	_read()
	return _scenes.keys()


func lines(scene: String) -> Array[Dictionary]:
	_read()
	var out: Array[Dictionary] = []
	out.assign(_scenes.get(scene, []).duplicate(true))
	return out


func _read() -> void:
	if _scenes or script_text.is_empty():
		return
	var scene: Array = []
	for raw in script_text.split("\n"):
		var text := raw.strip_edges()
		if text.is_empty() or text.begins_with("#"):
			continue
		if text.begins_with("[") and text.ends_with("]"):
			scene = _scenes.get_or_add(text.substr(1, text.length() - 2), [])
		elif text.begins_with("?"):
			var parts := text.substr(1).strip_edges().split("::")
			var option := {"mind": LEAN[parts[0].left(1)], "text": parts[0].substr(1).strip_edges(), "reply": []}
			for i in range(1, parts.size()):
				option.reply.append(_line(parts[i].strip_edges()))
			if scene.is_empty() or scene[-1].kind != CHOICE:
				scene.append({"kind": CHOICE, "who": hero, "text": "…", "color": MINE, "options": []})
			scene[-1].options.append(option)
		else:
			scene.append(_line(text))


func _line(text: String) -> Dictionary:
	if text.begins_with(">"):
		return {"kind": TELL, "who": "", "text": text.substr(1).strip_edges(), "color": UiStyle.TEXT_DIM}
	return parse_say(text, hero, partner, partner_color)


static func parse_say(text: String, hero_name: String, partner_name := "", partner_tone := OTHERS) -> Dictionary:
	var cut := text.find(":")
	var who := text.left(cut).strip_edges() if cut > 0 else ""
	var say := text.substr(cut + 1).strip_edges()
	match who:
		"나":
			return {"kind": SAY, "who": hero_name, "text": say, "color": MINE}
		"짝":
			return {"kind": SAY, "who": partner_name, "text": say, "color": partner_tone}
	return {"kind": SAY if who else TELL, "who": who, "text": say, "color": OTHERS}
