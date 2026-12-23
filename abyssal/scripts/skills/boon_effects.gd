class_name BoonEffects
extends Node
## 특수 효과 해석기. 플레이어의 전투 사건을 듣고 보유한 효과를 발동한다.
## 여기서 만든 피해는 is_proc라 다른 효과를 다시 부르지 않는다.

const BURN_RATIO := 0.22
const BURN_TIME := 3.0
const CHAIN_RANGE := 5.5
const RIPOSTE_WINDOW := 3.0
const RAGE_MAX := 0.7
const KILL_HEAL := 4.0

var player: Player
var _riposte := 0.0


func _ready() -> void:
	player = get_parent()
	player.dodged.connect(_on_dodged)
	player.parried.connect(_on_parried)
	player.swung.connect(_on_swung)
	Events.hit_landed.connect(_on_hit)
	Events.combatant_died.connect(_on_death)


func _physics_process(delta: float) -> void:
	_riposte = maxf(0.0, _riposte - delta)


func stacks(effect: StringName) -> int:
	return player.effects.get(effect, 0)


func damage_multiplier() -> float:
	var multiplier := 1.0
	if stacks(&"rage"):
		multiplier += RAGE_MAX * stacks(&"rage") * (1.0 - player.health / player.max_health)
	if _riposte > 0.0:
		multiplier += 1.0 * stacks(&"riposte")
	return multiplier


func _on_hit(info: DamageInfo, target: Combatant, result: int, _dealt: float) -> void:
	if info.source != player or info.is_proc or result != DamageInfo.Result.HIT:
		return
	_riposte = 0.0
	if stacks(&"burn"):
		target.apply_burn(player, player.attack_power * BURN_RATIO * stacks(&"burn"), BURN_TIME)
	if info.is_crit:
		if stacks(&"chain"):
			_chain(target)
		if stacks(&"crit_cdr"):
			player.reduce_cooldowns(1.0 * stacks(&"crit_cdr"))


func _on_death(who: Combatant, info: DamageInfo) -> void:
	if who is not Enemy or info.source != player:
		return
	if stacks(&"kill_heal"):
		player.heal(KILL_HEAL * stacks(&"kill_heal"))
	if stacks(&"burn_explode") and who.is_burning():
		blast.call_deferred(who.global_position, 3.0, 1.3, Color(1.0, 0.45, 0.12), true)


func _on_dodged(from: Vector3) -> void:
	if not stacks(&"dodge_blast"):
		return
	Vfx.telegraph(null, from, Vfx.GroundShape.CIRCLE, Vector2.ONE * 5.0, 360, 0.3, Color(0.4, 0.7, 1.0))
	get_tree().create_timer(0.3, false, true).timeout.connect(blast.bind(from, 2.5, 1.0 * stacks(&"dodge_blast"), Color(0.45, 0.75, 1.0), false))


func _on_parried(_info: DamageInfo) -> void:
	if stacks(&"riposte"):
		_riposte = RIPOSTE_WINDOW
	if stacks(&"parry_nova"):
		blast.call_deferred(player.global_position, 3.8, 1.5 * stacks(&"parry_nova"), Color(0.6, 0.85, 1.0), false, 60.0)


func _on_swung(attack: AttackData, is_finisher: bool) -> void:
	if is_finisher and stacks(&"combo_wave"):
		var wave: AttackData = attack.duplicate()
		wave.damage_mult = 1.1 * stacks(&"combo_wave")
		wave.projectile_speed = 17.0
		wave.poise_damage = 15.0
		wave.knockback = 4.0
		wave.hitstop = 0.0
		var shot := Projectile.launch(player.get_parent(), player, wave, null, player.forward(), MeleeQuery.ENEMY)
		shot.make_wave(Color(1.0, 0.75, 0.4))


## 원형 광역 피해.
func blast(center: Vector3, radius: float, ratio: float, color: Color, burns: bool, poise := 20.0) -> void:
	if not is_inside_tree() or player.is_dead:
		return
	Vfx.explosion(center, radius, color)
	Sfx.play(&"explosion", -8.0)
	for target in MeleeQuery.targets_in_circle(player.get_world_3d(), center, radius, MeleeQuery.ENEMY):
		_proc(target, ratio, (target.global_position - center), poise)
		if burns and not target.is_dead:
			target.apply_burn(player, player.attack_power * BURN_RATIO, BURN_TIME)


func _chain(origin: Combatant) -> void:
	var from := origin
	var struck: Array[Combatant] = [origin]
	for i in 1 + stacks(&"chain"):
		var next: Combatant = null
		var best := CHAIN_RANGE
		for candidate in MeleeQuery.targets_in_circle(player.get_world_3d(), from.global_position, CHAIN_RANGE, MeleeQuery.ENEMY):
			var gap := candidate.global_position.distance_to(from.global_position)
			if not struck.has(candidate) and gap < best:
				best = gap
				next = candidate
		if next == null:
			return
		struck.append(next)
		Vfx.lightning(from.global_position + Vector3.UP * 1.1, next.global_position + Vector3.UP * 1.1)
		Sfx.play(&"zap", -8.0)
		_proc(next, 0.7, next.global_position - from.global_position, 12.0)
		from = next


func _proc(target: Combatant, ratio: float, dir: Vector3, poise: float) -> void:
	var info := DamageInfo.new()
	info.source = player
	info.is_proc = true
	info.kind = DamageInfo.Kind.AREA
	info.amount = player.attack_power * ratio * damage_multiplier()
	info.direction = (dir * Vector3(1, 0, 1)).normalized()
	info.hit_position = target.global_position + Vector3.UP
	info.knockback = 4.0
	info.poise_damage = poise
	target.receive_hit(info)
