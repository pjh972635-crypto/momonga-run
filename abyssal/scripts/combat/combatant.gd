class_name Combatant
extends CharacterBody3D
## 플레이어와 몬스터가 공유하는 전투 개체: 체력, 피격 처리, 넉백, 히트스톱.

signal health_changed(current: float, maximum: float)

const KNOCKBACK_DAMPING := 9.0
const MAX_DRIFT := 5.5

var max_health := 100.0
var health := 100.0
var attack_power := 10.0
var defense := 0.0
var crit_chance := 0.0
var crit_mult := 1.5
var body_radius := 0.45
var is_dead := false
var visual: CharacterVisual
var statuses := StatusEffects.new(self)

## 부술 수 있는 벽처럼 스스로 시야를 막는 대상.
var is_structure := false
## 해류나 중력처럼 바깥에서 미는 속도. 매 이동마다 비워진다.
var drift := Vector3.ZERO
## 물속처럼 걸음을 늦추는 배율. 매 이동마다 1로 돌아간다.
var wade := 1.0

var _facing := 0.0
var _hitstop := 0.0
var _knock := Vector3.ZERO


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING


## 히트스톱을 반영한 이 개체만의 시간. 정지 중이면 0.
func local_delta(delta: float) -> float:
	if _hitstop > 0.0:
		_hitstop -= delta
		if _hitstop <= 0.0:
			visual.set_frozen(false)
		return 0.0
	return delta


func apply_hitstop(seconds: float) -> void:
	if seconds > _hitstop:
		_hitstop = seconds
		visual.set_frozen(true)


func forward() -> Vector3:
	return Vector3(sin(_facing), 0, cos(_facing))


func face_direction(dir: Vector3, max_step := TAU) -> void:
	if dir.length_squared() < 0.0001:
		return
	var before := _facing
	_facing = rotate_toward(_facing, atan2(dir.x, dir.z), max_step)
	visual.rotation.y = _facing
	# 판정은 바로 돌고, 모델만 짧게 따라 돈다.
	if max_step >= TAU:
		visual.absorb_turn(angle_difference(before, _facing))


func receive_hit(info: DamageInfo) -> int:
	if is_dead or safe:
		return DamageInfo.Result.EVADED
	if is_instance_valid(info.source):
		info.source.prepare_hit(info, self)
	var result := _filter_hit(info)
	var dealt := 0.0
	if result == DamageInfo.Result.HIT:
		dealt = _absorb(DamageInfo.mitigate(info.amount, defense) * taken_multiplier() * statuses.vulnerability(), info)
		health = maxf(0.0, health - dealt)
		health_changed.emit(health, max_health)
		_knock = info.direction * info.knockback
		visual.flash()
		apply_hitstop(info.hitstop)
		if health <= 0.0 and not _cheat_death():
			is_dead = true
			_on_death(info)
			Events.combatant_died.emit(self, info)
		else:
			_on_hurt(info)
			statuses.apply(info)
	if result == DamageInfo.Result.HIT and is_instance_valid(info.source):
		info.source.on_landed(self, dealt)
	Events.hit_landed.emit(info, self, result, dealt)
	return result


## 모든 일이 끝나 더는 다치지 않는다. 돌파한 뒤 남은 독에 쓰러지면 안 된다.
var safe := false
## 회복량 배율. 끝없는 심연의 법칙이 줄인다.
var mending := 1.0


func heal(amount: float) -> void:
	if is_dead:
		return
	health = minf(max_health, health + amount * statuses.healing() * mending)
	health_changed.emit(health, max_health)


func outgoing_multiplier() -> float:
	return 1.0


# --- 상태이상 ---

func _tick_status(delta: float) -> void:
	if is_dead:
		return
	drain(statuses.advance(delta) * taken_multiplier(), statuses.source())


## 경직도 무적 시간도 주지 않는 피해. 지속 피해와 위험한 바닥이 쓴다.
func drain(amount: float, source: Combatant = null) -> void:
	amount = minf(amount, health)
	if amount <= 0.0 or is_dead or safe:
		return
	health -= amount
	health_changed.emit(health, max_health)
	Events.status_damage.emit(self, amount)
	if health <= 0.0 and not _cheat_death():
		var info := DamageInfo.new()
		info.source = source
		info.is_proc = true
		is_dead = true
		_on_death(info)
		Events.combatant_died.emit(self, info)


## 위험한 바닥에 닿았다. ratio는 최대 체력 비율이다.
func sear(ratio: float, element: AttackData.Element, power: float) -> void:
	if is_dead or statuses.immunities.has(element) or is_untouchable():
		return
	drain(max_health * ratio)
	if not is_dead and power > 0.0:
		var info := DamageInfo.new()
		info.element = element
		info.status_power = power
		statuses.apply(info)


## 회피 중처럼 아무것도 닿지 않는 순간.
func is_untouchable() -> bool:
	return false


## 히트스톱 동안 쌓여도 튀지 않게 한도를 둔다.
func push(flow: Vector3) -> void:
	drift = (drift + flow).limit_length(MAX_DRIFT)


## 넉백과 같은 방식으로 한 번 민다.
func shove(force: Vector3) -> void:
	_knock = force


## 이동과 넉백을 합쳐 실제로 움직인다.
func move_with(desired: Vector3, dt: float) -> void:
	velocity = (desired * wade + _knock + drift) * Vector3(1, 0, 1)
	drift = Vector3.ZERO
	wade = 1.0
	_knock = _knock.lerp(Vector3.ZERO, 1.0 - exp(-KNOCKBACK_DAMPING * dt))
	move_and_slide()
	global_position.y = 0.0


# --- 하위 클래스가 재정의 ---

## 내가 때린 타격이 상대에게 닿기 직전. 직업 효과가 피해를 바꾼다.
func prepare_hit(_info: DamageInfo, _target: Combatant) -> void:
	pass


## 내 공격이 실제로 들어간 뒤.
func on_landed(_target: Combatant, _dealt: float) -> void:
	pass


func taken_multiplier() -> float:
	return 1.0


## 보호막이 있으면 일부를 막고 남은 피해를 돌려준다.
func _absorb(dealt: float, _info: DamageInfo) -> float:
	return dealt


func _cheat_death() -> bool:
	return false


## 빙결/속박으로 멈췄을 때.
func on_held() -> void:
	pass


func _filter_hit(_info: DamageInfo) -> int:
	return DamageInfo.Result.HIT


func _on_hurt(_info: DamageInfo) -> void:
	pass


func _on_death(_info: DamageInfo) -> void:
	pass
