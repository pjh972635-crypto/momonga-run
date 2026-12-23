class_name ExitPortal
extends Node3D
## 방을 정리하면 깨어나는 하강 포탈.

const TRIGGER_RADIUS := 1.1

var active := false

var _material := ShaderMaterial.new()
var _light := OmniLight3D.new()


func _ready() -> void:
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 3.4
	mesh.mesh = plane
	mesh.position.y = 0.1
	_material.shader = preload("res://shaders/portal.gdshader")
	_material.set_shader_parameter(&"power", 0.12)
	mesh.material_override = _material
	add_child(mesh)
	_light.light_color = Color(0.35, 0.55, 1.0)
	_light.omni_range = 7.0
	_light.light_energy = 0.3
	_light.position.y = 1.0
	add_child(_light)


## 플레이어가 들어오면 실행할 동작.
var on_enter: Callable


func activate() -> void:
	active = true
	var tween := create_tween().set_parallel()
	Vfx.tween_param(tween, _material, &"power", 0.12, 1.0, 1.5)
	tween.tween_property(_light, "light_energy", 3.5, 1.5)


func _physics_process(_delta: float) -> void:
	if not active:
		return
	var player: Player = get_tree().get_first_node_in_group(&"player")
	if player and not player.is_dead and player.global_position.distance_to(global_position) < TRIGGER_RADIUS:
		active = false
		Sfx.play(&"summon", -2.0)
		on_enter.call()
