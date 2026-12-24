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
## 세계에 남은 발자취: "곳|제목"을 ;로 잇는다. 대사는 trail.1, trail.2 …
@export var trail := ""
@export_multiline var script_text := ""

var _scenes: Dictionary[String, Array] = {}


## 발자취마다, 그 직업으로 돌파해야 하는 지역의 수
const TRAIL_AFTER: Array[int] = [1, 3, 6]
## 발자취 하나를 되짚을 때마다 그 직업의 공격과 체력이 이만큼 는다.
const TRAIL_POWER := 0.02


## 이 직업으로 돌파한 지역의 수.
static func won(class_id: StringName = Profile.class_id) -> int:
	return RegionData.ordered().filter(func(r: RegionData) -> bool: return Profile.has_seen("%s.won" % r.id, class_id)).size()


## 되짚은 발자취의 수.
static func trails(class_id: StringName = Profile.class_id) -> int:
	return range(1, TRAIL_AFTER.size() + 1).filter(func(i: int) -> bool: return Profile.has_seen("trail.%d" % i, class_id)).size()


static func of(class_id: StringName) -> StoryData:
	return Database.table("stories").get(class_id)


## 지금 되짚을 발자취: {place, title, scene}. 없으면 빈 사전.
func next_trail() -> Dictionary:
	var steps := trail.split(";", false)
	for i in steps.size():
		var scene := "trail.%d" % (i + 1)
		if not Profile.has_seen(scene, id):
			return {"place": StringName(steps[i].get_slice("|", 0)), "title": steps[i].get_slice("|", 1), "scene": scene} if won(id) >= TRAIL_AFTER[i] else {}
	return {}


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
