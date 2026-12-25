class_name Projectile
extends Node3D
## 직선 투사체. 매 프레임 이동 구간 전체를 검사해 빠른 탄도 벽을 뚫지 않는다.

const LIFETIME := 3.0

signal exploded(pos: Vector3)

var _attack: AttackData
var _shooter: Combatant
var _direction := Vector3.FORWARD
var _mask := MeleeQuery.PLAYER
var _age := 0.0
var _pierce := false
var _pierce_left := 0
## 0이면 가는 선(적의 화살), 크면 굵은 탄(플레이어).
var _radius := 0.0
var _life := LIFETIME
## 다른 효과를 부르지 않는 부가 탄.
var is_proc := false
## 관통할 때마다 곱해지는 피해.
var pierce_gain := 1.0
var _power := 1.0
var _struck: Array[Combatant] = []
var _lift := 0.0
## 이만큼 날아간 뒤 쏜 이에게 돌아온다. 0이면 돌아오지 않는다.
var _turn_at := 0.0


static func launch(host: Node, shooter: Combatant, attack: AttackData, model: PackedScene, direction: Vector3, mask: int) -> Projectile:
	var projectile := Projectile.new()
	projectile._attack = attack
	projectile._shooter = shooter
	projectile._mask = mask
	if model:
		projectile.add_child(model.instantiate())
	var light := OmniLight3D.new()
	light.light_color = attack.trail_color
	light.omni_range = 2.5
	light.light_energy = 1.2
	projectile.add_child(light)
	if mask == MeleeQuery.ENEMY:
		projectile._radius = attack.projectile_radius
		projectile._pierce_left = attack.pierce
		projectile._life = attack.max_range / attack.projectile_speed
	host.add_child(projectile)
	projectile.global_position = shooter.global_position + Vector3.UP * 1.0 + direction * 0.7
	projectile._lift_from(shooter)
	projectile._aim(direction)
	projectile.reset_physics_interpolation()
	return projectile


## 관통하는 검기. 폭이 있으므로 원형 판정을 쓴다.
func make_wave(color: Color) -> void:
	_pierce = true
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 3.4
	mesh.mesh = plane
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = Vfx.SLASH
	material.set_shader_parameter(&"sweep", 0.95)
	material.set_shader_parameter(&"arc", 1.9)
	material.set_shader_parameter(&"inner", 0.6)
	material.set_shader_parameter(&"color", color)
	mesh.material_override = material
	mesh.position.z = -0.9
	add_child(mesh)


## seconds 뒤에 돌아선다. 갈 때 맞은 이도 올 때 다시 맞는다.
func come_back(seconds: float, radius: float) -> void:
	_turn_at = seconds
	_radius = radius
	_life = seconds * 2.0 + 0.5
	_pierce_left = 9


## 시전자가 아닌 곳에서 나간다.
func start_at(pos: Vector3) -> void:
	global_position = pos * Vector3(1, 0, 1) + Vector3.UP * global_position.y + _direction * 0.7
	reset_physics_interpolation()


## 초승달 모양의 검기. 판정은 굵은 탄 그대로다.
func make_crescent(color: Color, radius: float) -> void:
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 4.4
	mesh.mesh = plane
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/slash.gdshader")
	material.set_shader_parameter(&"arc", deg_to_rad(150.0))
	material.set_shader_parameter(&"color", color)
	material.set_shader_parameter(&"sweep", 0.8)
	material.set_shader_parameter(&"fade", 1.0)
	mesh.material_override = material
	add_child(mesh)


## 만들어 둔 조각을 탄의 모습으로 쓴다. 날아가며 앞축으로 돈다.
func make_piece(piece: String, size: float, spin := 0.5) -> void:
	var mesh := RegionProps.node(RegionProps.PREFIX + piece, size, 0.2)
	mesh.rotation.x = PI * 0.5
	add_child(mesh)
	if spin <= 0.0:
		return
	mesh.create_tween().set_loops().tween_property(mesh, "rotation:z", TAU, spin).as_relative()


## 빛나는 구체 탄.
func make_orb(color: Color, radius := 0.24) -> void:
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 3.0
	sphere.material = material
	mesh.mesh = sphere
	add_child(mesh)


func _sweep_pierce() -> void:
	for target in MeleeQuery.targets_in_circle(get_world_3d(), global_position, 1.1, _mask):
		if _struck.has(target):
			continue
		_struck.append(target)
		if not is_instance_valid(_shooter):
			return
		var info := DamageInfo.from_attack(_attack, _shooter, target.global_position)
		info.kind = DamageInfo.Kind.PROJECTILE
		info.is_proc = true
		info.direction = _direction
		target.receive_hit(info)


## 굵은 탄의 명중 검사. 사라졌으면 true.
func _sweep_body() -> bool:
	if not is_instance_valid(_shooter):
		queue_free()
		return true
	for target in MeleeQuery.targets_in_circle(get_world_3d(), global_position, _radius, _mask):
		if _struck.has(target):
			continue
		_struck.append(target)
		if _attack.explode_radius > 0.0:
			_explode()
			queue_free()
			return true
		var info := DamageInfo.from_attack(_attack, _shooter, target.global_position)
		info.kind = DamageInfo.Kind.PROJECTILE
		info.direction = _direction
		info.amount *= _power
		info.is_proc = is_proc
		info.hit_position = global_position
		if target.receive_hit(info) == DamageInfo.Result.EVADED:
			continue
		if _pierce_left <= 0:
			queue_free()
			return true
		_pierce_left -= 1
		_power *= pierce_gain
	return false


func _explode() -> void:
	if not is_instance_valid(_shooter):
		return
	Vfx.explosion(global_position * Vector3(1, 0, 1), _attack.explode_radius, _attack.trail_color)
	Sfx.play(&"explosion", -9.0)
	for target in MeleeQuery.targets_in_circle(get_world_3d(), global_position, _attack.explode_radius, _mask):
		var info := DamageInfo.from_attack(_attack, _shooter, target.global_position)
		info.kind = DamageInfo.Kind.AREA
		info.is_proc = is_proc
		info.direction = ((target.global_position - global_position) * Vector3(1, 0, 1)).normalized()
		target.receive_hit(info)
	exploded.emit(global_position)


func _aim(direction: Vector3) -> void:
	_direction = direction
	rotation.y = atan2(direction.x, direction.z)


## 판정은 평면에서 하고 모습만 땅을 따라 오르내린다. 절벽을 넘을 때도 부드럽게 휜다.
func _follow_ground(delta: float) -> void:
	# 조금 앞의 땅을 보고 미리 떠오른다.
	var goal := Ground.height(global_position + _direction * 0.7)
	var by := goal - _lift if delta <= 0.0 else (goal - _lift) * (1.0 - exp(-_attack.projectile_speed * 0.9 * delta))
	if absf(by) < 0.0001:
		return
	_lift += by
	for child in get_children():
		if child is Node3D:
			child.position.y += by


func _lift_from(shooter: Combatant) -> void:
	_lift = shooter.lift
	for child in get_children():
		if child is Node3D:
			child.position.y += _lift
	child_entered_tree.connect(_on_child)


func _on_child(child: Node) -> void:
	if child is Node3D:
		child.position.y += _lift


func _physics_process(delta: float) -> void:
	_age += delta
	_follow_ground(delta)
	if _turn_at > 0.0 and _age > _turn_at:
		_turn_at = 0.0
		_struck.clear()
		if is_instance_valid(_shooter):
			_aim(((_shooter.global_position - global_position) * Vector3(1, 0, 1)).normalized())
	if _age > _life:
		if _attack.explode_radius > 0.0:
			_explode()
		queue_free()
		return
	if _pierce:
		_sweep_pierce()
	elif _radius > 0.0 and _sweep_body():
		return
	var from := global_position
	var to := from + _direction * _attack.projectile_speed * delta
	var query := PhysicsRayQueryParameters3D.create(from - _direction * 0.3, to, MeleeQuery.WORLD if _pierce or _radius > 0.0 else MeleeQuery.WORLD | _mask)
	query.hit_from_inside = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		global_position = to
		return
	var target := hit.collider as Combatant
	if target == null:
		Vfx.hit(hit.position, -_direction, false, Color(0.7, 0.7, 0.75))
		Sfx.play(&"arrow_wall", -12.0)
		if _attack.explode_radius > 0.0:
			_explode()
		queue_free()
		return
	if not is_instance_valid(_shooter):
		queue_free()
		return
	var info := DamageInfo.from_attack(_attack, _shooter, target.global_position)
	info.kind = DamageInfo.Kind.PROJECTILE
	info.direction = _direction
	info.hit_position = hit.position
	match target.receive_hit(info):
		DamageInfo.Result.EVADED:
			global_position = to
		DamageInfo.Result.PARRIED:
			_reflect(target)
		_:
			queue_free()


## 완벽 방어된 투사체는 방어자의 것이 되어 쏜 적에게 돌아간다.
func _reflect(new_owner: Combatant) -> void:
	var back := _direction * -1.0
	if is_instance_valid(_shooter) and not _shooter.is_dead:
		back = ((_shooter.global_position - global_position) * Vector3(1, 0, 1)).normalized()
	_shooter = new_owner
	_mask = MeleeQuery.ENEMY
	_attack = _attack.duplicate()
	_attack.damage_mult = 2.0
	_attack.poise_damage = 60.0
	_attack.projectile_speed *= 1.4
	_age = 0.0
	_aim(back)
