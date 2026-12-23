class_name Boss
extends Enemy
## 페이즈를 가진 보스. 공격 자체는 일반 몬스터와 같은 AttackData를 쓰고,
## 여기서는 등장, 페이즈 전환, 소환, 전용 외형만 담당한다.

const INTRO_TIME := 2.6
const PHASE_TIME := 1.7
const PHASE_BLAST := preload("res://resources/attacks/king_phase_blast.tres")

signal summon_requested(enemies: Array[EnemyData])

var _transition := 0.0


func _ready() -> void:
	super()
	_wear_crown()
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


func _wear_crown() -> void:
	var crown := Node3D.new()
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.95, 0.68, 0.22)
	gold.metallic = 0.85
	gold.roughness = 0.32
	gold.emission_enabled = true
	gold.emission = Color(0.6, 0.32, 0.06)
	gold.emission_energy_multiplier = 0.6
	var band := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.36
	ring.outer_radius = 0.47
	ring.material = gold
	band.mesh = ring
	band.scale.y = 2.2
	crown.add_child(band)
	for i in 7:
		var spike := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.09
		cone.height = 0.42 if i % 2 == 0 else 0.28
		cone.radial_segments = 6
		cone.material = gold
		spike.mesh = cone
		var angle := TAU * i / 7.0
		spike.position = Vector3(sin(angle) * 0.415, 0.08 + cone.height * 0.5, cos(angle) * 0.415)
		crown.add_child(spike)
	crown.position.y = 0.82
	visual.attach_node("head", crown)
	var aura := OmniLight3D.new()
	aura.light_color = Color(0.6, 0.25, 1.0)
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
	visual.flash(Color(0.7, 0.3, 1.0), 1.0)
	Sfx.play(&"roar")
	Events.camera_shake.emit(0.7)
	Events.boss_phase.emit(self, phase)
	GroundBlast.place(get_parent(), self, PHASE_BLAST, global_position, PHASE_BLAST.windup)
	summon_requested.emit(data.phase_summon)


func _filter_hit(info: DamageInfo) -> int:
	return DamageInfo.Result.EVADED if _transition > 0.0 else super(info)


## 화상처럼 receive_hit을 거치지 않는 피해로도 페이즈가 넘어가야 한다.
func _tick_status(delta: float) -> void:
	super(delta)
	if not is_dead:
		_check_phase()
