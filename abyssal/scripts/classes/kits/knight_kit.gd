extends ClassKit
## 기사 - 반격력: 방어로 쌓고 방패 반격으로 터뜨린다.

const COUNTER_POWER := 0.65
const AEGIS_RATIO := 0.08
const MOMENTUM_TIME := 3.0

const COVER_REST := 0.5

var squire: Squire

const MIRROR_RATE := 1.5
const MIRROR_CAP := 2.5
const AVATAR_STEP := 0.8
const RETURN_MAX := 2

var _momentum := 0.0
var _stomp := 0.0
var _lance := 0
## 이번 반격으로 되돌아온 반격력.
var _returned := 0
var _cover_rest := 0.0


func status_text() -> String:
	return "방어 중 좌클릭: 반격" if value >= 1.0 else ""


func begin_secondary() -> AttackData:
	var attack: AttackData = data.secondary.duplicate()
	var charges := int(value)
	_lance = charges
	_returned = 0
	if charges > 0:
		attack.damage_mult *= 1.0 + COUNTER_POWER * charges
		attack.arc_deg = minf(360.0, attack.arc_deg + 40.0 * charges)
		attack.reach += 0.25 * charges
		attack.trail_color = Color(1.0, 0.8, 0.4)
		attack.shake = 0.5
		if charges >= 3 and fx(&"kn_judge"):
			attack.kind = AttackData.Kind.GROUND_AOE
			attack.aoe_radius = 4.0
			attack.damage_mult *= 1.3
		spend(charges)
	return attack


## 폭풍 반격: 실은 반격력만큼 강한 검기.
func on_secondary(attack: AttackData) -> void:
	if not fused(&"kn_lance") or _lance == 0:
		return
	var wave := AttackData.new()
	wave.id = &"fusion_lance"
	wave.damage_mult = 0.7 + 0.45 * _lance
	wave.projectile_speed = 19.0
	wave.projectile_radius = 0.9
	wave.max_range = 11.0
	wave.pierce = 9
	wave.knockback = 6.0
	wave.poise_damage = 25.0
	wave.hitstop = 0.0
	wave.trail_color = attack.trail_color
	var shot := Projectile.launch(player.get_parent(), player, wave, null, player.forward(), MeleeQuery.ENEMY)
	shot.make_wave(Color(1.0, 0.78, 0.35))
	shot.is_proc = true


func on_guarded(info: DamageInfo, perfect: bool) -> void:
	if fused(&"kn_mirror"):
		blast(&"x:kn_mirror", player.global_position, 3.2, minf(info.amount * MIRROR_RATE / player.attack_power, MIRROR_CAP), Color(0.55, 0.8, 1.0))
	if perfect:
		value = maximum if fx(&"kn_counter") else minf(maximum, value + 2.0)
	else:
		value = minf(maximum, value + 1.0)
	changed.emit()
	if fx(&"kn_aegis"):
		var amount := player.max_health * AEGIS_RATIO * fx(&"kn_aegis")
		player.add_shield(amount)
		if is_instance_valid(squire) and not squire.is_dead:
			squire.mend(amount)


## 동료를 대신 막아도 반격력이 쌓인다.
func on_covered(ally: Combatant) -> void:
	if _cover_rest > 0.0:
		return
	_cover_rest = COVER_REST
	value = minf(maximum, value + 1.0)
	changed.emit()
	Vfx.lightning(player.global_position + Vector3.UP, ally.global_position + Vector3.UP)
	Sfx.play(&"block", -8.0)


func _exit_tree() -> void:
	if is_instance_valid(squire):
		squire.queue_free()


## 철벽 수호자가 완성되면 수습 기사가 합류한다.
func _muster() -> void:
	var wanted := &"bulwark" in player.active_builds and not player.is_dead
	if wanted and not is_instance_valid(squire):
		squire = Squire.summon(player)
	elif not wanted and is_instance_valid(squire) and not player.is_dead:
		squire.queue_free()
		squire = null


func tick(dt: float) -> void:
	maximum = data.power_max + fx(&"kn_counter")
	_momentum = maxf(0.0, _momentum - dt)
	_cover_rest = maxf(0.0, _cover_rest - dt)
	_muster()
	if fx(&"kn_avatar") and player.state == Player.State.GUARD:
		_stomp += dt
		if _stomp >= AVATAR_STEP:
			_stomp = 0.0
			blast(&"kn_avatar", player.global_position, 4.0, 0.9, Color(1.0, 0.82, 0.45))


func damage_multiplier() -> float:
	var bonus := 0.0
	if _momentum > 0.0:
		bonus += 0.25 * fx(&"kn_momentum")
	if player.shield > 0.0 and fx(&"kn_fortress"):
		bonus += 0.2
	return 1.0 + bonus


func taken_multiplier() -> float:
	return 0.75 if player.shield > 0.0 and fx(&"kn_fortress") else 1.0


func guard_cost_multiplier() -> float:
	return 0.0 if fx(&"kn_avatar") else 1.0 - 0.3 * fx(&"kn_bastion")


func on_dodge(_from: Vector3) -> void:
	_momentum = MOMENTUM_TIME


func on_skill(skill: SkillData) -> void:
	if skill.id == &"shield_charge":
		_momentum = MOMENTUM_TIME
		if fx(&"kn_shock"):
			get_tree().create_timer(0.45, false, true).timeout.connect(func() -> void:
				blast(&"kn_shock", player.global_position + player.forward() * 1.2, 3.4, 1.4 * fx(&"kn_shock"), Color(0.6, 0.8, 1.0)))


func modify_hit(info: DamageInfo, target: Combatant) -> void:
	# 자세가 무너진 적에게 심판의 일격이 더 아프다.
	if info.attack and info.attack.id == &"skill_judgement" and target is Enemy and target.state == Enemy.State.STAGGER:
		info.amount *= 1.35
		info.label = "분쇄"


func on_hit(info: DamageInfo, target: Combatant, _dealt: float) -> void:
	if info.attack and info.attack.id == data.secondary.id and not info.is_proc and _lance > 0 and _returned < RETURN_MAX and fx(&"kn_return"):
		_returned += 1
		value = minf(maximum, value + 1.0)
		changed.emit()
		Vfx.lightning(target.global_position + Vector3.UP, player.global_position + Vector3.UP)
	if info.attack and info.attack.id == &"skill_shield_charge" and fused(&"kn_ram"):
		target.statuses.hold(1.0)
		player.add_shield(player.max_health * 0.05)
	if info.attack and info.attack.id == &"skill_shield_charge" and fx(&"kn_breakthrough"):
		refund(&"shield_charge", 1.2 * fx(&"kn_breakthrough"))
