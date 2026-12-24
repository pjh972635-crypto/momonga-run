class_name TraceMark
extends Node3D
## 지역마다 하나씩 남은 흔적. 방을 비운 뒤 다가가면 직업마다 다른 대화와 선택이 열린다.

const TRIGGER := 1.9
## 지역 → [조각, 크기, 이름]
const SHAPES: Dictionary[StringName, Array] = {
	&"crypt": ["gen_grave", 1.5, "이름을 새긴 돌"], &"frost": ["gen_ice_wall", 0.8, "얼음 속의 창"],
	&"sunken": ["gen_church_bell", 0.8, "물에 잠긴 종"], &"void": ["gen_broken_gate", 0.62, "문만 남은 자리"],
	&"ash": ["gen_ash_people", 1.0, "재가 된 사람들"], &"grove": ["gen_root_knot", 1.1, "뿌리로 엮은 요람"],
	&"origin": ["gen_mirror", 1.0, "별빛이 고인 거울"], &"ink": ["gen_notice", 0.9, "그리다 만 초상"],
}

signal touched()

var room: DungeonLayout.Room
var ready_check := Callable()
var used := false
var _region: RegionData
var _armed := true
var _mark: TrailMark


static func create(region: RegionData, host: DungeonLayout.Room) -> TraceMark:
	var node := TraceMark.new()
	node._region = region
	node.room = host
	return node


func _ready() -> void:
	set_meta(&"map_color", Color(0.8, 0.9, 1.0))
	var story := StoryData.of(Profile.class_id)
	var shape: Array = SHAPES[_region.id]
	var piece := RegionProps.node(shape[0], shape[1], 0.8)
	piece.position = Vector3(-0.5, 0, -0.5)
	piece.rotation.y = PI * 0.25
	add_child(piece)
	_mark = TrailMark.create(story.partner_icon, story.partner_color, 0.8)
	_mark.position = Vector3(-0.5, 1.3, -0.5)
	add_child(_mark)
	_mark.hide()


func title() -> String:
	return SHAPES[_region.id][2]


func _physics_process(_delta: float) -> void:
	if used or not is_visible_in_tree():
		return
	var open: bool = ready_check.call()
	_mark.visible = open
	var player: Player = get_tree().get_first_node_in_group(&"player")
	if not open or player == null or player.is_dead:
		return
	var near := player.global_position.distance_to(global_position) < TRIGGER
	if near and _armed and not player.is_busy():
		_armed = false
		touched.emit()
	elif not near:
		_armed = true


func spend() -> void:
	used = true
	_mark.take()
