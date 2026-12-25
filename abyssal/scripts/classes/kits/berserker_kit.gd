extends ClassKit
## 광전사 - 분노: 때리고 맞으며 쌓인다. 쌓일수록 강하고, 다칠수록 더 강하다.

const HIT_GAIN := 7.0
const HURT_GAIN := 0.7
const DECAY := 6.0
const IDLE_LIMIT := 4.0
const TIERS := [35.0, 70.0, 100.0]
const TIER_POWER := [0.0, 0.1, 0.22, 0.38]
const LOW_LIFE_POWER := 0.4
const BURST_COST := 35.0
const UNDYING_COOLDOWN := 60.0

const TITAN_TIME := 8.0
const TITAN_WAIT := 20.0
const THIRST_TIME := 4.0

var _titan := 0.0
var _titan_wait := 0.0
var _thirst := 0.0
var _idle := 0.0
var _undying := 0.0


func tier() -> int:
	var level := 0
	for limit: float in TIERS:
		if value >= limit - 0.01:
			level += 1
	return level


func status_text() -> String:
	return ["", "격앙 +10%", "격노 +22%", "광폭 +38%"][tier()]


func can_secondary() -> bool:
	return value >= BURST_COST


func begin_secondary() -> AttackData:
	var attack: AttackData = data.secondary.duplicate()
	attack.damage_mult *= 1.0 + value / 60.0
	attack.aoe_radius *= 1.0 + 0.35 * fx(&"be_eruption")
	spend(value - (40.0 if fx(&"be_eruption") else 0.0))
	return attack


func tick(dt: float) -> void:
	_idle += dt
	_undying = maxf(0.0, _undying - dt)
	_thirst = maxf(0.0, _thirst - dt)
	_titan_wait = maxf(0.0, _titan_wait - dt)
	if _titan > 0.0:
		_titan -= dt
		if _titan <= 0.0:
			_grow(1.0)
	elif fx(&"be_titan") and _titan_wait <= 0.0 and value >= maximum - 0.01:
		_titan = TITAN_TIME
		_titan_wait = TITAN_WAIT
		_grow(1.3)
		Vfx.explosion(player.global_position, 4.0, Color(1.0, 0.2, 0.1))
		Sfx.play(&"roar", -3.0)
	if _idle > IDLE_LIMIT and value > 0.0:
		spend(DECAY * dt)


func is_titan() -> bool:
	return _titan > 0.0


func _grow(size: float) -> void:
	create_tween().tween_property(player.visual, "scale", Vector3.ONE * size, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func taken_multiplier() -> float:
	return 0.7 if is_titan() else 1.0


func _wound() -> float:
	return 1.0 - player.health / player.max_health


func damage_multiplier() -> float:
	var bonus: float = TIER_POWER[tier()] + LOW_LIFE_POWER * _wound()
	if fx(&"be_hunger") and _wound() > 0.5:
		bonus += 0.15
	if is_titan():
		bonus += 0.35
	if _thirst > 0.0:
		bonus += 0.2
	return 1.0 + bonus


func haste_bonus() -> float:
	return 0.2 if fx(&"be_fury") and tier() == 3 else 0.0


func modify_hit(info: DamageInfo, target: Combatant) -> void:
	if fx(&"be_frenzy"):
		info.amount *= 1.0 + 0.06 * fx(&"be_frenzy") * target.statuses.bleed_stacks


func on_hit(info: DamageInfo, target: Combatant, dealt: float) -> void:
	if fused(&"be_carnage") and tier() >= 2:
		player.heal(minf(dealt * 0.03, player.max_health * 0.03))
	if info.is_proc or info.attack == null:
		return
	_idle = 0.0
	if info.attack.id == data.secondary.id and fused(&"be_butcher") and target.statuses.bleed_stacks > 0:
		blast(&"x:be_butcher", target.global_position, 2.8, 0.6 + target.statuses.consume_bleed() / player.attack_power, Color(0.95, 0.15, 0.1))
	if info.attack.id != data.secondary.id:
		gain(HIT_GAIN * (1.0 + 0.4 * fx(&"be_fury")))
	if fx(&"be_rip") and data.combo.has(info.attack):
		target.statuses.bleed(player, fx(&"be_rip"))


## 흡혈 배율.
func leech_multiplier() -> float:
	return 2.0 if fx(&"be_hunger") and _wound() > 0.5 else 1.0


func on_overheal(amount: float) -> void:
	if fx(&"be_bloodshield"):
		player.add_shield(amount)


func on_hurt(info: DamageInfo) -> void:
	_idle = 0.0
	# 불굴이 방금 발동한 타격으로는 분노가 다시 차지 않는다.
	if _undying >= UNDYING_COOLDOWN:
		return
	gain(info.amount * HURT_GAIN)


func on_kill(who: Enemy, _info: DamageInfo) -> void:
	if fused(&"be_thirst") and who.statuses.bleed_stacks > 0:
		player.heal(player.max_health * 0.05)
		_thirst = THIRST_TIME
	if fx(&"be_slaughter") and who.statuses.bleed_stacks > 0:
		var stacks := who.statuses.bleed_stacks
		for target in enemies_near(who.global_position, 5.0):
			target.statuses.bleed(player, stacks)
			Vfx.hit(target.global_position + Vector3.UP, Vector3.UP, false, Color(0.9, 0.1, 0.12))


func cheat_death() -> bool:
	if not fx(&"be_undying") or _undying > 0.0:
		return false
	_undying = UNDYING_COOLDOWN
	spend(value)
	player.endure(2.5)
	return true
