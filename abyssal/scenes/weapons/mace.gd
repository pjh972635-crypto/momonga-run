@tool
extends Node3D
## 성직자의 철퇴. 손잡이 축은 +Y (KayKit 무기 규격).

@export var metal := Color(0.86, 0.72, 0.4)
@export var gem := Color(1.0, 0.9, 0.55)


func _ready() -> void:
	var gold := StandardMaterial3D.new()
	gold.albedo_color = metal
	gold.metallic = 0.6
	gold.roughness = 0.35
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.22, 0.14)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = gem
	glow.emission_enabled = true
	glow.emission = gem
	glow.emission_energy_multiplier = 2.0
	_tube(0.045, 0.045, 0.95, 0.3, wood)
	_tube(0.075, 0.06, 0.09, -0.18, gold)
	_tube(0.09, 0.07, 0.08, 0.72, gold)
	for i in 6:
		var flange := MeshInstance3D.new()
		var box := PrismMesh.new()
		box.size = Vector3(0.36, 0.2, 0.05)
		box.material = gold
		flange.mesh = box
		var angle := TAU * i / 6.0
		flange.rotation = Vector3(0, angle, 0)
		flange.position = Vector3(sin(angle + PI * 0.5) * 0.16, 0.95, cos(angle + PI * 0.5) * 0.16)
		flange.rotate_object_local(Vector3.BACK, -PI * 0.5)
		add_child(flange)
	var core := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.15
	sphere.height = 0.3
	sphere.radial_segments = 8
	sphere.rings = 4
	sphere.material = glow
	core.mesh = sphere
	core.position.y = 0.95
	add_child(core)


func _tube(top: float, bottom: float, height: float, y: float, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = top
	tube.bottom_radius = bottom
	tube.height = height
	tube.radial_segments = 8
	tube.material = material
	mesh.mesh = tube
	mesh.position.y = y
	add_child(mesh)
