class_name NpcData
extends Resource
## 야영지에 사는 사람. 만날 때마다 다음 이야기를 하고, 직업에 따라 다른 말을 건다.

## 저마다의 머리색, 살빛, 옷색
const FIGURE := "res://assets/characters/figures/npc_%s.png"

@export var id: StringName
@export var display_name := ""
@export var role := ""
## 야영지의 어디에 서 있는가.
@export var spot := Vector2.ZERO
@export var facing := 0.0
## 빌려 입는 직업의 몸과 옷
@export var body: StringName = &"knight"
@export var outfit: Texture2D
## 얼굴을 빌려 올 직업. 비우면 몸의 직업을 따른다.
@export var face: StringName
## 모자나 두건을 쓰는가
@export var covered := false
@export var show_weapon := false
@export var height := 1.0
@export var idle: StringName = &"Idle"
## 한 줄에 한 대사. 빈 줄로 만남을 나눈다. 앞에 @지역을 적으면 그곳을 돌파한 뒤에, @won을 적으면 열여섯 걸음을 이겨 본 뒤에 나온다.
@export_multiline var talk := ""
## 직업 id -> 그 직업에게만 하는 말. 처음 만났을 때 한 번 나온다.
@export var to_class: Dictionary[StringName, String] = {}
## 말을 마치고 열어 주는 것: smith, codex, regions, looks, angling
@export var service: StringName
@export var service_text := ""


## 이 사람의 몸과 옷을 입힌다.
func dress(visual: CharacterVisual) -> void:
	var wear := Database.player_class(body)
	visual.dress(wear, Database.item(wear.start_items[0]) if show_weapon else null)
	if outfit:
		visual.apply_texture(outfit)
	visual.set_part_visible("Class_Hat", covered)
	visual.wear_face(Database.player_class(face).body if face else null, FIGURE % id)
	visual.scale = Vector3.ONE * height
	visual.loop(idle)


## 지금 들려줄 수 있는 만남들.
func meetings() -> Array[String]:
	var out: Array[String] = []
	for block in talk.split("\n\n", false):
		var text := block.strip_edges()
		if text.begins_with("@"):
			var cut := text.find("\n")
			var after := text.substr(1, cut - 1).strip_edges()
			if (Profile.descent_wins() if after == "won" else Profile.region_clears.get(after, 0)) == 0:
				continue
			text = text.substr(cut + 1)
		if text:
			out.append(text)
	return out


func to_lines(text: String) -> Array[Dictionary]:
	var story := StoryData.of(Profile.class_id)
	var hero := story.hero if story else Database.player_class(Profile.class_id).display_name
	var out: Array[Dictionary] = []
	for raw in text.split("\n", false):
		var line := raw.strip_edges()
		if line.begins_with(">"):
			out.append({"kind": StoryData.TELL, "who": "", "text": line.substr(1).strip_edges(), "color": UiStyle.TEXT_DIM})
		elif line.begins_with("나:"):
			out.append(StoryData.parse_say(line, hero))
		elif line:
			out.append({"kind": StoryData.SAY, "who": display_name, "text": line, "color": Color(0.75, 0.9, 0.7)})
	return out
