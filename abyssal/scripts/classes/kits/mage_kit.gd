extends ClassKit
## 마도사 - 마나: 스킬의 연료. 저절로 차고, 기본 공격이 맞으면 더 빨리 찬다.

const REGEN := 7.0
const HIT_MANA := 4.0
const WAVE_COST := 18.0
const SHATTER_CHILL := 0.35

var _casts := 0
var _overload := 0.0


func start_value() -> float:
	return maximum


func tick(dt: float) -> void:
	_overload = maxf(0.0, _overload - dt)
	if value < maximum:
		gain(REGEN * dt)


func status_text() -> String:
	return "과부하" if _overload > 0.0 else ""


func can_secondary() -> bool:
	return value >= WAVE_COST


func begin_secondary() -> AttackData:
	spend(WAVE_COST)
	return data.secondary


func haste_bonus() -> float:
	return 0.2 if _overload > 0.0 else 0.0


func tune_skill(skill: SkillData, attack: AttackData) -> void:
	if attack.element == AttackData.Element.FIRE and fx(&"mg_blast"):
		attack.damage_mult *= 1.0 + 0.2 * fx(&"mg_blast")
		attack.explode_radius *= 1.0 + 0.25 * fx(&"mg_blast")
		attack.aoe_radius *= 1.0 + 0.25 * fx(&"mg_blast")
	if skill.id == &"fireball" and fx(&"mg_inferno"):
		attack.projectile_count = 3
		attack.spread_deg = 44.0
		attack.damage_mult *= 0.6


## 연쇄 번개의 추가 대상 수.
func chain_bonus() -> int:
	return 2 * fx(&"mg_conduct")


func on_skill(skill: SkillData) -> void:
	if skill.id == &"frost_nova" and fx(&"mg_icearmor"):
		player.add_shield(player.max_health * 0.18)


func modify_hit(info: DamageInfo, target: Combatant) -> void:
	if fx(&"mg_shatter") and target.statuses.chill >= SHATTER_CHILL:
		info.amount *= 1.35
		if target.statuses.frozen:
			info.label = "분쇄"
	if info.element == AttackData.Element.FIRE and not info.is_proc and fx(&"mg_combust") and target.statuses.is_burning():
		info.amount += target.statuses.consume_burn() * 1.6
		info.label = "연소"


func on_hit(info: DamageInfo, target: Combatant, _dealt: float) -> void:
	if info.element == AttackData.Element.LIGHTNING and fx(&"mg_overload"):
		gain(3.0)
		_overload = 4.0
	if info.is_proc or info.attack == null or not data.combo.has(info.attack):
		return
	gain(HIT_MANA)
	if fx(&"mg_frost"):
		target.statuses.add_chill(0.16 * fx(&"mg_frost"))
	if fx(&"mg_static"):
		_casts += 1
		if _casts >= 4:
			_casts = 0
			player.boon_effects.arc_from(player.global_position, target, 3, 0.8)


func on_kill(who: Enemy, _info: DamageInfo) -> void:
	if fx(&"mg_shatter") and who.statuses.frozen:
		blast(who.global_position, 3.2, 1.4, Color(0.5, 0.8, 1.0), AttackData.Element.ICE, 0.4)
