class_name Gate
extends StaticBody3D
## 전투가 시작되면 바닥에서 솟아오르는 철창.

const HEIGHT := 2.7

var closed := false

var _bars := Node3D.new()
var _shape := CollisionShape3D.new()


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	var box := BoxShape3D.new()
	box.size = Vector3(2.2, 4.0, 0.5)
	_shape.shape = box
	_shape.position.y = 2.0
	add_child(_shape)
	add_child(_bars)
	_bars.position.y = -HEIGHT - 0.2
	_bars.visible = false
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.13, 0.13, 0.16)
	iron.metallic = 0.7
	iron.roughness = 0.45
	for i in 5:
		_bar(Vector3(-0.8 + i * 0.4, HEIGHT * 0.5, 0), Vector3(0.11, HEIGHT, 0.11), iron)
	for y in [0.7, 1.8]:
		_bar(Vector3(0, y, 0), Vector3(2.0, 0.12, 0.08), iron)


func _bar(pos: Vector3, size: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = material
	mesh.mesh = box
	mesh.position = pos
	_bars.add_child(mesh)


func set_closed(value: bool) -> void:
	if closed == value:
		return
	closed = value
	collision_layer = MeleeQuery.WORLD if closed else 0
	_bars.visible = true
	Sfx.play(&"gate", -3.0)
	Vfx.dust(global_position, 14)
	var tween := create_tween()
	tween.tween_property(_bars, "position:y", 0.0 if closed else -HEIGHT - 0.2, 0.35 if closed else 1.0).set_trans(Tween.TRANS_BACK if closed else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if closed else Tween.EASE_IN)
	if not closed:
		tween.tween_callback(_bars.hide)
