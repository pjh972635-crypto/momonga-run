class_name Boss
extends Enemy
## 페이즈를 가진 보스. 공격 자체는 일반 몬스터와 같은 AttackData를 쓰고,
## 여기서는 등장, 페이즈 전환, 시련, 소환, 전용 외형만 담당한다.

const INTRO_TIME := 2.6
const PHASE_TIME := 1.7
## 무방비일 때 더 받는 피해.
const EXPOSED := 1.35
const DEFAULT_BLAST := preload("res://resources/attacks/king_phase_blast.tres")

signal summon_requested(enemies: Array[EnemyData])

var trial: BossTrial
var exposed := 0.0
## 쓰러졌다가 이만큼 다시 일어선다 (Night). 방을 연 쪽이 셈한다.
var breaths := 0
## 협동에서 두 화면의 시련이 같은 모습으로 열리게 하는 씨앗.
var trial_dice := 0

var _transition := 0.0
var _due: StringName = &""


func _ready() -> void:
	super()
	_glow()
	visual.once(&"Taunt_Longer", INTRO_TIME, 0.0)
	Events.boss_engaged.emit(self)


func _physics_process(delta: float) -> void:
	if state == State.SPAWN:
		_time += local_delta(delta)
		if _time >= INTRO_TIME:
			_enter(State.ENGAGE)
		return
	exposed = maxf(0.0, exposed - delta)
	if _transition > 0.0:
		_transition -= delta
		move_with(Vector3.ZERO, delta)
		if _transition <= 0.0 and _due and not is_dead:
			if trial_dice:
				seed(trial_dice)
			trial = BossTrial.open(_due, self)
			_due = &""
		return
	if is_channeling():
		_tick_status(delta)
		if not is_dead:
			if not visual.is_acting():
				visual.loop(trial.pose)
			move_with(Vector3.ZERO, delta)
		return
	super(delta)


## 시련에 매달려 다른 공격을 하지 않는 중인가.
func is_channeling() -> bool:
	return trial != null and trial.holds and not is_dead


func _glow() -> void:
	var aura := OmniLight3D.new()
	aura.light_color = data.boss_color
	aura.light_energy = 2.2
	aura.omni_range = 7.0
	aura.position.y = 2.5
	visual.add_child(aura)


# --- 페이즈와 시련 ---

func _on_hurt(info: DamageInfo) -> void:
	if not is_channeling():
		super(info)
	_check_phase()


## 시련이 끝나기 전에는 다음 페이즈로 넘어가지 않는다.
func _check_phase() -> void:
	if trial or _due or echo:
		return
	if phase < data.phase_thresholds.size() and health / max_health <= data.phase_thresholds[phase]:
		phase += 1
		if Coop.leads():
			trial_dice = randi_range(1, 0x7fffffff)
			Coop.relay("phase", [net_id, phase, trial_dice])
		_begin_phase()


func _begin_phase() -> void:
	_cancel_attack()
	exposed = 0.0
	_transition = PHASE_TIME
	_poise = data.poise
	_cooldowns.clear()
	_enter(State.ENGAGE)
	_pause = 0.4
	visual.once(&"Taunt", PHASE_TIME)
	visual.flash(data.boss_color, 1.0)
	Sfx.play(&"roar")
	Events.camera_shake.emit(0.7)
	Events.boss_phase.emit(self, phase)
	var blast := data.phase_blast if data.phase_blast else DEFAULT_BLAST
	GroundBlast.place(get_parent(), self, blast, global_position, blast.windup, MeleeQuery.PLAYER, data.boss_color)
	if data.trials.size() >= phase:
		_due = data.trials[phase - 1]
	else:
		summon_requested.emit(data.phase_summon)


## 시련이 끝나면 부하를 부르고 싸움을 잇는다.
func end_trial(done: BossTrial) -> void:
	if trial != done:
		return
	trial = null
	if is_dead:
		return
	if echo:
		Coop.relay("untie", [net_id])
		return
	_pause = maxf(_pause, 0.8)
	summon_requested.emit(data.phase_summon)


## 무방비: 비틀거리며 더 아프게 맞는다.
## won은 시련을 풀어 얻은 틈인가. 협동에서는 한 사람이 풀면 둘 다 푼 것이다.
func expose(seconds: float, won := false) -> void:
	if is_dead:
		return
	if net_id >= 0:
		Coop.relay("expose", [net_id, seconds, won])
	exposed = seconds
	Coop.hush += 1
	_stagger(seconds)
	Coop.hush -= 1
	FoeMark.put(self, "a_trial_stars", func() -> float: return data.model_scale * 0.8 if exposed > 0.0 else 0.0)


func taken_multiplier() -> float:
	return super() * (EXPOSED if exposed > 0.0 else 1.0) * (trial.taken() if trial else 1.0)


func on_countered() -> void:
	expose(2.6)


func receive_hit(info: DamageInfo) -> int:
	var before := health
	var result := super(info)
	if trial and result == DamageInfo.Result.HIT and not is_dead:
		trial.on_boss_hit(info, before - health)
	return result


func accept_hit(info: DamageInfo, dealt: float) -> void:
	super(info, dealt)
	if trial and not is_dead:
		trial.on_boss_hit(info, dealt)


func _cheat_death() -> bool:
	if breaths <= 0:
		return super()
	breaths -= 1
	health = max_health * Night.RISE
	if Coop.leads():
		Coop.relay("rose", [net_id])
	rise_again()
	return true


## 쓰러지는 대신 다시 일어선다. 일어서는 동안은 다치지 않는다.
func rise_again() -> void:
	if trial and trial.holds:
		trial._close()
	_due = &""
	statuses.cleanse()
	_cancel_attack()
	exposed = 0.0
	_transition = PHASE_TIME
	_poise = data.poise
	_enter(State.ENGAGE)
	visual.once(&"Taunt", PHASE_TIME)
	visual.flash(data.boss_color, 1.4)
	Vfx.explosion(global_position, 4.0, data.boss_color)
	Vfx.beam(global_position, data.boss_color, 2.4)
	Sfx.play(&"roar")
	Events.camera_shake.emit(1.0)
	Events.boss_rose.emit(self)
	health_changed.emit(health, max_health)


## 시련에 매달린 보스는 두 화면에서 저마다 움직인다.
func _is_anchored() -> bool:
	return is_channeling()


func strike_as_told(id: StringName, target: Combatant, at: Vector3, facing_angle: float, dice: int) -> void:
	_transition = 0.0
	_due = &""
	if trial and trial.holds:
		trial._close()
	super(id, target, at, facing_angle, dice)


func _filter_hit(info: DamageInfo) -> int:
	return DamageInfo.Result.EVADED if _transition > 0.0 else super(info)


## 화상처럼 receive_hit을 거치지 않는 피해로도 페이즈가 넘어가야 한다.
func _tick_status(delta: float) -> void:
	super(delta)
	if not is_dead:
		_check_phase()


# --- 분신 ---

func make_likeness() -> CharacterVisual:
	return data.body_script.new() if data.body_script else CharacterVisual.new()


## 트리에 들어간 뒤 나와 똑같이 입힌다.
func dress_likeness(look: CharacterVisual) -> void:
	look.setup(data.model, data.hidden_nodes, data.right_hand, data.left_hand, data.rim_color, data.model_scale)
	EnemyLook.apply(look, data, {})
	look.loop(&"Spellcasting")
