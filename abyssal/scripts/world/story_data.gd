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
## 나의 터에 붙인 이름
@export var home := ""
## 세계에 남은 발자취: "곳|제목"을 ;로 잇는다. 대사는 trail.1, trail.2 …
@export var trail := ""
## 지난날의 그늘: "곳|이름". 대사는 foil.meet, foil.half, foil.won
@export var foil := ""
@export_multiline var script_text := ""

var _scenes: Dictionary[String, Array] = {}


## 발자취마다, 그 직업으로 돌파해야 하는 지역의 수
const TRAIL_AFTER: Array[int] = [1, 3, 6]
## 발자취 하나를 되짚을 때마다 그 직업의 공격과 체력이 이만큼 는다.
const TRAIL_POWER := 0.02
## 그늘을 넘어서면 더해지는 힘.
const FOIL_POWER := 0.04


## 이 직업으로 돌파한 지역의 수.
static func won(class_id: StringName = Profile.class_id) -> int:
	return RegionData.ordered().filter(func(r: RegionData) -> bool: return Profile.has_seen("%s.won" % r.id, class_id)).size()


## 되짚은 발자취의 수.
static func trails(class_id: StringName = Profile.class_id) -> int:
	return range(1, TRAIL_AFTER.size() + 1).filter(func(i: int) -> bool: return Profile.has_seen("trail.%d" % i, class_id)).size()


## 이야기를 되짚어 얻은 힘의 비율.
static func resolve(class_id: StringName = Profile.class_id) -> float:
	return trails(class_id) * TRAIL_POWER + (FOIL_POWER if Profile.has_seen("foil.won", class_id) else 0.0)


## 지난날의 그늘이 기다리는가: {place, title, scene}. 아니면 빈 사전.
func next_foil() -> Dictionary:
	if trails(id) < TRAIL_AFTER.size() or Profile.has_seen("foil.won", id):
		return {}
	return {"place": StringName(foil.get_slice("|", 0)), "title": foil.get_slice("|", 1), "scene": "foil.meet", "foil": true}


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


## 다시 읽을 수 있는 이야기인가. 돌파한 지역의 대사는 지나쳤더라도 모두 열린다.
func is_known(scene: String) -> bool:
	if scene.begins_with("prologue."):
		return Profile.has_seen("prologue", id)
	if scene.begins_with("ending."):
		return Profile.has_seen("ink.after", id) and scene == ("ending.light" if Profile.story.get(String(id), {}).get("mind", 0) >= 0 else "ending.dark")
	if scene == "foil.half":
		return Profile.has_seen("foil.won", id)
	var region := scene.get_slice(".", 0)
	return Profile.has_seen(scene, id) or (scene.get_slice(".", 1) in ["arrive", "rest", "boss", "half", "trace"] and Profile.has_seen(region + ".won", id))


const MOMENTS := {"arrive": "들어서며", "rest": "쉬어 가며", "boss": "주인 앞에서", "half": "싸움의 한가운데", "trace": "남은 흔적", "after": "돌아와서", "again": "다시 찾은 날"}
## 걷다가 문득 나누는 말. 저마다 한 번씩만 나온다.
const WALKS := {"night": "밤이 온다", "dawn": "날이 밝는다", "snow": "눈길에서", "coast": "바닷가에서", "dust": "마른 땅에서", "grove": "깊은 숲에서", "void": "갈라진 하늘 아래", "lord": "보랏빛 기둥 앞에서", "won": "밤을 이기고", "fallen": "쓰러졌다가", "siege": "마을이 불타기 전에", "saved": "지켜 낸 밤"}
const BOOK := preload("res://assets/icons/book-cover.svg")

## 책갈피: [{id, name, icon, scenes: [[장면, 제목] …]}]
func chapters() -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"id": "prologue", "name": "처음", "icon": BOOK, "scenes": [["prologue.open", "그날"], ["prologue.guide", "첫걸음"], ["prologue.look", "둘러보며"], ["prologue.fight", "첫 싸움"], ["prologue.end", "떠나며"], ["world", "등불마을에 닿아"]]}]
	for region in RegionData.ordered():
		out.append({"id": String(region.id), "name": region.display_name, "icon": region.icon, "scenes": MOMENTS.keys().map(func(m: String) -> Array: return ["%s.%s" % [region.id, m], MOMENTS[m]])})
	var sights: Array = []
	for place in WorldPlan.PLACES:
		if has_scene("sight." + place):
			sights.append(["sight." + place, WorldPlan.PLACES[place].name])
	for i in range(1, 4):
		sights.append(["camp.%d" % i, "모닥불 곁에서"])
	for kind: StringName in WandererData.KINDS:
		sights.append(["road." + kind, WandererData.KINDS[kind]])
	out.append({"id": "road", "name": "길 위에서", "icon": preload("res://assets/icons/boot-prints.svg"), "scenes": sights})
	var steps := trail.split(";", false)
	out.append({"id": "trail", "name": "발자취", "icon": partner_icon, "scenes": range(steps.size()).map(func(i: int) -> Array: return ["trail.%d" % (i + 1), steps[i].get_slice("|", 1)])})
	out.append({"id": "foil", "name": "지난날의 그늘", "icon": preload("res://assets/icons/two-shadows.svg"), "scenes": [["foil.meet", foil.get_slice("|", 1)], ["foil.half", "흔들리며"], ["foil.won", "보내며"]]})
	out.append({"id": "vow", "name": "심연의 맹약", "icon": preload("res://assets/icons/scales.svg"), "scenes": [["vow.take", "짐을 지며"], ["vow.kept", "짐을 내리며"]]})
	out.append({"id": "draft", "name": "지워진 초고", "icon": Vow.TABLE[&"draft"].icon, "scenes": [["draft.first", "그리다 만 주인"]] + RegionData.ordered().map(func(r: RegionData) -> Array: return ["draft." + r.id, Database.enemy("draft_" + r.id).display_name]) + [["draft.full", "마지막 장까지"]]})
	out.append({"id": "pit", "name": "입 벌린 땅", "icon": preload("res://assets/icons/vortex.svg"), "scenes": RegionData.ordered().map(func(r: RegionData) -> Array: return ["pit." + r.id, Pit.style(r.id).name])})
	var others: Array = []
	for who in FellowData.all():
		if who.id != id:
			others.append([who.key("meet"), "%s, 처음 만난 날" % who.story().hero])
			others.append([who.key("bond"), "%s, 함께 걷고 나서" % who.story().hero])
	out.append({"id": "with", "name": "동행", "icon": preload("res://assets/icons/campfire.svg"), "scenes": others})
	out.append({"id": "answer", "name": "나만의 답", "icon": AnswerData.ICON, "scenes": AnswerData.chapter()})
	out.append({"id": "steed", "name": "탈것", "icon": Steed.TABLE[id].icon, "scenes": Steed.chapter(id)})
	out.append({"id": "home", "name": "나의 터", "icon": preload("res://assets/icons/lantern-flame.svg"), "scenes": Homestead.chapter()})
	out.append({"id": "walk", "name": "나란히 걸으며", "icon": partner_icon, "scenes": WALKS.keys().map(func(w: String) -> Array: return ["walk." + w, WALKS[w]])})
	out.append({"id": "ending", "name": "맺음", "icon": BOOK, "scenes": [["ending.light", "빛 쪽으로"], ["ending.dark", "어둠 쪽으로"]]})
	return out


func has_scene(scene: String) -> bool:
	if scene.begins_with("with."):
		return FellowData.of(StringName(scene.get_slice(".", 1))) != null
	_read()
	return _scenes.has(scene)


func scene_names() -> Array:
	_read()
	return _scenes.keys()


func lines(scene: String) -> Array[Dictionary]:
	if scene.begins_with("with."):
		return FellowData.of(StringName(scene.get_slice(".", 1))).lines(scene.get_slice(".", 2), id)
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
