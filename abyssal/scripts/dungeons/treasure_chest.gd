class_name TreasureChest
extends Node3D
## 다가가면 열리는 상자.

const TRIGGER := 2.1
const SCALE := 0.95

signal opened(pos: Vector3)

var is_open := false

var _mesh: Node3D
var _light := OmniLight3D.new()


func _ready() -> void:
	_mesh = load("res://assets/dungeon/chest_gold.glb").instantiate()
	var material := StandardMaterial3D.new()
	material.albedo_texture = DungeonBuilder.TEXTURE
	material.emission_enabled = true
	material.emission = Color(0.35, 0.22, 0.05)
	for mesh: MeshInstance3D in _mesh.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = material
	_mesh.scale = Vector3.ONE * SCALE
	add_child(_mesh)
	_light.light_color = Color(1.0, 0.78, 0.35)
	_light.light_energy = 1.6
	_light.omni_range = 5.0
	_light.position.y = 1.8
	add_child(_light)


func _physics_process(_delta: float) -> void:
	if is_open or not is_visible_in_tree():
		return
	var player: Player = get_tree().get_first_node_in_group(&"player")
	if player and not player.is_dead and player.global_position.distance_to(global_position) < TRIGGER:
		_open()


func _open() -> void:
	is_open = true
	Sfx.play(&"chest")
	Vfx.explosion(global_position, 1.3, Color(1.0, 0.78, 0.35))
	var tween := create_tween()
	tween.tween_property(_mesh, "scale", Vector3(1.15, 0.75, 1.15) * SCALE, 0.09)
	tween.tween_property(_mesh, "scale", Vector3.ONE * SCALE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_light, "light_energy", 0.0, 1.0)
	var lid: Node3D = _mesh.find_child("chest_gold_lid", true, false)
	create_tween().tween_property(lid, "rotation:x", deg_to_rad(-105.0), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	opened.emit(global_position)
