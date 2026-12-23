class_name SweepBeam
extends Node3D
## 시전자에게서 뻗어 나와 회전하는 광선. 기둥 뒤에 숨거나 회전을 앞질러 피한다.

const WIDTH := 0.55
const HIT_GAP := 0.45

var _user: Enemy
var _attack: AttackData
var _left := 1.0
var _total := 1.0
var _turn := 0.0
var _angle := 0.0
var _hot := false
var _next := 0.0
var _rays: Array[MeshInstance3D] = []


## 예고선. fire()를 부르면 그 자리에서 불을 뿜는다.
static func create(user: Enemy, attack: AttackData) -> SweepBeam:
	var beam := SweepBeam.new()
	beam._user = user
	beam._attack = attack
	beam._left = attack.windup + 0.2
	# 플레이어를 향해 도는 쪽을 고른다.
	beam._turn = deg_to_rad(attack.arc_deg) * ([-1.0, 1.0].pick_random())
	beam._angle = -beam._turn * (0.5 if attack.special_count <= 1 else 0.0)
	user.get_parent().add_child(beam)
	beam.global_position = user.global_position
	for i in maxi(attack.special_count, 1):
		var ray := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3.ONE
		ray.mesh = box
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		paint.albedo_color = Color(attack.trail_color, 0.45)
		ray.material_override = paint
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.add_child(ray)
		beam._rays.append(ray)
	return beam


func fire() -> void:
	_hot = true
	_total = _attack.active
	_left = _total
	for ray in _rays:
		(ray.material_override as StandardMaterial3D).albedo_color = Color(_attack.trail_color.lightened(0.35) * 1.8, 0.95)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_user) or _user.is_dead or _user.state not in [Enemy.State.WINDUP, Enemy.State.STRIKE]:
		queue_free()
		return
	_left -= delta * _user.statuses.time_scale()
	if _left <= 0.0:
		queue_free()
		return
	global_position = _user.global_position
	var base := atan2(_user.forward().x, _user.forward().z)
	var angle := base + _angle
	if _hot:
		angle += _turn * (1.0 - _left / _total)
	_next -= delta
	var player: Player = get_tree().get_first_node_in_group(&"player")
	for i in _rays.size():
		var dir := Vector3.BACK.rotated(Vector3.UP, angle + TAU * i / _rays.size())
		var reach := _length(dir)
		var ray := _rays[i]
		var thick := WIDTH if _hot else 0.07
		ray.basis = Basis(Vector3.UP, atan2(dir.x, dir.z)).scaled_local(Vector3(thick, thick * 0.7, reach))
		ray.position = dir * reach * 0.5 + Vector3.UP * 0.75
		if _hot and _next <= 0.0 and player and not player.is_dead and _crosses(player.global_position, dir, reach):
			_next = HIT_GAP
			var info := DamageInfo.from_attack(_attack, _user, player.global_position)
			info.kind = DamageInfo.Kind.AREA
			player.receive_hit(info)


func _length(dir: Vector3) -> float:
	var from := global_position + Vector3.UP * 0.9
	var query := PhysicsRayQueryParameters3D.create(from, from + dir * _attack.reach, MeleeQuery.WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return from.distance_to(hit.position) if hit else _attack.reach


func _crosses(pos: Vector3, dir: Vector3, reach: float) -> bool:
	var to := (pos - global_position) * Vector3(1, 0, 1)
	var along := to.dot(dir)
	return along > 0.0 and along < reach + 0.4 and (to - dir * along).length() < WIDTH * 0.5 + 0.4
