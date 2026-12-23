class_name EventAltar
extends Node3D
## 사건방 한가운데의 제단. 다가가면 선택 창이 열린다.

const TRIGGER := 2.0

signal touched()

var used := false

var _armed := true
var _rune := ShaderMaterial.new()
var _light := OmniLight3D.new()
var _accent := Color.WHITE


static func create(region: RegionData) -> EventAltar:
	var node := EventAltar.new()
	node._accent = region.accent
	return node


func _ready() -> void:
	var plate := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 4.2
	plate.mesh = plane
	plate.position.y = 0.1
	_rune.shader = Vfx.GROUND
	_rune.set_shader_parameter(&"shape", Vfx.GroundShape.RUNE)
	_rune.set_shader_parameter(&"color", _accent)
	plate.material_override = _rune
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plate)
	var sprite := Sprite3D.new()
	sprite.texture = preload("res://assets/icons/aura.svg")
	sprite.pixel_size = 0.012
	sprite.modulate = _accent.lightened(0.3)
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.position.y = 1.7
	sprite.name = "Mark"
	add_child(sprite)
	_light.light_color = _accent
	_light.light_energy = 2.2
	_light.omni_range = 6.0
	_light.position.y = 1.6
	add_child(_light)


func _physics_process(_delta: float) -> void:
	if used or not is_visible_in_tree():
		return
	var player: Player = get_tree().get_first_node_in_group(&"player")
	if player == null or player.is_dead:
		return
	var near := player.global_position.distance_to(global_position) < TRIGGER
	if near and _armed and not player.is_busy():
		_armed = false
		touched.emit()
	elif not near:
		_armed = true


func spend() -> void:
	used = true
	$Mark.hide()
	Vfx.explosion(global_position, 1.8, _accent)
	Vfx.tween_param(create_tween(), _rune, &"fade", 1.0, 0.1, 1.0)
	create_tween().tween_property(_light, "light_energy", 0.2, 1.0)
