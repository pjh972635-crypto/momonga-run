class_name StatusEffects
extends RefCounted
## 한 전투 개체에 걸린 상태이상: 화상, 출혈, 냉기/빙결, 속박.

const TICK := 0.5
const BURN_RATIO := 0.22
const BURN_TIME := 3.0
const BLEED_RATIO := 0.09
const BLEED_TIME := 4.0
const BLEED_MAX := 5
const CHILL_DECAY := 0.14
const CHILL_SLOW := 0.5
const FREEZE_TIME := 1.7
## 보스는 얼지 않고 조금만 느려진다.
const BOSS_SLOW := 0.22
const FREEZE_IMMUNITY := 4.0

var burn_dps := 0.0
var burn_left := 0.0
var bleed_stacks := 0
var bleed_dps := 0.0
var bleed_left := 0.0
## 0~1. 1이 되면 얼어붙는다.
var chill := 0.0
var held_left := 0.0
var frozen := false
var resists_control := false
var immune_to_chill := false
var freeze_time := FREEZE_TIME
var freeze_immunity := FREEZE_IMMUNITY

var _owner: Combatant
var _source: Combatant
var _tick := 0.0
var _immune := 0.0


func _init(owner: Combatant) -> void:
	_owner = owner


func apply(info: DamageInfo) -> void:
	if info.status_power <= 0.0 or (not is_instance_valid(info.source) and info.element != AttackData.Element.ICE):
		return
	match info.element:
		AttackData.Element.FIRE:
			burn(info.source, info.source.attack_power * BURN_RATIO * info.status_power, BURN_TIME)
		AttackData.Element.BLEED:
			bleed(info.source, int(info.status_power))
		AttackData.Element.ICE:
			add_chill(info.status_power)


func burn(source: Combatant, dps: float, seconds: float) -> void:
	_source = source
	burn_dps = maxf(burn_dps if burn_left > 0.0 else 0.0, dps)
	burn_left = seconds
	_owner.visual.set_status(burn_left > 0.0, chill)


func bleed(source: Combatant, stacks: int) -> void:
	_source = source
	bleed_stacks = mini(bleed_stacks + stacks, BLEED_MAX)
	bleed_dps = source.attack_power * BLEED_RATIO
	bleed_left = BLEED_TIME


func add_chill(amount: float) -> void:
	if frozen or immune_to_chill:
		return
	chill = minf(chill + amount, 1.0)
	if chill >= 1.0 and not resists_control and _immune <= 0.0:
		hold(freeze_time)
		frozen = true
		_immune = freeze_time + freeze_immunity
	_owner.visual.set_status(burn_left > 0.0, chill)


## 움직이지 못하게 한다. 보스에게는 통하지 않는다.
func hold(seconds: float) -> void:
	if resists_control:
		return
	held_left = maxf(held_left, seconds)
	_owner.on_held()


## 온기로 냉기를 덜어 낸다.
func warm(amount: float) -> void:
	chill = maxf(0.0, chill - amount)
	_owner.visual.set_status(burn_left > 0.0, chill)


func is_burning() -> bool:
	return burn_left > 0.0


func is_held() -> bool:
	return held_left > 0.0


## 불에 녹이거나 산산조각 낼 때 냉기를 없앤다.
func clear_chill() -> void:
	chill = 0.0
	if frozen:
		held_left = 0.0
		frozen = false
	_owner.visual.set_status(burn_left > 0.0, 0.0)


## 남은 화상 피해를 한꺼번에 꺼낸다.
func consume_burn() -> float:
	var rest := burn_dps * burn_left
	burn_left = 0.0
	_owner.visual.set_status(false, chill)
	return rest


func consume_bleed() -> float:
	var rest := bleed_dps * bleed_stacks * bleed_left
	bleed_stacks = 0
	bleed_left = 0.0
	return rest


## 행동 속도 배율. 0이면 완전히 멈춘다.
func time_scale() -> float:
	if held_left > 0.0:
		return 0.0
	return 1.0 - chill * (BOSS_SLOW if resists_control else CHILL_SLOW)


## 이번 틱에 받을 지속 피해를 돌려준다.
func advance(dt: float) -> float:
	_immune = maxf(0.0, _immune - dt)
	var was_burning := burn_left > 0.0
	var old_chill := chill
	if held_left > 0.0:
		held_left -= dt
		if held_left <= 0.0 and frozen:
			clear_chill()
	elif chill > 0.0:
		chill = maxf(0.0, chill - CHILL_DECAY * dt)
	burn_left = maxf(0.0, burn_left - dt)
	bleed_left = maxf(0.0, bleed_left - dt)
	if bleed_left <= 0.0:
		bleed_stacks = 0
	if was_burning != (burn_left > 0.0) or not is_equal_approx(old_chill, chill):
		_owner.visual.set_status(burn_left > 0.0, chill)
	if not was_burning and bleed_stacks == 0:
		_tick = 0.0
		return 0.0
	_tick += dt
	if _tick < TICK:
		return 0.0
	_tick -= TICK
	return (burn_dps if was_burning else 0.0) * TICK + bleed_dps * bleed_stacks * TICK


func source() -> Combatant:
	return _source if is_instance_valid(_source) else null
