class_name RestShrine
extends Node3D
## 한 번만 쓸 수 있는 회복 지점.

const TRIGGER := 1.5
const HEAL_RATIO := 0.5

var used := false

var _material := ShaderMaterial.new()
var _light := OmniLight3D.new()


func _ready() -> void:
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 3.0
	mesh.mesh = plane
	mesh.position.y = 0.1
	_material.shader = Vfx.GROUND
	_material.set_shader_parameter(&"shape", Vfx.GroundShape.RUNE)
	_material.set_shader_parameter(&"color", Color(0.35, 1.0, 0.55))
	mesh.material_override = _material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	_light.light_color = Color(0.4, 1.0, 0.6)
	_light.light_energy = 1.8
	_light.omni_range = 6.0
	_light.position.y = 1.4
	add_child(_light)


func _physics_process(_delta: float) -> void:
	if used or not is_visible_in_tree():
		return
	var player: Player = get_tree().get_first_node_in_group(&"player")
	# 체력이 가득하면 아껴 둔다.
	if player == null or player.is_dead or player.health >= player.max_health:
		return
	if player.global_position.distance_to(global_position) < TRIGGER:
		used = true
		player.heal(player.max_health * HEAL_RATIO)
		Sfx.play(&"heal")
		Vfx.explosion(global_position, 1.4, Color(0.35, 1.0, 0.55))
		Events.toast.emit("촛불이 상처를 아물게 했다", null, Color(0.55, 1.0, 0.7))
		Vfx.tween_param(create_tween(), _material, &"fade", 1.0, 0.12, 1.2)
		create_tween().tween_property(_light, "light_energy", 0.2, 1.2)
