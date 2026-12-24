class_name SkillZone
extends Node3D
## 일정 시간 남는 장판: 성역(회복+신성 피해)과 화살비(연속 피해)가 함께 쓴다.

const TICK := 0.5

var _attack: AttackData
var _player: Player
var _left := 6.0
var _heal := 0.0
var _tick := 0.0
var _material := ShaderMaterial.new()


static func place(player: Player, skill: SkillData, attack: AttackData, pos: Vector3) -> SkillZone:
	var zone := SkillZone.new()
	zone._attack = attack
	zone._player = player
	zone._left = skill.magnitude
	zone._heal = skill.heal_ratio
	player.get_parent().add_child(zone)
	zone.global_position = pos * Vector3(1, 0, 1)
	return zone


func _ready() -> void:
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * _attack.aoe_radius * 2.0
	mesh.mesh = plane
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material.shader = Vfx.GROUND
	_material.set_shader_parameter(&"shape", Vfx.GroundShape.RUNE)
	_material.set_shader_parameter(&"color", _attack.trail_color)
	_material.set_shader_parameter(&"progress", 1.0)
	mesh.material_override = _material
	mesh.position.y = 0.08
	add_child(mesh)
	var light := OmniLight3D.new()
	light.light_color = _attack.trail_color
	light.light_energy = 1.6
	light.omni_range = _attack.aoe_radius * 1.6
	light.position.y = 1.6
	add_child(light)


func radius() -> float:
	return _attack.aoe_radius


func contains(pos: Vector3) -> bool:
	return (pos - global_position).length() <= _attack.aoe_radius


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0 or not is_instance_valid(_player) or _player.is_dead:
		queue_free()
		return
	_material.set_shader_parameter(&"fade", clampf(_left * 2.0, 0.0, 1.0))
	_tick += delta
	if _tick < TICK:
		return
	_tick -= TICK
	if _heal > 0.0 and contains(_player.global_position):
		_player.heal(_player.max_health * _heal * TICK)
	for target in MeleeQuery.targets_in_circle(get_world_3d(), global_position, _attack.aoe_radius, MeleeQuery.ENEMY):
		var info := DamageInfo.from_attack(_attack, _player, target.global_position)
		info.kind = DamageInfo.Kind.AREA
		info.is_proc = true
		target.receive_hit(info)
	if _attack.projectile_model:
		_rain()


## 화살이 떨어지는 모습. 피해는 위에서 이미 처리했다.
func _rain() -> void:
	for i in 7:
		var arrow: Node3D = _attack.projectile_model.instantiate()
		add_child(arrow)
		var spot := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * sqrt(randf()) * _attack.aoe_radius
		arrow.position = spot + Vector3.UP * randf_range(6.0, 8.0)
		arrow.rotation.x = PI * 0.5
		var tween := arrow.create_tween()
		tween.tween_property(arrow, "position", spot + Vector3.UP * 0.3, randf_range(0.18, 0.3))
		tween.tween_interval(0.5)
		tween.tween_callback(arrow.queue_free)
	Sfx.play(&"arrow", -12.0, 0.2)
