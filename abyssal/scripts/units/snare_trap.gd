class_name SnareTrap
extends Node3D
## 사냥꾼의 덫: 적이 밟으면 주위를 묶고 피해를 준다.

const ARM_TIME := 0.35
const LIFETIME := 16.0
const TRIGGER := 1.3
const HOLD := 2.2
const COLOR := Color(0.95, 0.75, 0.35)

var _attack: AttackData
var _player: Player
var _age := 0.0
var _jaws: Array[Node3D] = []


static func place(player: Player, attack: AttackData, pos: Vector3) -> SnareTrap:
	var trap := SnareTrap.new()
	trap._attack = attack
	trap._player = player
	player.get_parent().add_child(trap)
	trap.global_position = pos * Vector3(1, 0, 1)
	return trap


func _ready() -> void:
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.45, 0.47, 0.52)
	steel.metallic = 0.7
	steel.roughness = 0.4
	for side in 2:
		var jaw := Node3D.new()
		jaw.rotation.y = PI * side
		add_child(jaw)
		_jaws.append(jaw)
		for i in 7:
			var angle := PI * (i + 0.5) / 7.0
			var tooth := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.08
			cone.height = 0.3
			cone.radial_segments = 5
			cone.material = steel
			tooth.mesh = cone
			tooth.position = Vector3(cos(angle) * 0.6, 0.14, sin(angle) * 0.6)
			jaw.add_child(tooth)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.54
	torus.outer_radius = 0.66
	torus.material = steel
	ring.mesh = torus
	ring.position.y = 0.05
	add_child(ring)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > LIFETIME or not is_instance_valid(_player) or not _player.can_process():
		queue_free()
		return
	if _age < ARM_TIME:
		return
	for target in MeleeQuery.targets_in_circle(get_world_3d(), global_position, TRIGGER, MeleeQuery.ENEMY):
		if target is Enemy and target.is_targetable():
			_snap()
			return


func _snap() -> void:
	set_physics_process(false)
	Sfx.play(&"gate", -6.0, 0.2)
	Vfx.explosion(global_position, _attack.aoe_radius, COLOR)
	for target in MeleeQuery.targets_in_circle(get_world_3d(), global_position, _attack.aoe_radius, MeleeQuery.ENEMY):
		var info := DamageInfo.from_attack(_attack, _player, target.global_position)
		info.kind = DamageInfo.Kind.AREA
		if target.receive_hit(info) == DamageInfo.Result.HIT and not target.is_dead:
			target.statuses.hold(HOLD)
	var tween := create_tween()
	for jaw in _jaws:
		tween.parallel().tween_property(jaw, "rotation:x", -1.2, 0.08)
	tween.tween_interval(0.8)
	tween.tween_callback(queue_free)
