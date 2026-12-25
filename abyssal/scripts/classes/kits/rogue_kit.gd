extends ClassKit
## 도적 - 연계: 타격과 회피로 쌓아 빨라지고, 급소 찌르기로 한 번에 쓴다.

const POINT_HASTE := 0.04
const POINT_CRIT := 0.03
const IDLE_LIMIT := 4.0
const FINISH_POWER := 0.6
const EVADE_POINTS := 2.0

const AMBUSH_TIME := 3.0
const RAIN_KNIVES := 5

var _idle := 0.0
var _ambush := 0.0
var _full := false
var _swing_paid := false


func status_text() -> String:
	return "우클릭: 급소 찌르기" if value >= maximum else ""


func can_secondary() -> bool:
	return value >= 1.0


func begin_secondary() -> AttackData:
	var attack: AttackData = data.secondary.duplicate()
	attack.damage_mult *= 1.0 + FINISH_POWER * value
	_full = value >= maximum
	if value >= maximum:
		attack.shake = 0.5
		if fx(&"rg_execute"):
			attack.breaks_armor = true
	spend(value)
	return attack


## 천 개의 그림자: 둘레의 모든 적을 함께 찌른다.
func on_secondary(_attack: AttackData) -> void:
	if not fx(&"rg_thousand") or not _full:
		return
	for target in enemies_near(player.global_position, 6.0):
		Vfx.hit(target.global_position + Vector3.UP, Vector3.UP, true, Color(0.7, 0.4, 1.0))
		player.boon_effects.strike(target, 2.5, AttackData.Element.NONE, 0.0, &"rg_thousand")
	Vfx.explosion(player.global_position, 6.0, Color(0.5, 0.25, 0.9))


func on_dodge(from: Vector3) -> void:
	if not fused(&"rg_mist"):
		return
	blast(&"x:rg_mist", from, 2.6, 0.8, Color(0.85, 0.15, 0.35))
	for target in enemies_near(from, 2.6):
		target.statuses.bleed(player, 2)


func tick(dt: float) -> void:
	_ambush = maxf(0.0, _ambush - dt)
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
	if _ambush > 0.0:
		_ambush = 0.0
		info.make_crit(player.crit_mult)
		info.amount *= 1.8
		info.label = "그림자 처형"
	if info.attack == null:
		return
	var finisher := info.attack.id == data.secondary.id
	if finisher:
		info.amount *= 1.0 + 0.1 * target.statuses.bleed_stacks
		if fx(&"rg_execute") and info.attack.breaks_armor:
			info.make_crit(player.crit_mult)
	if fused(&"rg_vein") and target.statuses.bleed_stacks > 0 and info.is_crit:
		info.amount *= 1.25
	var behind := target.forward().dot(info.direction) > 0.3
	if fx(&"rg_assassin") and (behind or target.health >= target.max_health * 0.8):
		info.make_crit(player.crit_mult)
		info.amount *= 1.0 + 0.25 * fx(&"rg_assassin")
		info.label = "암살"


func on_hit(info: DamageInfo, target: Combatant, dealt: float) -> void:
	if info.is_proc or info.attack == null:
		return
	_idle = 0.0
	if info.is_crit and fused(&"rg_vein"):
		target.statuses.bleed(player, 2)
	if info.attack.id != data.secondary.id and not _swing_paid:
		_swing_paid = data.combo.has(info.attack)
		gain(1.0)
	if data.combo.has(info.attack) and fx(&"rg_serrate"):
		target.statuses.bleed(player, fx(&"rg_serrate"))
	if fx(&"rg_scent") and target.statuses.bleed_stacks > 0:
		player.heal(dealt * 0.04 * fx(&"rg_scent"))
	if fx(&"rg_hemorrhage") and target.statuses.bleed_stacks >= StatusEffects.BLEED_MAX:
		var burst := target.statuses.consume_bleed()
		blast(&"rg_hemorrhage", target.global_position, 2.2, 1.2 + burst / player.attack_power, Color(0.9, 0.12, 0.15))


## 칼비: 흘려낸 순간 단검이 부채꼴로 나간다. 가까운 적이 있으면 그쪽으로.
func _knife_rain() -> void:
	if player.is_dead:
		return
	var blade: AttackData = data.skills[1].attack.duplicate()
	blade.id = &"knife_rain"
	blade.damage_mult = 0.7
	var way := player.forward()
	var nearest := INF
	for target in enemies_near(player.global_position, blade.max_range):
		var gap := (target.global_position - player.global_position) * Vector3(1, 0, 1)
		if gap.length() > 0.1 and gap.length() < nearest:
			nearest = gap.length()
			way = gap.normalized()
	for i in RAIN_KNIVES:
		var knife := Projectile.launch(player.get_parent(), player, blade, blade.projectile_model, way.rotated(Vector3.UP, deg_to_rad(8.0 * (i - (RAIN_KNIVES - 1) * 0.5))), MeleeQuery.ENEMY)
		knife.is_proc = true
	Sfx.play(&"swing", -5.0, 0.15)


func on_kill(_who: Enemy, info: DamageInfo) -> void:
	if fx(&"rg_execute") and info.attack and info.attack.id == data.secondary.id:
		gain(3.0)
	if fx(&"rg_shadow"):
		refund(&"shadow_strike", 99.0)


func on_evade(_info: DamageInfo) -> void:
	_idle = 0.0
	gain(EVADE_POINTS)
	if fused(&"rg_ambush"):
		_ambush = AMBUSH_TIME
	if fx(&"rg_knives"):
		_knife_rain.call_deferred()
	if fx(&"rg_afterimage"):
		Decoy.spawn(player, player.global_position - player.forward() * 1.5, 2.5)
