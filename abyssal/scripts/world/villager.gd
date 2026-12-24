class_name Villager
extends Node3D
## 마을에 선 사람. 다가가면 돌아보고 말을 건다.

const SIGHT := 34.0

var data: NpcData
var _visual: CharacterVisual
var _mark: Label3D
var _goal := 0.0


static func create(npc: NpcData) -> Villager:
	var node := Villager.new()
	node.data = npc
	return node


func _ready() -> void:
	_visual = CharacterVisual.new()
	add_child(_visual)
	var wear := Database.player_class(data.body)
	_visual.dress(wear, Database.item(wear.start_items[0]) if data.show_weapon else null)
	if data.outfit:
		_visual.apply_texture(data.outfit)
	_visual.scale = Vector3.ONE * data.height
	_visual.loop(data.idle)
	_goal = deg_to_rad(data.facing)
	_visual.rotation.y = _goal
	var body := StaticBody3D.new()
	body.collision_layer = MeleeQuery.WORLD
	var shape := CollisionShape3D.new()
	var round_shape := CylinderShape3D.new()
	round_shape.radius = 0.45
	round_shape.height = 2.0
	shape.shape = round_shape
	shape.position.y = 1.0
	body.add_child(shape)
	add_child(body)
	_mark = Label3D.new()
	_mark.font = UiStyle.HEAD_FONT
	_mark.font_size = 40
	_mark.pixel_size = 0.008
	_mark.outline_size = 12
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.no_depth_test = true
	_mark.position.y = 2.75
	add_child(_mark)
	refresh()


func _seen() -> Dictionary:
	return Profile.story.get_or_add(String(Profile.class_id), {})


func _key() -> String:
	return "npc." + String(data.id)


## 아직 듣지 못한 말이 있는가.
func has_news() -> bool:
	var seen := _seen()
	return (data.to_class.has(Profile.class_id) and seen.get(_key() + ".me", 0) == 0) or seen.get(_key(), 0) < data.meetings().size()


## 이번 만남에서 할 말. 다 들었으면 마지막 말을 되풀이한다.
func next_lines() -> Array[Dictionary]:
	var seen := _seen()
	if data.to_class.has(Profile.class_id) and seen.get(_key() + ".me", 0) == 0:
		seen[_key() + ".me"] = 1
		return data.to_lines(data.to_class[Profile.class_id])
	var meetings := data.meetings()
	var index: int = seen.get(_key(), 0)
	seen[_key()] = mini(index + 1, meetings.size())
	return data.to_lines(meetings[mini(index, meetings.size() - 1)])


func refresh() -> void:
	_mark.text = data.display_name + ("  !" if has_news() else "")
	_mark.modulate = Color(1.0, 0.9, 0.62) if has_news() else Color(0.86, 0.84, 0.78)


func face(who: Vector3) -> void:
	var way := who - global_position
	_goal = atan2(way.x, way.z)


func rest() -> void:
	_goal = deg_to_rad(data.facing)


func _process(delta: float) -> void:
	_visual.rotation.y = lerp_angle(_visual.rotation.y, _goal, 1.0 - exp(-6.0 * delta))
