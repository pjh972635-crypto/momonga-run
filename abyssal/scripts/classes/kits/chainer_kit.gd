extends ClassKit
## 사슬잡이 - 장력: 갈고리로 끌어오거나 날아가고, 묶인 적을 놓아주지 않는다.

const HIT_GAIN := 7.0
const BOUND_GAIN := 4.0
const HOOK_COST := 20.0
const HOOK_RANGE := 9.0
const HOOK_HOLD := 0.7
const TAUT_AT := 60.0
const ABYSS_WAIT := 14.0
const ABYSS_RADIUS := 8.0
const STEEL := Color(0.85, 0.9, 1.0)

## 묶인 적의 번호 -> {who, left}. 얼지 않는 보스도 묶인 것으로 친다.
var _bound: Dictionary[int, Dictionary] = {}
var _swing_paid := false
var _barb := 0.0
var _abyss := 0.0
var _sharing := false
var _orbit: OrbitChain


func status_text() -> String:
	return "우클릭: 갈고리" if can_secondary() else ""


# --- 묶기 ---

func bind(target: Combatant, seconds: float) -> void:
	if target.is_dead or target.is_structure or player.echo:
		return
	seconds += 0.6 * fx(&"ch_lock")
	target.statuses.hold(seconds)
	var id := target.get_instance_id()
	if not _bound.has(id):
		_bound[id] = {"who": target, "left": seconds}
		FoeMark.put(target, "a_base_shackle", func() -> float: return 1.0 if _bound.has(id) else 0.0, true)
	_bound[id].left = maxf(_bound[id].left, seconds)


func is_bound(target: Combatant) -> bool:
	return _bound.has(target.get_instance_id())


func _bound_near(radius: float) -> Array:
	return _bound.values().filter(func(e: Dictionary) -> bool:
		return is_instance_valid(e.who) and not e.who.is_dead and e.who.global_position.distance_to(player.global_position) <= radius).map(func(e: Dictionary) -> Combatant: return e.who)


# --- 갈고리 ---

func hook_cost() -> float:
	return maxf(5.0, HOOK_COST - 5.0 * fx(&"ch_far"))


func hook_range() -> float:
	return HOOK_RANGE + 2.5 * fx(&"ch_far")


func can_secondary() -> bool:
	return value >= hook_cost()


func begin_secondary() -> AttackData:
	spend(hook_cost())
	var attack: AttackData = data.secondary.duplicate()
	attack.aoe_radius = 0.0
	return attack


## 조준선에서 가장 가까운 적. 앞을 넉넉히 훑는다.
func _snag() -> Combatant:
	var best: Combatant = null
	var score := INF
	var here := player.global_position
	var aim := player.forward()
	for target in enemies_near(here, hook_range()):
		var way := (target.global_position - here) * Vector3(1, 0, 1)
		var off := aim.angle_to(way.normalized()) if way.length() > 0.3 else 0.0
		if off > 0.42 or not MeleeQuery.has_line_of_sight(player.get_world_3d(), here, target.global_position):
			continue
		var worth := way.length() + off * 6.0
		if worth < score:
			score = worth
			best = target
	return best


func on_secondary(_attack: AttackData) -> void:
	var first := _snag()
	Sfx.play(&"zap", -14.0, 0.1)
	if first == null:
		ChainLine.stretch(player, player.global_position + player.forward() * hook_range() * 0.8, "a_base_link", 0.18)
		return
	var caught: Array[Combatant] = [first]
	if fx(&"ch_fork"):
		var near := enemies_near(first.global_position, 4.5)
		near.erase(first)
		near.sort_custom(func(a: Combatant, b: Combatant) -> bool:
			return a.global_position.distance_squared_to(first.global_position) < b.global_position.distance_squared_to(first.global_position))
		caught.append_array(near.slice(0, 2))
	var armored := player.shield > 0.0
	var meet := player.global_position + player.forward() * 1.5
	if first.statuses.resists_control:
		meet = _leap(first)
	for target in caught:
		ChainLine.stretch(player, target, "a_base_link", 0.32)
		var held := is_bound(target)
		_strike(data.secondary, target, 3.0 if held and fused(&"ch_reel") else 1.0, held)
		if target != first or not first.statuses.resists_control:
			reel(target, meet, 1.0)
		bind(target, HOOK_HOLD)
		if fx(&"ch_mail"):
			player.add_shield(player.max_health * 0.05 * fx(&"ch_mail"))
	if fx(&"ch_crash"):
		_later(0.28, func() -> void: player.boon_effects.blast(meet, 2.6, 1.6 * fx(&"ch_crash"), data.fx_color, AttackData.Element.NONE, 0.0, 20.0, &"ch_crash"))
	if fused(&"ch_wreck") and armored:
		_later(0.28, func() -> void: player.boon_effects.blast(meet, 3.2, 2.0, STEEL, AttackData.Element.NONE, 0.0, 20.0, &"x:ch_wreck"))


func _later(seconds: float, action: Callable) -> void:
	get_tree().create_timer(seconds, false, true).timeout.connect(func() -> void:
		if is_instance_valid(player) and not player.is_dead:
			action.call())


## 거대한 적에게는 내가 날아간다. 내려앉는 자리를 돌려준다.
func _leap(target: Combatant) -> Vector3:
	var here := player.global_position
	var way := (target.global_position - here) * Vector3(1, 0, 1)
	var spot := target.global_position - way.normalized() * (target.body_radius + 1.1 if target is Enemy else 1.6)
	if way.length() > 2.4 and MeleeQuery.has_line_of_sight(player.get_world_3d(), here, spot):
		Vfx.dash_trail(player, data.fx_color, 0.25)
		player.warp_to(spot)
		player.brace(0.3)
	return target.global_position


## center까지 끌어온다. 넉넉한 몸집은 조금 덜 끌린다.
func reel(target: Combatant, center: Vector3, share: float) -> void:
	if target.is_dead or player.echo:
		return
	var way := (center - target.global_position) * Vector3(1, 0, 1)
	target.shove(way * Combatant.KNOCKBACK_DAMPING * share * (0.1 if target.statuses.resists_control else 1.0))


func _strike(attack: AttackData, target: Combatant, power: float, held: bool) -> void:
	var info := DamageInfo.from_attack(attack, player, target.global_position)
	info.kind = DamageInfo.Kind.AREA
	info.amount *= power
	if held and fx(&"ch_warden"):
		info.make_crit(player.crit_mult)
	target.receive_hit(info)


# --- 배율과 사건 ---

func taken_multiplier() -> float:
	var out := 1.0
	if fx(&"ch_taut") and value >= TAUT_AT:
		out *= 1.0 - 0.15 * fx(&"ch_taut")
	if fused(&"ch_jail"):
		out *= 1.0 - minf(0.4, 0.08 * _bound_near(8.0).size())
	return out


func haste_bonus() -> float:
	return 0.1 * fx(&"ch_taut") if value >= TAUT_AT else 0.0


func tick(dt: float) -> void:
	_barb = maxf(0.0, _barb - dt)
	_abyss = maxf(0.0, _abyss - dt)
	for id: int in _bound.keys():
		_bound[id].left -= dt
		if _bound[id].left <= 0.0 or not is_instance_valid(_bound[id].who) or _bound[id].who.is_dead:
			_bound.erase(id)
	var whirl: bool = fx(&"ch_orbit") > 0 and value >= TAUT_AT and not player.is_dead
	if whirl and not is_instance_valid(_orbit):
		_orbit = OrbitChain.swing(player)
	elif not whirl and is_instance_valid(_orbit):
		_orbit.stop()
	if fx(&"ch_abyss") and value >= maximum and _abyss <= 0.0:
		var near := enemies_near(player.global_position, ABYSS_RADIUS)
		if near:
			_abyss = ABYSS_WAIT
			Events.toast.emit("나락의 사슬", null, data.fx_color)
			Events.camera_shake.emit(0.5)
			Sfx.play(&"roar", -5.0)
			for target in near:
				var foot := target.global_position
				for i in 3:
					ChainLine.stretch(target, foot + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 3.0) * 1.8, "a_base_link", 1.3)
				Vfx.geyser(foot, 1.0, data.fx_color)
				bind(target, 1.5)
				player.boon_effects.strike(target, 4.0, AttackData.Element.NONE, 0.0, &"ch_abyss")


func on_swing(_attack: AttackData, _finisher: bool) -> void:
	_swing_paid = false


func modify_hit(info: DamageInfo, target: Combatant) -> void:
	if not is_bound(target):
		return
	info.amount *= 1.0 + 0.2 * fx(&"ch_lock")
	if fx(&"ch_warden") and info.attack and info.attack.id == &"skill_harpoon":
		info.make_crit(player.crit_mult)


func on_hit(info: DamageInfo, target: Combatant, dealt: float) -> void:
	if fx(&"ch_link") and not _sharing and is_bound(target):
		_sharing = true
		for other: Combatant in _bound_near(INF):
			if other != target and other.global_position.distance_to(target.global_position) <= 7.0:
				other.drain(dealt * 0.35, player)
				ChainLine.stretch(target, other, "a_base_link", 0.15)
		_sharing = false
	if info.is_proc or info.attack == null:
		return
	if info.attack.id == &"skill_harpoon":
		bind(target, 1.2)
	if data.combo.has(info.attack):
		if not _swing_paid:
			_swing_paid = true
			gain(HIT_GAIN)
		if is_bound(target):
			gain(BOUND_GAIN)


func on_kill(who: Enemy, _info: DamageInfo) -> void:
	_bound.erase(who.get_instance_id())


func on_hurt(_info: DamageInfo) -> void:
	if fx(&"ch_barb") and _barb <= 0.0:
		_barb = 1.0
		blast(&"ch_barb", player.global_position, 3.4, 1.1 * fx(&"ch_barb"), data.fx_color)


func paint_shot(shot: Projectile, _attack: AttackData) -> void:
	shot.make_piece("a_base_harpoon", 1.0)
	ChainLine.stretch(player, shot, "a_base_link", 0.7)


func cast(skill: SkillData, attack: AttackData) -> void:
	match skill.id:
		&"iron_stake":
			IronStake.drive(player, attack, SkillRunner.ground_point(player, attack), skill.magnitude)
		&"gallows":
			_gallows(attack)


## 모두 끌어당겼다가 한 박자 뒤에 내리친다.
func _gallows(attack: AttackData) -> void:
	var caught := enemies_near(player.global_position, attack.aoe_radius).filter(func(t: Combatant) -> bool:
		return MeleeQuery.has_line_of_sight(player.get_world_3d(), player.global_position, t.global_position))
	var foot := player.global_position + player.forward() * 1.4
	for target: Combatant in caught:
		ChainLine.stretch(player, target, "a_base_link", 0.4)
		reel(target, foot, 1.0)
		bind(target, 0.8)
	await get_tree().create_timer(0.34, false, true).timeout
	if player.is_dead:
		return
	Vfx.explosion(foot, 4.4, attack.trail_color)
	Vfx.geyser(foot, 1.6, attack.trail_color)
	Events.camera_shake.emit(attack.shake)
	Sfx.play(&"explosion", -2.0)
	for target in enemies_near(foot, 4.4):
		_strike(attack, target, 1.0, false)
	# 떨어지기 전에 쓰러져 사라진 적이 섞여 있을 수 있어 형을 적지 않는다.
	for target: Variant in caught:
		if is_instance_valid(target) and not target.is_dead and target.global_position.distance_to(foot) > 4.4:
			_strike(attack, target, 0.6, false)
