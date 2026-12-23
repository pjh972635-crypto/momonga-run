class_name BlockBody
extends CharacterVisual
## 골격 없이 코드로 움직이는 몸의 공통 부분. CharacterVisual과 같은 방법으로 부린다.
## 하위 클래스는 _build()에서 모양을, _pose()에서 매 틱 자세를 만든다.

var tone := Color.WHITE

var _material := StandardMaterial3D.new()
var _light_material := StandardMaterial3D.new()
var _glow_material := StandardMaterial3D.new()
var _motion: StringName = &"Idle"
var _motion_speed := 1.0
var _clock := 0.0
var _stride := 0.0
## 공격 동작: 시작부터 흐른 시간, 타격 시점, 전체 길이.
var _strike := -1.0
var _strike_hit := 0.5
var _strike_total := 1.0
var _dead := -1.0
var _rise := 1.0
var _rise_time := 1.0
var _spin := false


func setup(_model: PackedScene, _hidden_nodes: Array[String], _right: PackedScene, _left: PackedScene, rim: Color, model_scale := 1.0) -> void:
	root = Node3D.new()
	root.scale = Vector3.ONE * model_scale
	add_child(root)
	_overlay.shader = OVERLAY
	_overlay.set_shader_parameter(&"rim_color", rim)
	_build()
	_apply_overlay(root)


func _build() -> void:
	pass


func _pose(_delta: float) -> void:
	pass


func paint(body: Color, pale: Color, glow: Color) -> void:
	_material.albedo_color = body
	_material.roughness = 0.55
	_light_material.albedo_color = pale
	_light_material.roughness = 0.6
	_glow_material.albedo_color = glow
	_glow_material.emission_enabled = true
	_glow_material.emission = glow
	_glow_material.emission_energy_multiplier = 3.0


func block(parent: Node3D, size: Vector3, pos: Vector3, material: Material, turn := Vector3.ZERO) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = material
	mesh.mesh = box
	mesh.position = pos
	mesh.rotation = turn
	parent.add_child(mesh)
	return mesh


func spike(parent: Node3D, radius: float, height: float, pos: Vector3, turn: Vector3, material: Material, sides := 6) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = radius
	cone.height = height
	cone.radial_segments = sides
	cone.rings = 1
	cone.material = material
	mesh.mesh = cone
	mesh.position = pos
	mesh.rotation = turn
	parent.add_child(mesh)
	return mesh


## 0(준비 시작)~1(타격)~2(회복 끝). 공격 중이 아니면 -1.
func strike_phase() -> float:
	if _strike < 0.0:
		return -1.0
	if _strike < _strike_hit:
		return _strike / _strike_hit
	return 1.0 + (_strike - _strike_hit) / maxf(_strike_total - _strike_hit, 0.01)


func _physics_process(delta: float) -> void:
	if _frozen:
		return
	var dt := delta * _time_scale
	_clock += dt
	if _dead >= 0.0:
		_dead += dt
	else:
		_rise = minf(_rise + dt / _rise_time, 1.0)
		if _strike >= 0.0:
			_strike += dt
			if _strike >= _strike_total:
				_strike = -1.0
		if _motion in [&"Running_A", &"Running_B", &"Running_C"]:
			_stride += dt * 10.0 * _motion_speed
		elif String(_motion).begins_with("Walking"):
			_stride += dt * 5.0 * _motion_speed
	_pose(dt)


# --- CharacterVisual과 같은 조작 ---

func loop(anim: StringName, speed := 1.0, _blend := 0.14) -> void:
	_motion = anim
	_motion_speed = speed
	_strike = -1.0


func once(anim: StringName, duration := 0.0, _blend := 0.06) -> void:
	_strike = -1.0
	if String(anim).begins_with("Death"):
		_dead = 0.0
	elif String(anim).begins_with("Spawn") or String(anim).begins_with("Taunt_"):
		_rise = 0.0
		_rise_time = maxf(duration, 0.4)
	_motion = &"Idle"


func attack(data: AttackData, haste := 1.0) -> void:
	_strike = 0.0
	_strike_hit = data.windup / haste
	_strike_total = data.total_time() / haste
	_spin = data.arc_deg > 300.0


func set_frozen(frozen: bool) -> void:
	_frozen = frozen


func set_time_scale(value: float) -> void:
	_time_scale = value


func anim_position() -> float:
	return _strike


func set_part_visible(_part: String, _shown: bool) -> void:
	pass
