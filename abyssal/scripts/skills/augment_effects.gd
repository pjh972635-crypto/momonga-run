class_name AugmentEffects
extends Node
## 직업을 가리지 않는 희귀, 전설, 신화 능력의 효과. 피해는 BoonEffects의 도구로 준다.

const EXECUTE_LINE := 0.25
const EXECUTE_POWER := 0.4
const OPENER_LINE := 0.9
const OPENER_POWER := 0.4
const GIANT_POWER := 0.18
const SHOVE := 0.6
const SLAM := 1.1
const THORNS_WAIT := 0.8
const FROST_POWER := 0.35
const CROWD_STEP := 0.06
const CROWD_MAX := 5
const SHELL := 0.15
const TEMPO_TIME := 4.0
const TEMPO_HASTE := 0.2
const GLASS_POWER := 0.45
const GLASS_COST := 0.25
const SECOND_LINE := 0.35
const SECOND_WAIT := 45.0
const ECHO_CHANCE := 0.3
const NINTH := 9
const REAPER_TIME := 8.0
const REAPER_STEP := 0.05
const REAPER_MAX := 10
const STORM_WAIT := 2.0
const STORM_FOES := 4
const ABYSS_KILLS := 15
const ABYSS_TIME := 10.0
const VOID_CRITS := 8
const VOID_RANGE := 6.0
const TIME_WAIT := 8.0

var player: Player
## 능력 id -> 남은 대기시간
var waits := {}
var phoenix_spent := false
var souls := 0
var reaped := 0

var _tempo := 0.0
var _reap_left := 0.0
var _hits := 0
var _crits := 0
var _avatar := 0.0
var _crowd := 0
var _look := 0.0


func _ready() -> void:
	player = get_parent()
	Events.hit_landed.connect(_on_hit)
	Events.combatant_died.connect(_on_death)
	Events.room_locked.connect(_on_fight)


func fx(effect: StringName) -> int:
	return player.effects.get(effect, 0)


func _spend(effect: StringName, seconds: float) -> bool:
	if not fx(effect) or waits.get(effect, 0.0) > 0.0:
		return false
	waits[effect] = seconds
	return true


func is_avatar() -> bool:
	return _avatar > 0.0


func _near(radius: float) -> Array[Combatant]:
	return MeleeQuery.targets_in_circle(player.get_world_3d(), player.global_position, radius, MeleeQuery.ENEMY)


func _physics_process(delta: float) -> void:
	if player.is_dead:
		return
	for effect: StringName in waits:
		waits[effect] = maxf(0.0, waits[effect] - delta)
	_tempo = maxf(0.0, _tempo - delta)
	_avatar = maxf(0.0, _avatar - delta)
	_reap_left -= delta
	if _reap_left <= 0.0:
		reaped = 0
	if fx(&"r_crowd"):
		_look -= delta
		if _look <= 0.0:
			_look = 0.2
			_crowd = mini(_near(5.0).size(), CROWD_MAX)
	if fx(&"l_second") and player.health < player.max_health * SECOND_LINE and _spend(&"l_second", SECOND_WAIT):
		player.heal(player.max_health * 0.35)
		Vfx.explosion(player.global_position, 2.4, Color(1.0, 0.45, 0.55))
		Sfx.play(&"heal", -3.0)
	if fx(&"m_storm") and waits.get(&"m_storm", 0.0) <= 0.0:
		_storm()


func _storm() -> void:
	var foes := _near(9.0)
	if foes.is_empty() or not _spend(&"m_storm", STORM_WAIT):
		return
	foes.shuffle()
	for foe in foes.slice(0, STORM_FOES):
		Vfx.beam(foe.global_position, Color(0.7, 0.65, 1.0))
		player.boon_effects.strike(foe, 0.9, AttackData.Element.LIGHTNING, 0.0, &"m_storm")
	Sfx.play(&"zap", -7.0)


# --- 배율 ---

func damage_multiplier() -> float:
	var bonus := CROWD_STEP * _crowd * fx(&"r_crowd") + REAPER_STEP * reaped
	if fx(&"l_glass"):
		bonus += GLASS_POWER
	if is_avatar():
		bonus += 0.6
	return 1.0 + bonus


func against(target: Combatant) -> float:
	var bonus := 0.0
	var life := target.health / target.max_health
	if life < EXECUTE_LINE:
		bonus += EXECUTE_POWER * fx(&"r_execute")
	elif life > OPENER_LINE:
		bonus += OPENER_POWER * fx(&"r_opener")
	if target is Enemy and target.data.rank >= EnemyData.Rank.ELITE:
		bonus += GIANT_POWER * fx(&"r_giant")
	return 1.0 + bonus


func shoving() -> float:
	return 1.0 + SHOVE * fx(&"r_shove")


## 떠밀린 적이 벽에 부딪혔다.
func slam(foe: Combatant, at: Vector3) -> void:
	if not fx(&"r_shove") or player.is_dead:
		return
	Vfx.dust(at, 10)
	Sfx.play(&"hit_heavy", -6.0)
	player.boon_effects.strike(foe, SLAM * fx(&"r_shove"), AttackData.Element.NONE, 0.0, &"r_shove")


func taken_multiplier() -> float:
	return 1.0 + GLASS_COST if fx(&"l_glass") else 1.0


func haste_bonus() -> float:
	return (TEMPO_HASTE * fx(&"r_tempo") if _tempo > 0.0 else 0.0) + (0.3 if is_avatar() else 0.0)


# --- 사건 ---

func on_hurt() -> void:
	if _spend(&"r_thorns", THORNS_WAIT):
		player.boon_effects.blast.call_deferred(player.global_position, 3.0, 1.2 * fx(&"r_thorns"), Color(0.75, 0.9, 0.4), AttackData.Element.NONE, 0.0, 20.0, &"r_thorns")


func on_skill(index: int) -> void:
	if fx(&"l_echo") and randf() < ECHO_CHANCE:
		player.cooldowns[index] = 0.0
		player.visual.flash(Color(0.6, 0.85, 1.0), 0.7)
		Sfx.play(&"secret", -10.0)


func on_evade() -> void:
	if not _spend(&"m_time", TIME_WAIT):
		return
	for foe in _near(10.0):
		foe.statuses.hold(2.0)
	Vfx.explosion(player.global_position, 7.0, Color(0.6, 0.9, 1.0))
	Sfx.play(&"ice_break", -4.0)


func cheat_death() -> bool:
	if phoenix_spent or not fx(&"m_phoenix") or not Run.active:
		return false
	phoenix_spent = true
	player.endure(2.0)
	player.heal(player.max_health * 0.6)
	Events.toast.emit("불사조", Database.boon(&"m_phoenix").icon, BoonData.TIER_COLORS[BoonData.Tier.MYTHIC])
	player.boon_effects.blast.call_deferred(player.global_position, 6.0, 3.0, Color(1.0, 0.5, 0.15), AttackData.Element.FIRE, 1.0, 90.0, &"m_phoenix")
	return true


func _on_fight(_room: DungeonLayout.Room) -> void:
	if fx(&"r_shell") and not player.is_dead:
		player.add_shield(player.max_health * SHELL * fx(&"r_shell"))


func _on_hit(info: DamageInfo, target: Combatant, result: int, _dealt: float) -> void:
	if info.source != player or info.is_proc or result != DamageInfo.Result.HIT or target is not Enemy:
		return
	if fx(&"r_venom") and info.attack and player.class_data.combo.any(func(a: AttackData) -> bool: return a.id == info.attack.id):
		target.statuses.poison(player, fx(&"r_venom"))
	if fx(&"r_frost") and not player.echo and info.attack and String(info.attack.id).begins_with("skill_"):
		target.statuses.add_chill(FROST_POWER)
	if fx(&"l_ninth"):
		_hits += 1
		if _hits >= NINTH:
			_hits = 0
			player.boon_effects.blast.call_deferred(target.global_position, 3.4, 2.2, Color(1.0, 0.75, 0.35), AttackData.Element.NONE, 0.0, 20.0, &"l_ninth")
	if fx(&"m_void") and info.is_crit:
		_crits += 1
		if _crits >= VOID_CRITS:
			_crits = 0
			_collapse(target.global_position)


## 끌어모은 뒤 터진다. 보스는 끌려오지 않는다.
func _collapse(at: Vector3) -> void:
	Vfx.telegraph(null, at, Vfx.GroundShape.RUNE, Vector2.ONE * VOID_RANGE, 360, 0.4, Color(0.6, 0.25, 1.0))
	Sfx.play(&"gravity", -5.0)
	for foe in MeleeQuery.targets_in_circle(player.get_world_3d(), at, VOID_RANGE, MeleeQuery.ENEMY):
		if foe is Enemy and foe.data.rank < EnemyData.Rank.BOSS and not player.echo:
			var to := (at - foe.global_position) * Vector3(1, 0, 1)
			foe.shove(to.limit_length(5.0) * 7.0)
	get_tree().create_timer(0.4, false, true).timeout.connect(player.boon_effects.blast.bind(at, 3.6, 3.2, Color(0.65, 0.3, 1.0), AttackData.Element.NONE, 0.0, 60.0, &"m_void"))


func _on_death(who: Combatant, info: DamageInfo) -> void:
	if who is not Enemy or info.source != player:
		return
	if fx(&"r_tempo"):
		_tempo = TEMPO_TIME
	if fx(&"l_reaper"):
		reaped = mini(reaped + 1, REAPER_MAX)
		_reap_left = REAPER_TIME
	if fx(&"m_abyss"):
		souls += 1
		if souls >= ABYSS_KILLS:
			souls = 0
			_avatar = ABYSS_TIME
			Vfx.explosion(player.global_position, 4.0, Color(0.7, 0.15, 0.6))
			Sfx.play(&"roar", -4.0)
			if player.echo:
				return
			Events.toast.emit("심연의 화신", Database.boon(&"m_abyss").icon, BoonData.TIER_COLORS[BoonData.Tier.MYTHIC])
