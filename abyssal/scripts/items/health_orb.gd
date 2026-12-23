class_name HealthOrb
extends Node3D
## 적이 떨어뜨리는 회복 구슬. 가까이 가면 빨려온다.

const HEAL := 14.0
const MAGNET := 3.0

var _age := 0.0
var _speed := 0.0


static func drop(host: Node, pos: Vector3) -> HealthOrb:
	var orb := HealthOrb.new()
	host.add_child.call_deferred(orb)
	orb.position = pos + Vector3.UP * 0.7
	return orb


func _ready() -> void:
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.17
	sphere.height = 0.34
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.9, 0.1, 0.15)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.12, 0.18)
	material.emission_energy_multiplier = 3.0
	sphere.material = material
	mesh.mesh = sphere
	add_child(mesh)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.25, 0.3)
	light.omni_range = 2.4
	light.light_energy = 1.2
	add_child(light)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_age += delta
	position.y = 0.7 + sin(_age * 3.0) * 0.12
	var player: Player = get_tree().get_first_node_in_group(&"player")
	if _age < 0.5 or player == null or player.is_dead or player.health >= player.max_health:
		_speed = 0.0
		return
	var offset := (player.global_position - global_position) * Vector3(1, 0, 1)
	if offset.length() < 0.6:
		player.heal(HEAL)
		Sfx.play(&"heal", -6.0)
		queue_free()
	elif offset.length() < MAGNET or _speed > 0.0:
		_speed = minf(_speed + 30.0 * delta, 14.0)
		global_position += offset.normalized() * _speed * delta
