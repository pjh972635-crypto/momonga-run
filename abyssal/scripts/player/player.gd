class_name Player
extends Combatant
## 플레이어 캐릭터: 이동, 콤보 공격, 회피, 방어. 직업 고유 규칙은 kit(ClassKit)에 맡긴다.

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
const SHIELD_MAX := 0.5
## 보호막은 이 시간이 지나면 서서히 사라진다.
const SHIELD_HOLD := 6.0
const SECONDARY_COOLDOWN := 0.35
const RANGED_ASSIST_DEG := 13.0
## 도약 강타의 최고 높이.
const PLUNGE_WAIT := 3.0
const LEAP_HEIGHT := 1.3
const INTERRUPT_COOLDOWN := 1.0
const LEECH_CAP := 0.035
const MELT := 1.5
## 냉기가 가득 찼을 때 걸음이 느려지는 비율과 얼어붙는 시간.
const CHILL_WALK := 0.4
const FREEZE_TIME := 1.1
## 얼었을 때 회피를 누를 때마다 이만큼 빨리 풀린다.
const FREEZE_STRUGGLE := 0.22
const ICE_GRIP := 0.09
const OVERCHARGE := 1.3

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
var kit: ClassKit
var shield := 0.0
## 스킬 id -> 강화 단계
var skill_ranks: Dictionary[StringName, int] = {}
## 함께하다 떠난 몸인가 (Comrade.depart)
var gone := false
## id -> {name, left, mods, regen}
var buffs: Dictionary[StringName, Dictionary] = {}
## 장비로 보이게 된 모델 부위.
var look: PlayerLook
var _worn_state := 0
## 활성화된 빌드.
var active_builds: Array[StringName] = []
var relics: RelicEffects
var sets: SetEffects
var augments: AugmentEffects
var legends: LegendEffects
var luck: LuckEffects
var pair: PairEffects
## 뛰어내려 찍는 충격의 남은 대기시간.
var _plunge_wait := 0.0
## 깨어난 융합 시너지.
var fusions: Array[StringName] = []
## 빙판 위에 있으면 1. 매 이동마다 0으로 돌아간다.
var slide := 0.0

var _mods := {}
var _shield_age := 0.0
var _secondary_wait := 0.0
var _evaded := false
var _lunge := 0.0
var _regen_tick := 0.0

var _stamina_regen := 30.0
var _haste := 1.0
## 둘이 내려갈 때 장비가 다른 동료와 힘을 맞추는 배율.
var match_power := 1.0
var _move_speed := 6.0
## 싸울 일 없는 넓은 세계에서는 더 빨리 걷는다.
var stride := 1.0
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
var _last_velocity := Vector3.ZERO
## 무기 등급의 색. 영웅 등급부터 휘두른 자국에 겹친다.
var _edge := Color.TRANSPARENT
var _step_distance := 0.0
var _refreshing_buffs := false


func _ready() -> void:
	super()
	careful = false
	add_to_group(&"player")
	statuses.freeze_time = FREEZE_TIME
	statuses.freeze_immunity = 6.0
	input = get_node_or_null("Input")
	cooldowns.resize(class_data.skills.size())
	cooldowns.fill(0.0)
	visual = $Visual
	visual.setup(class_data.model, class_data.hidden_nodes, class_data.right_hand, class_data.left_hand, class_data.rim_color, class_data.height, class_data.body)
	visual.decorate(class_data)
	Vfx.contact(self, body_radius)
	look = PlayerLook.new(visual, class_data)
	kit = class_data.kit.new()
	add_child(kit)
	kit.setup(self)
	visual.loop(class_data.idle_anim)
	face_direction(Vector3(-1, 0, -1))
	boon_effects = BoonEffects.new()
	add_child(boon_effects)
	relics = RelicEffects.new()
	add_child(relics)
	sets = SetEffects.new()
	add_child(sets)
	augments = AugmentEffects.new()
	add_child(augments)
	legends = LegendEffects.new()
	add_child(legends)
	luck = LuckEffects.new()
	add_child(luck)
	pair = PairEffects.new()
	add_child(pair)
	add_child(SynergyAura.new())
	refresh_stats()
	health = max_health
	stamina = max_stamina
	Profile.changed.connect(refresh_stats)
	Run.boons_changed.connect(refresh_stats)
	Run.leveled_up.connect(func(_level: int) -> void: refresh_stats())
	Events.hit_landed.connect(_on_any_hit)
	Events.status_damage.connect(_on_any_status)
	Events.combatant_died.connect(_on_any_death)


## 직업 기본값 + 장비 + 숙련도 + 던전 레벨 + 능력을 합산한다.
func refresh_stats() -> void:
	var mods := Profile.permanent_mods()
	effects.clear()
	skill_ranks.clear()
	active_builds.clear()
	var gear := Profile.wielded()
	sets.equip(SetData.complete(gear))
	fusions.clear()
	for slot: String in gear:
		var effect: String = gear[slot].effect
		if effect:
			var id := Database.boon(effect).effect
			effects[id] = effects.get(id, 0) + 1
	if Run.active:
		Stats.merge(mods, class_data.per_level, Run.level - 1)
		for id in Run.boons:
			var boon := Database.boon(id)
			Stats.merge(mods, Run.fortune.worth(boon), Run.boons[id])
			if boon.effect:
				effects[boon.effect] = effects.get(boon.effect, 0) + Run.boons[id]
			if boon.skill:
				skill_ranks[boon.skill] = Run.boons[id]
		for pact in Run.pacts:
			Stats.merge(mods, pact.mods)
		for build in class_data.lines():
			var rank := build.rank(Run.boons)
			if rank:
				active_builds.append(build.id)
				Stats.merge(mods, build.bonus, rank)
		for fusion in FusionData.of(class_data.id):
			if fusion.is_awake(Run.boons):
				fusions.append(fusion.id)
	var walked := StoryData.resolve(class_data.id)
	if walked > 0.0 and not (Run.active and Run.daily):
		Stats.merge(mods, {&"attack_pct": walked, &"max_health": roundf(class_data.max_health * walked)})
	for buff: Dictionary in buffs.values():
		Stats.merge(mods, buff.mods)
	_mods = mods
	var old_max := max_health
	max_health = class_data.max_health + mods.get(&"max_health", 0.0)
	# 최대 체력이 늘면 늘어난 만큼 회복한다.
	health = clampf(health + maxf(0.0, max_health - old_max), 1.0, max_health)
	max_stamina = class_data.max_stamina + mods.get(&"stamina", 0.0)
	stamina = minf(stamina, max_stamina)
	attack_power = (class_data.attack_power + mods.get(&"attack", 0.0)) * (1.0 + mods.get(&"attack_pct", 0.0))
	attack_power *= match_power
	defense = class_data.defense + mods.get(&"defense", 0.0)
	crit_chance = class_data.crit_chance + mods.get(&"crit", 0.0)
	crit_mult = class_data.crit_mult + mods.get(&"crit_dmg", 0.0)
	_haste = 1.0 + mods.get(&"haste", 0.0)
	_move_speed = class_data.move_speed * (1.0 + mods.get(&"move", 0.0))
	_stamina_regen = class_data.stamina_regen * (1.0 + mods.get(&"stamina_regen", 0.0))
	_cooldown_mult = 1.0 - minf(mods.get(&"cdr", 0.0), 0.6)
	if not _refreshing_buffs:
		_refresh_equipment()
	health_changed.emit(health, max_health)
	stats_refreshed.emit()


## 장착한 장비를 실제 모델에 반영한다.
func _refresh_equipment() -> void:
	var outfit := [worn(), worn_looks()]
	# 능력치만 바뀐 경우에는 다시 입히지 않는다.
	if _worn_state == hash(outfit):
		return
	_worn_state = hash(outfit)
	look.refresh(outfit[0], outfit[1])
	var weapon: Dictionary = outfit[0].get("weapon", {})
	_edge = Color(ItemFactory.color(weapon), 0.5) if weapon and weapon.rarity >= 3 else Color.TRANSPARENT


## 입고 있는 장비와 고른 외형. 협동의 동료는 적혀 온 것을 돌려준다.
func worn() -> Dictionary:
	return Profile.equipped


func worn_looks() -> Dictionary:
	return Profile.looks_of(class_data.id)


func has_myth() -> bool:
	return Run.active and Run.boons.keys().any(func(id: StringName) -> bool: return Database.boon(id).tier == BoonData.Tier.MYTHIC)


func stat(key: StringName) -> float:
	return _mods.get(key, 0.0)


func haste() -> float:
	return _haste + kit.haste_bonus() + augments.haste_bonus()


func add_buff(id: StringName, title: String, seconds: float, mods: Dictionary, regen := 0.0) -> void:
	buffs[id] = {"name": title, "left": seconds, "mods": mods, "regen": regen}
	_refresh_buffs()


func _refresh_buffs() -> void:
	_refreshing_buffs = true
	refresh_stats()
	_refreshing_buffs = false


func _tick_buffs(dt: float) -> void:
	var expired := false
	_regen_tick += dt
	var pulse := _regen_tick >= 1.0
	if pulse:
		_regen_tick -= 1.0
	for id: StringName in buffs.keys():
		buffs[id].left -= dt
		if pulse and buffs[id].regen > 0.0:
			heal(max_health * buffs[id].regen)
		if buffs[id].left <= 0.0:
			buffs.erase(id)
			expired = true
	if expired:
		_refresh_buffs()


func add_shield(amount: float) -> void:
	shield = minf(shield + amount, max_health * SHIELD_MAX)
	_shield_age = 0.0


func _tick_shield(dt: float) -> void:
	_shield_age += dt
	if shield > 0.0 and _shield_age > SHIELD_HOLD:
		shield = maxf(0.0, shield - max_health * 0.08 * dt)


## 스킬 대가로 체력을 낸다. 죽지는 않는다.
func pay_health(amount: float) -> void:
	var had := health
	health = maxf(1.0, health - amount)
	health_changed.emit(health, max_health)
	kit.on_pay(had - health)


## 죽음을 버티고 잠시 무적이 된다.
func endure(seconds: float) -> void:
	health = 1.0
	_iframes = maxf(_iframes, seconds)
	visual.flash(Color(1.0, 0.2, 0.1), 1.0)
	Vfx.explosion(global_position, 3.0, Color(1.0, 0.25, 0.1))
	Sfx.play(&"roar", -4.0)
	Events.toast.emit("불굴", null, Color(1.0, 0.4, 0.3))


## 무엇으로도 낫지 않는 동안 (열다섯째 밤의 끝).
var parched := false


func heal(amount: float) -> void:
	if is_dead or parched or amount <= 0.0:
		return
	var before := health
	super(amount)
	var healed := health - before
	if healed >= 1.0:
		Events.player_healed.emit(healed)
	kit.on_heal(amount)
	pair.on_heal(amount)
	if amount - healed > 0.01:
		kit.on_overheal(amount - healed)
		legends.on_overheal(amount - healed)


## 능력 창에 보여 줄 [이름, 값, 장비에서 오는 능력치 열쇠].
func stat_table() -> Array:
	return [
		["최대 체력", str(roundi(max_health)), &"max_health"], ["공격력", str(roundi(attack_power)), &"attack"], ["방어력", str(roundi(defense)), &"defense"],
		["치명타 확률", "%d%%" % roundi(crit_chance * 100), &"crit"], ["치명타 피해", "%d%%" % roundi(crit_mult * 100), &"crit_dmg"],
		["공격 속도", "%d%%" % roundi(haste() * 100), &"haste"], ["이동 속도", "%d%%" % roundi(_move_speed / class_data.move_speed * 100), &"move"],
		["최대 기력", str(roundi(max_stamina)), &"stamina"], ["기력 회복", "%d%%" % roundi(_stamina_regen / class_data.stamina_regen * 100), &"stamina_regen"],
		["재사용 감소", "%d%%" % roundi((1.0 - _cooldown_mult) * 100), &"cdr"], ["흡혈", "%.1f%%" % (stat(&"lifesteal") * 100), &"lifesteal"],
		["받는 피해 감소", "%d%%" % roundi(stat(&"resist") * 100), &"resist"], ["스킬 피해", "%d%%" % roundi((1.0 + stat(&"skill")) * 100), &"skill"],
	]


func _physics_process(delta: float) -> void:
	_clock += delta
	if state != State.LOCKED and not is_dead:
		if Run.active and not echo:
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
	_secondary_wait = maxf(0.0, _secondary_wait - dt)
	_plunge_wait = maxf(0.0, _plunge_wait - dt)
	_tick_buffs(dt)
	_tick_shield(dt)
	kit.tick(dt)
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
	_sway(dt)


## 속도가 바뀌는 쪽으로 몸을 기울인다. 출발하면 숙이고, 멈추면 젖히고, 꺾으면 안쪽으로 기운다.
func _sway(dt: float) -> void:
	var flat := velocity * Vector3(1, 0, 1)
	var push := (flat - _last_velocity) / dt
	_last_velocity = flat
	var lean := Vector2.ZERO
	if state in [State.MOVE, State.GUARD]:
		var ahead := forward()
		var side := ahead.cross(Vector3.DOWN)
		lean.x = clampf(flat.dot(ahead) * 0.016 + push.dot(ahead) * 0.0035, -0.16, 0.26)
		lean.y = clampf(-push.dot(side) * 0.0045, -0.2, 0.2)
	visual.lean(lean)


## 막고 걸을 때 바라보는 쪽에 맞는 걸음.
func _guard_walk() -> StringName:
	var ahead := input.move.normalized().dot(forward())
	if absf(ahead) > 0.7:
		return &"m/knight_guard_front" if ahead > 0.0 else &"m/knight_guard_back"
	var left := input.move.dot(Vector3.UP.cross(forward())) > 0.0
	return &"m/knight_guard_left" if left else &"m/knight_guard_right"


## 연출/메뉴 동안 조작을 잠근다.
func set_locked(locked: bool) -> void:
	if is_dead:
		return
	_enter(State.LOCKED if locked else State.MOVE)
	visual.loop(class_data.idle_anim)


func is_busy() -> bool:
	return state != State.MOVE


## 널빤지를 박차고 뛰어내린다. 몸의 높이는 야영지가 움직인다.
func play_leap() -> void:
	safe = true
	_enter(State.LOCKED)
	visual.once(&"m/leap_down")


func play_victory() -> void:
	safe = true
	_enter(State.LOCKED)
	visual.once(&"Cheer")


func _enter(next: State) -> void:
	# 회피와 통과 돌진이 끄는 충돌을 되돌린다.
	collision_mask |= MeleeQuery.ENEMY
	visual.position.y = lift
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
	if input.guard_held:
		if class_data.guards and stamina > 1.0:
			_start_guard()
			return true
		if not class_data.guards and _try_secondary():
			return true
	if _attack_buffer > 0.0:
		_start_combo()
		return true
	return false


func _try_dodge() -> bool:
	_dodge_buffer = 0.0
	if not _spend_stamina(class_data.dodge_cost * kit.dodge_cost_multiplier()):
		return false
	_dodge_dir = input.move.normalized() if input.move.length() > 0.1 else forward()
	_roll(_dodge_dir)
	_iframes = maxf(_iframes, class_data.dodge_iframes)
	_combo_index = 0
	_evaded = false
	Coop.show_dodge(_dodge_dir)
	dodged.emit(global_position)
	kit.on_dodge(global_position)
	return true


func _roll(way: Vector3) -> void:
	_dodge_dir = way
	face_direction(way)
	_enter(State.DODGE)
	collision_mask &= ~MeleeQuery.ENEMY
	visual.once(class_data.dodge_anim, class_data.dodge_time, 0.03)
	visual.pulse(0.09)
	Vfx.dust(global_position)
	Vfx.dash_trail(self, class_data.fx_color, class_data.dodge_time)
	Sfx.play(&"dodge", -6.0)


## 방어가 없는 직업의 우클릭. 자원이 모자라면 조용히 넘어간다(누르고 있을 수 있으므로).
func _try_secondary() -> bool:
	if _secondary_wait > 0.0 or not class_data.secondary:
		return false
	if not kit.can_secondary():
		if input.guard_pressed:
			stamina_denied.emit()
		return false
	_combo_index = 0
	_start_attack(kit.begin_secondary())
	_secondary_wait = SECONDARY_COOLDOWN
	return true


func skill_unlocked(index: int) -> bool:
	if not skills_enabled or index >= class_data.skills.size():
		return false
	var skill := class_data.skills[index]
	# 세계에서는 숙련도가 레벨을 대신한다.
	return (Run.level if Run.active else maxi(Profile.mastery_level(), 1)) >= skill.unlock_level or kit.unlocks(skill)


func can_afford(index: int) -> bool:
	var skill := class_data.skills[index]
	return stamina >= skill.stamina_cost and (skill.resource_cost <= 0.0 or kit.can_pay(skill.resource_cost))


func skill_cooldown(index: int) -> float:
	var skill := class_data.skills[index]
	return skill.scaled_cooldown(skill_ranks.get(skill.id, 0)) * _cooldown_mult


func reduce_cooldowns(seconds: float) -> void:
	for i in cooldowns.size():
		cooldowns[i] = maxf(0.0, cooldowns[i] - seconds)


func _try_skill() -> bool:
	_skill_buffer = 0.0
	if not skill_unlocked(_skill_index) or cooldowns[_skill_index] > 0.0:
		return false
	var skill := class_data.skills[_skill_index]
	if skill.resource_cost > 0.0 and not kit.can_pay(skill.resource_cost):
		stamina_denied.emit()
		return false
	if not _spend_stamina(skill.stamina_cost):
		return false
	if skill.resource_cost > 0.0:
		kit.spend(skill.resource_cost)
	cooldowns[_skill_index] = skill_cooldown(_skill_index)
	_combo_index = 0
	var attack: AttackData = skill.scaled_attack(skill_ranks.get(skill.id, 0)).duplicate()
	attack.damage_mult *= 1.0 + stat(&"skill")
	kit.tune_skill(skill, attack)
	_start_attack(attack, skill)
	kit.on_skill(skill)
	relics.on_skill()
	sets.on_skill()
	augments.on_skill(_skill_index)
	legends.on_skill()
	return true


func _start_combo() -> void:
	if _combo_timer <= 0.0 or _combo_index >= class_data.combo.size():
		_combo_index = 0
	_start_attack(class_data.combo[_combo_index])
	_combo_index += 1


func _start_attack(attack: AttackData, skill: SkillData = null) -> void:
	_attack_buffer = 0.0
	_attack = attack
	_skill = skill
	_lunge = attack.lunge
	_hits_done = 0
	_swung = false
	_hit_targets.clear()
	face_direction(_assisted_aim(attack))
	_enter(State.ATTACK)
	if skill and skill.kind == SkillData.Kind.SLAM and attack.lunge > 2.0:
		# 도약은 조준한 곳까지만 뛴다.
		_lunge = clampf((input.aim_point - global_position).length() - 1.2, 0.5, attack.lunge)
	if skill and skill.pass_through:
		collision_mask &= ~MeleeQuery.ENEMY
	visual.attack(attack, haste())
	visual.pulse(-0.09 if skill else -0.045)
	if skill:
		Vfx.sigil(global_position, class_data, attack.windup + 0.35)
	if not echo:
		Coop.show_attack(self, attack, skill)


## 조준 방향 근처에 적이 있으면 살짝 보정한다.
func _assisted_aim(attack: AttackData) -> Vector3:
	var aim := _aim_direction()
	var best := aim
	var ranged := attack.kind == AttackData.Kind.PROJECTILE
	var best_angle := deg_to_rad(RANGED_ASSIST_DEG if ranged else AIM_ASSIST_DEG)
	var assist := attack.max_range if ranged else attack.reach + attack.lunge + 0.8
	for enemy in MeleeQuery.targets_in_circle(get_world_3d(), global_position, assist, MeleeQuery.ENEMY):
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
	visual.loop(&"m/knight_guard", 1.0, 0.06)
	Sfx.play(&"guard_up", -14.0)


# --- 상태 처리 ---

func _process_move(dt: float) -> void:
	if _try_actions():
		return
	var walking := input.walk_held or (input.move.length() > 0.1 and input.move.length() < 0.55)
	var target := input.move.limit_length(1.0) * speed() * (0.4 if walking else 1.0) * (1.0 - CHILL_WALK * statuses.chill)
	_move_velocity = _move_velocity.lerp(target, 1.0 - exp(-ACCELERATION * lerpf(1.0, ICE_GRIP, slide) * dt))
	slide = 0.0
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


## 막히지 않고 걸을 때의 빠르기.
func speed() -> float:
	return _move_speed * stride


func _footsteps(dt: float) -> void:
	_step_distance += _move_velocity.length() * dt
	if _step_distance > 2.3:
		_step_distance = 0.0
		Sfx.play(&"step", -17.0, 0.15)


func _process_attack(dt: float) -> void:
	# 공격 속도는 이 동작의 시간만 빠르게 한다.
	var speed := haste()
	_time += dt * (speed - 1.0)
	var lunge := input.move.limit_length(1.0) * _move_speed * _attack.move_factor
	var lunge_start := _attack.windup * 0.35
	if _time >= lunge_start and _time < _attack.windup:
		lunge += forward() * _lunge / (_attack.windup - lunge_start) * speed
		if _skill and _skill.kind == SkillData.Kind.SLAM and _lunge > 2.0:
			var air := (_time - lunge_start) / (_attack.windup - lunge_start)
			visual.position.y = lift + LEAP_HEIGHT * 4.0 * air * (1.0 - air)
	elif _skill and _skill.kind == SkillData.Kind.CHARGE and _time >= _attack.windup and _time < _attack.windup + _attack.active:
		lunge = forward() * _skill.magnitude / _attack.active * speed
		_iframes = maxf(_iframes, 0.1)
	move_with(lunge, dt)
	if _time < _attack.windup:
		# 선딜레이 중 회피로 취소할 수 있어야 답답하지 않다.
		if _dodge_buffer > 0.0:
			_try_dodge()
		return
	if not _swung:
		_swung = true
		visual.position.y = lift
		_release()
	if _time < _attack.windup + _attack.active:
		if _attack.kind == AttackData.Kind.MELEE and (_skill == null or _skill.kind in [SkillData.Kind.STRIKE, SkillData.Kind.CHARGE]):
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
	visual.pulse(0.12 if _skill else 0.06)
	if _skill:
		Vfx.class_burst(global_position, class_data)
	Sfx.play(_attack.swing_sound, -5.0)
	Sfx.play(_attack.release_sound, -4.0)
	if _skill:
		SkillRunner.release(self, _skill, _attack)
		return
	var finisher: bool = class_data.combo.back() == _attack
	match _attack.kind:
		AttackData.Kind.PROJECTILE:
			SkillRunner.shoot(self, kit.shape_shot(_attack))
		AttackData.Kind.GROUND_AOE:
			SkillRunner.slam(self, _attack)
		_:
			Vfx.slash(visual, _attack, _attack.reach + 0.2)
			if _edge.a > 0.0:
				Vfx.slash(visual, _attack, _attack.reach + 0.55, _edge)
	if class_data.combo.has(_attack):
		kit.on_swing(_attack, finisher)
		swung.emit(_attack, finisher)
	else:
		kit.on_secondary(_attack)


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
		_move_velocity = _dodge_dir * _move_speed if slide > 0.0 else input.move * _move_speed * 0.6
		_enter(State.MOVE)


func _process_guard(dt: float) -> void:
	_last_guard = _clock
	_stamina_delay = maxf(_stamina_delay, 0.25)
	face_direction(_aim_direction(), 12.0 * dt)
	var velocity_goal := input.move.limit_length(1.0) * _move_speed * GUARD_MOVE_MULT
	_move_velocity = _move_velocity.lerp(velocity_goal, 1.0 - exp(-ACCELERATION * dt))
	move_with(_move_velocity, dt)
	if _time > PARRY_WINDOW + 0.1:
		visual.loop(_guard_walk() if input.move.length() > 0.1 else &"m/knight_guard", 1.0, 0.12)
	if _dodge_buffer > 0.0 and _try_dodge():
		return
	if _skill_buffer > 0.0 and _try_skill():
		return
	if (input.attack_pressed or _attack_buffer > 0.0) and class_data.secondary:
		_attack_buffer = 0.0
		if _spend_stamina(class_data.secondary.stamina_cost):
			_start_attack(kit.begin_secondary())
			return
	if not input.guard_held:
		_enter(State.MOVE)


func _process_hurt(dt: float) -> void:
	move_with(Vector3.ZERO, dt)
	if statuses.frozen and input.dodge_pressed:
		statuses.held_left -= FREEZE_STRUGGLE
		_hurt_time -= FREEZE_STRUGGLE
	if _time >= _hurt_time:
		_move_velocity = Vector3.ZERO
		_enter(State.MOVE)


# --- 피격 ---

func outgoing_multiplier() -> float:
	var multiplier := boon_effects.damage_multiplier() * kit.damage_multiplier() * relics.damage_multiplier() * sets.damage_multiplier() * augments.damage_multiplier() * legends.damage_multiplier() * luck.damage_multiplier() * pair.damage_multiplier()
	return multiplier * (1.0 + WARCRY_POWER if warcry_left > 0.0 else 1.0)


func taken_multiplier() -> float:
	return kit.taken_multiplier() * relics.taken_multiplier() * augments.taken_multiplier() * pair.taken_multiplier() * (1.0 - minf(stat(&"resist"), 0.6))


## 도약 기술은 2층으로도 뛰어오른다.
func _soars() -> bool:
	return state == State.ATTACK and _skill != null and _skill.kind == SkillData.Kind.SLAM and _lunge > 2.0 and _time < _attack.windup


## 뛰어내린 자리를 내리찍는다.
func _on_landed_down() -> void:
	super()
	visual.pulse(-0.9)
	Sfx.play(&"hit_heavy", -9.0)
	if _plunge_wait > 0.0:
		return
	_plunge_wait = PLUNGE_WAIT
	boon_effects.blast.call_deferred(global_position, 2.6, 1.0, Color(1.0, 0.85, 0.55), AttackData.Element.NONE, 0.0, 30.0)


func prepare_hit(info: DamageInfo, target: Combatant) -> void:
	# 원소 반응
	if info.element == AttackData.Element.FIRE and target.statuses.chill > 0.2:
		info.amount *= MELT
		info.label = "융해"
		target.statuses.clear_chill()
	elif info.element == AttackData.Element.LIGHTNING and target.statuses.is_burning():
		info.amount *= OVERCHARGE
		info.label = "과전"
	if Ground.above(self, target):
		info.amount *= Ground.HIGH_GROUND
		if not info.is_proc and not info.label:
			info.label = "고지"
	kit.modify_hit(info, target)
	info.amount *= relics.against(target) * sets.against(target) * augments.against(target) * pair.against(target)
	info.knockback *= augments.shoving()


func _absorb(dealt: float, info: DamageInfo) -> float:
	dealt = relics.absorb(legends.absorb(kit.soften(dealt, info), info))
	if shield <= 0.0:
		return dealt
	var blocked := minf(shield, dealt)
	shield -= blocked
	if blocked >= dealt:
		info.poise_damage = 0.0
	if shield <= 0.0:
		kit.on_shield_broken()
	return dealt - blocked


func _cheat_death() -> bool:
	return kit.cheat_death() or relics.cheat_death() or augments.cheat_death()


func _filter_hit(info: DamageInfo) -> int:
	if Modal.sheltering():
		return DamageInfo.Result.EVADED
	if (_iframes > 0.0 and not info.unavoidable) or state == State.LOCKED:
		if state == State.DODGE and not _evaded:
			_evaded = true
			# 방어가 없는 직업은 회피로 흘려낸 횟수를 같은 칸에 기록한다.
			if Run.active and not class_data.guards:
				Run.stats.parries += 1
			kit.on_evade(info)
			augments.on_evade()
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
		kit.on_guarded(info, true)
		return DamageInfo.Result.PARRIED
	var cost := info.amount * GUARD_COST_RATIO * kit.guard_cost_multiplier()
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
	visual.once(&"m/knight_guard_hit", 0.3, 0.02)
	visual.pulse(-0.12)
	apply_hitstop(0.04)
	kit.on_guarded(info, false)
	return DamageInfo.Result.BLOCKED


func _on_hurt(info: DamageInfo) -> void:
	_iframes = maxf(_iframes, HURT_IFRAMES)
	kit.on_hurt(info)
	relics.on_hurt()
	sets.on_hurt()
	augments.on_hurt()
	_combo_index = 0
	Sfx.play(&"player_hurt", -4.0)
	if info.poise_damage >= class_data.poise:
		# 나가기도 전에 끊긴 스킬은 곧 다시 쓸 수 있게 한다.
		if state == State.ATTACK and _skill and not _swung:
			var index := class_data.skills.find(_skill)
			cooldowns[index] = minf(cooldowns[index], INTERRUPT_COOLDOWN)
			if _skill.resource_cost > 0.0:
				kit.value = minf(kit.maximum, kit.value + _skill.resource_cost)
		_enter(State.HURT)
		_hurt_time = 0.75 if info.poise_damage >= 900.0 else 0.32
		visual.pulse(-0.14)
		visual.once(&"m/hurt_b" if info.poise_damage >= 900.0 else &"m/hurt_a", _hurt_time)


## 얼어붙으면 잠깐 아무것도 못 한다.
func on_held() -> void:
	if is_dead or state in [State.DEAD, State.LOCKED]:
		return
	_combo_index = 0
	_enter(State.HURT)
	_hurt_time = statuses.held_left
	visual.loop(class_data.idle_anim, 0.02, 0.05)
	Sfx.play(&"ice_break", -3.0)
	Events.toast.emit("얼어붙었다. 회피를 연타하면 빨리 풀린다", null, Color(0.6, 0.88, 1.0))


## 잠깐 아무것도 맞지 않는다.
func brace(seconds: float) -> void:
	_iframes = maxf(_iframes, seconds)


## 순간이동.
func warp_to(pos: Vector3) -> void:
	global_position = pos * Vector3(1, 0, 1)
	_floor = Ground.height(pos)
	reset_physics_interpolation()


func _on_death(info: DamageInfo) -> void:
	if Run.active and not echo:
		Run.stats.slayer = _slayer(info)
	_enter(State.DEAD)
	visual.once(&"Death_A")
	collision_layer = 0
	Sfx.play(&"player_death")
	if not Coop.fall():
		Events.player_died.emit()


## 누구의 무엇에 쓰러졌는가.
func _slayer(info: DamageInfo) -> String:
	if info.source is Enemy:
		var data: EnemyData = info.source.data
		var who := UiStyle.particle(data.display_name, "이", "가")
		if info.is_proc and info.attack == null:
			return who + " 남긴 상처에"
		match info.kind:
			DamageInfo.Kind.PROJECTILE: return who + " 쏘아 보낸 것에"
			DamageInfo.Kind.AREA: return who + " 뒤흔든 땅에"
		return data.display_name + "의 손에"
	return "불길과 독에" if info.is_proc else "심연의 함정에"


## 쓰러진 뒤 마을에서 다시 일어난다.
func revive() -> void:
	is_dead = false
	collision_layer = MeleeQuery.PLAYER
	health = max_health
	stamina = max_stamina
	statuses.cleanse()
	_enter(State.MOVE)
	visual.loop(class_data.idle_anim, 1.0, 0.0)
	health_changed.emit(health, max_health)
	stamina_changed.emit(stamina, max_stamina)


## 협동에서 쓰러졌다가 다시 선다.
func rise(ratio: float) -> void:
	revive()
	health = max_health * ratio
	health_changed.emit(health, max_health)
	brace(2.0)
	Vfx.explosion(global_position, 2.0, Color(0.6, 1.0, 0.7))
	Sfx.play(&"heal", -2.0)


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

func _on_any_hit(info: DamageInfo, target: Combatant, result: int, dealt: float) -> void:
	if info.source == self and target != self and result == DamageInfo.Result.HIT:
		if stat(&"lifesteal") > 0.0:
			heal(minf(dealt * stat(&"lifesteal") * kit.leech_multiplier(), max_health * LEECH_CAP))
		kit.on_hit(info, target, dealt)
	if not Run.active:
		return
	if target == self:
		Run.stats.damage_taken += dealt
	elif info.source == self:
		if info.by != &"l_axe":
			Run.stats.best_hit = maxf(Run.stats.best_hit, dealt)
		Run.share_damage(_origin_of(info), info.by if info.by != &"skill" else &"", minf(dealt, target.max_health))


## 피해가 어디서 왔는가.
func _origin_of(info: DamageInfo) -> StringName:
	if info.by:
		return &"card" if info.by != &"skill" else &"skill"
	if info.attack == null or info.attack.id == &"relic_tide":
		return &"other"
	# 장판, 덫, 불러낸 것들은 스킬이 남긴 것이다.
	return &"combo" if class_data.combo.any(func(a: AttackData) -> bool: return a.id == info.attack.id) else &"skill"


func _on_any_status(target: Combatant, amount: float) -> void:
	if target == self and Run.active:
		Run.stats.damage_taken += amount
	elif target is Enemy and Run.active and not echo and not Coop.is_on():
		Run.share_damage(&"other" if target.plunging else &"status", &"", amount)


func _on_any_death(who: Combatant, info: DamageInfo) -> void:
	if who is Enemy and info.source == self:
		kit.on_kill(who, info)
	if who is Enemy and Run.active:
		Run.stats.kills += 1


func is_untouchable() -> bool:
	return _iframes > 0.0 or state == State.LOCKED
