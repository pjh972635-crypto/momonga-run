class_name SetEffects
extends Node
## 네 부위를 갖춘 세트의 고유 효과. 피해는 BoonEffects의 도구로 준다.

const CRYPT_STEP := 0.03
const CRYPT_MAX := 5
const CRYPT_TIME := 7.0
const FROST_WAIT := 6.0
const SUNKEN_WAIT := 3.0
const SUNKEN_HEAL := 0.02
const VOID_POWER := 0.15
const VOID_TIME := 2.5
const ASH_POWER := 0.12
const ASH_HITS := 5
const GROVE_WAIT := 20.0
const GROVE_TIME := 6.0
const GROVE_HEAL := 0.3
const GROVE_LINE := 0.5
const ORIGIN_STARS := 3
const INK_WAIT := 0.6
const INK_POWER := 0.6

var player: Player
## 갖춘 세트. 없으면 빈 이름.
var active: StringName
## 묘지: 쌓인 처치, 태초: 모은 별
var stacks := 0
var wait := 0.0
## 남은 효과 시간
var left := 0.0

var _hits := 0


func _ready() -> void:
	player = get_parent()
	Events.hit_landed.connect(_on_hit)
	Events.combatant_died.connect(_on_death)
	player.dodged.connect(_on_dodged)


func equip(kit: StringName) -> void:
	if kit == active:
		return
	active = kit
	stacks = 0
	left = 0.0
	wait = 0.0
	_hits = 0


func _physics_process(delta: float) -> void:
	if not active:
		return
	wait = maxf(0.0, wait - delta)
	left = maxf(0.0, left - delta)
	match active:
		&"crypt":
			if left <= 0.0:
				stacks = 0
		&"grove":
			if player.is_dead:
				return
			if left > 0.0:
				player.heal(player.max_health * GROVE_HEAL / GROVE_TIME * delta)
			elif wait <= 0.0 and player.health < player.max_health * GROVE_LINE:
				wait = GROVE_WAIT
				left = GROVE_TIME
				Vfx.explosion(player.global_position, 2.6, SetProps.color("grove"))
				Sfx.play(&"vine", -6.0)


func damage_multiplier() -> float:
	match active:
		&"crypt": return 1.0 + CRYPT_STEP * stacks
		&"void": return 1.0 + (VOID_POWER if left > 0.0 else 0.0)
	return 1.0


func against(target: Combatant) -> float:
	return 1.0 + ASH_POWER if active == &"ash" and target.statuses.is_burning() else 1.0


func on_hurt() -> void:
	if active == &"frost" and wait <= 0.0:
		wait = FROST_WAIT
		player.boon_effects.blast.call_deferred(player.global_position, 3.6, 0.5, SetProps.color("frost"), AttackData.Element.ICE, 1.0)
		Sfx.play(&"ice_break", -6.0)


func on_skill() -> void:
	if active == &"origin":
		stacks = mini(stacks + 1, ORIGIN_STARS)


func _on_dodged(from: Vector3) -> void:
	match active:
		&"sunken":
			if wait <= 0.0:
				wait = SUNKEN_WAIT
				player.boon_effects.blast.call_deferred(from, 3.0, 0.7, SetProps.color("sunken"), AttackData.Element.NONE, 0.0, 30.0)
				player.heal(player.max_health * SUNKEN_HEAL)
				Sfx.play(&"water_burst", -8.0)
		&"void":
			left = VOID_TIME


func _on_hit(info: DamageInfo, target: Combatant, result: int, _dealt: float) -> void:
	if not active or info.source != player or info.is_proc or result != DamageInfo.Result.HIT or target is not Enemy:
		return
	if active == &"ash":
		_hits += 1
		if _hits >= ASH_HITS:
			_hits = 0
			target.statuses.burn(player, player.attack_power * StatusEffects.BURN_RATIO, StatusEffects.BURN_TIME)
	elif active == &"ink" and info.is_crit and wait <= 0.0:
		wait = INK_WAIT
		_ink_echo(target.global_position, info.direction)
	elif active == &"origin" and stacks >= ORIGIN_STARS:
		stacks = 0
		player.boon_effects.blast.call_deferred(target.global_position, 2.4, 2.2, SetProps.color("origin"), AttackData.Element.NONE, 0.0, 40.0)
		Sfx.play(&"zap", -6.0)


## 먹 그림자가 같은 자리를 한 번 더 벤다.
func _ink_echo(at: Vector3, way: Vector3) -> void:
	get_tree().create_timer(0.22, false, true).timeout.connect(func() -> void:
		if player.is_dead or not player.is_inside_tree():
			return
		var side := way.normalized() * 1.6
		Vfx.ink_cut(player.get_parent(), at - side, at + side)
		player.boon_effects.blast(at, 1.5, INK_POWER, Color(0.8, 0.76, 0.67), AttackData.Element.NONE, 0.0, 14.0))


func _on_death(who: Combatant, info: DamageInfo) -> void:
	if active == &"crypt" and who is Enemy and info.source == player:
		stacks = mini(stacks + 1, CRYPT_MAX)
		left = CRYPT_TIME


## 화면 위 상태 칸: [그림, 색, 남은 시간, 이름]. 보일 것이 없으면 비어 있다.
func status() -> Array:
	if not active:
		return []
	var kit: SetData = Database.table("sets")[active]
	match active:
		&"crypt":
			return [kit.icon, kit.color(), left, "망자의 힘 %d" % stacks] if stacks else []
		&"void":
			return [kit.icon, kit.color(), left, "그림자 걸음"] if left > 0.0 else []
		&"grove":
			return [kit.icon, kit.color(), left, "되살아나는 껍질"] if left > 0.0 else []
		&"origin":
			return [kit.icon, kit.color(), -1.0, "모은 별 %d" % stacks] if stacks else []
	return []
