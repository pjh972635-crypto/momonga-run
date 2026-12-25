class_name Squire
extends Combatant
## 철벽 수호자의 동료, 수습 기사. 곁에서 함께 싸우고 적의 표적도 된다.
## 기사가 가까이에서 방패를 들고 있으면 수습 기사가 받을 공격을 대신 막아 준다.
## 쓰러져도 잠시 뒤 다시 일어난다.

const SPEED := 5.6
const LEASH := 11.0
const COVER_RANGE := 7.0
const COVER_RATIO := 0.15
const REVIVE_TIME := 12.0
const SIZE := 0.82
const COLOR := Color(0.55, 0.78, 1.0)
const POWER := 0.45
## 휘두르는 빠르기와 한 번 휘두른 뒤의 숨.
const RATE := 0.8
const REST := 0.55

enum State { FOLLOW, SWING, HURT, DOWN, RISE }

var state := State.FOLLOW

var _player: Player
var _target: Combatant
var _attack: AttackData
var _time := 0.0
var _rest := 0.0
var _hit_done := false
var _combo := 0
var _path_timer := 0.0
var _path: PackedVector3Array = []


static func summon(player: Player) -> Squire:
	var squire := Squire.new()
	squire._player = player
	player.get_parent().add_child(squire)
	squire.global_position = player.global_position + player.forward().cross(Vector3.UP) * 1.2
	squire.reset_physics_interpolation()
	return squire


func _ready() -> void:
	super()
	collision_layer = MeleeQuery.PLAYER
	collision_mask = MeleeQuery.WORLD
	body_radius = 0.38
	add_to_group(&"allies")
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.5
	shape.shape = capsule
	shape.position.y = 0.75
	add_child(shape)
	visual = CharacterVisual.new()
	Vfx.contact(self, body_radius)
	add_child(visual)
	_dress()
	_sync()
	health = max_health


func _dress() -> void:
	var data := _player.class_data
	# 옷을 입히지 않은 기본 몸이라 스승과 한눈에 구별된다.
	visual.setup(data.model, data.hidden_nodes, null, null, COLOR, SIZE)
	for part in ["1H_Sword", "Badge_Shield", "Knight_Helmet"]:
		visual.set_part_visible(part, true)
	visual.loop(data.idle_anim)
	Vfx.explosion(global_position, 1.4, COLOR)


func tone() -> Color:
	return COLOR


func _idle() -> StringName:
	return _player.class_data.idle_anim


## 할 일이 없을 때 서는 자리.
func _beside() -> Vector3:
	return _player.global_position - _player.forward() * 0.9 + _player.forward().cross(Vector3.UP) * 1.3


## 싸우는 자리에서 살짝 비켜서는 걸음.
func _shuffle() -> Vector3:
	return Vector3.ZERO


## 노리는 적에게서 얼마나 떨어져 서는가.
func _stand_off() -> float:
	return 1.5


func _revives(_dt: float) -> bool:
	return _time >= REVIVE_TIME


## 기사가 강해지면 함께 강해진다.
func _sync() -> void:
	max_health = _player.max_health * 0.8
	defense = _player.defense
	health = minf(health, max_health)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player) or not _player.can_process():
		queue_free()
		return
	var dt := local_delta(delta)
	if dt <= 0.0:
		return
	_time += dt
	_rest = maxf(0.0, _rest - dt)
	_tick_status(dt)
	match state:
		State.DOWN:
			if _revives(dt) and not _player.is_dead:
				_rise()
		State.RISE:
			if _time >= 0.9:
				_enter(State.FOLLOW)
		State.HURT:
			move_with(Vector3.ZERO, dt)
			if _time >= 0.35:
				_enter(State.FOLLOW)
		State.SWING:
			_process_swing(dt)
		_:
			_process_follow(dt)


func _enter(next: State) -> void:
	state = next
	_time = 0.0


func _pick() -> Combatant:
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


func _process_follow(dt: float) -> void:
	_sync()
	_target = _pick()
	var goal := _beside()
	var stop := 0.6
	if _target:
		goal = _target.global_position
		stop = _stand_off() + _target.body_radius
	if _player.global_position.distance_to(global_position) > 16.0:
		global_position = _player.global_position
		reset_physics_interpolation()
	var offset := (goal - global_position) * Vector3(1, 0, 1)
	if _target and offset.length() <= stop + 0.1 and MeleeQuery.has_line_of_sight(get_world_3d(), global_position, goal):
		face_direction(offset, 10.0 * dt)
		move_with(_shuffle(), dt)
		if _rest <= 0.0:
			_swing()
		else:
			visual.loop(_idle())
	elif offset.length() > stop or _target:
		var dir := _route(goal, dt)
		face_direction(dir, 10.0 * dt)
		move_with(dir * minf(SPEED, offset.length() * 4.0), dt)
		visual.loop(&"Running_A", 1.0)
	else:
		move_with(Vector3.ZERO, dt)
		visual.loop(_idle())


func _route(goal: Vector3, dt: float) -> Vector3:
	var straight := ((goal - global_position) * Vector3(1, 0, 1)).normalized()
	if MeleeQuery.has_line_of_sight(get_world_3d(), global_position, goal) and Ground.strolls(global_position, goal, body_radius):
		return straight
	_path_timer -= dt
	if _path_timer <= 0.0:
		_path_timer = 0.25
		_path = NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, goal, true)
	for point in _path:
		var step := (point - global_position) * Vector3(1, 0, 1)
		if step.length() > 0.4:
			return step.normalized()
	return straight


func _swing() -> void:
	_attack = _player.class_data.combo[_combo].duplicate()
	_combo = (_combo + 1) % 2
	_attack.damage_mult *= POWER
	_attack.hitstop = 0.0
	_attack.shake = 0.0
	_enter(State.SWING)
	_hit_done = false
	visual.attack(_attack, RATE)
	Sfx.play(&"swing", -14.0, 0.15)


func _process_swing(dt: float) -> void:
	move_with(Vector3.ZERO, dt)
	var time := _time * RATE
	if not _hit_done and time >= _attack.windup:
		_hit_done = true
		_land()
	if time >= _attack.windup + _attack.active + _attack.recovery:
		_rest = REST
		_enter(State.FOLLOW)


func _land() -> void:
	Vfx.slash(visual, _attack, _attack.reach, Color(tone(), 0.7))
	for target in MeleeQuery.targets_in_arc(self, _attack.reach, _attack.arc_deg, MeleeQuery.ENEMY):
		# 피해는 모험가의 힘으로 계산하고 모험가의 공적이 된다.
		var info := DamageInfo.from_attack(_attack, _player, target.global_position)
		info.is_proc = true
		info.direction = ((target.global_position - global_position) * Vector3(1, 0, 1)).normalized()
		target.receive_hit(info)


## 기사가 이 자리를 방패로 지키고 있는가.
func is_covered() -> bool:
	return is_instance_valid(_player) and _player.state == Player.State.GUARD and _player.global_position.distance_to(global_position) <= COVER_RANGE


func taken_multiplier() -> float:
	return COVER_RATIO if is_covered() else 1.0


func _on_hurt(info: DamageInfo) -> void:
	if is_covered():
		_player.kit.on_covered(self)
		return
	if state != State.HURT and info.poise_damage >= 12.0:
		_enter(State.HURT)
		visual.once(&"m/hurt_a", 0.35)


func _on_death(_info: DamageInfo) -> void:
	_enter(State.DOWN)
	statuses.cleanse()
	collision_layer = 0
	remove_from_group(&"allies")
	visual.once(&"Death_A")
	Sfx.play(&"player_hurt", -12.0)


func _rise() -> void:
	is_dead = false
	_sync()
	heal(max_health)
	collision_layer = MeleeQuery.PLAYER
	add_to_group(&"allies")
	global_position = _player.global_position + _player.forward().cross(Vector3.UP) * 1.2
	reset_physics_interpolation()
	_enter(State.RISE)
	visual.once(&"Lie_StandUp", 0.9)
	Vfx.explosion(global_position, 1.4, tone())


## 기사가 얻은 보호막의 힘을 나눠 받는다.
func mend(amount: float) -> void:
	heal(amount)
	Vfx.dust(global_position, 6, Color(COLOR, 0.5))
