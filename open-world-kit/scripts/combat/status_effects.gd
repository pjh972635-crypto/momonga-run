class_name StatusEffects
extends RefCounted
## 한 전투 개체에 걸린 상태이상: 화상, 출혈, 냉기/빙결, 속박, 중독, 부식, 열기.

const TICK := 0.5
## 독은 최대 체력에 비례해 천천히 깎고, 그동안 회복량을 절반으로 줄인다.
const POISON_RATIO := 0.011
const POISON_TIME := 5.0
const POISON_MAX := 5
const POISON_HEAL_CUT := 0.5
## 큰 적에게 거는 독은 시전자의 공격력을 쓴다.
const POISON_SOURCE_RATIO := 0.14
## 부식 한 겹마다 받는 피해가 이만큼 늘어난다.
const CORROSION_STEP := 0.07
const CORROSION_MAX := 5
const CORROSION_TIME := 7.0
## 열기는 1이 되면 몸에 불이 붙고 이만큼으로 되돌아간다.
const HEAT_AFTER := 0.45
const HEAT_BURN_RATIO := 0.035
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
var poison_stacks := 0
var poison_dps := 0.0
var poison_left := 0.0
var corrosion := 0
var corrosion_left := 0.0
## 0~1. 뜨거운 지역에서 쌓이고 그늘에서 식는다.
var heat := 0.0
## 이 원소에는 아무 영향도 받지 않는다.
var immunities: Array[AttackData.Element] = []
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
	if info.status_power <= 0.0 or immunities.has(info.element):
		return
	# 환경 장치는 시전자가 없으므로 맞은 쪽의 체력을 기준으로 삼는다.
	if not is_instance_valid(info.source):
		match info.element:
			AttackData.Element.ICE: add_chill(info.status_power)
			AttackData.Element.FIRE: scorch(info.status_power)
			AttackData.Element.POISON: poison(null, roundi(info.status_power))
			AttackData.Element.CORROSION: corrode(roundi(info.status_power))
		return
	match info.element:
		AttackData.Element.POISON:
			poison(info.source, roundi(info.status_power))
		AttackData.Element.CORROSION:
			corrode(roundi(info.status_power))
		AttackData.Element.FIRE:
			burn(info.source, info.source.attack_power * BURN_RATIO * info.status_power, BURN_TIME)
		AttackData.Element.BLEED:
			bleed(info.source, int(info.status_power))
		AttackData.Element.ICE:
			add_chill(info.status_power)


## 협동에서 동료의 그림자가 흉내 낸 것인가. 진짜는 소식으로 따로 온다.
func _is_shadow(source: Combatant) -> bool:
	return source and source.echo and not Coop.trusted


func burn(source: Combatant, dps: float, seconds: float) -> void:
	if _is_shadow(source):
		return
	if immunities.has(AttackData.Element.FIRE):
		return
	_source = source
	burn_dps = maxf(burn_dps if burn_left > 0.0 else 0.0, dps)
	burn_left = seconds
	_refresh()


## 시전자 없는 불. 최대 체력에 비례한다.
func scorch(power: float) -> void:
	burn(null, _owner.max_health * HEAT_BURN_RATIO * power, BURN_TIME)


func poison(source: Combatant, stacks: int) -> void:
	if _is_shadow(source):
		return
	_source = source
	poison_stacks = mini(poison_stacks + stacks, POISON_MAX)
	poison_dps = source.attack_power * POISON_SOURCE_RATIO if source is Player else _owner.max_health * POISON_RATIO
	poison_left = POISON_TIME
	_refresh()


func corrode(stacks: int) -> void:
	corrosion = mini(corrosion + stacks, CORROSION_MAX)
	corrosion_left = CORROSION_TIME
	_refresh()


## 받는 피해 배율.
func vulnerability() -> float:
	return 1.0 + corrosion * CORROSION_STEP


func healing() -> float:
	return POISON_HEAL_CUT if poison_stacks > 0 else 1.0


## 열기를 더하거나(양수) 식힌다(음수). 가득 차서 불이 붙으면 true.
func add_heat(amount: float) -> bool:
	if amount > 0.0 and immunities.has(AttackData.Element.FIRE):
		return false
	heat = clampf(heat + amount, 0.0, 1.0)
	if heat < 1.0:
		return false
	heat = HEAT_AFTER
	scorch(1.0)
	return true


func cleanse() -> void:
	burn_left = 0.0
	poison_left = 0.0
	poison_stacks = 0
	corrosion = 0
	corrosion_left = 0.0
	bleed_left = 0.0
	bleed_stacks = 0
	heat = 0.0
	clear_chill()


func _refresh() -> void:
	_owner.visual.set_status(burn_left > 0.0, chill, poison_stacks > 0 or corrosion > 0)


func bleed(source: Combatant, stacks: int) -> void:
	if _is_shadow(source):
		return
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
	_refresh()


## 움직이지 못하게 한다. 보스에게는 통하지 않는다.
func hold(seconds: float) -> void:
	if resists_control:
		return
	held_left = maxf(held_left, seconds)
	_owner.on_held()


## 온기로 냉기를 덜어 낸다.
func warm(amount: float) -> void:
	chill = maxf(0.0, chill - amount)
	_refresh()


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
	_refresh()


## 남은 화상 피해를 한꺼번에 꺼낸다.
func consume_burn() -> float:
	var rest := burn_dps * burn_left
	burn_left = 0.0
	_refresh()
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
	var was_sick := poison_stacks > 0 or corrosion > 0
	poison_left = maxf(0.0, poison_left - dt)
	corrosion_left = maxf(0.0, corrosion_left - dt)
	if poison_left <= 0.0:
		poison_stacks = 0
	if corrosion_left <= 0.0:
		corrosion = 0
	if bleed_left <= 0.0:
		bleed_stacks = 0
	if was_burning != (burn_left > 0.0) or was_sick != (poison_stacks > 0 or corrosion > 0) or not is_equal_approx(old_chill, chill):
		_refresh()
	if not was_burning and bleed_stacks == 0 and poison_stacks == 0:
		_tick = 0.0
		return 0.0
	_tick += dt
	if _tick < TICK:
		return 0.0
	_tick -= TICK
	return (burn_dps if was_burning else 0.0) * TICK + bleed_dps * bleed_stacks * TICK + poison_dps * poison_stacks * TICK


func source() -> Combatant:
	return _source if is_instance_valid(_source) else null
