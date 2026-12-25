class_name AbyssEye
extends Node3D
## 떠 있는 눈. 둘레의 적을 쏘아보아 다치게 하고 약하게 만든다.

const TICK := 0.5
const RADIUS := 0.52
const HEIGHT := 2.05

var _attack: AttackData
var _player: Player
var _left := 7.0
var _tick := 0.2
var _age := 0.0
var _look := Vector3.BACK
var _eye := MeshInstance3D.new()
var _skin := ShaderMaterial.new()
var _floor_ring := ShaderMaterial.new()


static func summon(player: Player, attack: AttackData, pos: Vector3, seconds: float) -> AbyssEye:
	for old: Node in player.get_tree().get_nodes_in_group(&"abyss_eyes"):
		old.queue_free()
	var eye := AbyssEye.new()
	eye._player = player
	eye._attack = attack
	eye._left = seconds
	player.get_parent().add_child(eye)
	eye.global_position = pos * Vector3(1, 0, 1)
	eye.reset_physics_interpolation()
	return eye


func _ready() -> void:
	add_to_group(&"abyss_eyes")
	var ball := SphereMesh.new()
	ball.radius = RADIUS
	ball.height = RADIUS * 2.0
	ball.radial_segments = 24
	ball.rings = 14
	_eye.mesh = ball
	_skin.shader = preload("res://shaders/abyss_eye.gdshader")
	_skin.set_shader_parameter(&"iris", _attack.trail_color)
	_eye.material_override = _skin
	_eye.position.y = HEIGHT
	_eye.scale = Vector3.ONE * 0.01
	add_child(_eye)
	var lashes := RegionProps.node(RegionProps.PREFIX + "a_void_lashes", 1.0)
	_eye.add_child(lashes)
	var ring := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * _attack.aoe_radius * 2.0
	# 고르지 않은 땅에 붙도록 잘게 나눈다.
	plane.subdivide_width = 10
	plane.subdivide_depth = 10
	ring.mesh = plane
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_floor_ring.shader = preload("res://shaders/zone.gdshader")
	_floor_ring.set_shader_parameter(&"style", 9)
	_floor_ring.set_shader_parameter(&"over", 0.1)
	_floor_ring.set_shader_parameter(&"color", _attack.trail_color)
	ring.material_override = _floor_ring
	add_child(ring)
	var light := OmniLight3D.new()
	light.light_color = _attack.trail_color
	light.light_energy = 1.4
	light.omni_range = _attack.aoe_radius * 1.4
	light.position.y = HEIGHT
	add_child(light)


func _physics_process(delta: float) -> void:
	_left -= delta
	_age += delta
	if _left <= 0.0 or not is_instance_valid(_player) or _player.is_dead:
		queue_free()
		return
	var open := clampf(minf(_age * 4.0, _left * 4.0), 0.0, 1.0)
	_eye.scale = Vector3.ONE * maxf(0.01, open)
	_eye.position.y = HEIGHT + sin(_age * 2.0) * 0.1
	var blink := 1.0 - open
	if fmod(_age, 2.7) > 2.56:
		blink = 1.0
	_skin.set_shader_parameter(&"blink", blink)
	_floor_ring.set_shader_parameter(&"power", open * 0.8)
	_eye.basis = Basis.looking_at(-_look, Vector3.UP if absf(_look.normalized().y) < 0.99 else Vector3.BACK).slerp(_eye.basis.orthonormalized(), exp(-9.0 * delta)).scaled(_eye.scale)
	_tick += delta
	if _tick < TICK:
		return
	_tick -= TICK
	var best := INF
	for target in MeleeQuery.targets_in_circle(get_world_3d(), global_position, _attack.aoe_radius, MeleeQuery.ENEMY):
		_player.kit.gaze(target, 1.2)
		var info := DamageInfo.from_attack(_attack, _player, target.global_position)
		info.kind = DamageInfo.Kind.AREA
		info.is_proc = true
		info.knockback = 0.0
		target.receive_hit(info)
		var gap := target.global_position.distance_to(global_position)
		if gap < best:
			best = gap
			_look = (target.global_position + Vector3.UP - _eye.global_position).normalized()
	if best < INF:
		Sfx.play(&"zap", -20.0, 0.2)
