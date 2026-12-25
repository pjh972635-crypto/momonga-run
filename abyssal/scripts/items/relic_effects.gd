class_name RelicEffects
extends Node
## 유물의 고유 효과. BoonEffects와 같은 사건을 듣고, 피해는 그쪽의 도구로 준다.

const CHILLED_BONUS := 0.18
const LOW_HEALTH := 0.3
const CROWN_WAIT := 40.0
const HORN_WAIT := 4.0
const EMBER_WAIT := 3.0
const PEARL_WAIT := 9.0
const PEARL_CUT := 0.6
const STILL_TIME := 0.35
const STILL_POWER := 0.2
const CONCH_HITS := 5
const ECHO_CHANCE := 0.25
const SUN_WAIT := 2.5
const GEAR_STEP := 0.03
const GEAR_MAX := 8
const GEAR_TIME := 3.0
const SEED_CALM := 3.0
const SEED_HEAL := 0.015
const STAR_WAIT := 5.0
const NAME_POWER := 0.25
const NAME_GUARD := 0.12
const NAME_LINE := 0.8
const BRUSH_HITS := 6
const BRUSH_REACH := 8.0
const BRUSH_POWER := 1.1
const STAMP_LINE := 0.7
const STAMP_POWER := 0.25
const WORLDS: Array[AttackData.Element] = [AttackData.Element.FIRE, AttackData.Element.ICE, AttackData.Element.LIGHTNING, AttackData.Element.POISON]

var player: Player
## 유물 id -> 남은 대기시간
var waits := {}
var hourglass_spent := false
var pearl_ready := false

var _hits := 0
var _strokes := 0
var _still := 0.0
## 톱니가 맞물린 횟수.
var gear := 0
var _gear_left := 0.0
var _calm := 0.0
var _world := 0


func _ready() -> void:
	player = get_parent()
	Events.hit_landed.connect(_on_hit)
	Events.combatant_died.connect(_on_death)


func has(effect: StringName) -> bool:
	return player.effects.has(effect)


func _spend(effect: StringName, seconds: float) -> bool:
	if not has(effect) or waits.get(effect, 0.0) > 0.0:
		return false
	waits[effect] = seconds
	return true


func _physics_process(delta: float) -> void:
	for effect: StringName in waits:
		waits[effect] = maxf(0.0, waits[effect] - delta)
	_still = _still + delta if player.velocity.length() < 0.4 else 0.0
	player.statuses.immune_to_chill = has(&"relic_ember")
	_gear_left -= delta
	if _gear_left <= 0.0:
		gear = 0
	_calm += delta
	if _calm > SEED_CALM and has(&"relic_seed") and not player.is_dead and player.health < player.max_health:
		player.heal(player.max_health * SEED_HEAL * delta)
	if has(&"relic_first_star") and waits.get(&"relic_first_star", 0.0) <= 0.0:
		_fall_star()
	if not has(&"relic_pearl"):
		pearl_ready = false
	elif not pearl_ready and _spend(&"relic_pearl", PEARL_WAIT):
		pearl_ready = true


func is_rooted() -> bool:
	return has(&"relic_anchor") and _still >= STILL_TIME


func damage_multiplier() -> float:
	var bonus := STILL_POWER if is_rooted() else 0.0
	bonus += GEAR_STEP * gear
	if has(&"relic_name") and player.health >= player.max_health * NAME_LINE:
		bonus += NAME_POWER
	return 1.0 + bonus


func against(target: Combatant) -> float:
	var bonus := CHILLED_BONUS if has(&"relic_frostheart") and target.statuses.chill > 0.05 else 0.0
	if has(&"relic_stamp") and target.health >= target.max_health * STAMP_LINE:
		bonus += STAMP_POWER
	return 1.0 + bonus


func taken_multiplier() -> float:
	var cut := STILL_POWER if is_rooted() else 0.0
	if has(&"relic_name") and player.health < player.max_health * NAME_LINE:
		cut += NAME_GUARD
	return 1.0 - cut


## 진주막이 있으면 이번 피해를 줄인다.
func absorb(dealt: float) -> float:
	if not pearl_ready or dealt < 1.0:
		return dealt
	pearl_ready = false
	waits[&"relic_pearl"] = PEARL_WAIT
	Vfx.explosion(player.global_position, 1.3, Color(0.6, 1.0, 0.95))
	return dealt * (1.0 - PEARL_CUT)


func cheat_death() -> bool:
	if hourglass_spent or not has(&"relic_hourglass") or not Run.active:
		return false
	hourglass_spent = true
	player.endure(1.6)
	player.heal(player.max_health * 0.5)
	return true


func on_skill() -> void:
	if _spend(&"relic_sunstone", SUN_WAIT):
		player.boon_effects.blast.call_deferred(player.global_position, 3.6, 0.7, Color(1.0, 0.5, 0.15), AttackData.Element.FIRE, 1.0)
	if not has(&"relic_eye"):
		return
	for target in MeleeQuery.targets_in_circle(player.get_world_3d(), player.global_position, 6.5, MeleeQuery.ENEMY):
		if target is Enemy and target.data.rank < EnemyData.Rank.BOSS and not player.echo:
			var to := (player.global_position - target.global_position) * Vector3(1, 0, 1)
			if to.length() > 1.6:
				target.shove(to.normalized() * minf(to.length() * 6.0, 26.0))
	Vfx.explosion(player.global_position, 2.0, Color(0.6, 0.3, 1.0))


func on_hurt() -> void:
	_calm = 0.0
	if _spend(&"relic_ember", EMBER_WAIT):
		player.boon_effects.blast.call_deferred(player.global_position, 3.0, 0.6, Color(1.0, 0.45, 0.15), AttackData.Element.FIRE, 1.0)
	if player.health / player.max_health < LOW_HEALTH and _spend(&"relic_crown", CROWN_WAIT):
		player.boon_effects.blast.call_deferred(player.global_position, 5.0, 1.8, Color(1.0, 0.75, 0.35), AttackData.Element.NONE, 0.0, 90.0)


func _on_hit(info: DamageInfo, target: Combatant, result: int, _dealt: float) -> void:
	if info.source != player or info.is_proc or result != DamageInfo.Result.HIT or target is not Enemy:
		return
	if has(&"relic_gear"):
		gear = mini(gear + 1, GEAR_MAX)
		_gear_left = GEAR_TIME
	if has(&"relic_fang"):
		target.statuses.poison(player, 1)
	if has(&"relic_worlds"):
		_world = (_world + 1) % WORLDS.size()
		_imbue(target, WORLDS[_world])
	if has(&"relic_frostheart") and not player.echo:
		target.statuses.add_chill(0.12)
	if info.is_crit and _spend(&"relic_horn", HORN_WAIT):
		player.boon_effects.blast.call_deferred(target.global_position, 3.2, 0.7, Color(0.6, 0.88, 1.0), AttackData.Element.ICE, 0.6)
	if has(&"relic_conch"):
		_hits += 1
		if _hits >= CONCH_HITS:
			_hits = 0
			_tide(target)
	if has(&"relic_brush"):
		_strokes += 1
		if _strokes >= BRUSH_HITS:
			_strokes = 0
			_brush.call_deferred(target.global_position)
	if has(&"relic_echo") and randf() < ECHO_CHANCE:
		var tie := target.get_instance_id()
		get_tree().create_timer(0.28, false, true).timeout.connect(func() -> void:
			var again := instance_from_id(tie) as Combatant
			if again and not again.is_dead and not player.is_dead:
				Vfx.explosion(again.global_position, 0.9, Color(0.7, 0.35, 1.0))
				player.boon_effects.strike(again, 0.5))


## 표적을 꿰뚫는 획을 그어 줄 위의 적을 모두 벤다.
func _brush(through: Vector3) -> void:
	if player.is_dead:
		return
	var from := player.global_position * Vector3(1, 0, 1)
	var way := ((through - from) * Vector3(1, 0, 1)).normalized()
	if way.length() < 0.5:
		way = player.forward()
	var to := from + way * BRUSH_REACH
	Vfx.ink_cut(player.get_parent(), from, to)
	Sfx.play(&"swing_heavy", -8.0)
	for target in MeleeQuery.targets_in_circle(player.get_world_3d(), from + way * BRUSH_REACH * 0.5, BRUSH_REACH * 0.6, MeleeQuery.ENEMY):
		if InkStroke.across(from, to, target.global_position, 1.3):
			player.boon_effects.strike(target, BRUSH_POWER)


func _tide(target: Combatant) -> void:
	var wave := AttackData.new()
	wave.id = &"relic_tide"
	wave.damage_mult = 0.9
	wave.projectile_speed = 14.0
	wave.projectile_radius = 0.7
	wave.max_range = 9.0
	wave.pierce = 6
	wave.knockback = 9.0
	wave.poise_damage = 18.0
	wave.hitstop = 0.0
	var dir := (target.global_position - player.global_position) * Vector3(1, 0, 1)
	var shot := Projectile.launch(player.get_parent(), player, wave, null, dir.normalized(), MeleeQuery.ENEMY)
	shot.make_wave(Color(0.4, 1.0, 0.9))
	shot.is_proc = true
	Sfx.play(&"water_burst", -9.0)


func _on_death(who: Combatant, info: DamageInfo) -> void:
	if who is Enemy and info.source == player and has(&"relic_lantern"):
		_release_soul.call_deferred(who.global_position)
	if who is Enemy and has(&"relic_fang") and who.statuses.poison_stacks > 0:
		_spread_poison.call_deferred(who.global_position)


func _spread_poison(from: Vector3) -> void:
	if player.is_dead:
		return
	Vfx.explosion(from, 2.4, Color(0.6, 0.95, 0.25))
	for target in MeleeQuery.targets_in_circle(player.get_world_3d(), from, 3.4, MeleeQuery.ENEMY):
		if target is Enemy:
			target.statuses.poison(player, 2)


## 상태이상만 얹는다. 피해는 원래 타격이 이미 주었다.
func _imbue(target: Combatant, element: AttackData.Element) -> void:
	match element:
		AttackData.Element.FIRE: target.statuses.burn(player, player.attack_power * StatusEffects.BURN_RATIO, StatusEffects.BURN_TIME)
		AttackData.Element.ICE when not player.echo: target.statuses.add_chill(0.2)
		AttackData.Element.POISON: target.statuses.poison(player, 1)
		AttackData.Element.LIGHTNING: player.boon_effects.arc_from.call_deferred(target.global_position, target, 1, 0.35)


## 가까운 적 가운데 체력이 가장 많은 적에게 별을 떨어뜨린다.
func _fall_star() -> void:
	var best: Combatant = null
	for target in MeleeQuery.targets_in_circle(player.get_world_3d(), player.global_position, 11.0, MeleeQuery.ENEMY):
		if target is Enemy and target.is_targetable() and (best == null or target.health > best.health):
			best = target
	if best == null or not _spend(&"relic_first_star", STAR_WAIT):
		return
	player.boon_effects.blast.call_deferred(best.global_position, 1.8, 1.6, Color(1.0, 0.85, 0.5), AttackData.Element.NONE, 0.0, 30.0)
	Sfx.play(&"zap", -8.0)

func _release_soul(from: Vector3) -> void:
	if player.is_dead:
		return
	var nearest: Combatant = null
	for target in MeleeQuery.targets_in_circle(player.get_world_3d(), from, 8.0, MeleeQuery.ENEMY):
		if target is Enemy and target.is_targetable() and (nearest == null or from.distance_to(target.global_position) < from.distance_to(nearest.global_position)):
			nearest = target
	if nearest:
		player.boon_effects.arc_from(from, nearest, 1, 1.1)
