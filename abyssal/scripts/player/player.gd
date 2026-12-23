class_name Player
extends Combatant
## 플레이어 캐릭터: 이동, 콤보 공격, 회피, 방어.

signal stamina_changed(current: float, maximum: float)
signal stamina_denied()
signal stats_refreshed()
signal dodged(from: Vector3)
signal parried(info: DamageInfo)
signal swung(attack: AttackData, is_finisher: bool)

enum State { MOVE, ATTACK, DODGE, GUARD, HURT, DEAD, LOCKED }

const ACCELERATION := 16.0
const ATTACK_BUFFER := 0.22
const DODGE_BUFFER := 0.18
const COMBO_RESET := 0.45
const HURT_IFRAMES := 0.35
const STAMINA_DELAY := 0.55
const GUARD_ARC := 150.0
const GUARD_MOVE_MULT := 0.42
const GUARD_COST_RATIO := 1.1
const PARRY_WINDOW := 0.18
## 연타로 완벽 방어를 노리는 것을 막는 간격.
const PARRY_REARM := 0.4
const AIM_ASSIST_DEG := 26.0
const SKILL_BUFFER := 0.25
const WARCRY_POWER := 0.35
const WARCRY_HEAL := 0.15

@export var class_data: ClassData

var state := State.MOVE
var stamina := 100.0
var max_stamina := 100.0
var input: PlayerInput
## 특수 효과별 중첩 수 (능력 + 전설 장비).
var effects: Dictionary[StringName, int] = {}
var cooldowns: Array[float] = []
var skills_enabled := true
var warcry_left := 0.0
var boon_effects: BoonEffects

var _stamina_regen := 30.0
var _haste := 1.0
var _move_speed := 6.0
var _cooldown_mult := 1.0
var _skill: SkillData
var _skill_buffer := 0.0
var _skill_index := -1
var _hits_done := 0

var _move_velocity := Vector3.ZERO
var _time := 0.0
var _attack: AttackData
var _combo_index := 0
var _combo_timer := 0.0
var _hit_targets: Array[Combatant] = []
var _swung := false
var _attack_buffer := 0.0
var _dodge_buffer := 0.0
var _dodge_dir := Vector3.FORWARD
var _iframes := 0.0
var _stamina_delay := 0.0
var _hurt_time := 0.0
var _last_guard := -10.0
var _parry_armed := false
var _clock := 0.0
var _step_distance := 0.0


func _ready() -> void:
	super()
	add_to_group(&"player")
	input = get_node_or_null("Input")
	cooldowns.resize(class_data.skills.size())
	cooldowns.fill(0.0)
	visual = $Visual
	visual.setup(class_data.model, class_data.hidden_nodes, class_data.right_hand, class_data.left_hand, class_data.rim_color)
	visual.loop(class_data.idle_anim)
	face_direction(Vector3(-1, 0, -1))
	boon_effects = BoonEffects.new()
	add_child(boon_effects)
	refresh_stats()
	health = max_health
	stamina = max_stamina
	Profile.changed.connect(refresh_stats)
	Run.boons_changed.connect(refresh_stats)
	Run.leveled_up.connect(func(_level: int) -> void: refresh_stats())
	Events.hit_landed.connect(_on_any_hit)
	Events.combatant_died.connect(_on_any_death)


## 직업 기본값 + 장비 + 숙련도 + 던전 레벨 + 능력을 합산한다.
func refresh_stats() -> void:
	var mods := Profile.permanent_mods()
	effects.clear()
	for slot: String in Profile.equipped:
		var effect: String = Profile.equipped[slot].effect
		if effect:
			var id := Database.boon(effect).effect
			effects[id] = effects.get(id, 0) + 1
	if Run.active:
		Stats.merge(mods, class_data.per_level, Run.level - 1)
		for id in Run.boons:
			var boon := Database.boon(id)
			Stats.merge(mods, boon.mods, Run.boons[id])
			if boon.effect:
				effects[boon.effect] = effects.get(boon.effect, 0) + Run.boons[id]
	var old_max := max_health
	max_health = class_data.max_health + mods.get(&"max_health", 0.0)
	# 최대 체력이 늘면 늘어난 만큼 회복한다.
	health = clampf(health + maxf(0.0, max_health - old_max), 1.0, max_health)
	max_stamina = class_data.max_stamina + mods.get(&"stamina", 0.0)
	stamina = minf(stamina, max_stamina)
	attack_power = (class_data.attack_power + mods.get(&"attack", 0.0)) * (1.0 + mods.get(&"attack_pct", 0.0))
	defense = class_data.defense + mods.get(&"defense", 0.0)
	crit_chance = class_data.crit_chance + mods.get(&"crit", 0.0)
	crit_mult = class_data.crit_mult + mods.get(&"crit_dmg", 0.0)
	_haste = 1.0 + mods.get(&"haste", 0.0)
	_move_speed = class_data.move_speed * (1.0 + mods.get(&"move", 0.0))
	_stamina_regen = class_data.stamina_regen * (1.0 + mods.get(&"stamina_regen", 0.0))
	_cooldown_mult = 1.0 - minf(mods.get(&"cdr", 0.0), 0.6)
	_refresh_equipment()
	health_changed.emit(health, max_health)
	stats_refreshed.emit()


## 장착한 장비를 실제 모델에 반영한다.
func _refresh_equipment() -> void:
	for part in class_data.hidden_nodes:
		visual.set_part_visible(part, false)
	var weapon: ItemData = null
	for slot: String in Profile.equipped:
		var item := ItemFactory.data(Profile.equipped[slot])
		if slot == "weapon":
			weapon = item
		for part in item.show_nodes:
			visual.set_part_visible(part, true)
	visual.set_hand_item(weapon.hand_model if weapon else null)


func stat_lines() -> PackedStringArray:
	return [
		"최대 체력  %d" % roundi(max_health), "공격력  %d" % roundi(attack_power), "방어력  %d" % roundi(defense),
		"치명타 확률  %d%%" % roundi(crit_chance * 100), "치명타 피해  %d%%" % roundi(crit_mult * 100),
		"공격 속도  %d%%" % roundi(_haste * 100), "이동 속도  %d%%" % roundi(_move_speed / class_data.move_speed * 100),
		"최대 기력  %d" % roundi(max_stamina),
	]


func _physics_process(delta: float) -> void:
	_clock += delta
	if state != State.LOCKED and not is_dead:
		if Run.active:
			Run.stats.time += delta
		input.poll(self)
		_buffer_input(delta)
	var dt := local_delta(delta)
	if dt <= 0.0:
		return
	_time += dt
	_iframes = maxf(0.0, _iframes - dt)
	_combo_timer = maxf(0.0, _combo_timer - dt)
	_regen_stamina(dt)
	_tick_status(dt)
	warcry_left = maxf(0.0, warcry_left - dt)
	for i in cooldowns.size():
		cooldowns[i] = maxf(0.0, cooldowns[i] - dt)
	match state:
		State.MOVE: _process_move(dt)
		State.ATTACK: _process_attack(dt)
		State.DODGE: _process_dodge(dt)
		State.GUARD: _process_guard(dt)
		State.HURT: _process_hurt(dt)
		State.DEAD: move_with(Vector3.ZERO, dt)
		State.LOCKED: move_with(Vector3.ZERO, dt)


## 연출/메뉴 동안 조작을 잠근다.
func set_locked(locked: bool) -> void:
	if is_dead:
		return
	_enter(State.LOCKED if locked else State.MOVE)
	visual.loop(class_data.idle_anim)


func is_busy() -> bool:
	return state != State.MOVE


func play_victory() -> void:
	_enter(State.LOCKED)
	visual.once(&"Cheer")


func _enter(next: State) -> void:
	if state == State.DODGE:
		collision_mask |= MeleeQuery.ENEMY
	state = next
	_time = 0.0


func _buffer_input(delta: float) -> void:
	_attack_buffer = maxf(0.0, _attack_buffer - delta)
	_dodge_buffer = maxf(0.0, _dodge_buffer - delta)
	_skill_buffer = maxf(0.0, _skill_buffer - delta)
	if input.skill_pressed >= 0:
		_skill_index = input.skill_pressed
		_skill_buffer = SKILL_BUFFER
	if input.attack_pressed or input.attack_held:
		_attack_buffer = ATTACK_BUFFER
	if input.dodge_pressed:
		_dodge_buffer = DODGE_BUFFER


func _aim_direction() -> Vector3:
	var dir := (input.aim_point - global_position) * Vector3(1, 0, 1)
	return dir.normalized() if dir.length() > 0.2 else forward()


# --- 행동 전환 ---

func _try_actions() -> bool:
	if _dodge_buffer > 0.0 and _try_dodge():
		return true
	if _skill_buffer > 0.0 and _try_skill():
		return true
	if input.guard_held and stamina > 1.0:
		_start_guard()
		return true
	if _attack_buffer > 0.0:
		_start_combo()
		return true
	return false


func _try_dodge() -> bool:
	_dodge_buffer = 0.0
	if not _spend_stamina(class_data.dodge_cost):
		return false
	_dodge_dir = input.move.normalized() if input.move.length() > 0.1 else forward()
	face_direction(_dodge_dir)
	_enter(State.DODGE)
	collision_mask &= ~MeleeQuery.ENEMY
	_iframes = maxf(_iframes, class_data.dodge_iframes)
	_combo_index = 0
	visual.once(&"Dodge_Forward", class_data.dodge_time, 0.03)
	Vfx.dust(global_position)
	Sfx.play(&"dodge", -6.0)
	dodged.emit(global_position)
	return true


func skill_unlocked(index: int) -> bool:
	return skills_enabled and index < class_data.skills.size() and Run.level >= class_data.skills[index].unlock_level


func skill_cooldown(index: int) -> float:
	return class_data.skills[index].cooldown * _cooldown_mult


func reduce_cooldowns(seconds: float) -> void:
	for i in cooldowns.size():
		cooldowns[i] = maxf(0.0, cooldowns[i] - seconds)


func _try_skill() -> bool:
	_skill_buffer = 0.0
	if not skill_unlocked(_skill_index) or cooldowns[_skill_index] > 0.0:
		return false
	var skill := class_data.skills[_skill_index]
	if not _spend_stamina(skill.stamina_cost):
		return false
	cooldowns[_skill_index] = skill_cooldown(_skill_index)
	_combo_index = 0
	_start_attack(skill.attack)
	_skill = skill
	return true


func _start_combo() -> void:
	if _combo_timer <= 0.0 or _combo_index >= class_data.combo.size():
		_combo_index = 0
	_start_attack(class_data.combo[_combo_index])
	_combo_index += 1


func _start_attack(attack: AttackData) -> void:
	_attack_buffer = 0.0
	_attack = attack
	_skill = null
	_hits_done = 0
	_swung = false
	_hit_targets.clear()
	face_direction(_assisted_aim(attack))
	_enter(State.ATTACK)
	visual.attack(attack, _haste)


## 조준 방향 근처에 적이 있으면 살짝 보정한다.
func _assisted_aim(attack: AttackData) -> Vector3:
	var aim := _aim_direction()
	var best := aim
	var best_angle := deg_to_rad(AIM_ASSIST_DEG)
	for enemy in MeleeQuery.targets_in_circle(get_world_3d(), global_position, attack.reach + attack.lunge + 0.8, MeleeQuery.ENEMY):
		var dir := ((enemy.global_position - global_position) * Vector3(1, 0, 1)).normalized()
		var angle := aim.angle_to(dir)
		if angle < best_angle:
			best_angle = angle
			best = dir
	return best


func _start_guard() -> void:
	_parry_armed = _clock - _last_guard > PARRY_REARM
	_enter(State.GUARD)
	_attack_buffer = 0.0
	face_direction(_aim_direction())
	visual.loop(&"Blocking", 1.0, 0.06)
	Sfx.play(&"guard_up", -14.0)


# --- 상태 처리 ---

func _process_move(dt: float) -> void:
	if _try_actions():
		return
	var walking := input.walk_held or (input.move.length() > 0.1 and input.move.length() < 0.55)
	var target := input.move.limit_length(1.0) * _move_speed * (0.4 if walking else 1.0)
	_move_velocity = _move_velocity.lerp(target, 1.0 - exp(-ACCELERATION * dt))
	move_with(_move_velocity, dt)
	if input.move.length() > 0.1:
		face_direction(input.move, 14.0 * dt)
		if walking:
			visual.loop(class_data.walk_anim, 1.15)
		else:
			visual.loop(class_data.run_anim, 1.05 * _move_velocity.length() / 6.0 + 0.1)
		_footsteps(dt)
	else:
		visual.loop(class_data.idle_anim)


func _footsteps(dt: float) -> void:
	_step_distance += _move_velocity.length() * dt
	if _step_distance > 2.3:
		_step_distance = 0.0
		Sfx.play(&"step", -17.0, 0.15)


func _process_attack(dt: float) -> void:
	# 공격 속도는 이 동작의 시간만 빠르게 한다.
	_time += dt * (_haste - 1.0)
	var lunge := Vector3.ZERO
	var lunge_start := _attack.windup * 0.35
	if _time >= lunge_start and _time < _attack.windup:
		lunge = forward() * _attack.lunge / (_attack.windup - lunge_start)
	elif _skill and _skill.kind == SkillData.Kind.CHARGE and _time >= _attack.windup and _time < _attack.windup + _attack.active:
		lunge = forward() * _skill.magnitude / _attack.active * _haste
		_iframes = maxf(_iframes, 0.1)
	move_with(lunge, dt)
	if _time < _attack.windup:
		# 선딜레이 중 회피로 취소할 수 있어야 답답하지 않다.
		if _dodge_buffer > 0.0:
			_try_dodge()
		return
	if not _swung:
		_swung = true
		_release()
	if _time < _attack.windup + _attack.active:
		if _skill == null or _skill.kind in [SkillData.Kind.STRIKE, SkillData.Kind.CHARGE]:
			_strike()
		return
	var since_hit := _time - _attack.windup
	if since_hit >= _attack.active + _attack.cancel_after:
		_combo_timer = COMBO_RESET
		if _try_actions():
			return
		if input.move.length() > 0.1:
			_end_attack()
			return
	if _time >= _attack.total_time():
		_end_attack()


func _end_attack() -> void:
	_move_velocity = Vector3.ZERO
	_enter(State.MOVE)


## 타격 시점에 한 번 실행된다.
func _release() -> void:
	Sfx.play(_attack.swing_sound, -5.0)
	Sfx.play(_attack.release_sound, -4.0)
	if _skill and _skill.kind == SkillData.Kind.SLAM:
		_slam()
		return
	if _skill and _skill.kind == SkillData.Kind.WARCRY:
		warcry_left = _skill.magnitude
		heal(max_health * WARCRY_HEAL)
		visual.flash(Color(1.0, 0.7, 0.3), 0.9)
		Vfx.explosion(global_position, 2.0, Color(1.0, 0.65, 0.25))
		return
	Vfx.slash(visual, _attack, _attack.reach + 0.2)
	swung.emit(_attack, _skill == null and _attack == class_data.combo.back())


func _slam() -> void:
	var center := global_position + forward() * 1.4
	Vfx.explosion(center, _attack.aoe_radius, Color(1.0, 0.8, 0.45))
	Events.camera_shake.emit(0.5)
	for target in MeleeQuery.targets_in_circle(get_world_3d(), center, _attack.aoe_radius, MeleeQuery.ENEMY):
		target.receive_hit(DamageInfo.from_attack(_attack, self, target.global_position))


func _strike() -> void:
	# 다단 히트: active를 hits 등분해 대상 목록을 비운다.
	var phase := int((_time - _attack.windup) / _attack.active * _attack.hits)
	if phase > _hits_done:
		_hits_done = phase
		_hit_targets.clear()
	for target in MeleeQuery.targets_in_arc(self, _attack.reach, _attack.arc_deg, MeleeQuery.ENEMY):
		if _hit_targets.has(target):
			continue
		_hit_targets.append(target)
		var info := DamageInfo.from_attack(_attack, self, target.global_position)
		if target.receive_hit(info) == DamageInfo.Result.HIT:
			apply_hitstop(info.hitstop)


func _process_dodge(dt: float) -> void:
	var progress := clampf(_time / class_data.dodge_time, 0.0, 1.0)
	# 초반에 빠르고 끝에서 느려지는 곡선. 적분하면 dodge_distance가 된다.
	var speed := class_data.dodge_distance / class_data.dodge_time * 2.0 * (1.0 - progress)
	move_with(_dodge_dir * maxf(speed, 1.0), dt)
	if progress >= 0.7 and _attack_buffer > 0.0:
		_start_combo()
	elif progress >= 1.0:
		_move_velocity = input.move * _move_speed * 0.6
		_enter(State.MOVE)


func _process_guard(dt: float) -> void:
	_last_guard = _clock
	_stamina_delay = maxf(_stamina_delay, 0.25)
	face_direction(_aim_direction(), 12.0 * dt)
	var velocity_goal := input.move.limit_length(1.0) * _move_speed * GUARD_MOVE_MULT
	_move_velocity = _move_velocity.lerp(velocity_goal, 1.0 - exp(-ACCELERATION * dt))
	move_with(_move_velocity, dt)
	if _time > PARRY_WINDOW + 0.1:
		visual.loop(&"Walking_B" if input.move.length() > 0.1 else &"Blocking", 0.8)
	if _dodge_buffer > 0.0 and _try_dodge():
		return
	if _skill_buffer > 0.0 and _try_skill():
		return
	if (input.attack_pressed or _attack_buffer > 0.0) and class_data.secondary:
		_attack_buffer = 0.0
		if _spend_stamina(class_data.secondary.stamina_cost):
			_start_attack(class_data.secondary)
			return
	if not input.guard_held:
		_enter(State.MOVE)


func _process_hurt(dt: float) -> void:
	move_with(Vector3.ZERO, dt)
	if _time >= _hurt_time:
		_move_velocity = Vector3.ZERO
		_enter(State.MOVE)


# --- 피격 ---

func outgoing_multiplier() -> float:
	var multiplier := boon_effects.damage_multiplier()
	return multiplier * (1.0 + WARCRY_POWER if warcry_left > 0.0 else 1.0)


func _filter_hit(info: DamageInfo) -> int:
	if _iframes > 0.0 or state == State.LOCKED:
		return DamageInfo.Result.EVADED
	if state != State.GUARD or not info.blockable:
		return DamageInfo.Result.HIT
	if info.kind != DamageInfo.Kind.AREA and forward().angle_to(-info.direction) > deg_to_rad(GUARD_ARC * 0.5):
		return DamageInfo.Result.HIT
	if _parry_armed and _time <= PARRY_WINDOW and info.kind != DamageInfo.Kind.AREA:
		if Run.active:
			Run.stats.parries += 1
		_iframes = 0.15
		visual.flash(Color(0.5, 0.8, 1.0), 0.8)
		apply_hitstop(0.09)
		_gain_stamina(20.0)
		parried.emit(info)
		return DamageInfo.Result.PARRIED
	var cost := info.amount * GUARD_COST_RATIO
	if stamina < cost:
		# 방어 붕괴
		stamina = 0.0
		_stamina_delay = 1.0
		stamina_changed.emit(stamina, max_stamina)
		Sfx.play(&"guard_break")
		info.poise_damage = 999.0
		return DamageInfo.Result.HIT
	stamina -= cost
	_stamina_delay = STAMINA_DELAY
	stamina_changed.emit(stamina, max_stamina)
	_knock = info.direction * info.knockback * 0.5
	visual.once(&"Block_Hit", 0.3, 0.02)
	apply_hitstop(0.04)
	return DamageInfo.Result.BLOCKED


func _on_hurt(info: DamageInfo) -> void:
	_iframes = HURT_IFRAMES
	_combo_index = 0
	Sfx.play(&"player_hurt", -4.0)
	if info.poise_damage >= class_data.poise:
		_enter(State.HURT)
		_hurt_time = 0.75 if info.poise_damage >= 900.0 else 0.32
		visual.once(&"Hit_B" if info.poise_damage >= 900.0 else &"Hit_A", _hurt_time)


func _on_death(_info: DamageInfo) -> void:
	_enter(State.DEAD)
	visual.once(&"Death_A")
	collision_layer = 0
	Sfx.play(&"player_death")
	Events.player_died.emit()


# --- 기력 ---

func _spend_stamina(cost: float) -> bool:
	if stamina < cost:
		stamina_denied.emit()
		return false
	stamina -= cost
	_stamina_delay = STAMINA_DELAY
	stamina_changed.emit(stamina, max_stamina)
	return true


func _gain_stamina(amount: float) -> void:
	stamina = minf(max_stamina, stamina + amount)
	stamina_changed.emit(stamina, max_stamina)


func _regen_stamina(dt: float) -> void:
	_stamina_delay = maxf(0.0, _stamina_delay - dt)
	if _stamina_delay <= 0.0 and stamina < max_stamina and state != State.GUARD:
		_gain_stamina(_stamina_regen * dt)


# --- 기록 ---

func _on_any_hit(info: DamageInfo, target: Combatant, _result: int, dealt: float) -> void:
	if not Run.active:
		return
	if target == self:
		Run.stats.damage_taken += dealt
	elif info.source == self:
		Run.stats.best_hit = maxf(Run.stats.best_hit, dealt)


func _on_any_death(who: Combatant, _info: DamageInfo) -> void:
	if who is Enemy and Run.active:
		Run.stats.kills += 1
