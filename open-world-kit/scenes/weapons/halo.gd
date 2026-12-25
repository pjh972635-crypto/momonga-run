@tool
extends Node3D
## 성직자의 관과 후광. 머리 뼈에 붙는다.


func _ready() -> void:
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.95, 0.76, 0.35)
	gold.metallic = 0.6
	gold.roughness = 0.35
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.93, 0.91, 0.84)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.86, 0.45)
	# 앞뒤로 납작한 주교관
	for z in [0.1, -0.1]:
		var plate := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(0.78, 0.62, 0.1)
		prism.material = cloth
		plate.mesh = prism
		plate.position = Vector3(0, 1.26, z)
		add_child(plate)
	var base := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 0.43
	tube.bottom_radius = 0.46
	tube.height = 0.3
	tube.radial_segments = 12
	tube.material = cloth
	base.mesh = tube
	base.position.y = 0.9
	add_child(base)
	var band := MeshInstance3D.new()
	var rim := CylinderMesh.new()
	rim.top_radius = 0.475
	rim.bottom_radius = 0.49
	rim.height = 0.11
	rim.radial_segments = 12
	rim.material = gold
	band.mesh = rim
	band.position.y = 0.8
	add_child(band)
	for size in [Vector3(0.07, 0.34, 0.04), Vector3(0.22, 0.07, 0.04)]:
		var bar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = size
		box.material = gold
		bar.mesh = box
		bar.position = Vector3(0, 1.2 if size.y > 0.1 else 1.24, 0.17)
		add_child(bar)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.6
	torus.outer_radius = 0.66
	torus.material = glow
	ring.mesh = torus
	ring.position = Vector3(0, 0.75, -0.42)
	ring.rotation.x = PI * 0.5
	add_child(ring)
