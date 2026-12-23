class_name Combatant
extends CharacterBody3D
## 플레이어와 몬스터가 공유하는 전투 개체: 체력, 피격 처리, 넉백, 히트스톱.

signal health_changed(current: float, maximum: float)

const KNOCKBACK_DAMPING := 9.0
const BURN_INTERVAL := 0.5

var max_health := 100.0
var health := 100.0
var attack_power := 10.0
var defense := 0.0
var crit_chance := 0.0
var crit_mult := 1.5
var body_radius := 0.45
var is_dead := false
var visual: CharacterVisual

var _burn_dps := 0.0
var _burn_left := 0.0
var _burn_tick := 0.0
var _burn_source: Combatant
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
	_facing = rotate_toward(_facing, atan2(dir.x, dir.z), max_step)
	visual.rotation.y = _facing


func receive_hit(info: DamageInfo) -> int:
	if is_dead:
		return DamageInfo.Result.EVADED
	var result := _filter_hit(info)
	var dealt := 0.0
	if result == DamageInfo.Result.HIT:
		dealt = DamageInfo.mitigate(info.amount, defense)
		health = maxf(0.0, health - dealt)
		health_changed.emit(health, max_health)
		_knock = info.direction * info.knockback
		visual.flash()
		apply_hitstop(info.hitstop)
		if health <= 0.0:
			is_dead = true
			_on_death(info)
			Events.combatant_died.emit(self, info)
		else:
			_on_hurt(info)
	Events.hit_landed.emit(info, self, result, dealt)
	return result


func heal(amount: float) -> void:
	if is_dead:
		return
	health = minf(max_health, health + amount)
	health_changed.emit(health, max_health)


func outgoing_multiplier() -> float:
	return 1.0


# --- 화상 ---

func apply_burn(source: Combatant, dps: float, seconds: float) -> void:
	_burn_source = source
	_burn_dps = maxf(_burn_dps if _burn_left > 0.0 else 0.0, dps)
	_burn_left = seconds
	visual.set_burning(true)


func is_burning() -> bool:
	return _burn_left > 0.0


func _tick_status(delta: float) -> void:
	if _burn_left <= 0.0 or is_dead:
		return
	_burn_left -= delta
	_burn_tick += delta
	if _burn_tick >= BURN_INTERVAL:
		_burn_tick -= BURN_INTERVAL
		var amount := minf(_burn_dps * BURN_INTERVAL, health)
		health -= amount
		health_changed.emit(health, max_health)
		Events.status_damage.emit(self, amount)
		if health <= 0.0:
			var info := DamageInfo.new()
			info.source = _burn_source if is_instance_valid(_burn_source) else null
			info.is_proc = true
			is_dead = true
			_on_death(info)
			Events.combatant_died.emit(self, info)
			return
	if _burn_left <= 0.0:
		visual.set_burning(false)


## 이동과 넉백을 합쳐 실제로 움직인다.
func move_with(desired: Vector3, dt: float) -> void:
	velocity = (desired + _knock) * Vector3(1, 0, 1)
	_knock = _knock.lerp(Vector3.ZERO, 1.0 - exp(-KNOCKBACK_DAMPING * dt))
	move_and_slide()
	global_position.y = 0.0


# --- 하위 클래스가 재정의 ---

func _filter_hit(_info: DamageInfo) -> int:
	return DamageInfo.Result.HIT


func _on_hurt(_info: DamageInfo) -> void:
	pass


func _on_death(_info: DamageInfo) -> void:
	pass
