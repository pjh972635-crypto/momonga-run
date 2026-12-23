class_name Boss
extends Enemy
## 페이즈를 가진 보스. 공격 자체는 일반 몬스터와 같은 AttackData를 쓰고,
## 여기서는 등장, 페이즈 전환, 소환, 전용 외형만 담당한다.

const INTRO_TIME := 2.6
const PHASE_TIME := 1.7
const DEFAULT_BLAST := preload("res://resources/attacks/king_phase_blast.tres")

signal summon_requested(enemies: Array[EnemyData])

var _transition := 0.0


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
	if _transition > 0.0:
		_transition -= delta
		move_with(Vector3.ZERO, delta)
		return
	super(delta)


func _glow() -> void:
	var aura := OmniLight3D.new()
	aura.light_color = data.boss_color
	aura.light_energy = 2.2
	aura.omni_range = 7.0
	aura.position.y = 2.5
	visual.add_child(aura)


func _on_hurt(info: DamageInfo) -> void:
	super(info)
	_check_phase()


func _check_phase() -> void:
	while phase < data.phase_thresholds.size() and health / max_health <= data.phase_thresholds[phase]:
		phase += 1
		_begin_phase()


func _begin_phase() -> void:
	_cancel_attack()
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
	summon_requested.emit(data.phase_summon)


func _filter_hit(info: DamageInfo) -> int:
	return DamageInfo.Result.EVADED if _transition > 0.0 else super(info)


## 화상처럼 receive_hit을 거치지 않는 피해로도 페이즈가 넘어가야 한다.
func _tick_status(delta: float) -> void:
	super(delta)
	if not is_dead:
		_check_phase()
