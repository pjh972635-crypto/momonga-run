class_name SpiritWolf
extends CharacterBody3D
## 사냥꾼의 영혼 늑대. 모델과 동작은 모두 코드로 만든다(전용 리소스가 없다).
## 플레이어를 따라다니다 표식이 있는 적, 없으면 가까운 적을 문다.

const SPEED := 8.5
const BITE_RANGE := 1.5
const BITE_TIME := 0.75
const BITE_HIT := 0.22
const LEASH := 13.0
const COLOR := Color(0.35, 0.85, 0.8)

var _attack: AttackData
var _player: Player
var _left := 20.0
var _side := 1.0
var _target: Combatant
var _bite := -1.0
var _bitten := false
var _rest := 0.0
var _stride := 0.0
var _path_timer := 0.0
var _path: PackedVector3Array = []

var _body := Node3D.new()
var _lift := 0.0
var _head := Node3D.new()
var _jaw := Node3D.new()
var _tail := Node3D.new()
var _legs: Array[Node3D] = []


static func summon(player: Player, attack: AttackData, seconds: float, side: float) -> SpiritWolf:
	var wolf := SpiritWolf.new()
	wolf._player = player
	wolf._attack = attack
	wolf._left = seconds
	wolf._side = side
	player.get_parent().add_child(wolf)
	wolf.global_position = player.global_position + player.forward().rotated(Vector3.UP, PI * 0.5 * side) * 0.8
	wolf.reset_physics_interpolation()
	return wolf


func _ready() -> void:
	add_to_group(&"companions")
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 0
	set_meta(&"grounded", true)
	collision_mask = MeleeQuery.WORLD
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.35
	shape.shape = sphere
	shape.position.y = 0.5
	add_child(shape)
	_build()
	Vfx.explosion(global_position, 1.2, COLOR)


func _part(parent: Node3D, size: Vector3, pos: Vector3, material: Material, pitch := 0.0) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = material
	mesh.mesh = box
	mesh.position = pos
	mesh.rotation.x = pitch
	parent.add_child(mesh)
	return mesh


func _cone(parent: Node3D, radius: float, height: float, pos: Vector3, pitch: float, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = radius
	cone.height = height
	cone.radial_segments = 5
	cone.material = material
	mesh.mesh = cone
	mesh.position = pos
	mesh.rotation.x = pitch
	parent.add_child(mesh)


func _build() -> void:
	var fur := StandardMaterial3D.new()
	fur.albedo_color = Color(0.13, 0.3, 0.36)
	fur.emission_enabled = true
	fur.emission = COLOR
	fur.emission_energy_multiplier = 0.05
	fur.rim_enabled = true
	fur.rim = 0.6
	var pale := fur.duplicate() as StandardMaterial3D
	pale.albedo_color = Color(0.42, 0.66, 0.68)
	var eye := StandardMaterial3D.new()
	eye.albedo_color = Color.WHITE
	eye.emission_enabled = true
	eye.emission = Color(0.9, 1.0, 0.7)
	eye.emission_energy_multiplier = 4.0
	add_child(_body)
	_body.position.y = 0.62
	_part(_body, Vector3(0.42, 0.44, 0.55), Vector3(0, 0.04, 0.22), fur)
	_part(_body, Vector3(0.34, 0.36, 0.6), Vector3(0, 0.0, -0.28), fur)
	_part(_body, Vector3(0.3, 0.3, 0.2), Vector3(0, -0.04, 0.48), pale)
	_body.add_child(_head)
	_head.position = Vector3(0, 0.3, 0.55)
	_part(_head, Vector3(0.42, 0.36, 0.38), Vector3(0, 0.05, 0.05), fur)
	_part(_head, Vector3(0.2, 0.15, 0.28), Vector3(0, -0.01, 0.34), pale)
	_part(_head, Vector3(0.08, 0.06, 0.05), Vector3(0, 0.06, 0.49), eye).material_override = _dark()
	for x in [-0.13, 0.13]:
		_cone(_head, 0.09, 0.26, Vector3(x, 0.33, -0.02), -0.15, fur)
		_part(_head, Vector3(0.07, 0.05, 0.03), Vector3(x, 0.09, 0.245), eye)
	_head.add_child(_jaw)
	_jaw.position = Vector3(0, -0.09, 0.2)
	_part(_jaw, Vector3(0.16, 0.05, 0.24), Vector3(0, -0.02, 0.12), pale)
	_body.add_child(_tail)
	_tail.position = Vector3(0, 0.12, -0.55)
	_part(_tail, Vector3(0.16, 0.16, 0.48), Vector3(0, 0.06, -0.22), fur, 0.35)
	_part(_tail, Vector3(0.11, 0.11, 0.18), Vector3(0, 0.16, -0.48), pale, 0.35)
	for spot in [Vector3(-0.15, -0.12, 0.34), Vector3(0.15, -0.12, 0.34), Vector3(-0.13, -0.12, -0.42), Vector3(0.13, -0.12, -0.42)]:
		var leg := Node3D.new()
		leg.position = spot
		_body.add_child(leg)
		_part(leg, Vector3(0.13, 0.42, 0.15), Vector3(0, -0.18, 0), fur)
		_part(leg, Vector3(0.14, 0.1, 0.2), Vector3(0, -0.43, 0.04), pale)
		_legs.append(leg)
	var light := OmniLight3D.new()
	light.light_color = COLOR
	light.light_energy = 0.5
	light.omni_range = 3.0
	light.position.y = 2.0
	add_child(light)


func _dark() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.05, 0.07, 0.08)
	return material


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0 or not is_instance_valid(_player) or _player.is_dead:
		Vfx.dust(global_position, 12, Color(COLOR, 0.5))
		queue_free()
		return
	_rest = maxf(0.0, _rest - delta)
	if _bite >= 0.0:
		_process_bite(delta)
	else:
		_process_hunt(delta)
	_animate(delta)


func _pick() -> Combatant:
	var kit := _player.kit
	var marked: Variant = kit.get("marked")
	if is_instance_valid(marked) and not marked.is_dead:
		return marked
	var best: Combatant = null
	var best_gap := LEASH
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if not enemy.is_targetable() or enemy.state == Enemy.State.PATROL:
			continue
		var gap := enemy.global_position.distance_to(global_position)
		if gap < best_gap and enemy.global_position.distance_to(_player.global_position) < LEASH:
			best_gap = gap
			best = enemy
	return best


func _process_hunt(delta: float) -> void:
	_target = _pick()
	var goal := _player.global_position - _player.forward() * 0.8 + _player.forward().cross(Vector3.UP) * 1.3 * _side
	var stop := 0.5
	if _target:
		goal = _target.global_position
		stop = BITE_RANGE + _target.body_radius - 0.25
	if goal.distance_to(global_position) > 18.0:
		global_position = _player.global_position
		reset_physics_interpolation()
	var offset := (goal - global_position) * Vector3(1, 0, 1)
	if _target and offset.length() <= stop + 0.15:
		velocity = velocity.lerp(Vector3.ZERO, 1.0 - exp(-14.0 * delta))
		_turn(offset, delta)
		if _rest <= 0.0:
			_bite = 0.0
			_bitten = false
	elif offset.length() > stop:
		var dir := _route(goal, delta)
		velocity = velocity.lerp(dir * minf(SPEED, offset.length() * 5.0), 1.0 - exp(-10.0 * delta))
		_turn(velocity, delta)
	else:
		velocity = velocity.lerp(Vector3.ZERO, 1.0 - exp(-10.0 * delta))
	var before := global_position
	set_collision_mask_value(4, not Ground.is_raised(before))
	move_and_slide()
	global_position.y = 0.0
	var ground := Ground.height(global_position)
	_lift += (ground - _lift) * (1.0 - exp(-20.0 * delta))


func _route(goal: Vector3, delta: float) -> Vector3:
	if MeleeQuery.has_line_of_sight(get_world_3d(), global_position, goal) and Ground.strolls(global_position, goal, 0.45):
		return ((goal - global_position) * Vector3(1, 0, 1)).normalized()
	_path_timer -= delta
	if _path_timer <= 0.0:
		_path_timer = 0.25
		_path = NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, goal, true)
	for point in _path:
		var step := (point - global_position) * Vector3(1, 0, 1)
		if step.length() > 0.4:
			return step.normalized()
	return ((goal - global_position) * Vector3(1, 0, 1)).normalized()


func _turn(dir: Vector3, delta: float) -> void:
	if dir.length() > 0.1:
		_body.rotation.y = rotate_toward(_body.rotation.y, atan2(dir.x, dir.z), 12.0 * delta)


func _process_bite(delta: float) -> void:
	_bite += delta
	if not _bitten and _bite >= BITE_HIT:
		_bitten = true
		if is_instance_valid(_target) and not _target.is_dead and _target.global_position.distance_to(global_position) < BITE_RANGE + _target.body_radius + 0.8:
			var info := DamageInfo.from_attack(_attack, _player, _target.global_position)
			info.is_proc = true
			info.direction = ((_target.global_position - global_position) * Vector3(1, 0, 1)).normalized()
			_target.receive_hit(info)
			_player.kit.on_bite(_target)
			Sfx.play(&"hit", -10.0, 0.2)
	if _bite >= BITE_TIME * 0.6:
		_bite = -1.0
		_rest = BITE_TIME * 0.4


## 걷기: 대각선 다리가 짝을 이루어 움직인다. 물기: 몸을 웅크렸다 앞으로 뻗는다.
func _animate(delta: float) -> void:
	var speed := velocity.length()
	_stride += speed * delta * 2.6
	var swing := clampf(speed / SPEED, 0.0, 1.0)
	for i in 4:
		var phase := _stride + (PI if i in [1, 2] else 0.0)
		_legs[i].rotation.x = sin(phase) * 0.95 * swing
	_body.position.y = _lift + 0.62 + absf(sin(_stride)) * 0.09 * swing + sin(Time.get_ticks_msec() * 0.003) * 0.012
	_tail.rotation = Vector3(0.25 * swing, sin(Time.get_ticks_msec() * 0.007) * 0.35, 0)
	var lunge := 0.0
	if _bite >= 0.0:
		var t := _bite / BITE_HIT
		lunge = -0.35 * t if t < 0.6 else clampf((t - 0.6) * 2.5, 0.0, 1.0) * maxf(0.0, 1.6 - t * 0.8)
	_head.position.z = 0.55 + lunge * 0.3
	_head.rotation.x = -0.3 * maxf(lunge, 0.0) + 0.05 * sin(_stride)
	_jaw.rotation.x = 0.75 * clampf(lunge, 0.0, 1.0)
	_body.rotation.x = -0.18 * lunge
