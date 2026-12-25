extends ClassKit
## 마도사 - 마나: 스킬의 연료. 저절로 차고, 기본 공격이 맞으면 더 빨리 찬다.

const REGEN := 7.0
const HIT_MANA := 4.0
const WAVE_COST := 18.0
const SHATTER_CHILL := 0.35
const TWIN_EVERY := 3
const TWIN_DELAY := 0.4

var _casts := 0
var _twin := 0
var _overload := 0.0


func start_value() -> float:
	return maximum


func tick(dt: float) -> void:
	_overload = maxf(0.0, _overload - dt)
	if value < maximum:
		gain(REGEN * dt)


func status_text() -> String:
	if _overload > 0.0:
		return "과부하"
	return "쌍둥이 별 %d / %d" % [_twin, TWIN_EVERY] if fx(&"mg_twincast") else ""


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
	if fx(&"mg_trinity"):
		_trinity.call_deferred()
	if fx(&"mg_twincast"):
		_twin += 1
		if _twin >= TWIN_EVERY:
			_twin = 0
			_cast_again(skill)
	if skill.id == &"frost_nova" and fx(&"mg_icearmor"):
		player.add_shield(player.max_health * 0.18)


## 쌍둥이 별: 같은 스킬이 한 박자 뒤에 저절로 한 번 더 나간다.
func _cast_again(skill: SkillData) -> void:
	var attack: AttackData = skill.scaled_attack(player.skill_ranks.get(skill.id, 0)).duplicate()
	attack.damage_mult *= 1.0 + player.stat(&"skill")
	tune_skill(skill, attack)
	await get_tree().create_timer(attack.windup + TWIN_DELAY, false, true).timeout
	if not is_instance_valid(player) or player.is_dead:
		return
	Vfx.class_burst(player.global_position, data)
	Sfx.play(attack.release_sound, -6.0)
	SkillRunner.release(player, skill, attack)


## 삼원소의 왕관: 가까운 적 셋에게 원소를 하나씩.
func _trinity() -> void:
	var foes := enemies_near(player.global_position, 10.0)
	foes.sort_custom(func(a: Combatant, b: Combatant) -> bool:
		return a.global_position.distance_squared_to(player.global_position) < b.global_position.distance_squared_to(player.global_position))
	var elements: Array[AttackData.Element] = [AttackData.Element.FIRE, AttackData.Element.ICE, AttackData.Element.LIGHTNING]
	for i in 3:
		if foes.is_empty() or player.is_dead:
			return
		var foe := foes[i % foes.size()]
		if not is_instance_valid(foe) or foe.is_dead:
			continue
		var color: Color = [Color(1.0, 0.45, 0.15), Color(0.5, 0.85, 1.0), Color(0.75, 0.6, 1.0)][i]
		Vfx.beam(foe.global_position, color)
		player.boon_effects.strike(foe, 1.8, elements[i], [1.0, 0.35, 0.0][i], &"mg_trinity")


func modify_hit(info: DamageInfo, target: Combatant) -> void:
	if info.element == AttackData.Element.LIGHTNING and fused(&"mg_super") and target.statuses.chill > 0.05:
		info.amount *= 1.6
		info.label = "초전도"
	if info.label == "융해" and fused(&"mg_steam"):
		blast(&"x:mg_steam", target.global_position, 3.0, 1.2, Color(0.95, 0.8, 0.85))
	elif info.label == "과전" and fused(&"mg_plasma"):
		blast(&"x:mg_plasma", target.global_position, 2.0, 0.6, Color(1.0, 0.55, 0.75))
	if fx(&"mg_shatter") and target.statuses.chill >= SHATTER_CHILL:
		info.amount *= 1.35
		if target.statuses.frozen:
			info.label = "분쇄"
	if info.element == AttackData.Element.FIRE and not info.is_proc and fx(&"mg_combust") and target.statuses.is_burning():
		info.amount += target.statuses.consume_burn() * 1.6
		info.label = "연소"


func on_hit(info: DamageInfo, target: Combatant, _dealt: float) -> void:
	if info.element == AttackData.Element.LIGHTNING:
		if fused(&"mg_plasma"):
			target.statuses.burn(player, player.attack_power * StatusEffects.BURN_RATIO, StatusEffects.BURN_TIME)
		if fused(&"mg_super") and target.statuses.chill > 0.05:
			target.statuses.add_chill(0.2)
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
			player.boon_effects.arc_from(player.global_position, target, 3, 0.8, &"mg_static")


func on_kill(who: Enemy, _info: DamageInfo) -> void:
	if fx(&"mg_shatter") and who.statuses.frozen:
		blast(&"mg_shatter", who.global_position, 3.2, 1.4, Color(0.5, 0.8, 1.0), AttackData.Element.ICE, 0.4)
