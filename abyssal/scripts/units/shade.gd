class_name Shade
extends Node3D
## 그림자기사의 그림자. 적의 표적이 되지 않고, 주인의 칼질과 기술을 제자리에서 되풀이한다.

const COLOR := Color(0.5, 0.22, 0.95)

## 우클릭으로 부른 그림자만 자리를 바꿀 수 있다.
var summoned := true

var _player: Player
var _left := 8.0
var _attack: AttackData
var _skill: SkillData
var _delay := -1.0
var _dash := 0.0
var _struck: Array[Combatant] = []
var _facing := Vector3.BACK
var _visual := CharacterVisual.new()


static func rise(player: Player, pos: Vector3, seconds: float, for_swap: bool) -> Shade:
	var shade := Shade.new()
	shade._player = player
	shade._left = seconds
	shade.summoned = for_swap
	shade._facing = player.forward()
	player.get_parent().add_child(shade)
	shade.global_position = pos * Vector3(1, 0, 1)
	shade.reset_physics_interpolation()
	return shade


func _ready() -> void:
	add_child(_visual)
	var data := _player.class_data
	_visual.setup(data.model, data.hidden_nodes, data.right_hand, data.left_hand, COLOR, data.height, data.body)
	_visual.decorate(data)
	PlayerLook.new(_visual, data).refresh(Profile.equipped, Profile.looks_of(data.id))
	_visual.make_ghost(Color(0.16, 0.05, 0.34), 0.72, 1.6)
	_visual.loop(data.idle_anim)
	_turn(_facing)
	Vfx.dust.call_deferred(global_position, 12, Color(COLOR, 0.5))


func left() -> float:
	return maxf(0.0, _left)


func fade() -> void:
	_left = 0.0


func move_to(pos: Vector3) -> void:
	global_position = pos * Vector3(1, 0, 1)
	reset_physics_interpolation()


func _turn(dir: Vector3) -> void:
	_facing = dir
	_visual.rotation.y = atan2(dir.x, dir.z)


## 주인이 한 동작을 따라 한다. delay초 뒤에 벤다.
func perform(attack: AttackData, skill: SkillData, delay: float) -> void:
	if _delay >= 0.0:
		# 앞의 칼질이 아직이면 지금 끝낸다.
		_release()
	# 돌진하던 중이면 그 자리에서 멈추고 새 동작을 따라 한다.
	_dash = 0.0
	_attack = attack
	_skill = skill
	_delay = delay
	_struck.clear()
	_turn(_aim(attack, skill))
	_visual.attack(attack, attack.windup / maxf(delay, 0.05))


## 가까운 적이 있으면 그쪽, 없으면 주인과 같은 쪽.
func _aim(attack: AttackData, skill: SkillData) -> Vector3:
	var reach := attack.max_range if attack.kind == AttackData.Kind.PROJECTILE else attack.reach + 1.5
	if skill and skill.kind == SkillData.Kind.CHARGE:
		reach = skill.magnitude + 1.0
	var best := INF
	var out := _player.forward()
	for target in MeleeQuery.targets_in_circle(get_world_3d(), global_position, reach, MeleeQuery.ENEMY):
		var way := (target.global_position - global_position) * Vector3(1, 0, 1)
		if way.length() > 0.1 and way.length() < best:
			best = way.length()
			out = way.normalized()
	return out


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player) or _player.is_dead:
		queue_free()
		return
	_left -= delta
	if _dash > 0.0:
		_slide(delta)
	elif _delay >= 0.0:
		_delay -= delta
		if _delay <= 0.0:
			_release()
	elif _left <= 0.0:
		_player.kit.on_shade_gone(global_position)
		Vfx.dust(global_position, 14, Color(COLOR, 0.5))
		queue_free()


func _release() -> void:
	_delay = -1.0
	if _skill and _skill.kind == SkillData.Kind.CHARGE:
		_dash = _skill.magnitude
		Vfx.slash(_visual, _attack, _attack.reach + 0.2, COLOR)
		return
	if _attack.kind == AttackData.Kind.PROJECTILE:
		var copy: AttackData = _attack.duplicate()
		copy.damage_mult *= _player.kit.echo_power()
		var shot := Projectile.launch(get_parent(), _player, copy, null, _facing, MeleeQuery.ENEMY)
		shot.is_proc = true
		shot.make_crescent(COLOR, copy.projectile_radius)
		shot.start_at(global_position)
		return
	var round := _attack.kind == AttackData.Kind.GROUND_AOE
	var reach := _attack.aoe_radius if round else _attack.reach
	if round:
		Vfx.explosion(global_position, reach, COLOR)
	else:
		Vfx.slash(_visual, _attack, reach + 0.2, COLOR)
	_cut(reach, 360.0 if round else _attack.arc_deg)


func _slide(delta: float) -> void:
	var step := minf(_dash, _skill.magnitude / _attack.active * delta)
	_dash -= step
	var next := global_position + _facing * step
	if MeleeQuery.has_line_of_sight(get_world_3d(), global_position, next + _facing * 0.4):
		global_position = next
	else:
		_dash = 0.0
	_cut(_attack.reach, 360.0)


func _cut(reach: float, arc: float) -> void:
	for target in MeleeQuery.targets_in_circle(get_world_3d(), global_position, reach + 0.2, MeleeQuery.ENEMY):
		var way := ((target.global_position - global_position) * Vector3(1, 0, 1))
		if _struck.has(target) or way.length() > 0.6 and arc < 360.0 and _facing.angle_to(way.normalized()) > deg_to_rad(arc * 0.5 + 12.0):
			continue
		_struck.append(target)
		var info := DamageInfo.from_attack(_attack, _player, target.global_position)
		info.kind = DamageInfo.Kind.AREA
		info.is_proc = true
		info.amount *= _player.kit.echo_power()
		info.hitstop = 0.0
		info.shake *= 0.4
		info.direction = way.normalized() if way.length() > 0.1 else _facing
		var before := target.health
		target.receive_hit(info)
		_player.kit.on_echo(maxf(0.0, before - target.health))
