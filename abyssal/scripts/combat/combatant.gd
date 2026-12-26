class_name Combatant
extends CharacterBody3D
## 플레이어와 몬스터가 공유하는 전투 개체: 체력, 피격 처리, 넉백, 히트스톱.

signal health_changed(current: float, maximum: float)

const KNOCKBACK_DAMPING := 9.0
const MAX_DRIFT := 5.5
const GRAVITY := 34.0
const DROP := 0.8
## 이보다 세게 밀리면 낭떠러지 밖으로 떨어진다.
const SHOVE_OFF := 3.0
## 구덩이 가장자리에서는 발이 미끄러져 더 쉽게, 더 멀리 밀린다.
## 이보다 세게 밀리다 벽에 닿으면 부딪힌 것이다.
const SLAM_AT := 4.0
const SLIP_OFF := 2.0
const SLIP := 0.5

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
## 협동에서 다른 기기가 셈하는 이의 그림자인가.
var echo := false

## 부술 수 있는 벽처럼 스스로 시야를 막는 대상.
var is_structure := false
## 해류나 중력처럼 바깥에서 미는 속도. 매 이동마다 비워진다.
var drift := Vector3.ZERO
## 물속처럼 걸음을 늦추는 배율. 매 이동마다 1로 돌아간다.
var wade := 1.0

## 발밑 땅의 높이. 보이는 모습만 이만큼 들어 올린다.
var lift := 0.0
## 마지막으로 던전 바닥 위에 있던 자리.
var _inside := Vector3.INF
## 스스로는 낭떠러지에서 내려서지 않는다. 떠밀리면 떨어진다.
var careful := true

var _fall := 0.0
var _floor := 0.0
var _facing := 0.0
var _hitstop := 0.0
var _knock := Vector3.ZERO
## 마지막으로 나를 때린 이. 구덩이에 떨어지면 그의 몫이 된다.
var _pushed_by: Combatant


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	child_entered_tree.connect(_on_child)
	_settle.call_deferred()


## 태어난 자리의 높이로 곧바로 올린다.
func _settle() -> void:
	_floor = Ground.height(global_position)
	_raise(_floor - lift)


## 나중에 붙는 것은 부모의 지금 높이에서 시작한다.
func _on_child(child: Node) -> void:
	if child is Node3D and child is not CollisionShape3D and lift != 0.0:
		child.position.y += lift


func _raise(by: float) -> void:
	if by == 0.0:
		return
	lift += by
	for child in get_children():
		if child is Node3D and child is not CollisionShape3D:
			child.position.y += by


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


func facing() -> float:
	return _facing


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
		_suffer(info, dealt)
	if result == DamageInfo.Result.HIT and is_instance_valid(info.source):
		info.source.on_landed(self, dealt)
	Events.hit_landed.emit(info, self, result, dealt)
	return result


## 셈이 끝난 피해를 몸에 새긴다.
func _suffer(info: DamageInfo, dealt: float) -> void:
	health = maxf(0.0, health - dealt)
	health_changed.emit(health, max_health)
	_knock = info.direction * info.knockback
	if is_instance_valid(info.source):
		_pushed_by = info.source
	visual.flash()
	apply_hitstop(info.hitstop)
	if health <= 0.0 and not _cheat_death():
		is_dead = true
		_on_death(info)
		Events.combatant_died.emit(self, info)
	else:
		_on_hurt(info)
		statuses.apply(info)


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
	if is_dead or safe or statuses.immunities.has(element) or is_untouchable():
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
	var slips := not is_dead and _tumbles()
	if not is_dead:
		# 위에서는 뛰어내릴 수 있지만 아래에서는 오르지 못한다.
		var free := _soars() or Ground.is_raised(global_position) and (not careful or _knock.length() > SHOVE_OFF) or slips
		set_collision_mask_value(4, not free)
	drift = Vector3.ZERO
	wade = 1.0
	_knock = _knock.lerp(Vector3.ZERO, 1.0 - exp(-KNOCKBACK_DAMPING * (SLIP if slips else 1.0) * dt))
	var shoved := _knock.length() > SLAM_AT
	move_and_slide()
	if shoved and not is_dead:
		_feel_wall()
	global_position.y = 0.0
	_keep_inside()
	_follow_ground(dt)


## 떠밀려 벽에 부딪혔는가.
func _feel_wall() -> void:
	for i in get_slide_collision_count():
		var touch := get_slide_collision(i)
		if touch.get_collider() is StaticBody3D and touch.get_normal().dot(_knock.normalized()) < -0.6:
			_on_slam(global_position - touch.get_normal() * body_radius)
			return


func _on_slam(_at: Vector3) -> void:
	pass


## 구덩이 쪽으로 세게 밀리고 있는가. 스스로 걸어 들어가지는 않는다.
func _tumbles() -> bool:
	return careful and _knock.length() > SLIP_OFF and Ground.is_pit(global_position + _knock.normalized() * (body_radius + 0.8))


## 순간이동이나 땅굴로 벽 너머에 나서면 마지막으로 바닥을 밟은 자리로 돌아온다. 밖에 남은 적은 방을 끝나지 않게 한다.
func _keep_inside() -> void:
	if Ground.layout == null:
		return
	if Ground.layout.cells.has(Ground.layout.cell_at(global_position)):
		_inside = global_position
	elif _inside != Vector3.INF:
		# 도약은 구덩이 위를 지나간다.
		if Ground.is_pit(global_position):
			if _soars():
				return
			_on_pit(global_position)
		global_position = _inside
		reset_physics_interpolation()
	elif Ground.is_pit(global_position):
		# 구덩이 위에 태어났다. 가장 가까운 바닥에서 시작한다.
		_inside = Ground.shore(global_position)
		global_position = _inside
		reset_physics_interpolation()


func _follow_ground(dt: float) -> void:
	var ground := Ground.height(global_position)
	var drop := _floor - ground
	_floor = ground
	if drop > DROP and not is_dead:
		_on_drop(drop)
	if lift - ground > 0.35 and (_fall > 0.0 or drop > DROP):
		_fall += GRAVITY * dt
		_raise(maxf(ground - lift, -_fall * dt))
		return
	if _fall > 0.0:
		_fall = 0.0
		if not is_dead:
			_on_landed_down()
	# 계단은 바로 따라가고, 순간이동으로 올라선 높이는 짧게 잇는다.
	_raise((ground - lift) * (1.0 if absf(ground - lift) < 0.3 else 1.0 - exp(-22.0 * dt)))


# --- 하위 클래스가 재정의 ---

## 지금 낭떠러지를 뛰어넘을 만큼 높이 떠 있는가.
func _soars() -> bool:
	return false


## 구덩이에 빠졌다. 곧이어 마지막으로 밟은 자리로 돌아온다.
func _on_pit(at: Vector3) -> void:
	Pit.splash(at, Ground.pit_region())
	_knock = Vector3.ZERO


## 낭떠러지를 벗어난 순간.
func _on_drop(_height: float) -> void:
	pass


## 뛰어내리거나 떨어져 땅에 닿은 순간.
func _on_landed_down() -> void:
	Vfx.dust(global_position, 8)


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
