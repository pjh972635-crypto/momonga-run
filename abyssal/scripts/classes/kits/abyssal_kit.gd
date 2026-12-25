extends ClassKit
## 심연술사 - 심도: 때릴수록 깊이 잠겨 강해지고 그만큼 더 아프다. 촉수와 눈이 자리를 지킨다.

const HIT_GAIN := 5.0
const SKILL_GAIN := 3.0
const GRASP_COST := 30.0
const POWER_STEP := 0.0035
const HURT_STEP := 0.001
const IDLE_LIMIT := 4.0
const SINK := 9.0
const DEEP_STEP := 30.0
const CRUSH_AT := 60.0
const GAZE_POWER := 1.15
const GAZE_TIME := 4.0
const MARK_HITS := 4
const LEVIATHAN_WAIT := 12.0
const LEVIATHAN_RADIUS := 7.0
const TENTACLES := 2
const MIRROR_CUT := 0.5
const MIRROR_BACK := 3.0
const TIDE_HEAL := 0.01
const VIOLET := Color(0.5, 0.42, 1.0)

var tentacles: Array[Tentacle] = []
var _idle := 0.0
var _leviathan := 0.0
var _tide := 0.0
## 응시당한 적 -> 남은 시간, 적 -> 맞은 횟수. 열쇠는 인스턴스 번호다.
var _gazed: Dictionary[int, float] = {}
var _marks: Dictionary[int, int] = {}


func status_text() -> String:
	return "우클릭: 심연의 손아귀" if value >= GRASP_COST else ""


func can_secondary() -> bool:
	return value >= GRASP_COST


## 판정은 조준한 곳에서 직접 내므로 몸 앞의 충격은 없앤다.
func begin_secondary() -> AttackData:
	spend(GRASP_COST)
	var attack: AttackData = data.secondary.duplicate()
	attack.aoe_radius = 0.0
	return attack


func on_secondary(_attack: AttackData) -> void:
	var attack := data.secondary
	var center := SkillRunner.ground_point(player, attack)
	AbyssMaw.open(player, center, attack.aoe_radius, 0.7, attack.trail_color)
	Vfx.explosion(center, 1.6, attack.trail_color)
	for target in enemies_near(center, attack.aoe_radius):
		var info := DamageInfo.from_attack(attack, player, target.global_position)
		info.kind = DamageInfo.Kind.AREA
		target.receive_hit(info)
		drag(target, center, 1.0)
		if fused(&"ab_verdict") and not target.is_dead:
			Vfx.beam(target.global_position, Color(0.6, 0.4, 1.0))
			gaze(target, GAZE_TIME)
			player.boon_effects.strike(target, 1.1, AttackData.Element.NONE, 0.0, &"x:ab_verdict")
	if fx(&"ab_implode"):
		get_tree().create_timer(0.45, false, true).timeout.connect(func() -> void:
			if not player.is_dead:
				player.boon_effects.blast(center, 3.2, 1.8 * fx(&"ab_implode"), attack.trail_color, AttackData.Element.NONE, 0.0, 20.0, &"ab_implode"))


## center 쪽으로 끌어당긴다. share 1이면 거의 한가운데까지 온다.
func drag(target: Combatant, center: Vector3, share: float) -> void:
	if target.is_dead or player.echo:
		return
	var way := (center - target.global_position) * Vector3(1, 0, 1)
	var gap := maxf(0.0, way.length() - 0.6)
	target.shove(way.normalized() * gap * Combatant.KNOCKBACK_DAMPING * share * (0.12 if target.statuses.resists_control else 1.0))


# --- 응시 ---

func gaze(target: Combatant, seconds: float) -> void:
	if not is_gazed(target):
		WatchMark.put(target, self)
	_gazed[target.get_instance_id()] = maxf(seconds, _gazed.get(target.get_instance_id(), 0.0))


func is_gazed(target: Combatant) -> bool:
	return _gazed.get(target.get_instance_id(), 0.0) > 0.0


# --- 배율과 사건 ---

func damage_multiplier() -> float:
	return (1.0 + POWER_STEP * value) * (1.0 + 0.15 * fx(&"ab_crush") if value >= CRUSH_AT else 1.0)


func taken_multiplier() -> float:
	return 1.0 if fx(&"ab_tide") else 1.0 + HURT_STEP * value


## 마주 보는 심연: 응시당한 적의 공격은 절반만 닿고, 깎인 만큼 세 배로 되돌아간다.
func soften(dealt: float, info: DamageInfo) -> float:
	if not fx(&"ab_mirror") or info.source is not Combatant or not is_gazed(info.source):
		return dealt
	var cut := dealt * MIRROR_CUT
	var foe: Combatant = info.source
	(func() -> void:
		if is_instance_valid(foe) and not foe.is_dead and not player.is_dead:
			Vfx.lightning(player.global_position + Vector3.UP, foe.global_position + Vector3.UP)
			player.boon_effects.strike(foe, cut * MIRROR_BACK / player.attack_power, AttackData.Element.NONE, 0.0, &"ab_mirror")).call_deferred()
	return dealt - cut


func tick(dt: float) -> void:
	maximum = data.power_max + DEEP_STEP * fx(&"ab_deep")
	_leviathan = maxf(0.0, _leviathan - dt)
	_idle += dt
	if _idle > IDLE_LIMIT and value > 0.0:
		spend(SINK * dt)
	_tide = _tide + dt if fx(&"ab_tide") and value >= CRUSH_AT else 0.0
	if _tide >= 1.0:
		_tide -= 1.0
		player.heal(player.max_health * TIDE_HEAL)
	for id: int in _gazed.keys():
		_gazed[id] -= dt
		if _gazed[id] <= 0.0:
			_gazed.erase(id)
	if fx(&"ab_leviathan") and value >= maximum and _leviathan <= 0.0 and enemies_near(player.global_position, LEVIATHAN_RADIUS):
		_leviathan = LEVIATHAN_WAIT
		_surface()


## 바다의 주인이 솟구친다.
func _surface() -> void:
	var center := player.global_position
	AbyssMaw.open(player, center, LEVIATHAN_RADIUS, 1.1, data.fx_color)
	for i in 8:
		var out := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0) * 4.6
		Tentacle.flourish(player, center + out, 1.5, 1.1)
	Vfx.geyser(center, 3.0, data.fx_color)
	Events.camera_shake.emit(0.6)
	Events.toast.emit("레비아탄", null, data.fx_color)
	Sfx.play(&"roar", -3.0)
	blast(&"ab_leviathan", center, LEVIATHAN_RADIUS, 5.0, data.fx_color)


func paint_shot(shot: Projectile, attack: AttackData) -> void:
	if attack.pierce > 0:
		shot.make_piece("a_sunken_lance", 1.0)
	else:
		shot.make_piece("a_void_drop" if attack.explode_radius > 0.0 else "a_sunken_drop", 1.5 if attack.explode_radius > 0.0 else 1.0)


func modify_hit(info: DamageInfo, target: Combatant) -> void:
	if not is_gazed(target):
		return
	info.amount *= GAZE_POWER
	if not info.is_proc and randf() < 0.15 * fx(&"ab_glare"):
		info.make_crit(player.crit_mult)


func on_hit(info: DamageInfo, target: Combatant, _dealt: float) -> void:
	_idle = 0.0
	if info.is_proc or info.attack == null:
		return
	gain(HIT_GAIN if data.combo.has(info.attack) else SKILL_GAIN)
	if fx(&"ab_crush") and value >= CRUSH_AT:
		target.statuses.add_chill(0.12 * fx(&"ab_crush"))
	if fx(&"ab_mark"):
		var id := target.get_instance_id()
		_marks[id] = _marks.get(id, 0) + 1
		if _marks[id] >= MARK_HITS:
			_marks.erase(id)
			gaze(target, GAZE_TIME)
			blast(&"ab_mark", target.global_position, 2.2, 1.5 * fx(&"ab_mark"), VIOLET)


func on_kill(who: Enemy, _info: DamageInfo) -> void:
	_marks.erase(who.get_instance_id())
	gain(4.0)


# --- 부리는 것들 ---

func reach_bonus() -> float:
	return 1.0 + 0.25 * fx(&"ab_reach")


## 촉수가 한 번 후려쳤다. struck은 맞은 적들.
func on_lash(from: Tentacle, struck: Array[Combatant]) -> void:
	if struck.is_empty():
		return
	_idle = 0.0
	if fx(&"ab_feed"):
		player.heal(player.max_health * 0.006 * fx(&"ab_feed"))
	for target in struck:
		if fused(&"ab_kraken"):
			drag(target, from.global_position, 0.55)
			gain(2.0)
		if fused(&"ab_argus") and not target.is_dead:
			gaze(target, GAZE_TIME)


func lash_power(target: Combatant) -> float:
	return 1.4 if fused(&"ab_argus") and is_gazed(target) else 1.0


func cast(skill: SkillData, attack: AttackData) -> void:
	var center := SkillRunner.ground_point(player, attack)
	match skill.id:
		&"tentacle_call":
			tentacles.assign(tentacles.filter(func(t: Variant) -> bool: return is_instance_valid(t) and not t.is_queued_for_deletion()))
			var more := fx(&"ab_swarm")
			for i in 1 + more:
				var spot := center
				if i > 0:
					spot += player.forward().rotated(Vector3.UP, TAU * i / (1.0 + more) + 1.2) * 1.8
					if not MeleeQuery.has_line_of_sight(player.get_world_3d(), center, spot):
						spot = center
				tentacles.append(Tentacle.plant(player, attack, spot, skill.magnitude))
			while tentacles.size() > TENTACLES + more:
				tentacles.pop_front().wither()
		&"abyss_eye":
			attack.damage_mult *= 1.0 + 0.4 * fx(&"ab_wide")
			AbyssEye.summon(player, attack, center, skill.magnitude + 3.0 * fx(&"ab_wide"))
		&"trench":
			Maelstrom.dig(player, attack, center, skill.magnitude)
