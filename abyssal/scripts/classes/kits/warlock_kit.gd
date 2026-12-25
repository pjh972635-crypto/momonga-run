extends ClassKit
## 흑마법사 - 저주: 겹겹이 걸어 갉아먹고, 모은 영혼으로 한꺼번에 거둔다. 악마는 체력으로 부른다.

const REAP_COST := 25.0
const REAP_RANGE := 9.0
const REAP_HEAL := 0.006
const CURSE_DPS := 0.07
## 저주 1겹마다 그 적에게서 받는 피해가 준다.
const CURSE_WEAKEN := 0.025
const WEAKEN_MAX := 0.2
const CURSE_TIME := 6.0
const CURSE_MAX := 6
const TICK := 0.5
const TICK_SOUL := 0.7
const KILL_SOUL := 10.0
const DOOM_STEP := 0.18
const DRAIN_HEAL := 0.04
const LICH_WAIT := 50.0
const PACT_SHIELD := 1.5
const BLOOD := Color(1.0, 0.25, 0.2)

var demons: Array[Demon] = []
## 저주받은 적의 번호 -> {who, stacks, left}
var _curses: Dictionary[int, Dictionary] = {}
var _tick := 0.0
var _lich := 0.0


func status_text() -> String:
	if _lich > 0.0:
		return "불사의 서약 %d초" % ceili(_lich)
	return "우클릭: 영혼 수확" if can_secondary() else ""


# --- 저주 ---

func curse_max() -> int:
	return CURSE_MAX + 3 * fx(&"wl_burden")


func curses(target: Combatant) -> int:
	var entry: Dictionary = _curses.get(target.get_instance_id(), {})
	return entry.get("stacks", 0)


func curse(target: Combatant, stacks: int) -> void:
	if target.is_dead or target.is_structure or stacks <= 0:
		return
	var id := target.get_instance_id()
	if not _curses.has(id):
		_curses[id] = {"who": target, "stacks": 0, "left": 0.0}
		FoeMark.put(target, "a_bone_mark", func() -> float:
			return 0.6 + 0.07 * curses(target) if _curses.has(id) else 0.0)
	_curses[id].stacks = mini(_curses[id].stacks + stacks, curse_max())
	_curses[id].left = CURSE_TIME


func soften(dealt: float, info: DamageInfo) -> float:
	if info.source is not Combatant:
		return dealt
	return dealt * (1.0 - minf(CURSE_WEAKEN * curses(info.source), WEAKEN_MAX))


func _gnaw(dt: float) -> void:
	if player.echo:
		return
	_tick += dt
	var beat := _tick >= TICK
	if beat:
		_tick -= TICK
	for id: int in _curses.keys():
		var entry := _curses[id]
		entry.left -= dt
		if not is_instance_valid(entry.who) or entry.who.is_dead or entry.left <= 0.0:
			_curses.erase(id)
			continue
		if beat:
			gain(TICK_SOUL)
			entry.who.drain(player.attack_power * CURSE_DPS * TICK * entry.stacks * (1.0 + 0.35 * fx(&"wl_rot")) * player.outgoing_multiplier(), player)


# --- 영혼 수확 ---

func _cursed_near() -> Array:
	return _curses.values().filter(func(e: Dictionary) -> bool:
		return is_instance_valid(e.who) and not e.who.is_dead and e.who.global_position.distance_to(player.global_position) <= REAP_RANGE)


## 거둘 만큼 쌓였는가. 급하면 적게 쌓여도 거둔다.
func wants_reap(urgent: bool) -> bool:
	var total := 0
	for entry: Dictionary in _cursed_near():
		total += entry.stacks
	return total >= (3 if urgent else curse_max())


func can_secondary() -> bool:
	return value >= REAP_COST and not _cursed_near().is_empty()


func begin_secondary() -> AttackData:
	spend(REAP_COST)
	var attack: AttackData = data.secondary.duplicate()
	attack.aoe_radius = 0.0
	return attack


func on_secondary(attack: AttackData) -> void:
	var total := 0
	var power := 1.0 + (_missing() if fused(&"wl_debt") else 0.0)
	Vfx.explosion(player.global_position, 2.2, data.fx_color)
	for entry: Dictionary in _cursed_near():
		var target: Combatant = entry.who
		var stacks: int = entry.stacks
		total += stacks
		# 되돌아온 저주: 거둔 뒤에도 절반이 남는다.
		var stay := stacks / 2 if fx(&"wl_echo") else 0
		if stay > 0:
			entry.stacks = stay
			entry.left = CURSE_TIME
		else:
			_curses.erase(target.get_instance_id())
		Soul.fly(player, target.global_position, null, 0.0)
		Vfx.beam(target.global_position, data.fx_color, 0.7)
		var info := DamageInfo.from_attack(attack, player, target.global_position)
		info.kind = DamageInfo.Kind.AREA
		info.amount *= stacks * power
		info.is_proc = true
		target.receive_hit(info)
	player.heal(player.max_health * (REAP_HEAL + 0.008 * fx(&"wl_thirst")) * total)


func _missing() -> float:
	return 1.0 - player.health / player.max_health


# --- 배율과 사건 ---

func damage_multiplier() -> float:
	return 1.0 + 0.4 * fx(&"wl_brink") * _missing()


func tick(dt: float) -> void:
	_lich = maxf(0.0, _lich - dt)
	_gnaw(dt)


func shape_shot(attack: AttackData) -> AttackData:
	if not fx(&"wl_tithe") or player.health < player.max_health * 0.25:
		return attack
	player.pay_health(player.max_health * 0.012 * fx(&"wl_tithe"))
	var copy: AttackData = attack.duplicate()
	copy.damage_mult *= 1.0 + 0.3 * fx(&"wl_tithe")
	return copy


func paint_shot(shot: Projectile, _attack: AttackData) -> void:
	shot.make_piece("a_bone_wisp", 1.0, 0.0)


func on_hit(info: DamageInfo, target: Combatant, _dealt: float) -> void:
	if info.is_proc or info.attack == null:
		return
	if info.attack.anim in [data.combo[0].anim, data.combo[1].anim, data.combo[2].anim]:
		curse(target, 1)
		gain(3.0)


func on_kill(who: Enemy, _info: DamageInfo) -> void:
	var stacks := curses(who)
	if stacks == 0:
		return
	_curses.erase(who.get_instance_id())
	gain(KILL_SOUL)
	var near := enemies_near(who.global_position, 9.0).filter(func(t: Combatant) -> bool: return not t.is_dead and t != who)
	if fx(&"wl_plague"):
		for other: Combatant in near:
			if other.global_position.distance_to(who.global_position) <= 4.5:
				curse(other, stacks)
	if fused(&"wl_legion"):
		for i in 2:
			if near:
				Soul.fly(player, who.global_position, near[i % near.size()], 1.2)


func on_pay(amount: float) -> void:
	if fx(&"wl_bloodpact"):
		player.add_shield(amount * PACT_SHIELD)


func cheat_death() -> bool:
	if not fx(&"wl_lich") or _lich > 0.0:
		return false
	_lich = LICH_WAIT
	player.endure(1.2)
	player.health = player.max_health * 0.45
	player.health_changed.emit(player.health, player.max_health)
	blast(&"wl_lich", player.global_position, 6.0, 5.0, data.fx_color)
	return true


# --- 악마 ---

func demon_time() -> float:
	return 5.0 * fx(&"wl_lord")


func demon_power() -> float:
	return 1.0 + 0.35 * fx(&"wl_lord")


## 악마의 불덩이를 다듬는다.
func arm_bolt(attack: AttackData) -> void:
	attack.damage_mult *= demon_power()
	attack.explode_radius *= 1.0 + 0.4 * fx(&"wl_ember")


func on_demon_blast(at: Vector3, radius: float) -> void:
	var struck := enemies_near(at, radius)
	if struck.is_empty():
		return
	if fused(&"wl_sacrifice"):
		player.heal(player.max_health * 0.007)
	for target in struck:
		curse(target, fx(&"wl_ember"))


func on_demon_gone(at: Vector3) -> void:
	if fused(&"wl_sacrifice"):
		blast(&"x:wl_sacrifice", at, 3.6, 2.5, BLOOD, AttackData.Element.FIRE, 1.0)


func cast(skill: SkillData, attack: AttackData) -> void:
	match skill.id:
		&"hex_brand":
			var center := SkillRunner.ground_point(player, attack)
			Vfx.telegraph(null, center, Vfx.GroundShape.RUNE, Vector2.ONE * attack.aoe_radius * 2.0, 360.0, 0.3, attack.trail_color)
			Vfx.explosion(center, attack.aoe_radius, attack.trail_color)
			for target in enemies_near(center, attack.aoe_radius):
				_area_hit(attack, target, 1.0)
				curse(target, 3)
		&"soul_drain":
			_drain(attack, int(skill.magnitude))
		&"demon_pact":
			player.pay_health(player.max_health * skill.health_cost)
			demons.assign(demons.filter(func(d: Variant) -> bool: return is_instance_valid(d) and not d.is_queued_for_deletion()))
			for old in demons:
				old.leave()
			demons.clear()
			for i in 1 + fx(&"wl_twin"):
				demons.append(Demon.summon(player, attack, skill.magnitude + demon_time(), i))
		&"doom_rite":
			_doom(attack, SkillRunner.ground_point(player, attack), skill.magnitude)


func _area_hit(attack: AttackData, target: Combatant, share: float) -> void:
	var info := DamageInfo.from_attack(attack, player, target.global_position)
	info.kind = DamageInfo.Kind.AREA
	info.amount *= share
	target.receive_hit(info)


func _drain(attack: AttackData, count: int) -> void:
	var near := enemies_near(player.global_position, attack.max_range).filter(func(t: Combatant) -> bool:
		return MeleeQuery.has_line_of_sight(player.get_world_3d(), player.global_position, t.global_position))
	near.sort_custom(func(a: Combatant, b: Combatant) -> bool:
		return a.global_position.distance_squared_to(player.global_position) < b.global_position.distance_squared_to(player.global_position))
	for target: Combatant in near.slice(0, count):
		ChainLine.stretch(player, target, "a_ash_bead", 0.45, BLOOD)
		_area_hit(attack, target, 1.0)
		player.heal(player.max_health * DRAIN_HEAL)


## 잠시 뒤 내려치는 의식. 그때 걸려 있는 저주를 센다.
func _doom(attack: AttackData, center: Vector3, seconds: float) -> void:
	Vfx.telegraph(null, center, Vfx.GroundShape.RUNE, Vector2.ONE * attack.aoe_radius * 2.0, 360.0, seconds, attack.trail_color)
	AbyssMaw.open(player, center, attack.aoe_radius * 0.8, seconds, Color(0.4, 0.8, 0.15))
	await get_tree().create_timer(seconds, false, true).timeout
	if player.is_dead:
		return
	Vfx.beam(center, attack.trail_color, 5.0)
	Vfx.explosion(center, attack.aoe_radius, attack.trail_color)
	Events.camera_shake.emit(attack.shake)
	Sfx.play(&"explosion", -1.0)
	for target in enemies_near(center, attack.aoe_radius):
		_area_hit(attack, target, 1.0 + DOOM_STEP * curses(target))
