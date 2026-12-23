class_name Enemy
extends Combatant
## 데이터 기반 몬스터 AI.
## 순찰 -> 감지 -> 추적/견제 -> 예고(windup) -> 타격 -> 빈틈(recover), 자세가 무너지면 경직.

enum State { SPAWN, PATROL, ENGAGE, WINDUP, STRIKE, RECOVER, STAGGER, DEAD }

const SPAWN_TIME := 1.15
const STAGGER_TIME := 0.55
const PARRY_STAGGER_TIME := 1.5
const POISE_REGEN_DELAY := 2.0
const PATH_INTERVAL := 0.25
const SEPARATION := 1.5
const DECOY_RANGE := 11.0

var data: EnemyData
var state := State.SPAWN
var director: CombatDirector

var _target: Combatant
var _time := 0.0
var _poise := 0.0
var _poise_timer := 0.0
var _pause := 0.0
var _attack: AttackData
var _cooldowns: Dictionary[StringName, float] = {}
var _stagger_time := 0.0
var _hit_done := false
var _telegraph: Node3D
var _blasts: Array[GroundBlast] = []
var _patrol_points: Array[Vector3] = []
var _patrol_goal := Vector3.ZERO
var _patrol_wait := 0.0
var phase := 0

var _depth_scale := 1.0
var _orbit := 1.0
var _orbit_timer := 0.0
var _path: PackedVector3Array = []
var _path_timer := 0.0
var _move := Vector3.ZERO


func setup(enemy_data: EnemyData, combat_director: CombatDirector) -> void:
	data = enemy_data
	director = combat_director


## 전투가 시작되기 전까지 주어진 지점들을 돌아다닌다.
func start_patrolling(points: Array[Vector3]) -> void:
	_patrol_points = points
	state = State.PATROL


func _ready() -> void:
	super()
	add_to_group(&"enemies")
	max_health = data.max_health * _depth_scale
	health = max_health
	attack_power = data.attack_power * _depth_scale
	defense = data.defense
	body_radius = data.body_radius
	statuses.resists_control = data.rank >= EnemyData.Rank.BOSS
	_poise = data.poise
	var shape := CapsuleShape3D.new()
	shape.radius = body_radius
	shape.height = 1.9 * data.model_scale
	$Collision.shape = shape
	$Collision.position.y = shape.height * 0.5
	visual = $Visual
	visual.setup(data.model, data.hidden_nodes, data.right_hand, data.left_hand, data.rim_color, data.model_scale)
	_orbit = [-1.0, 1.0].pick_random()
	_pause = randf_range(0.2, 0.9)
	_target = get_tree().get_first_node_in_group(&"player")
	if _target:
		face_direction(_target.global_position - global_position)
	Events.enemy_spawned.emit(self)
	director.alerted.connect(_on_alerted)
	if state == State.PATROL:
		face_direction(Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU))
		_patrol_goal = global_position
		_patrol_wait = randf_range(0.5, 2.5)
		visual.loop(data.idle_anim)
		return
	visual.once(&"Spawn_Ground", SPAWN_TIME, 0.0)
	Vfx.telegraph(null, global_position, Vfx.GroundShape.RUNE, Vector2.ONE * 2.6 * data.model_scale, 360, SPAWN_TIME, Color(0.45, 0.2, 1.0))
	Vfx.dust(global_position, 10)


func _physics_process(delta: float) -> void:
	var dt := local_delta(delta)
	if dt <= 0.0:
		return
	_tick_status(dt)
	var pace := 1.0 if is_dead else statuses.time_scale()
	visual.set_time_scale(pace)
	if pace <= 0.0:
		move_with(Vector3.ZERO, dt)
		return
	dt *= pace
	_time += dt
	_pause = maxf(0.0, _pause - dt)
	for key in _cooldowns:
		_cooldowns[key] -= dt
	_poise_timer -= dt
	if _poise_timer <= 0.0:
		_poise = data.poise
	match state:
		State.SPAWN:
			if _time >= SPAWN_TIME:
				_enter(State.ENGAGE)
		State.PATROL: _process_patrol(dt)
		State.ENGAGE: _process_engage(dt)
		State.WINDUP: _process_windup(dt)
		State.STRIKE: _process_strike(dt)
		State.RECOVER:
			move_with(Vector3.ZERO, dt)
			if _time >= _attack.recovery:
				_finish_attack()
		State.STAGGER:
			move_with(Vector3.ZERO, dt)
			if _time >= _stagger_time:
				_enter(State.ENGAGE)
		State.DEAD: _process_dead(dt)


func _enter(next: State) -> void:
	state = next
	_time = 0.0


## 깊은 방일수록 단단하고 아프다. 패턴이 난이도의 중심이므로 폭은 작게 둔다.
func scale_to_depth(depth: int) -> void:
	_depth_scale = 1.0 + 0.06 * maxi(depth - 1, 0)


## 보스가 쓰러졌을 때 소환된 적을 정리한다.
func collapse() -> void:
	if is_dead:
		return
	is_dead = true
	health = 0.0
	var info := DamageInfo.new()
	info.direction = -forward()
	_on_death(info)
	Events.combatant_died.emit(self, info)


func is_targetable() -> bool:
	return state != State.SPAWN and not is_dead


# --- 순찰과 감지 ---

func _process_patrol(dt: float) -> void:
	if _can_see_player():
		director.alert()
		return
	var offset := (_patrol_goal - global_position) * Vector3(1, 0, 1)
	if offset.length() < 0.6 or _time > 6.0:
		_steer(Vector3.ZERO, dt)
		visual.loop(data.idle_anim)
		_patrol_wait -= dt
		if _patrol_wait <= 0.0:
			_patrol_goal = _patrol_points.pick_random()
			_patrol_wait = randf_range(1.0, 3.0)
			_time = 0.0
		return
	_steer(offset.normalized() * 0.35, dt)
	face_direction(_move, 5.0 * dt)
	visual.loop(data.walk_anim, 1.0)


func _can_see_player() -> bool:
	if not is_instance_valid(_target) or _target.is_dead:
		return false
	var offset := (_target.global_position - global_position) * Vector3(1, 0, 1)
	# 등 뒤에서는 더 가까이 와야 알아챈다.
	var reach := data.sight if forward().dot(offset.normalized()) > 0.0 else data.sight * 0.45
	return offset.length() < reach and MeleeQuery.has_line_of_sight(get_world_3d(), global_position, _target.global_position)


func _on_alerted() -> void:
	if state != State.PATROL:
		return
	_enter(State.ENGAGE)
	_pause = randf_range(0.6, 1.4)
	face_direction(_target.global_position - global_position)


# --- 이동 ---

## 가까이에 분신이 있으면 그쪽에 속는다. 보스는 속지 않는다.
func _pick_target() -> Combatant:
	var best: Combatant = get_tree().get_first_node_in_group(&"player")
	if data.rank >= EnemyData.Rank.BOSS:
		return best
	for decoy: Combatant in get_tree().get_nodes_in_group(&"decoys"):
		if not decoy.is_dead and global_position.distance_to(decoy.global_position) < DECOY_RANGE:
			best = decoy
	return best


func _process_engage(dt: float) -> void:
	_target = _pick_target()
	if not is_instance_valid(_target) or _target.is_dead:
		_steer(Vector3.ZERO, dt)
		visual.loop(data.idle_anim)
		return
	var offset := (_target.global_position - global_position) * Vector3(1, 0, 1)
	var distance := offset.length()
	var sees := MeleeQuery.has_line_of_sight(get_world_3d(), global_position, _target.global_position)

	if _pause <= 0.0 and sees:
		var attack := _choose_attack(distance)
		if attack and director.request(self):
			_start_attack(attack)
			return
	var wants_attack := _pause <= 0.0 and director.can_attack(self)
	var goal := Vector3.ZERO
	if data.retreat_distance > 0.0 and distance < data.retreat_distance:
		goal = -offset.normalized()
	elif not sees or distance > data.hold_distance + 0.6 or (wants_attack and not _in_any_range(distance)):
		goal = _path_direction(dt) if not sees else offset.normalized()
	else:
		goal = _circle(offset, distance, dt)
	_steer(goal, dt)
	if goal.length() > 0.1 and (distance > data.hold_distance or not sees):
		face_direction(_move, 7.0 * dt)
	else:
		face_direction(offset, 7.0 * dt)
	_animate_walk()


func _animate_walk() -> void:
	var speed := _move.length()
	if speed < 0.3:
		visual.loop(data.idle_anim)
	elif speed < data.move_speed * 0.7:
		visual.loop(data.walk_anim, 1.1)
	else:
		visual.loop(data.run_anim, speed / 4.2)


## 공격 순번을 기다리며 주변을 도는 견제 이동.
func _circle(offset: Vector3, distance: float, dt: float) -> Vector3:
	_orbit_timer -= dt
	if _orbit_timer <= 0.0:
		_orbit_timer = randf_range(1.2, 2.8)
		_orbit = [-1.0, 0.0, 1.0].pick_random()
	var radial := offset.normalized() * clampf(distance - data.hold_distance, -1.0, 1.0)
	return (offset.normalized().cross(Vector3.UP) * _orbit + radial).limit_length(1.0) * 0.45


func _path_direction(dt: float) -> Vector3:
	_path_timer -= dt
	if _path_timer <= 0.0:
		_path_timer = PATH_INTERVAL
		_path = NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, _target.global_position, true)
	for point in _path:
		var to := (point - global_position) * Vector3(1, 0, 1)
		if to.length() > 0.5:
			return to.normalized()
	return ((_target.global_position - global_position) * Vector3(1, 0, 1)).normalized()


func _steer(goal: Vector3, dt: float) -> void:
	var push := Vector3.ZERO
	for other: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if other == self or other.is_dead:
			continue
		var away := (global_position - other.global_position) * Vector3(1, 0, 1)
		var gap := away.length()
		if gap < SEPARATION and gap > 0.01:
			push += away.normalized() * (1.0 - gap / SEPARATION)
	_move = _move.lerp((goal + push * 0.9).limit_length(1.0) * data.move_speed, 1.0 - exp(-9.0 * dt))
	move_with(_move, dt)


# --- 공격 ---

func _in_any_range(distance: float) -> bool:
	return data.attacks.any(func(a: AttackData) -> bool: return distance >= a.min_range and distance <= a.max_range)


func _choose_attack(distance: float) -> AttackData:
	var options: Array[AttackData] = []
	var total := 0.0
	for attack in data.attacks:
		if phase < attack.min_phase or distance < attack.min_range or distance > attack.max_range or _cooldowns.get(attack.id, 0.0) > 0.0:
			continue
		options.append(attack)
		total += attack.weight
	var roll := randf() * total
	for attack in options:
		roll -= attack.weight
		if roll <= 0.0:
			return attack
	return options.back() if options else null


func _start_attack(attack: AttackData) -> void:
	_attack = attack
	_hit_done = false
	_move = Vector3.ZERO
	_cooldowns[attack.id] = attack.cooldown
	_enter(State.WINDUP)
	face_direction(_target.global_position - global_position, 0.7)
	visual.attack(attack)
	match attack.kind:
		AttackData.Kind.MELEE:
			_telegraph = Vfx.telegraph(visual, Vector3.ZERO, Vfx.GroundShape.SECTOR, Vector2.ONE * attack.reach * 2.0, attack.arc_deg, attack.windup)
		AttackData.Kind.PROJECTILE when attack.projectile_count > 1:
			_telegraph = Vfx.telegraph(visual, Vector3.ZERO, Vfx.GroundShape.CIRCLE, Vector2.ONE * 4.0, 360, attack.windup, Color(0.75, 0.2, 1.0))
			Sfx.play(&"cast", -8.0)
		AttackData.Kind.PROJECTILE:
			_telegraph = Vfx.telegraph(visual, Vector3.BACK * 0.6, Vfx.GroundShape.LINE, Vector2(0.55, attack.max_range), 0, attack.windup)
			Sfx.play(&"bow_draw", -10.0)
		AttackData.Kind.GROUND_AOE:
			_blasts.clear()
			for i in attack.aoe_count:
				var point := global_position if attack.aoe_on_self else (_target.global_position + _target.velocity * 0.3) * Vector3(1, 0, 1)
				if i > 0:
					point += Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(0.4, 1.0) * attack.aoe_spread
				_blasts.append(GroundBlast.place(get_parent(), self, attack, point, attack.windup + attack.aoe_interval * i))
			Sfx.play(&"cast", -8.0)


func _process_windup(dt: float) -> void:
	# 타격 직전에는 방향을 고정해, 보고 피할 수 있게 한다.
	if _time < _attack.windup * 0.65 and is_instance_valid(_target):
		face_direction(_target.global_position - global_position, _attack.turn_speed * dt)
	var lunge := Vector3.ZERO
	if _time >= _attack.windup * 0.75:
		lunge = forward() * _attack.lunge / (_attack.windup * 0.25)
	move_with(lunge, dt)
	if _time >= _attack.windup:
		_enter(State.STRIKE)
		_release()


func _release() -> void:
	Sfx.play(_attack.release_sound, -4.0)
	match _attack.kind:
		AttackData.Kind.MELEE:
			Vfx.slash(visual, _attack, _attack.reach)
			Sfx.play(_attack.swing_sound, -8.0)
		AttackData.Kind.PROJECTILE:
			_shoot()
			_hit_done = true
		AttackData.Kind.GROUND_AOE:
			# 장판은 스스로 터진다.
			_blasts.clear()
			_hit_done = true


func _shoot() -> void:
	for i in _attack.projectile_count:
		var offset := 0.0
		if _attack.projectile_count > 1:
			offset = deg_to_rad(_attack.spread_deg) * (float(i) / _attack.projectile_count - 0.5)
		var shot := Projectile.launch(get_parent(), self, _attack, data.projectile_model, forward().rotated(Vector3.UP, offset), MeleeQuery.PLAYER)
		if data.projectile_model == null:
			shot.make_orb(_attack.trail_color)


func _process_strike(dt: float) -> void:
	move_with(Vector3.ZERO, dt)
	if not _hit_done:
		for target in MeleeQuery.targets_in_arc(self, _attack.reach, _attack.arc_deg, MeleeQuery.PLAYER):
			var info := DamageInfo.from_attack(_attack, self, target.global_position)
			_hit_done = true
			if target.receive_hit(info) == DamageInfo.Result.PARRIED:
				_stagger(PARRY_STAGGER_TIME)
				return
	if _time >= _attack.active:
		_enter(State.RECOVER)


func _finish_attack() -> void:
	if _attack.follow_up and is_instance_valid(_target) and not _target.is_dead:
		_start_attack(_attack.follow_up)
		return
	director.release(self)
	_pause = data.attack_pause * randf_range(0.7, 1.3)
	_enter(State.ENGAGE)


# --- 피격 ---

func _filter_hit(_info: DamageInfo) -> int:
	return DamageInfo.Result.EVADED if state == State.SPAWN else DamageInfo.Result.HIT


func _on_hurt(info: DamageInfo) -> void:
	if state == State.PATROL:
		director.alert()
	_poise_timer = POISE_REGEN_DELAY
	_poise -= info.poise_damage
	var armored := state in [State.WINDUP, State.STRIKE] and _attack.super_armor and not info.breaks_armor
	if armored:
		_knock *= 0.15
	elif _poise <= 0.0 or info.breaks_armor:
		_stagger(STAGGER_TIME)
	elif data.poise > 20.0:
		_knock *= 0.35


func _stagger(seconds: float) -> void:
	_cancel_attack()
	_poise = data.poise
	_stagger_time = seconds
	_pause = maxf(_pause, 0.3)
	_enter(State.STAGGER)
	visual.once(&"Hit_B" if seconds > 1.0 else &"Hit_A", seconds, 0.03)


func on_held() -> void:
	if state in [State.WINDUP, State.STRIKE, State.RECOVER]:
		_cancel_attack()
		_enter(State.ENGAGE)
		_pause = maxf(_pause, 0.4)
		visual.loop(data.idle_anim)


func _cancel_attack() -> void:
	director.release(self)
	if is_instance_valid(_telegraph) and state == State.WINDUP:
		_telegraph.queue_free()
	_telegraph = null
	for blast in _blasts:
		if is_instance_valid(blast):
			blast.cancel()
	_blasts.clear()


func _on_death(info: DamageInfo) -> void:
	_cancel_attack()
	_enter(State.DEAD)
	collision_layer = 0
	collision_mask = MeleeQuery.WORLD
	visual.once(&"Death_C_Skeletons", 1.1, 0.03)
	Vfx.bones(global_position + Vector3.UP, info.direction)
	Sfx.play(&"bones", -3.0)
	if randf() < data.health_orb_chance:
		HealthOrb.drop(get_parent(), global_position)


func _process_dead(dt: float) -> void:
	move_with(Vector3.ZERO, dt)
	if _time > 2.2:
		visual.position.y -= dt * 0.6
	if _time > 3.6:
		queue_free()
