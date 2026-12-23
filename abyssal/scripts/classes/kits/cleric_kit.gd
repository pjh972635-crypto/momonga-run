extends ClassKit
## 성직자 - 신성력: 때려서 모으고, 심판의 고리로 피해와 회복을 함께 낸다.

const HIT_GAIN := 6.0
const RING_COST := 35.0
const RING_HEAL := 0.07
const UNDEAD_BONUS := 0.25
const REGEN_STEP := 3.0

var zone: SkillZone
var _regen := 0.0


func status_text() -> String:
	return "우클릭: 심판의 고리" if value >= RING_COST else ""


func can_secondary() -> bool:
	return value >= RING_COST


func begin_secondary() -> AttackData:
	spend(RING_COST)
	return data.secondary


func on_secondary(_attack: AttackData) -> void:
	player.heal(player.max_health * RING_HEAL)
	if fx(&"cl_veil"):
		player.add_shield(player.max_health * 0.12 * fx(&"cl_veil"))


func tick(dt: float) -> void:
	if fx(&"cl_spring"):
		_regen += dt
		if _regen >= REGEN_STEP:
			_regen -= REGEN_STEP
			player.heal(player.max_health * 0.012 * fx(&"cl_spring"))


func in_sanctuary() -> bool:
	return is_instance_valid(zone) and zone.contains(player.global_position)


func taken_multiplier() -> float:
	return 0.7 if in_sanctuary() else 1.0


func tune_skill(skill: SkillData, attack: AttackData) -> void:
	if skill.id == &"sanctuary" and fx(&"cl_consecrate"):
		attack.aoe_radius *= 1.0 + 0.2 * fx(&"cl_consecrate")
		attack.damage_mult *= 1.0 + 0.6 * fx(&"cl_consecrate")
	# 성역 안에서 쓰는 신성 스킬은 더 강하다.
	elif in_sanctuary():
		attack.damage_mult *= 1.25


func modify_hit(info: DamageInfo, target: Combatant) -> void:
	if info.element == AttackData.Element.HOLY and target is Enemy and target.data.undead:
		info.amount *= 1.0 + UNDEAD_BONUS + 0.2 * fx(&"cl_purge")


func on_hit(info: DamageInfo, target: Combatant, _dealt: float) -> void:
	if info.is_proc or info.attack == null or not data.combo.has(info.attack):
		return
	gain(HIT_GAIN)
	if fx(&"cl_smite") and info.attack == data.combo.back():
		blast(target.global_position, 2.6, 0.9 * fx(&"cl_smite"), Color(1.0, 0.88, 0.5), AttackData.Element.HOLY)


func on_kill(_who: Enemy, info: DamageInfo) -> void:
	if fx(&"cl_wrath") and info.element == AttackData.Element.HOLY:
		gain(12.0)
		refund(&"divine_wrath", 2.5)


func on_heal(amount: float) -> void:
	if fx(&"cl_mercy") and amount >= 1.0:
		for target in enemies_near(player.global_position, 4.5):
			player.boon_effects.strike(target, amount * 2.0 / player.attack_power, AttackData.Element.HOLY)


func on_overheal(amount: float) -> void:
	if fx(&"cl_brim"):
		player.add_shield(amount)


func on_shield_broken() -> void:
	if fx(&"cl_martyr"):
		blast(player.global_position, 4.2, 2.6, Color(1.0, 0.9, 0.55), AttackData.Element.HOLY)
