class_name Comrade
extends Player
## 함께 온 동료의 몸. 다른 기기에서 셈한 것을 이 화면에 비춘다.
## 같은 동작을 실제 코드로 되풀이하므로 기술의 모습은 그대로지만, 아무도 다치게 하지 못한다(echo).
## 진짜 타격은 소식으로 따로 온다.


## 남이 정한 대로만 움직이는 입력.
class Told extends PlayerInput:
	func poll(_player: Player) -> void:
		pass


## 동료의 상태이상은 동료의 화면이 셈한다.
class Numb extends StatusEffects:
	func apply(_info: DamageInfo) -> void:
		pass

	func burn(_source: Combatant, _dps: float, _seconds: float) -> void:
		pass

	func poison(_source: Combatant, _stacks: int) -> void:
		pass

	func bleed(_source: Combatant, _stacks: int) -> void:
		pass

	func corrode(_stacks: int) -> void:
		pass

	func add_chill(_amount: float) -> void:
		pass

	func hold(_seconds: float) -> void:
		pass


const SNAP := 4.5
const CATCH_UP := 11.0
const LOOK_AHEAD := 0.2

var sheet := {}
var is_choosing := false
var lifting := 0.0
var level := 1

var _at := Vector3.ZERO
var _going := Vector3.ZERO
var _age := 0.0
var _told_facing := 0.0
var _told_state := State.MOVE


static func arrive(beside: Player, first: Dictionary) -> Comrade:
	var comrade: Comrade = load("res://scenes/comrade.tscn").instantiate()
	comrade.sheet = first
	comrade.class_data = Database.player_class(StringName(first.class))
	comrade.position = beside.position + Vector3(1.3, 0, 0.6)
	beside.get_parent().add_child(comrade)
	comrade._at = comrade.global_position
	comrade.reset_physics_interpolation()
	return comrade


func _init() -> void:
	echo = true


func _ready() -> void:
	statuses = Numb.new(self)
	super()
	remove_from_group(&"player")
	add_to_group(&"comrades")
	input.queue_free()
	input = Told.new()
	add_child(input)
	read_sheet(sheet)


func read_sheet(next: Dictionary) -> void:
	sheet = next
	if is_node_ready():
		refresh_stats()


func title() -> String:
	return Coop.friend_name()


func tone() -> Color:
	return class_data.fx_color.lightened(0.15)


func worn() -> Dictionary:
	return sheet.get("worn", {})


func worn_looks() -> Dictionary:
	return sheet.get("looks", {})


func has_myth() -> bool:
	return sheet.get("myth", false)


## 힘과 능력은 적혀 온 대로.
func refresh_stats() -> void:
	effects.assign(sheet.get("effects", {}))
	skill_ranks.assign(sheet.get("ranks", {}))
	active_builds.assign(sheet.get("builds", []))
	fusions.assign(sheet.get("fusions", []))
	level = sheet.get("level", 1)
	attack_power = sheet.get("attack", class_data.attack_power)
	crit_chance = 0.0
	defense = sheet.get("defense", class_data.defense)
	max_health = sheet.get("health", class_data.max_health)
	max_stamina = class_data.max_stamina
	stamina = max_stamina
	_haste = sheet.get("haste", 1.0)
	_move_speed = sheet.get("speed", class_data.move_speed)
	_refresh_equipment()


func haste() -> float:
	return _haste


# --- 따라 움직이기 ---

## 무대가 새로 지어졌다. 소식이 올 때까지 여기 서 있는다.
func settle_at(at: Vector3) -> void:
	global_position = at
	_at = at
	_going = Vector3.ZERO
	velocity = Vector3.ZERO
	reset_physics_interpolation()


func follow(news: PackedFloat32Array) -> void:
	var next := Vector3(news[0], 0, news[1])
	_going = ((next - _at) / maxf(_age, 0.02)).limit_length(14.0)
	_at = next
	_age = 0.0
	_told_facing = news[2]
	_told_state = int(news[3]) as State
	input.move = Vector3(news[4], 0, news[5])
	input.aim_point = Vector3(news[6], 0, news[7])
	max_health = maxf(1.0, news[9])
	health = clampf(news[8], 0.0, max_health)
	shield = news[10]
	var flags := int(news[11])
	input.guard_held = flags & 1 != 0 and class_data.guards
	input.walk_held = flags & 2 != 0
	is_choosing = flags & 4 != 0
	lifting = news[12]
	if flags & 8 and not is_dead:
		collapse()
	elif not flags & 8 and is_dead:
		stand()


func _physics_process(delta: float) -> void:
	_age += delta
	stamina = max_stamina
	if is_dead:
		_drift_home(delta)
		_follow_ground(delta)
		return
	_match_state()
	super(delta)
	kit.value = 0.0
	if not is_dead:
		_drift_home(delta)


## 맞아 비틀거리거나 잠긴 것처럼 스스로 시작하지 않는 상태를 맞춘다.
func _match_state() -> void:
	match _told_state:
		State.HURT when state != State.HURT:
			_enter(State.HURT)
			_hurt_time = 0.4
			visual.flash(Color(1.0, 0.4, 0.35))
			visual.once(&"m/hurt_a", 0.32)
		State.LOCKED when state != State.LOCKED:
			_enter(State.LOCKED)
			visual.loop(class_data.idle_anim)
		State.MOVE when state in [State.LOCKED, State.GUARD]:
			_enter(State.MOVE)


## 제 화면의 자리로 부드럽게 당긴다. 멀면 순간이동한 것이다.
func _drift_home(delta: float) -> void:
	var goal := _at + _going * minf(_age, LOOK_AHEAD)
	var gap := (goal - global_position) * Vector3(1, 0, 1)
	if gap.length() > SNAP:
		Vfx.dust(global_position, 8)
		global_position = _at
		_floor = Ground.height(_at)
		reset_physics_interpolation()
		Vfx.dust(global_position, 8)
		return
	global_position += gap * (1.0 - exp(-CATCH_UP * delta))
	if state in [State.MOVE, State.GUARD] and input.move.length() < 0.1:
		face_direction(Vector3(sin(_told_facing), 0, cos(_told_facing)), 12.0 * delta)


## 동료가 시작한 공격을 되풀이한다. kind: 0 평타, 1 보조, 2 기술.
func act(kind: int, index: int, changes: Dictionary, facing: float, aim: Vector3, at: Vector3, power: float, speed_up: float) -> void:
	if is_dead:
		return
	input.aim_point = aim
	_haste = clampf(speed_up, 0.3, 5.0)
	if (at - global_position).slide(Vector3.UP).length() > 1.2:
		global_position = at * Vector3(1, 0, 1)
		_floor = Ground.height(at)
		reset_physics_interpolation()
	_at = at * Vector3(1, 0, 1)
	_age = 0.0
	var skill: SkillData = null
	var attack: AttackData
	match kind:
		0:
			attack = class_data.combo[clampi(index, 0, class_data.combo.size() - 1)]
		1:
			kit.value = power
			attack = kit.begin_secondary()
		_:
			if index < 0 or index >= class_data.skills.size():
				return
			skill = class_data.skills[index]
			attack = skill.attack
	if attack == null:
		return
	if changes:
		attack = attack.duplicate()
		for key: String in changes:
			if typeof(attack.get(key)) == typeof(changes[key]):
				attack.set(key, changes[key])
	if skill:
		# 동료의 큰 기술이 내 화면까지 흔들지는 않는다.
		attack = attack.duplicate()
		attack.shake *= 0.3
	_start_attack(attack, skill)
	face_direction(Vector3(sin(facing), 0, cos(facing)))
	if skill:
		kit.on_skill(skill)


func roll(way: Vector3, at: Vector3) -> void:
	if is_dead:
		return
	_at = at * Vector3(1, 0, 1)
	_age = 0.0
	_roll(way.normalized() if way.length() > 0.1 else forward())


func collapse() -> void:
	if is_dead:
		return
	is_dead = true
	health = 0.0
	_enter(State.DEAD)
	visual.once(&"Death_A")
	collision_layer = 0


## 떠났다. 적과 표식과 소환물이 아직 이 몸을 기억하므로 지우지 않고, 무대와 함께 사라지게 둔다.
func depart() -> void:
	gone = true
	collapse()
	remove_from_group(&"comrades")
	hide()
	process_mode = Node.PROCESS_MODE_DISABLED


func stand() -> void:
	if not is_dead:
		return
	is_dead = false
	collision_layer = MeleeQuery.PLAYER
	_told_state = State.MOVE
	_enter(State.MOVE)
	visual.loop(class_data.idle_anim, 1.0, 0.0)


# --- 이 화면에서는 아무 일도 겪지 않는다 ---

func receive_hit(_info: DamageInfo) -> int:
	return DamageInfo.Result.EVADED if is_dead or state == State.DODGE or is_choosing else DamageInfo.Result.ECHO


func drain(_amount: float, _source: Combatant = null) -> void:
	pass


func sear(_ratio: float, _element: AttackData.Element, _power: float) -> void:
	pass


func shove(_force: Vector3) -> void:
	pass


func push(_flow: Vector3) -> void:
	pass


func heal(_amount: float) -> void:
	pass


func pay_health(_amount: float) -> void:
	pass


func add_shield(_amount: float) -> void:
	pass


func add_buff(_id: StringName, _title: String, _seconds: float, _mods: Dictionary, _regen := 0.0) -> void:
	pass


func endure(_seconds: float) -> void:
	pass


func _on_landed_down() -> void:
	Vfx.dust(global_position, 8)


func _on_any_hit(_info: DamageInfo, _target: Combatant, _result: int, _dealt: float) -> void:
	pass


func _on_any_status(_target: Combatant, _amount: float) -> void:
	pass


func _on_any_death(_who: Combatant, _info: DamageInfo) -> void:
	pass
