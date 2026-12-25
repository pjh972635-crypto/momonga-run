extends ClassKit
## 사냥꾼 - 집중: 거리를 지키면 쌓이고 맞으면 흐트러진다. 조준 사격이 쓴다.

const SAFE_RANGE := 4.5
const SAFE_GAIN := 9.0
const HIT_GAIN := 5.0
const HURT_LOSS := 25.0
const AIM_COST := 40.0
const STEADY := 50.0
const STAR_ARROWS := 12
const MARK_TIME := 6.0

var marked: Combatant
var _mark_left := 0.0
var _shots := 0
var _safe := false
var _check := 0.0


func status_text() -> String:
	if value >= maximum and fx(&"ra_focus"):
		return "멈춘 숨"
	return "정밀 +15%" if value >= STEADY else ""


func unlocks(skill: SkillData) -> bool:
	return skill.id == &"spirit_wolf" and fx(&"ra_pack") > 0


func _aim_cost() -> float:
	return AIM_COST - 12.0 * fx(&"ra_sniper")


func can_secondary() -> bool:
	return value >= _aim_cost()


func begin_secondary() -> AttackData:
	# 멈춘 숨: 가득 찬 집중은 쏘아도 흐트러지지 않는다. 맞기 전까지.
	if not fx(&"ra_focus") or value < maximum:
		spend(_aim_cost())
	return data.secondary


func tick(dt: float) -> void:
	_mark_left -= dt
	if _mark_left <= 0.0:
		marked = null
	_check -= dt
	if _check <= 0.0:
		_check = 0.2
		_safe = enemies_near(player.global_position, SAFE_RANGE).is_empty()
	if _safe and value < maximum:
		gain(SAFE_GAIN * dt)


func damage_multiplier() -> float:
	return 1.15 if value >= STEADY else 1.0


func tune_skill(_skill: SkillData, attack: AttackData) -> void:
	if fx(&"ra_powder") and attack.explode_radius > 0.0:
		attack.explode_radius *= 1.0 + 0.25 * fx(&"ra_powder")
		attack.damage_mult *= 1.0 + 0.25 * fx(&"ra_powder")


## 기본 사격의 변형. 능력에 따라 관통/다발/폭발 화살이 된다.
func shape_shot(attack: AttackData) -> AttackData:
	if not data.combo.has(attack):
		return attack
	var shot: AttackData = attack.duplicate()
	_shots += 1
	shot.pierce += fx(&"ra_pierce")
	if fx(&"ra_multi"):
		shot.projectile_count += 2 * fx(&"ra_multi")
		shot.spread_deg = 14.0 * shot.projectile_count
		shot.damage_mult *= 0.6
	if fx(&"ra_tip") and _shots % 3 == 0:
		shot.explode_radius = 2.2 * (1.0 + 0.25 * fx(&"ra_powder"))
		shot.damage_mult *= 1.2 * (1.0 + 0.25 * fx(&"ra_powder"))
		shot.trail_color = Color(1.0, 0.5, 0.15)
	if fx(&"ra_storm") and _shots % 6 == 0:
		_star_rain.call_deferred(shot)
	return shot


## 별의 화살비: 겨눈 화살은 그대로 두고 사방으로 열두 발을 더 쏜다.
func _star_rain(shot: AttackData) -> void:
	if player.is_dead:
		return
	for i in STAR_ARROWS:
		var dir := player.forward().rotated(Vector3.UP, TAU * i / STAR_ARROWS)
		var arrow := Projectile.launch(player.get_parent(), player, shot, shot.projectile_model, dir, MeleeQuery.ENEMY)
		arrow.is_proc = true
		for light in arrow.find_children("*", "OmniLight3D", false, false):
			light.queue_free()
	Vfx.explosion(player.global_position, 2.2, Color(1.0, 0.85, 0.5))
	Sfx.play(&"arrow_wall", -8.0)


func on_projectile(shot: Projectile, _attack: AttackData) -> void:
	shot.pierce_gain = 1.0 + 0.2 * fx(&"ra_pierce")
	if fx(&"ra_cluster"):
		shot.exploded.connect(func(pos: Vector3) -> void:
			for i in 3:
				var at := pos + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 3.0 + randf()) * 1.8
				get_tree().create_timer(0.18 + 0.09 * i, false, true).timeout.connect(
					blast.bind(&"ra_cluster", at * Vector3(1, 0, 1), 1.7, 0.55, Color(1.0, 0.55, 0.2))))


func modify_hit(info: DamageInfo, target: Combatant) -> void:
	if target == marked:
		info.amount *= 1.2
	if fx(&"ra_sniper") and target.global_position.distance_to(player.global_position) > 7.0:
		info.amount *= 1.0 + 0.25 * fx(&"ra_sniper")
	# 덫에 묶인 적은 급소가 드러난다.
	if target.statuses.is_held() and info.attack and info.attack.id == data.secondary.id:
		info.make_crit(player.crit_mult)
		info.label = "급소"


func on_hit(info: DamageInfo, target: Combatant, _dealt: float) -> void:
	if info.is_proc or info.attack == null:
		return
	if info.attack.id == data.combo[0].id:
		gain(HIT_GAIN)
	if info.attack.id == data.combo[0].id and fused(&"ra_sear"):
		blast(&"x:ra_sear", target.global_position, 1.6, 0.4, Color(1.0, 0.55, 0.2))
	if info.attack.id == data.secondary.id and fused(&"ra_hunt"):
		player.boon_effects.strike(target, 1.2, AttackData.Element.NONE, 0.0, &"x:ra_hunt")
		target.statuses.bleed(player, 2)
		Vfx.hit(target.global_position + Vector3.UP, player.forward(), true, Color(0.45, 0.95, 0.6))
	if info.attack.id == data.secondary.id and fx(&"ra_mark"):
		marked = target
		_mark_left = MARK_TIME


## 늑대가 문 자리.
func on_bite(target: Combatant) -> void:
	if fused(&"ra_hound"):
		blast(&"x:ra_hound", target.global_position, 2.0, 0.5, Color(1.0, 0.45, 0.2), AttackData.Element.FIRE, 1.0)


func on_hurt(_info: DamageInfo) -> void:
	spend(HURT_LOSS)
