extends ClassKit
## 그림자기사 - 어둠: 모아서 그림자를 떼어 놓는다. 그림자는 칼질을 되풀이하고 언제든 자리를 바꾼다.

const HIT_GAIN := 7.0
const KILL_GAIN := 12.0
const CALL_COST := 25.0
const LIFE := 8.0
const ECHO := 0.4
const SWAP_RANGE := 13.0
const MAIL_SHIELD := 0.22
const MOON_AT := 60.0
const LEGION_WAIT := 18.0
const LEGION_TIME := 6.0
const BLINK_TIME := 2.0

var shades: Array[Shade] = []
var _swapping := false
var _swing_paid := false
var _mail := 0.0
var _legion := 0.0
## 자리를 바꾼 뒤 그림자가 온전한 세기로 베는 시간.
var _blink := 0.0


## 자리를 바꿀 수 있는 그림자. 벽이나 닫힌 문 너머로는 넘어가지 못한다.
func partner() -> Shade:
	_sweep()
	for shade in shades:
		if shade.summoned and shade.global_position.distance_to(player.global_position) < SWAP_RANGE and MeleeQuery.has_line_of_sight(player.get_world_3d(), player.global_position, shade.global_position):
			return shade
	return null


func _sweep() -> void:
	shades.assign(shades.filter(func(s: Variant) -> bool: return is_instance_valid(s) and not s.is_queued_for_deletion()))


func status_text() -> String:
	if partner():
		return "우클릭: 자리 바꾸기 %.0f초" % ceilf(partner().left())
	return "우클릭: 그림자 부르기" if value >= CALL_COST else ""


func can_secondary() -> bool:
	return value >= CALL_COST or partner() != null


func begin_secondary() -> AttackData:
	_swapping = partner() != null
	if _swapping:
		return data.secondary
	spend(CALL_COST)
	# 부를 때는 그림자가 나타난 자리만 벤다.
	var attack: AttackData = data.secondary.duplicate()
	attack.kind = AttackData.Kind.GROUND_AOE
	attack.aoe_radius = 0.0
	return attack


func on_secondary(_attack: AttackData) -> void:
	if _swapping:
		_swap()
	else:
		_call()


func echo_power() -> float:
	return (1.0 if _blink > 0.0 else ECHO) * (1.0 + 0.25 * fx(&"sh_echo"))


func _call() -> void:
	for shade in shades:
		if is_instance_valid(shade):
			shade.fade()
	shades.clear()
	var spot := SkillRunner.ground_point(player, data.secondary)
	var way := (player.global_position - spot).normalized()
	# 적의 발밑이 아니라 바로 앞에 세운다.
	if spot.distance_to(player.global_position) > 1.6:
		spot += way * 1.1
	var spots: Array[Vector3] = [spot]
	if fx(&"sh_second"):
		var other := player.global_position * 2.0 - spot
		spots.append(other if MeleeQuery.has_line_of_sight(player.get_world_3d(), player.global_position, other) else player.global_position)
	for at in spots:
		var shade := Shade.rise(player, at, LIFE + 3.0 * fx(&"sh_linger"), true)
		shades.append(shade)
		shade.perform(data.secondary, null, 0.0)


func _swap() -> void:
	var shade := partner()
	if shade == null:
		return
	var here := player.global_position
	var there := shade.global_position
	Vfx.dust(here, 14, Color(data.fx_color, 0.5))
	Vfx.dust(there, 14, Color(data.fx_color, 0.5))
	if fx(&"sh_blink"):
		_blink = BLINK_TIME
	player.warp_to(there)
	shade.move_to(here)
	shade.perform(data.secondary, null, 0.0)
	Sfx.play(&"dodge", -3.0)
	if fx(&"sh_veil"):
		player.add_shield(player.max_health * 0.09 * fx(&"sh_veil"))
	if fused(&"sh_night"):
		Vfx.lightning(here + Vector3.UP, there + Vector3.UP)
		var along := there - here
		for target in enemies_near((here + there) * 0.5, along.length() * 0.5 + 1.2):
			var near := Geometry3D.get_closest_point_to_segment(target.global_position, here, there)
			if near.distance_to(target.global_position) < 1.3:
				Vfx.hit(target.global_position + Vector3.UP, along.normalized(), true, data.fx_color)
				player.boon_effects.strike(target, 2.0, AttackData.Element.NONE, 0.0, &"x:sh_night")


# --- 배율과 사건 ---

func damage_multiplier() -> float:
	var power := 1.0
	if fx(&"sh_moon") and value >= MOON_AT:
		power += 0.18 * fx(&"sh_moon")
	if fused(&"sh_dread") and player.shield > 0.0:
		power *= 1.2
	return power


func tick(dt: float) -> void:
	_legion = maxf(0.0, _legion - dt)
	_blink = maxf(0.0, _blink - dt)
	if _mail > 0.0:
		_mail -= dt
		if _mail <= 0.0 or player.shield <= 0.0:
			_end_mail()
	if fx(&"sh_legion") and value >= maximum and _legion <= 0.0 and enemies_near(player.global_position, 10.0):
		_legion = LEGION_WAIT
		Events.toast.emit("그림자 군단", null, data.fx_color)
		_sweep()
		for i in 3:
			var spot := player.global_position + player.forward().rotated(Vector3.UP, TAU * (i + 0.5) / 3.0) * 2.4
			if MeleeQuery.has_line_of_sight(player.get_world_3d(), player.global_position, spot):
				shades.append(Shade.rise(player, spot, LEGION_TIME, false))


func on_swing(attack: AttackData, finisher: bool) -> void:
	_swing_paid = false
	if finisher and fx(&"sh_moonrise") and value >= MOON_AT:
		_moonrise()
	_sweep()
	for shade in shades:
		shade.perform(attack, null, attack.windup * 0.6)


## 떠오르는 달: 마무리 칼질이 초승달을 날려 보낸다.
func _moonrise() -> void:
	var moon := AttackData.new()
	moon.id = &"moonrise"
	moon.damage_mult = 1.2
	moon.projectile_speed = 17.0
	moon.projectile_radius = 0.8
	moon.max_range = 11.0
	moon.pierce = 9
	moon.knockback = 4.0
	moon.poise_damage = 18.0
	moon.hitstop = 0.0
	moon.trail_color = data.fx_color
	var shot := Projectile.launch(player.get_parent(), player, moon, null, player.forward(), MeleeQuery.ENEMY)
	shot.make_crescent(moon.trail_color, 1.0)
	shot.is_proc = true


func on_skill(skill: SkillData) -> void:
	if skill.kind == SkillData.Kind.KIT:
		return
	if skill.id == &"pitch_verdict" and fx(&"sh_fall"):
		gain(40.0)
	_sweep()
	var attack := skill.scaled_attack(player.skill_ranks.get(skill.id, 0))
	for shade in shades:
		shade.perform(attack, skill, attack.windup)


func paint_shot(shot: Projectile, attack: AttackData) -> void:
	shot.make_crescent(attack.trail_color, attack.projectile_radius)


func tune_skill(skill: SkillData, attack: AttackData) -> void:
	if skill.id == &"pitch_verdict":
		attack.damage_mult *= 1.0 + 0.3 * fx(&"sh_fall")


func on_hit(info: DamageInfo, _target: Combatant, dealt: float) -> void:
	if info.is_proc or info.attack == null or not data.combo.has(info.attack):
		return
	if not _swing_paid:
		_swing_paid = true
		gain(HIT_GAIN + (4.0 if fused(&"sh_dread") and player.shield > 0.0 else 0.0))
	if fx(&"sh_feast"):
		player.heal(dealt * 0.025 * fx(&"sh_feast"))


## 그림자의 칼이 맞았다.
func on_echo(dealt: float) -> void:
	if fused(&"sh_parasite"):
		player.heal(dealt * 0.05)


func on_shade_gone(at: Vector3) -> void:
	if fx(&"sh_linger"):
		blast(&"sh_linger", at, 3.0, 1.6 * fx(&"sh_linger"), data.fx_color)


func on_kill(_who: Enemy, _info: DamageInfo) -> void:
	gain(KILL_GAIN * (1.0 + fx(&"sh_hunger")))
	if fx(&"sh_hunger"):
		player.heal(player.max_health * 0.03 * fx(&"sh_hunger"))


func cast(skill: SkillData, attack: AttackData) -> void:
	SkillRunner.slam(player, attack)
	player.visual.flash(attack.trail_color, 0.9)
	player.add_shield(player.max_health * MAIL_SHIELD)
	player.add_buff(skill.id, skill.display_name, skill.magnitude, skill.buff_mods)
	_mail = skill.magnitude
	ShadeMail.wrap(player, skill.magnitude)


func _end_mail() -> void:
	_mail = 0.0
	if fx(&"sh_umbra"):
		blast(&"sh_umbra", player.global_position, 4.0, 2.2 * fx(&"sh_umbra"), data.fx_color)


func on_shield_broken() -> void:
	if _mail > 0.0:
		_end_mail()
