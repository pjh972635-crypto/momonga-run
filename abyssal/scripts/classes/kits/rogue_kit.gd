extends ClassKit
## 도적 - 연계: 타격과 회피로 쌓아 빨라지고, 급소 찌르기로 한 번에 쓴다.

const POINT_HASTE := 0.04
const POINT_CRIT := 0.03
const IDLE_LIMIT := 4.0
const FINISH_POWER := 0.6
const EVADE_POINTS := 2.0

var _idle := 0.0
var _swing_paid := false


func status_text() -> String:
	return "우클릭: 급소 찌르기" if value >= maximum else ""


func can_secondary() -> bool:
	return value >= 1.0


func begin_secondary() -> AttackData:
	var attack: AttackData = data.secondary.duplicate()
	attack.damage_mult *= 1.0 + FINISH_POWER * value
	if value >= maximum:
		attack.shake = 0.5
		if fx(&"rg_execute"):
			attack.breaks_armor = true
	spend(value)
	return attack


func tick(dt: float) -> void:
	_idle += dt
	if _idle > IDLE_LIMIT and value > 0.0:
		spend(1.0)
		_idle = IDLE_LIMIT - 0.8


func haste_bonus() -> float:
	return POINT_HASTE * value


func dodge_cost_multiplier() -> float:
	return 1.0 - 0.3 * fx(&"rg_elusive")


func on_swing(_attack: AttackData, _finisher: bool) -> void:
	_swing_paid = false


func modify_hit(info: DamageInfo, target: Combatant) -> void:
	if info.is_proc:
		return
	if randf() < POINT_CRIT * value:
		info.make_crit(player.crit_mult)
	if info.attack == null:
		return
	var finisher := info.attack.id == data.secondary.id
	if finisher:
		info.amount *= 1.0 + 0.1 * target.statuses.bleed_stacks
		if fx(&"rg_execute") and info.attack.breaks_armor:
			info.make_crit(player.crit_mult)
	var behind := target.forward().dot(info.direction) > 0.3
	if fx(&"rg_assassin") and (behind or target.health >= target.max_health * 0.8):
		info.make_crit(player.crit_mult)
		info.amount *= 1.0 + 0.25 * fx(&"rg_assassin")
		info.label = "암살"


func on_hit(info: DamageInfo, target: Combatant, dealt: float) -> void:
	if info.is_proc or info.attack == null:
		return
	_idle = 0.0
	if info.attack.id != data.secondary.id and not _swing_paid:
		_swing_paid = data.combo.has(info.attack)
		gain(1.0)
	if data.combo.has(info.attack) and fx(&"rg_serrate"):
		target.statuses.bleed(player, fx(&"rg_serrate"))
	if fx(&"rg_scent") and target.statuses.bleed_stacks > 0:
		player.heal(dealt * 0.04 * fx(&"rg_scent"))
	if fx(&"rg_hemorrhage") and target.statuses.bleed_stacks >= StatusEffects.BLEED_MAX:
		var burst := target.statuses.consume_bleed()
		blast(target.global_position, 2.2, 1.2 + burst / player.attack_power, Color(0.9, 0.12, 0.15))


func on_kill(_who: Enemy, info: DamageInfo) -> void:
	if fx(&"rg_execute") and info.attack and info.attack.id == data.secondary.id:
		gain(3.0)
	if fx(&"rg_shadow"):
		refund(&"shadow_strike", 99.0)


func on_evade(_info: DamageInfo) -> void:
	_idle = 0.0
	gain(EVADE_POINTS)
	if fx(&"rg_afterimage"):
		Decoy.spawn(player, player.global_position - player.forward() * 1.5, 2.5)
