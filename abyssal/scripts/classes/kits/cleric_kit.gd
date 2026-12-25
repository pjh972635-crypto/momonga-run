extends ClassKit
## 성직자 - 신성력: 때려서 모으고, 심판의 고리로 피해와 회복을 함께 낸다.

const HIT_GAIN := 6.0
const RING_COST := 35.0
const RING_HEAL := 0.07
const UNDEAD_BONUS := 0.25
const REGEN_STEP := 3.0

var zone: SkillZone
var _atoning := false
const PILLAR_STEP := 1.5
const ANGEL_STEP := 5.0
const TOLL_DELAY := 1.0
const TOLL_POWER := 0.6

var _regen := 0.0
var _pillar := 0.0
var _angel := 0.0
var _ever := 0.0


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
	if fx(&"cl_bell"):
		get_tree().create_timer(TOLL_DELAY, false, true).timeout.connect(_toll)


## 울리는 종: 심판의 고리가 서 있는 자리에서 한 번 더 울린다.
func _toll() -> void:
	if not is_instance_valid(player) or player.is_dead:
		return
	var ring := data.secondary
	Vfx.beam(player.global_position, ring.trail_color, 1.4)
	Sfx.play(ring.release_sound, -8.0)
	blast(&"cl_bell", player.global_position, ring.aoe_radius, ring.damage_mult * TOLL_POWER, ring.trail_color, AttackData.Element.HOLY, 20.0)


func damage_multiplier() -> float:
	return 1.18 if fused(&"cl_ever") and player.shield > 0.0 else 1.0


func tick(dt: float) -> void:
	if fused(&"cl_pillar") and is_instance_valid(zone):
		_pillar += dt
		if _pillar >= PILLAR_STEP:
			_pillar = 0.0
			for target in enemies_near(zone.global_position, zone.radius()):
				Vfx.beam(target.global_position, Color(1.0, 0.88, 0.5))
				player.boon_effects.strike(target, 1.1, AttackData.Element.HOLY, 0.0, &"x:cl_pillar")
	if fused(&"cl_ever") and player.shield > 0.0:
		_ever += dt
		if _ever >= 1.0:
			_ever -= 1.0
			player.heal(player.max_health * 0.01)
	if fx(&"cl_angel"):
		_angel += dt
		if _angel >= ANGEL_STEP and enemies_near(player.global_position, 9.0):
			_angel = 0.0
			Vfx.beam(player.global_position, Color(1.0, 0.95, 0.75), 2.4)
			blast(&"cl_angel", player.global_position, 5.0, 1.8, Color(1.0, 0.9, 0.55), AttackData.Element.HOLY)
			player.heal(player.max_health * 0.04)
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


func on_hit(info: DamageInfo, target: Combatant, dealt: float) -> void:
	if info.element == AttackData.Element.HOLY and fused(&"cl_atone") and not _atoning:
		# 회복이 자비의 심판을 부르고 그 피해가 다시 회복을 부르지 않게 한다.
		_atoning = true
		player.heal(dealt * 0.03)
		_atoning = false
	if info.is_proc or info.attack == null or not data.combo.has(info.attack):
		return
	gain(HIT_GAIN)
	if fx(&"cl_smite") and info.attack == data.combo.back():
		blast(&"cl_smite", target.global_position, 2.6, 0.9 * fx(&"cl_smite"), Color(1.0, 0.88, 0.5), AttackData.Element.HOLY)


func on_kill(_who: Enemy, info: DamageInfo) -> void:
	if fx(&"cl_wrath") and info.element == AttackData.Element.HOLY:
		gain(12.0)
		refund(&"divine_wrath", 2.5)


func on_heal(amount: float) -> void:
	if fx(&"cl_mercy") and amount >= 1.0:
		for target in enemies_near(player.global_position, 4.5):
			player.boon_effects.strike(target, amount * 2.0 / player.attack_power, AttackData.Element.HOLY, 0.0, &"cl_mercy")


func on_overheal(amount: float) -> void:
	if fx(&"cl_brim"):
		player.add_shield(amount)


func on_shield_broken() -> void:
	if fx(&"cl_martyr"):
		blast(&"cl_martyr", player.global_position, 4.2, 2.6, Color(1.0, 0.9, 0.55), AttackData.Element.HOLY)
