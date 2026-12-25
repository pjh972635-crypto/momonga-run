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
var _attack: AttackData
var _roar := -1.0
var _flinch := 0.0
## {hip, knee, side, phase, yaw}
var _legs_set: Array[Dictionary] = []


func setup(_model: PackedScene, _hidden_nodes: Array[String], _right: PackedScene, _left: PackedScene, rim: Color, model_scale := 1.0, _whole: Mesh = null) -> void:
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


## 미리 만들어 둔 조각을 붙인다. 이름은 BodyProps 참고.
func piece(parent: Node3D, name_of: String, pos := Vector3.ZERO, size := 1.0, turn := Vector3.ZERO) -> MeshInstance3D:
	var mesh := RegionProps.node("gen_b_" + name_of, size, 0.5)
	mesh.position = pos
	mesh.rotation = turn
	parent.add_child(mesh)
	return mesh


func pivot(parent: Node3D, pos := Vector3.ZERO, turn := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.position = pos
	node.rotation = turn
	parent.add_child(node)
	return node


## 몸통 양옆에 마디 다리를 단다. 조각은 +Z로 뻗은 모양이다.
func add_legs(parent: Node3D, pairs: int, hip: Vector3, length: float, upper: String, lower: String, size := 1.0, fan := 0.55) -> void:
	for pair in pairs:
		for side: float in [-1.0, 1.0]:
			var along := (pair - (pairs - 1) * 0.5) if pairs > 1 else 0.0
			var root_joint := pivot(parent, Vector3(hip.x * side, hip.y, hip.z * along))
			var yaw := PI * 0.5 * side - along * fan * side
			var hip_joint := pivot(root_joint, Vector3.ZERO, Vector3(-0.55, yaw, 0))
			piece(hip_joint, upper, Vector3.ZERO, size)
			var knee := pivot(hip_joint, Vector3(0, 0, length), Vector3(1.35, 0, 0))
			piece(knee, lower, Vector3.ZERO, size)
			_legs_set.append({"hip": hip_joint, "knee": knee, "side": side, "phase": PI * (pair + (0.0 if side > 0.0 else 1.0)), "yaw": yaw})


## 걸음 세기 0~1. 다리를 번갈아 든다.
func step_legs(amount: float, lift := 0.35, swing := 0.3) -> void:
	for leg in _legs_set:
		var beat: float = _stride + leg.phase
		var up := maxf(sin(beat), 0.0) * amount
		leg.hip.rotation = Vector3(-0.55 - up * lift + sin(_clock * 1.7 + leg.phase) * 0.02, leg.yaw + cos(beat) * swing * amount * leg.side, 0)
		leg.knee.rotation.x = 1.35 + up * 0.35


## 걷는 중이면 1에 가깝다.
func gait() -> float:
	if _strike >= 0.0 or _motion == &"Idle" or not (String(_motion).begins_with("Run") or String(_motion).begins_with("Walk")):
		return 0.0
	return 1.0 if String(_motion).begins_with("Run") else 0.65


## 준비 동작의 정점까지 갔다가 타격 순간 풀린다.
func wind(t: float) -> float:
	return smoothstep(0.0, 0.75, t) * (1.0 - smoothstep(0.85, 1.0, t)) if t >= 0.0 else 0.0


## 타격 순간 가장 크고 천천히 돌아온다.
func blow(t: float) -> float:
	return smoothstep(0.84, 1.0, t) * (1.0 - smoothstep(1.35, 2.0, t)) if t >= 0.0 else 0.0


func roar() -> float:
	return sin(clampf(_roar / 1.6, 0.0, 1.0) * PI) if _roar >= 0.0 else 0.0


## 등장할 때 땅에서 솟고, 쓰러지면 옆으로 넘어진다.
func settle(body: Node3D, height: float, sink := 1.8) -> void:
	if _rise < 1.0:
		body.position.y -= (1.0 - smoothstep(0.0, 1.0, _rise)) * sink
	if _dead >= 0.0:
		var fall := smoothstep(0.0, 0.55, _dead)
		body.rotation.z = fall * 1.35
		body.position.y = lerpf(body.position.y, height * 0.35, fall)
	body.rotation.x -= _flinch * 0.18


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
	if _roar >= 0.0:
		_roar += dt
		if _roar > 1.6:
			_roar = -1.0
	_flinch = maxf(0.0, _flinch - dt * 3.0)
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
	elif String(anim).begins_with("Taunt"):
		_roar = 0.0
	elif String(anim).begins_with("Hit"):
		_flinch = 1.0
	_motion = &"Idle"


func attack(data: AttackData, haste := 1.0) -> void:
	_strike = 0.0
	_strike_hit = data.windup / haste
	_strike_total = data.total_time() / haste
	_spin = data.arc_deg > 300.0
	_attack = data


func set_frozen(frozen: bool) -> void:
	_frozen = frozen


func set_time_scale(value: float) -> void:
	_time_scale = value


func anim_position() -> float:
	return _strike


func set_part_visible(_part: String, _shown: bool) -> void:
	pass
