class_name PairEffects
extends Node
## 둘이서 내려갈 때만 나오는 증강. 함께 있고, 함께 때리고, 서로를 일으킬 때 힘이 난다.

const HAND_REACH := 8.0
const HAND := 0.12
const FOLLOW_TIME := 2.0
const FOLLOW := 0.3
const SHARE := 0.5
const SHARE_STEP := 0.4
const LIFT_SPEED := 2.0
const LIFT_HEALTH := 0.7
const FURY := 0.8
const FURY_GUARD := 0.6
const STAR_REACH := 9.0
const STAR := 2.0

var player: Player
## 이번 판에서 서로에게 해 준 일: 이름 -> 합계
var tally := {}
## 동료가 때린 적의 번호 -> 남은 시간
var _marked: Dictionary[int, float] = {}
var _share := 0.0
var _share_wait := 0.0
## 동료에게서 온 회복을 되돌려 보내지 않는다.
var _taking := false


func _ready() -> void:
	player = get_parent()
	if player.echo:
		set_physics_process(false)
		return
	Events.hit_landed.connect(_on_hit)


func fx(effect: StringName) -> int:
	return player.effects.get(effect, 0) if not player.echo and Coop.is_on() else 0


func count(what: String, amount := 1.0) -> void:
	tally[what] = tally.get(what, 0.0) + amount


func _physics_process(delta: float) -> void:
	for id: int in _marked.keys():
		_marked[id] -= delta
		if _marked[id] <= 0.0:
			_marked.erase(id)
	_share_wait -= delta
	if _share >= 1.0 and _share_wait <= 0.0:
		_share_wait = SHARE_STEP
		if Coop.mate_stands():
			Coop.tell("share", [_share])
			count("gave", _share)
		_share = 0.0


# --- 배율 ---

func beside() -> bool:
	return Coop.mate_stands() and (Coop.mate.global_position - player.global_position).slide(Vector3.UP).length() <= HAND_REACH


## 동료가 쓰러져 있다.
func alone() -> bool:
	return Coop.is_on() and is_instance_valid(Coop.mate) and Coop.mate.is_dead


func damage_multiplier() -> float:
	var bonus := 0.0
	if fx(&"d_hand") and beside():
		bonus += HAND * fx(&"d_hand")
	if fx(&"d_fury") and alone():
		bonus += FURY
	return 1.0 + bonus


func taken_multiplier() -> float:
	return FURY_GUARD if fx(&"d_fury") and alone() else 1.0


func against(target: Combatant) -> float:
	if not _marked.has(target.get_instance_id()):
		return 1.0
	count("followed")
	return 1.0 + FOLLOW * fx(&"d_follow")


func lift_speed() -> float:
	return LIFT_SPEED if fx(&"d_lift") else 1.0


func lift_health(usual: float) -> float:
	return maxf(usual, LIFT_HEALTH) if fx(&"d_lift") else usual


# --- 사건 ---

func _on_hit(info: DamageInfo, target: Combatant, result: int, _dealt: float) -> void:
	if result == DamageInfo.Result.HIT and target is Enemy and info.source is Comrade and fx(&"d_follow"):
		_marked[target.get_instance_id()] = FOLLOW_TIME


func on_heal(amount: float) -> void:
	if not _taking and fx(&"d_share") and Coop.mate_stands():
		_share += amount * SHARE


## 동료가 나눠 준 회복.
func take_share(amount: float) -> void:
	_taking = true
	player.heal(clampf(amount, 0.0, player.max_health))
	count("got", amount)
	_taking = false


## 동료가 기술을 썼다. 쌍성이면 내 곁의 적에게 별이 떨어진다.
func on_mate_skill() -> void:
	if not fx(&"d_star") or player.is_dead:
		return
	var best: Combatant = null
	for foe in MeleeQuery.targets_in_circle(player.get_world_3d(), player.global_position, STAR_REACH, MeleeQuery.ENEMY):
		if best == null or foe.global_position.distance_squared_to(player.global_position) < best.global_position.distance_squared_to(player.global_position):
			best = foe
	if best == null:
		return
	count("stars")
	Vfx.beam(best.global_position, Coop.friend_color(), 1.8)
	player.boon_effects.blast.call_deferred(best.global_position, 2.4, STAR, Coop.friend_color(), AttackData.Element.NONE, 0.0, 26.0, &"d_star")
	Sfx.play(&"zap", -8.0)


## 화면 왼쪽 아래의 상태 칸.
func status() -> Array:
	var list := []
	if fx(&"d_hand") and beside():
		list.append([Database.boon(&"d_hand").icon, Color(0.7, 0.9, 1.0), -1.0, "+%d%%" % roundi(HAND * fx(&"d_hand") * 100.0)])
	if fx(&"d_fury") and alone():
		list.append([Database.boon(&"d_fury").icon, Color(1.0, 0.45, 0.35), -1.0, "+%d%%" % roundi(FURY * 100.0)])
	return list
