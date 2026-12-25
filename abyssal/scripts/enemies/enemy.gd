class_name Enemy
extends Combatant
## 데이터 기반 몬스터 AI.
## 순찰 -> 감지 -> 추적/견제 -> 예고(windup) -> 타격 -> 빈틈(recover), 자세가 무너지면 경직.

enum State { SPAWN, PATROL, ENGAGE, WINDUP, STRIKE, RECOVER, STAGGER, DEAD }

const SPAWN_TIME := 1.15
const STAGGER_TIME := 0.55
const PARRY_STAGGER_TIME := 1.5
const POISE_REGEN_DELAY := 2.0
const FALL_DAMAGE := 0.12
const PATH_INTERVAL := 0.25
const SEPARATION := 1.5
## 맞받아칠 수 있는 공격의 빛.
const COUNTER_COLOR := Color(0.3, 0.65, 1.0)
const DECOY_RANGE := 11.0
## 이만큼 맞지 않으면 재생이 시작된다.
const REGEN_DELAY := 2.5

var data: EnemyData
var state := State.SPAWN
var director: CombatDirector
## 협동에서 두 기기가 같은 적을 가리키는 번호. 없으면 -1.
var net_id := -1

var _target: Combatant
var _time := 0.0
var _poise := 0.0
var _poise_timer := 0.0
var _pause := 0.0
var _contact: MeshInstance3D
var _attack: AttackData
var _cooldowns: Dictionary[StringName, float] = {}
var _stagger_time := 0.0
var _hit_done := false
var _telegraph: Node3D
var _blasts: Array[GroundBlast] = []
## 첫 폭발 자리. 땅속에 들어간 적이 이곳으로 솟는다. 느려진 적보다 폭발이 먼저 끝날 수 있어 따로 기억한다.
var blast_spot := Vector3.ZERO
## 먹선을 따라 지나갈 곳.
var dash_to := Vector3.ZERO
var _patrol_points: Array[Vector3] = []
var _patrol_goal := Vector3.ZERO
var _patrol_wait := 0.0
var phase := 0
## 이 적이 속한 전투방. 시험에서는 없을 수 있다.
var room: CombatRoom
var _beam: SweepBeam
var _swings := 0
## 원소를 돌려 쓰는 적이 지금 몇 번째인가.
var cycle := 0
var _since_hurt := 9.0
## 구덩이를 조심하는 시간과, 구덩이가 삼켰는가.
var _wary := 0.0
var _swallowed := false
## 지금 깎는 피해가 떨어져서 다친 것인가.
var plunging := false
var _slam_wait := 0.0
var _evade_wait := 0.0
var _split := false
## 땅속에 있는 동안에는 때릴 수도 맞을 수도 없다.
var buried := false:
	set(value):
		buried = value
		if _contact:
			_contact.visible = not value
var _regen_sparkle := 0.0
## 자기가 세운 얼음벽은 몸으로 부수고 지나간다.
var breaks_walls := false

## 특수 정예 수식어. 비어 있으면 평범한 적이다.
var affix: StringName = &""
## 이름난 적의 이름. 있으면 이것으로 부른다.
var epithet := ""
## 이름난 적의 몸집
var stature := 1.0

var _health_scale := 1.0
var _attack_scale := 1.0
## 끝없는 심연이 주는 힘: 공격을 쉬는 시간, 걸음, 재생, 정면이 아닌 곳에서도 줄어드는 피해.
var pause_scale := 1.0
var stride := 1.0
var extra_regen := 0.0
var armor := 0.0
var _speed_scale := 1.0
var _orbit := 1.0
var _orbit_timer := 0.0
var _path: PackedVector3Array = []
var _path_timer := 0.0
var _move := Vector3.ZERO
## 누구를 노릴지 다시 정할 때까지(협동에서 둘 중 하나를 고른다).
var _focus := 0.0
## 협동: 방을 연 쪽이 알려 준 자리와 빠르기, 방향, 하는 일.
var _told_at := Vector3.INF
var _told_way := Vector3.ZERO
var _told_age := 0.0
var _told_facing := 0.0
var _told_state := State.SPAWN


func setup(enemy_data: EnemyData, combat_director: CombatDirector) -> void:
	data = enemy_data
	director = combat_director


## 전투가 시작되기 전까지 주어진 지점들을 돌아다닌다.
func start_patrolling(points: Array[Vector3]) -> void:
	_patrol_points = points
	state = State.PATROL


## 다른 기기의 적을 비추는 그림자가 된다. 트리에 넣기 전에 부른다.
func become_echo() -> void:
	echo = true
	statuses = MirrorStatus.new(self)


func _ready() -> void:
	super()
	add_to_group(&"enemies")
	var trait_data := affix_data()
	max_health = data.max_health * _health_scale * trait_data.get("health", 1.0)
	health = max_health
	attack_power = data.attack_power * _attack_scale * trait_data.get("attack", 1.0)
	_speed_scale = trait_data.get("speed", 1.0)
	defense = data.defense
	body_radius = data.body_radius
	statuses.resists_control = data.rank >= EnemyData.Rank.BOSS
	statuses.immunities = data.immune.duplicate()
	statuses.immune_to_chill = data.immune.has(AttackData.Element.ICE)
	if data.bond:
		Events.combatant_died.connect(_on_partner_died)
	_poise = max_poise()
	var shape := CapsuleShape3D.new()
	shape.radius = body_radius
	shape.height = 1.9 * data.model_scale
	$Collision.shape = shape
	$Collision.position.y = shape.height * 0.5
	visual = $Visual
	if data.body_script:
		visual.free()
		visual = data.body_script.new()
		visual.name = "Visual"
		add_child(visual)
	visual.setup(data.model, data.hidden_nodes, data.right_hand, data.left_hand, edge_color(trait_data.get("color", data.rim_color)), data.model_scale * trait_data.get("size", 1.0) * stature)
	# 먹에서 나온 적은 밝은 종이 위에 서므로 거꾸로 검게 둔다.
	visual.outline(2.2, 0.3 if String(data.id).begins_with("ink_") else 1.0)
	_contact = Vfx.contact(self, body_radius)
	EnemyLook.apply(visual, data, trait_data)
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
	visual.once(data.spawn_anim, SPAWN_TIME, 0.0)
	Vfx.telegraph(null, global_position, Vfx.GroundShape.RUNE, Vector2.ONE * 2.6 * data.model_scale, 360, SPAWN_TIME, data.spawn_color)
	Vfx.dust(global_position, 10)


func _physics_process(delta: float) -> void:
	var dt := local_delta(delta)
	if dt <= 0.0:
		return
	_keep_inside()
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
	_evade_wait -= dt
	_wary -= dt
	_focus -= dt
	_slam_wait -= dt
	_regenerate(dt)
	_poise_timer -= dt
	if _poise_timer <= 0.0:
		_poise = max_poise()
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
func scale_to(depth: int, region: RegionData) -> void:
	var depth_scale := 1.0 + 0.06 * maxi(depth - 1, 0)
	_health_scale = depth_scale * region.enemy_health * (region.boss_health if data.rank == EnemyData.Rank.BOSS else 1.0)
	_attack_scale = depth_scale * region.enemy_attack


## 지역의 배율 위에 더 얹는다. 태어나기 전에 부른다.
func empower(more_health: float, more_attack: float) -> void:
	_health_scale *= more_health
	_attack_scale *= more_attack


func affix_data() -> Dictionary:
	return EliteAffix.TABLE.get(affix, {})


func max_poise() -> float:
	return data.poise * affix_data().get("poise", 1.0)


## 지역의 빛깔을 띤 적은 그 지역의 바닥에 묻히므로, 윤곽은 달빛 쪽으로 밝힌다.
static func edge_color(tone: Color) -> Color:
	return tone.lerp(Color(1.0, 0.97, 0.9), 0.42)


func title() -> String:
	if epithet:
		return epithet
	return "%s %s" % [affix_data().name, data.display_name] if affix else data.display_name


## 보스가 쓰러졌을 때 소환된 적을 정리한다.
func collapse() -> void:
	if is_dead or echo:
		return
	is_dead = true
	health = 0.0
	var info := DamageInfo.new()
	info.direction = -forward()
	_on_death(info)
	Events.combatant_died.emit(self, info)


func is_targetable() -> bool:
	return state != State.SPAWN and not is_dead and not buried


# --- 순찰과 감지 ---

func _process_patrol(dt: float) -> void:
	if echo:
		_shadow(dt)
		return
	if _can_see_player():
		director.alert()
		return
	var offset := (_patrol_goal - global_position) * Vector3(1, 0, 1)
	if offset.length() < 0.6 or _time > 6.0:
		_steer(Vector3.ZERO, dt)
		visual.loop(data.idle_anim)
		_patrol_wait -= dt
		if _patrol_wait <= 0.0:
			var near := _patrol_points.filter(func(p: Vector3) -> bool: return Ground.walkable(global_position, p))
			_patrol_goal = near.pick_random() if near else global_position
			_patrol_wait = randf_range(1.0, 3.0)
			_time = 0.0
		return
	_steer(offset.normalized() * 0.35, dt)
	face_direction(_move, 5.0 * dt)
	visual.loop(data.walk_anim, 1.0)


func _can_see_player() -> bool:
	if Coop.is_on():
		_target = _hero()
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
	if not is_instance_valid(_target):
		_target = _hero()
	face_direction(_target.global_position - global_position)


# --- 이동 ---

## 노릴 모험가. 둘이면 가까운 쪽을 노리되, 이따금 다른 쪽으로 눈을 돌린다.
func _hero() -> Combatant:
	var own: Combatant = get_tree().get_first_node_in_group(&"player")
	if not Coop.is_on() or echo:
		return own
	var list := Coop.heroes()
	if list.size() < 2:
		return list[0] if list else own
	if _focus > 0.0 and is_instance_valid(_target) and _target is Player and not _target.is_dead:
		return _target
	_focus = randf_range(3.0, 6.0)
	var near := list[0] if global_position.distance_squared_to(list[0].global_position) < global_position.distance_squared_to(list[1].global_position) else list[1]
	return near if randf() < 0.7 else list[0] if near == list[1] else list[1]


## 가까이에 분신이 있으면 그쪽에 속는다. 보스는 속지 않는다.
func _pick_target() -> Combatant:
	var best := _hero()
	if data.rank >= EnemyData.Rank.BOSS:
		return best
	for decoy: Combatant in get_tree().get_nodes_in_group(&"decoys"):
		if not decoy.is_dead and global_position.distance_to(decoy.global_position) < DECOY_RANGE:
			best = decoy
	if best is Player:
		# 기사의 동료가 훨씬 가까이 있으면 그쪽을 먼저 친다.
		for ally: Combatant in get_tree().get_nodes_in_group(&"allies"):
			if global_position.distance_to(ally.global_position) < global_position.distance_to(best.global_position) * 0.65:
				best = ally
	return best


func _process_engage(dt: float) -> void:
	if echo:
		_shadow(dt)
		return
	_target = _pick_target()
	if not is_instance_valid(_target) or _target.is_dead:
		_steer(Vector3.ZERO, dt)
		visual.loop(data.idle_anim)
		return
	var offset := (_target.global_position - global_position) * Vector3(1, 0, 1)
	var distance := offset.length()
	var sees := MeleeQuery.has_line_of_sight(get_world_3d(), global_position, _target.global_position)
	# 보이더라도 사이에 낭떠러지가 있으면 계단으로 돌아간다.
	var reaches := sees and Ground.walkable(global_position, _target.global_position)
	var walks := reaches and Ground.strolls(global_position, _target.global_position, body_radius)

	if _pause <= 0.0 and sees:
		var attack := _choose_attack(distance, reaches)
		if attack and director.request(self):
			_start_attack(attack)
			return
	if _evade_wait <= 0.0 and data.evade > 0.0 and distance < 3.2 and _target is Player and _target.state == Player.State.ATTACK:
		_evade_wait = 1.1
		if randf() < data.evade:
			_hop_back(offset)
	var wants_attack := _pause <= 0.0 and director.can_attack(self)
	var goal := Vector3.ZERO
	if data.retreat_distance > 0.0 and distance < data.retreat_distance:
		goal = -offset.normalized()
	elif not walks or distance > data.hold_distance + 0.6 or (wants_attack and not _in_any_range(distance)):
		goal = _path_direction(dt) if not walks else offset.normalized()
	else:
		goal = _circle(offset, distance, dt)
	_steer(goal, dt)
	if goal.length() > 0.1 and (distance > data.hold_distance or not walks):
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
	return (offset.normalized().cross(Vector3.UP) * _orbit + radial).limit_length(1.0) * data.strafe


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
	if breaks_walls:
		for wall in MeleeQuery.targets_in_circle(get_world_3d(), global_position, body_radius + 0.7, MeleeQuery.ENEMY):
			if wall is Breakable:
				wall.shatter()
	var apart := Vector3.ZERO
	for other: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if other == self or other.is_dead:
			continue
		var away := (global_position - other.global_position) * Vector3(1, 0, 1)
		var gap := away.length()
		if gap < SEPARATION and gap > 0.01:
			apart += away.normalized() * (1.0 - gap / SEPARATION)
	_move = _move.lerp((goal + apart * 0.9).limit_length(1.0) * data.move_speed * _speed_scale * stride, 1.0 - exp(-9.0 * dt))
	move_with(_move, dt)


# --- 공격 ---

func _in_any_range(distance: float) -> bool:
	return data.attacks.any(func(a: AttackData) -> bool: return distance >= a.min_range and distance <= a.max_range)


## reaches가 거짓이면 낭떠러지 너머라 근접 공격이 닿지 않는다. 걷지 못하는 적은 그때 거리를 가리지 않고 쏘거나 자리를 옮긴다.
func _choose_attack(distance: float, reaches := true) -> AttackData:
	var options: Array[AttackData] = []
	var total := 0.0
	for attack in data.attacks:
		if not reaches and attack.kind == AttackData.Kind.MELEE:
			continue
		var nearest := attack.min_range if reaches or data.move_speed > 0.0 else 0.0
		if phase < attack.min_phase or distance < nearest or distance > attack.max_range or _cooldowns.get(attack.id, 0.0) > 0.0:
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
	# 노리던 분신이 이미 사라졌을 수 있다.
	if not is_instance_valid(_target):
		_target = _pick_target()
	_attack = attack
	_swings = 0
	_hit_done = false
	_move = Vector3.ZERO
	_cooldowns[attack.id] = attack.cooldown
	_enter(State.WINDUP)
	if Coop.leads() and net_id >= 0:
		Coop.show_strike(self, attack, _target)
	if attack.special:
		AttackPowers.begin(self, attack, _target)
	face_direction(_target.global_position - global_position, 0.7)
	visual.attack(attack)
	if attack.counterable:
		visual.flash(COUNTER_COLOR, 1.0)
		CounterGlow.shine(self, attack.windup)
		Sfx.play(&"boon_open", -4.0)
	match attack.kind:
		AttackData.Kind.BEAM:
			_beam = SweepBeam.create(self, attack)
			Sfx.play(&"cast", -6.0)
		AttackData.Kind.MELEE when attack.special == &"counter":
			_telegraph = Vfx.telegraph(visual, Vector3.ZERO, Vfx.GroundShape.CIRCLE, Vector2.ONE * 3.0, 360, attack.windup, Color(1.0, 0.85, 0.35))
		AttackData.Kind.MELEE:
			_telegraph = Vfx.telegraph(visual, Vector3.ZERO, Vfx.GroundShape.SECTOR, Vector2.ONE * attack.reach * 2.0, attack.arc_deg, attack.windup)
		AttackData.Kind.PROJECTILE when attack.projectile_count > 1:
			_telegraph = Vfx.telegraph(visual, Vector3.ZERO, Vfx.GroundShape.CIRCLE, Vector2.ONE * 4.0, 360, attack.windup, attack.blast_color)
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
				else:
					blast_spot = point
				_blasts.append(GroundBlast.place(get_parent(), self, attack, point, attack.windup + attack.aoe_interval * i, MeleeQuery.PLAYER, attack.blast_color))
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
		if _attack.special == &"counter":
			# 아무도 건드리지 않았다. 자세를 풀며 빈틈을 보인다.
			_enter(State.RECOVER)
			return
		_enter(State.STRIKE)
		_release()


func _release() -> void:
	Sfx.play(_attack.release_sound, -4.0)
	# 예고하는 동안 노리던 분신이 사라졌을 수 있다.
	if not is_instance_valid(_target):
		_target = _pick_target()
	if _attack.special:
		AttackPowers.release(self, _attack, _target)
	match _attack.kind:
		AttackData.Kind.MELEE:
			if _attack.special == &"breath":
				Vfx.breath(visual, _attack.reach, _attack.arc_deg, _attack.trail_color, _attack.active)
			else:
				Vfx.slash(visual, _attack, _attack.reach)
			Sfx.play(_attack.swing_sound, -8.0)
		AttackData.Kind.BEAM:
			if is_instance_valid(_beam):
				_beam.fire()
			_hit_done = true
		AttackData.Kind.PROJECTILE when _attack.special == &"spiral":
			_hit_done = true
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
			# 한 바퀴를 도는 탄은 처음과 끝이 겹치지 않게, 부채꼴은 좌우가 대칭이 되게 나눈다.
			var steps := _attack.projectile_count if _attack.spread_deg >= 360.0 else _attack.projectile_count - 1
			offset = deg_to_rad(_attack.spread_deg) * (float(i) / steps - 0.5)
		var shot := Projectile.launch(get_parent(), self, _attack, data.projectile_model, forward().rotated(Vector3.UP, offset), MeleeQuery.PLAYER)
		if data.projectile_model == null:
			shot.make_orb(_attack.trail_color, 0.24 * data.model_scale)


func _process_strike(dt: float) -> void:
	move_with(Vector3.ZERO, dt)
	# 불길처럼 이어지는 공격은 표적을 천천히 따라가며 되풀이해 때린다.
	if _attack.hits > 1:
		if is_instance_valid(_target):
			face_direction(_target.global_position - global_position, _attack.turn_speed * 0.3 * dt)
		if _hit_done and _time >= _attack.active * _swings / _attack.hits:
			_hit_done = false
	if not _hit_done:
		for target in MeleeQuery.targets_in_arc(self, _attack.reach, _attack.arc_deg, MeleeQuery.PLAYER):
			var info := DamageInfo.from_attack(_attack, self, target.global_position)
			_hit_done = true
			_swings += 1
			if target.receive_hit(info) == DamageInfo.Result.PARRIED:
				_stagger(PARRY_STAGGER_TIME)
				return
	if _time >= _attack.active:
		_enter(State.RECOVER)


func _finish_attack() -> void:
	if echo:
		_enter(State.ENGAGE)
		return
	if _attack.follow_up and _attack.special != &"counter" and is_instance_valid(_target) and not _target.is_dead:
		_start_attack(_attack.follow_up)
		return
	director.release(self)
	_pause = data.attack_pause * randf_range(0.7, 1.3) * affix_data().get("pause", 1.0) * pause_scale
	_enter(State.ENGAGE)


## 맞힌 뒤 수식어 효과. 방어하거나 피했으면 부르지 않는다.
func on_landed(target: Combatant, dealt: float) -> void:
	if _attack:
		AttackPowers.landed(self, _attack, target)
	var trait_data := affix_data()
	if trait_data.has("leech"):
		_drink(maxf(dealt * 3.0, max_health * trait_data.leech * 0.2))
		Vfx.explosion(global_position, 0.8, trait_data.color)
	if trait_data.has("chill"):
		target.statuses.add_chill(trait_data.chill)


## 높은 곳에서 치면 더 아프다.
func prepare_hit(info: DamageInfo, target: Combatant) -> void:
	if Ground.above(self, target):
		info.amount *= Ground.HIGH_GROUND


## 떠밀려 떨어지면 다치고 비틀거린다.
func _on_landed_down() -> void:
	super()
	if echo or data.rank >= EnemyData.Rank.MINIBOSS:
		return
	_plunge(max_health * FALL_DAMAGE, _target if is_instance_valid(_target) and _target is Player else null)
	if not is_dead:
		_stagger(1.1)
	Sfx.play(&"hit_heavy", -7.0)


# --- 피격 ---

func _filter_hit(_info: DamageInfo) -> int:
	return DamageInfo.Result.EVADED if state == State.SPAWN or buried else DamageInfo.Result.HIT


func _on_hurt(info: DamageInfo) -> void:
	if state == State.PATROL:
		director.alert()
	_since_hurt = 0.0
	if state == State.WINDUP and _attack.special == &"counter" and info.kind == DamageInfo.Kind.MELEE and not info.is_proc:
		_riposte()
		return
	if is_instance_valid(info.source) and info.source.echo:
		# 맞받아쳤는지는 때린 이의 화면이 정한다.
		if info.answered:
			Vfx.explosion(global_position + forward() * body_radius, 2.6, COUNTER_COLOR)
			on_countered()
			return
	elif _is_answered(info):
		_countered()
		return
	if data.splits and not _split and room and health <= max_health * 0.5:
		_divide()
	_poise_timer = POISE_REGEN_DELAY
	_poise -= info.poise_damage
	var armored := state in [State.WINDUP, State.STRIKE] and _attack.super_armor and not info.breaks_armor
	if armored:
		_knock *= 0.15
	elif _poise <= 0.0 or info.breaks_armor:
		_stagger(STAGGER_TIME)
	elif data.poise > 20.0:
		_knock *= 0.35


## 푸르게 빛나는 준비 동작을 앞에서 스킬이나 우클릭으로 쳤는가.
func _is_answered(info: DamageInfo) -> bool:
	if state != State.WINDUP or not _attack.counterable or info.is_proc or info.attack == null:
		return false
	var id := String(info.attack.id)
	return (id.begins_with("skill_") or id.ends_with("_second") or id == "knight_shield_bash") and forward().dot(-info.direction) > 0.1


func _countered() -> void:
	Vfx.explosion(global_position + forward() * body_radius, 2.6, COUNTER_COLOR)
	Sfx.play(&"parry", 2.0)
	Events.camera_shake.emit(0.5)
	Events.toast.emit("맞받아쳤다", null, COUNTER_COLOR)
	if Run.active:
		Run.stats.counters += 1
	on_countered()


func on_countered() -> void:
	_stagger(2.2)


## 떠밀려 구덩이에 빠졌다. 작은 적은 그대로 사라지고, 큰 적은 다친 채 기어오른다.
func _on_pit(at: Vector3) -> void:
	if is_dead:
		return
	super(at)
	var here := _inside
	var from := at - here
	var region := Ground.pit_region()
	var deep: float = Pit.style(region).deep
	var killer := _pushed_by if is_instance_valid(_pushed_by) else get_tree().get_first_node_in_group(&"player") as Combatant
	Events.pit_fell.emit(self, at)
	var sink := visual.create_tween().set_parallel()
	if data.rank < EnemyData.Rank.ELITE and affix == &"":
		_swallowed = true
		_plunge(health, killer)
		sink.tween_property(visual, "position", visual.position + from + from.normalized() * 0.7 + Vector3.DOWN * (deep + 2.2), 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		sink.tween_property(visual, "rotation:x", 1.1, 0.5)
		sink.chain().tween_callback(visual.hide)
		return
	_wary = Pit.WARY
	_plunge(max_health * Pit.HURT, killer)
	if is_dead:
		sink.kill()
		return
	_stagger(1.2)
	var rest := visual.position
	visual.position = rest + from + Vector3.DOWN * minf(deep, 1.4)
	sink.tween_property(visual, "position", rest, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _on_slam(at: Vector3) -> void:
	if _slam_wait > 0.0 or not (is_instance_valid(_pushed_by) and _pushed_by is Player):
		return
	_slam_wait = 0.8
	if _pushed_by.echo:
		Coop.relay("slam", [net_id, at])
		return
	_pushed_by.augments.slam(self, at)


## 떠 있거나 거대한 적은 떨어지지 않는다. 한 번 기어오른 적은 한동안 조심한다.
func _tumbles() -> bool:
	return _wary <= 0.0 and data.rank < EnemyData.Rank.BOSS and not is_structure and super()


func _stagger(seconds: float) -> void:
	if net_id >= 0:
		Coop.relay("reel", [net_id, seconds])
	_cancel_attack()
	_poise = max_poise()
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
	if is_instance_valid(_beam):
		_beam.queue_free()
	if buried:
		AttackPowers.surface(self)
	for blast in _blasts:
		if is_instance_valid(blast):
			blast.cancel()
	_blasts.clear()


func _on_death(info: DamageInfo) -> void:
	_cancel_attack()
	_enter(State.DEAD)
	_contact.hide()
	collision_layer = 0
	collision_mask = MeleeQuery.WORLD
	visual.once(data.death_anim, 1.1, 0.03)
	if _swallowed:
		# 구덩이가 삼킨 적은 아무것도 남기지 않는다. 다만 전리품은 가장자리에 떨어진다.
		if randf() < data.health_orb_chance:
			HealthOrb.drop(get_parent(), global_position)
		return
	if data.undead:
		Vfx.bones(global_position + Vector3.UP, info.direction)
	else:
		Vfx.shatter(global_position, data.debris_color, 18)
	Sfx.play(data.death_sound, -3.0)
	if affix_data().has("burst"):
		_burst()
	if data.death_zone:
		LingerZone.place(get_parent(), data.death_zone, global_position, 2.3 * data.model_scale, 5.0)
	if room and data.rank < EnemyData.Rank.BOSS:
		for hatchling in data.death_spawn:
			room.join(hatchling, global_position + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8)))
	if randf() < data.health_orb_chance:
		HealthOrb.drop(get_parent(), global_position)


## 정면을 막는 적은 옆이나 뒤에서 때려야 한다. 공격을 마친 직후에는 정면도 열린다.
func _absorb(dealt: float, info: DamageInfo) -> float:
	dealt *= 1.0 - armor
	if data.front_guard <= 0.0 or state in [State.STAGGER, State.RECOVER] or forward().dot(-info.direction) < 0.35:
		return dealt
	Sfx.play(&"block", -9.0)
	info.label = "막힘"
	return dealt * (1.0 - data.front_guard)


func taken_multiplier() -> float:
	return 0.4 if state == State.WINDUP and _attack.special == &"counter" else 1.0


## 반격 자세에서 맞으면 곧바로 되받아친다.
func _riposte() -> void:
	var answer := _attack.follow_up
	if is_instance_valid(_telegraph):
		_telegraph.queue_free()
	visual.flash(Color(1.0, 0.85, 0.35), 1.0)
	Sfx.play(&"parry", -3.0)
	_start_attack(answer)


func _hop_back(offset: Vector3) -> void:
	shove(-offset.normalized() * 15.0 + offset.normalized().cross(Vector3.UP) * _orbit * 6.0)
	visual.once(&"Dodge_Backward", 0.35)
	Vfx.dust(global_position, 6)


func _regenerate(dt: float) -> void:
	_since_hurt += dt
	var rate := data.regen + extra_regen
	if echo or rate <= 0.0 or is_dead or _since_hurt < REGEN_DELAY or statuses.is_burning() or health >= max_health:
		return
	heal(max_health * rate * dt)
	_regen_sparkle -= dt
	if _regen_sparkle <= 0.0:
		_regen_sparkle = 0.6
		Vfx.hit(global_position + Vector3.UP * 1.2, Vector3.UP, false, Color(0.45, 1.0, 0.4))


func _divide() -> void:
	_split = true
	var twin := room.join(data, global_position + forward().cross(Vector3.UP) * 1.8)
	if twin == null:
		return
	twin._split = true
	twin.max_health = max_health * 0.5
	twin.health = twin.max_health
	Vfx.explosion(global_position, 1.4, data.rim_color)
	Sfx.play(&"warp", -5.0)


func _on_partner_died(who: Combatant, _info: DamageInfo) -> void:
	if is_dead or who == self or who is not Enemy or who.data.id != data.id or who.director != director:
		return
	_speed_scale *= 1.35
	attack_power *= 1.25
	_pause = 0.0
	if not echo:
		heal(max_health * 0.3)
	visual.flash(data.rim_color, 1.0)
	Sfx.play(&"roar", -4.0)
	Events.region_warning.emit("남은 하나가 격노한다", data.display_name, 1.8, data.rim_color)


## 불안정한 정예는 쓰러진 자리에서 터진다.
func _burst() -> void:
	var spot := global_position
	var host := get_parent()
	Vfx.telegraph(null, spot, Vfx.GroundShape.CIRCLE, Vector2.ONE * 5.0, 360, 0.9, Color(1.0, 0.45, 0.1))
	var ratio: float = affix_data().burst
	var tie := host.get_instance_id()
	get_tree().create_timer(0.9, false, true).timeout.connect(func() -> void:
		var ground := instance_from_id(tie) as Node
		if ground and ground.is_inside_tree():
			Sfx.play(&"explosion", -4.0)
			Hazard.blast(ground, spot, 2.5, ratio, Color(1.0, 0.5, 0.15), 8.0))


# --- 협동: 다른 기기의 적을 비춘다 ---

func was_swallowed() -> bool:
	return _swallowed


## 방을 연 쪽이 알려 준 모습. owed는 아직 저쪽이 받아 적지 못한 내 타격의 합이다.
func mirror(news: PackedFloat32Array, owed: float) -> void:
	var at := Vector3(news[1], 0, news[2])
	_told_way = ((at - _told_at) / maxf(_told_age, 0.03)).limit_length(16.0) if _told_at != Vector3.INF else Vector3.ZERO
	_told_at = at
	_told_age = 0.0
	_told_facing = news[3]
	_told_state = int(news[4]) as State
	max_health = maxf(1.0, news[6])
	health = clampf(news[5] - owed, 1.0, max_health)
	health_changed.emit(health, max_health)
	(statuses as MirrorStatus).mirror(news)
	if state == State.PATROL and _told_state != State.PATROL:
		_enter(State.ENGAGE)


## 시련처럼 이 화면에서 따로 움직이는 동안에는 저쪽의 자리를 따르지 않는다.
func _is_anchored() -> bool:
	return false


func move_with(desired: Vector3, dt: float) -> void:
	if data.move_speed <= 0.0 and data.rank >= EnemyData.Rank.BOSS:
		# 뿌리내린 주인은 밀리지 않는다. 구석까지 밀려나 끼면 서로 닿지 못해 싸움이 끝나지 않는다.
		_knock = Vector3.ZERO
		drift = Vector3.ZERO
	if not echo:
		super(desired, dt)
		return
	drift = Vector3.ZERO
	wade = 1.0
	_told_age += dt
	var before := global_position
	if _told_at != Vector3.INF and not _is_anchored():
		var gap := _told_at + _told_way * minf(_told_age, 0.18) - global_position
		gap.y = 0.0
		if gap.length() > 5.0:
			global_position = _told_at
			_floor = Ground.height(_told_at)
			before = global_position
			reset_physics_interpolation()
		else:
			global_position += gap * (1.0 - exp(-13.0 * dt))
	global_position.y = 0.0
	velocity = (global_position - before) / maxf(dt, 0.001)
	_move = _move.lerp(velocity, 1.0 - exp(-12.0 * dt))
	_follow_ground(dt)


func _shadow(dt: float) -> void:
	move_with(Vector3.ZERO, dt)
	face_direction(Vector3(sin(_told_facing), 0, cos(_told_facing)), 10.0 * dt)
	_animate_walk()


func attack_named(id: StringName) -> AttackData:
	for attack in data.attacks:
		var next := attack
		for link in 6:
			if next == null:
				break
			if next.id == id:
				return next
			next = next.follow_up
	return null


## 저쪽에서 시작한 공격을 이 화면에서도 펼친다. 닿았는지는 이 화면이 정한다.
func strike_as_told(id: StringName, target: Combatant, at: Vector3, facing_angle: float, dice: int) -> void:
	var attack := attack_named(id)
	if attack == null:
		return
	if state in [State.WINDUP, State.STRIKE]:
		_cancel_attack()
	_told_at = at * Vector3(1, 0, 1)
	_told_way = Vector3.ZERO
	_told_age = 0.0
	_target = target
	_facing = facing_angle
	visual.rotation.y = _facing
	seed(dice)
	_start_attack(attack)


func perish(killer: Combatant, swallowed: bool, at: Vector3) -> void:
	if is_dead:
		return
	is_dead = true
	health = 0.0
	_swallowed = _swallowed or swallowed
	if not _swallowed and (at - global_position).slide(Vector3.UP).length() < 5.0:
		global_position = at * Vector3(1, 0, 1)
	var info := DamageInfo.new()
	info.source = killer
	info.direction = -forward()
	_on_death(info)
	Events.combatant_died.emit(self, info)


## 저쪽에서 구덩이에 떨어졌다.
func sink_as_told(at: Vector3) -> void:
	_inside = global_position
	_on_pit(at)


func receive_hit(info: DamageInfo) -> int:
	if is_instance_valid(info.source) and info.source.echo:
		return DamageInfo.Result.EVADED if is_dead or _filter_hit(info) != DamageInfo.Result.HIT else DamageInfo.Result.ECHO
	return _claim_hit(info) if echo else super(info)


## 비친 적을 때렸다. 이 화면에서 셈하고 방을 연 쪽에 알린다. 환경이 준 피해는 저쪽이 셈한다.
func _claim_hit(info: DamageInfo) -> int:
	if is_dead or info.source == null:
		return DamageInfo.Result.EVADED
	info.source.prepare_hit(info, self)
	var result := _filter_hit(info)
	var dealt := 0.0
	if result == DamageInfo.Result.HIT:
		dealt = _absorb(DamageInfo.mitigate(info.amount, defense) * taken_multiplier() * statuses.vulnerability(), info)
		health = maxf(1.0, health - dealt)
		health_changed.emit(health, max_health)
		visual.flash()
		apply_hitstop(info.hitstop)
		info.answered = _is_answered(info)
		statuses.apply(info)
		Coop.show_hit(self, info, dealt)
		if info.answered:
			Coop.hush += 1
			_countered()
			Coop.hush -= 1
		info.source.on_landed(self, dealt)
	Events.hit_landed.emit(info, self, result, dealt)
	return result


## 동료의 화면에서 셈이 끝난 타격을 받아 적는다.
func accept_hit(info: DamageInfo, dealt: float) -> void:
	if is_dead or state == State.SPAWN:
		return
	_suffer(info, dealt)
	Events.hit_landed.emit(info, self, DamageInfo.Result.HIT, dealt)


## 누구의 것인지 따지지 않고 깎는다. 비친 적의 체력은 방을 연 쪽만 깎는다.
func accept_drain(amount: float, from: Combatant) -> void:
	if not echo:
		super.drain(amount, from)


## 떨어져서 다친다. 상처에서 번진 피해와 따로 센다.
func _plunge(amount: float, from: Combatant) -> void:
	plunging = true
	accept_drain(amount, from)
	plunging = false


func _tick_status(delta: float) -> void:
	if not is_dead:
		accept_drain(statuses.advance(delta) * taken_multiplier(), statuses.source())


## 비친 적은 저쪽이 알려 준 자리에만 있다.
func _keep_inside() -> void:
	if not echo:
		super()


func accept_shove(force: Vector3, from: Combatant) -> void:
	_pushed_by = from
	super.shove(force)


func drain(amount: float, source: Combatant = null) -> void:
	if is_instance_valid(source) and source.echo:
		return
	if not echo:
		super(amount, source)
		return
	if source == null or is_dead or amount <= 0.0:
		return
	health = maxf(1.0, health - amount)
	health_changed.emit(health, max_health)
	Events.status_damage.emit(self, amount)
	Coop.show_drain(self, amount)


func sear(ratio: float, element: AttackData.Element, power: float) -> void:
	if not echo:
		super(ratio, element, power)


func shove(force: Vector3) -> void:
	if echo:
		Coop.relay("shove", [net_id, force])
	else:
		super(force)


## 동료의 소용돌이는 방을 연 쪽에도 비쳐 있어 저쪽에서 당긴다.
func push(flow: Vector3) -> void:
	if not echo:
		super(flow)


func heal(amount: float) -> void:
	if not echo:
		super(amount)


## 때려서 얻는 회복. 맞은 이의 화면에서 일어나므로 알려야 한다.
func _drink(amount: float) -> void:
	if echo:
		Coop.relay("mend", [net_id, amount])
	else:
		heal(amount)


## 헤어져 혼자 남았다. 이제부터 이 화면이 이 적을 움직인다.
func come_alive() -> void:
	if is_dead:
		return
	max_health /= Coop.TOUGH
	health = clampf(health / Coop.TOUGH, 1.0, max_health)
	health_changed.emit(health, max_health)
	net_id = -1
	_target = get_tree().get_first_node_in_group(&"player")
	if not echo:
		return
	statuses = (statuses as MirrorStatus).inherit()
	echo = false
	_inside = global_position
	_pause = 0.8
	if state == State.PATROL:
		_patrol_goal = global_position


func _process_dead(dt: float) -> void:
	move_with(Vector3.ZERO, dt)
	if _time > 2.2:
		visual.position.y -= dt * 0.6
	if _time > 3.6:
		queue_free()
