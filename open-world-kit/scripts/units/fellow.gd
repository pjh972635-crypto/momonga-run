class_name Fellow
extends Squire
## 함께 걷는 다른 주인공. 제 직업의 평타로 싸우고, 이따금 저마다의 방법으로 돕는다.
## 쓰러지면 스스로 일어나지 못한다. 곁에 서서 일으키거나 그 방의 싸움이 끝나야 한다.

## 1초에 모험가 공격력의 몇 배를 때리는가. 직업마다 같다.
const PACE := 0.42
const AID_EVERY := 16.0
const AID_BONDED := 11.0
const LIFT_REACH := 1.9
const LIFT_TIME := 2.0
const FAR_REACH := 8.5
## 함께 붙어 서지 않게 멀찍이 따라온다.
const TRAIL := 2.4
const ROOM := 1.9

var data: FellowData
var subtitles: Subtitles
## 일으키는 중이면 0~1
var lifting := 0.0
var aids := 0

var _aid_wait := 6.0
var _friend: Companion
var _wear: ClassData


static func join(player: Player, who: StringName, voice: Subtitles) -> Fellow:
	var fellow := Fellow.new()
	fellow.data = FellowData.of(who)
	fellow._wear = fellow.data.wear()
	fellow._player = player
	fellow.subtitles = voice
	player.get_parent().add_child(fellow)
	fellow.global_position = fellow._beside()
	fellow.reset_physics_interpolation()
	fellow._friend = Companion.create(fellow.data.story(), who, fellow, voice)
	fellow._friend.name = "FellowCompanion"
	player.get_parent().add_child(fellow._friend)
	return fellow


func _ready() -> void:
	super()
	add_to_group(&"fellows")


func _dress() -> void:
	visual.dress(_wear, Database.item(_wear.start_items[0]))
	visual.loop(_wear.idle_anim)


func _sync() -> void:
	max_health = _player.max_health * 0.9
	defense = _player.defense
	health = minf(health, max_health)


func _exit_tree() -> void:
	if is_instance_valid(_friend):
		_friend.queue_free()


func title() -> String:
	return data.story().hero


func tone() -> Color:
	return data.color()


func _idle() -> StringName:
	return _wear.idle_anim


## 모험가의 뒤쪽 옆. 벽 너머면 바로 곁.
func _beside() -> Vector3:
	var spot := _player.global_position - _player.forward() * 1.0 - _player.forward().cross(Vector3.UP) * TRAIL
	return spot if MeleeQuery.has_line_of_sight(get_world_3d(), _player.global_position, spot) and Ground.walkable(_player.global_position, spot) else _player.global_position


func is_far() -> bool:
	return _wear.combo[0].kind == AttackData.Kind.PROJECTILE


## 모험가와 겹쳐 서면 누가 누군지 보이지 않는다. 적을 옆에 두고 비켜선다.
func _shuffle() -> Vector3:
	var gap := (global_position - _player.global_position) * Vector3(1, 0, 1)
	if gap.length() >= ROOM:
		return Vector3.ZERO
	var side := forward().cross(Vector3.UP)
	if side.dot(gap) < 0.0:
		side = -side
	return (side + gap.normalized() * 0.4).normalized() * 3.4


func _stand_off() -> float:
	return FAR_REACH if is_far() else 1.5


func _physics_process(delta: float) -> void:
	super(delta)
	if not is_instance_valid(_player) or is_queued_for_deletion():
		return
	if state == State.DOWN:
		_watch_down(delta)
	elif state == State.FOLLOW and not _player.is_dead:
		_aid_wait = maxf(0.0, _aid_wait - delta)
		if _aid_wait <= 0.0 and _wants_aid():
			_aid()


## 쓰러진 뒤: 곁에 선 이가 일으킨다. 둘레에 깨어 있는 적이 없으면 스스로 일어난다.
func _revives(_dt: float) -> bool:
	return lifting >= 1.0 or (_time > 1.5 and _pick_near(_player.global_position, 16.0) == null)


func _watch_down(delta: float) -> void:
	var near := not _player.is_dead and _player.global_position.distance_to(global_position) < LIFT_REACH
	lifting = clampf(lifting + (delta / LIFT_TIME if near else -delta), 0.0, 1.0)


func _on_death(info: DamageInfo) -> void:
	lifting = 0.0
	super(info)
	say("down")


func _rise() -> void:
	var spot := global_position
	super()
	global_position = spot
	health = max_health * 0.6
	health_changed.emit(health, max_health)
	lifting = 0.0
	say("rise")


func say(scene: String) -> void:
	if subtitles and not subtitles.is_talking():
		subtitles.say(data.lines(scene))


func _swing() -> void:
	var source := _wear.combo[_combo % _wear.combo.size()]
	_combo += 1
	_attack = source.duplicate()
	_attack.damage_mult = PACE * (source.total_time() / RATE + REST) / maxi(source.projectile_count, 1)
	_attack.hits = 1
	_attack.hitstop = 0.0
	_attack.shake = 0.0
	_enter(State.SWING)
	_hit_done = false
	visual.attack(_attack, RATE)
	Sfx.play(_attack.swing_sound, -14.0, 0.15)


func _land() -> void:
	if not is_far():
		super()
		return
	Sfx.play(_attack.release_sound, -12.0)
	for i in _attack.projectile_count:
		var angle := deg_to_rad(_attack.spread_deg) * (i - (_attack.projectile_count - 1) * 0.5)
		var bolt := Projectile.launch(get_parent(), _player, _attack, _attack.projectile_model, forward().rotated(Vector3.UP, angle), MeleeQuery.ENEMY)
		bolt.is_proc = true
		bolt.start_at(global_position)


# --- 도움 ---

func _wants_aid() -> bool:
	match data.id:
		&"cleric":
			return _player.health < _player.max_health * 0.75
	return _pick_near(_player.global_position, 11.0) != null


func _pick_near(center: Vector3, radius: float) -> Enemy:
	var best: Enemy = null
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		var gap := enemy.global_position.distance_to(center)
		if gap < radius and enemy.is_targetable() and enemy.state != Enemy.State.PATROL and not enemy.is_structure:
			radius = gap
			best = enemy
	return best


func _aid() -> void:
	_aid_wait = AID_BONDED if data.is_bonded() else AID_EVERY
	aids += 1
	var skill := _wear.skills[0].attack
	if skill and skill.anim:
		visual.once(skill.anim, 0.7)
	else:
		visual.pulse(0.2)
	Vfx.class_burst(global_position, _wear)
	Vfx.sigil(global_position, _wear, 0.9)
	Sfx.play(&"cast", -8.0)
	var prey := _pick_near(_player.global_position, 11.0)
	match data.id:
		&"knight":
			_player.add_shield(_player.max_health * 0.14)
			Vfx.dust(_player.global_position, 10, Color(tone(), 0.5))
		&"cleric":
			_player.heal(_player.max_health * 0.09)
			Vfx.beam(_player.global_position, tone(), 0.7)
		&"berserker":
			_player.add_buff(&"fellow_roar", data.aid_name, 8.0, {&"attack_pct": 0.15})
			Vfx.explosion(global_position, 2.2, tone())
		&"mage":
			_burst(global_position if global_position.distance_to(prey.global_position) < 4.0 else prey.global_position, 3.6, 1.1, AttackData.Element.ICE, 0.6)
		&"ranger":
			_burst(prey.global_position, 3.0, 1.7)
		&"warlock":
			_burst(prey.global_position, 3.0, 0.9, AttackData.Element.POISON, 3.0)
		&"rogue":
			prey = _toughest()
			_strike_one(prey, 2.4)
			Vfx.hit(prey.global_position + Vector3.UP, forward(), true, tone())
		&"abyssal":
			for enemy in _around(prey.global_position, 5.5):
				_strike_one(enemy, 0.6)
				_drag(enemy, prey.global_position, 0.7)
				enemy.statuses.add_chill(0.35)
			Vfx.gust(prey.global_position, Vector2(8, 8), tone())
		&"shade":
			var way := ((prey.global_position - global_position) * Vector3(1, 0, 1)).normalized()
			for enemy in _around(prey.global_position, 3.4):
				_strike_one(enemy, 1.4)
			Vfx.ink_cut(get_parent(), prey.global_position - way * 3.0 + Vector3.UP, prey.global_position + way * 3.0 + Vector3.UP, 1.0)
		&"chainer":
			var far := prey
			for enemy in _around(_player.global_position, 11.0):
				if enemy.global_position.distance_to(_player.global_position) > far.global_position.distance_to(_player.global_position):
					far = enemy
			ChainLine.stretch(self, far, "a_base_link", 0.6)
			_strike_one(far, 1.2)
			_drag(far, _player.global_position, 0.75)
			# 끌려온 뒤에 묶는다. 먼저 묶으면 끌려오지 않는다.
			await get_tree().create_timer(0.35, false).timeout
			if is_instance_valid(far) and not far.is_dead:
				far.statuses.hold(1.2)


func _toughest() -> Enemy:
	var best: Enemy = null
	for enemy in _around(_player.global_position, 11.0):
		if best == null or enemy.health > best.health:
			best = enemy
	return best


func _around(center: Vector3, radius: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for target in MeleeQuery.targets_in_circle(get_world_3d(), center, radius, MeleeQuery.ENEMY):
		if target is Enemy and target.is_targetable():
			out.append(target)
	return out


## 피해는 모험가의 힘으로 계산하고 모험가의 공적이 된다.
func _strike_one(enemy: Enemy, power: float, element := AttackData.Element.NONE, status := 0.0) -> void:
	var blow := AttackData.new()
	blow.damage_mult = power
	blow.knockback = 0.0
	blow.element = element
	blow.status_power = status
	blow.hitstop = 0.0
	blow.shake = 0.0
	var info := DamageInfo.from_attack(blow, _player, enemy.global_position)
	info.kind = DamageInfo.Kind.AREA
	info.is_proc = true
	enemy.receive_hit(info)


func _burst(center: Vector3, radius: float, power: float, element := AttackData.Element.NONE, status := 0.0) -> void:
	Vfx.explosion(center, radius, tone())
	for enemy in _around(center, radius):
		_strike_one(enemy, power, element, status)


## 끌어당긴다. 큰 적은 끌려오지 않는다. 피해의 밀림이 덮어쓰므로 때린 뒤에 부른다.
func _drag(enemy: Enemy, to: Vector3, share: float) -> void:
	if enemy.data.rank >= EnemyData.Rank.ELITE or enemy.data.move_speed <= 0.5:
		return
	enemy.shove((to - enemy.global_position) * Vector3(1, 0, 1) * share * KNOCKBACK_DAMPING)
