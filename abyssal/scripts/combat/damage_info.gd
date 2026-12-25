class_name DamageInfo
extends RefCounted
## 한 번의 타격이 전달하는 모든 정보.

enum Kind { MELEE, PROJECTILE, AREA }
## ECHO는 다른 기기에서 셈할 타격이다. 닿은 것처럼 보이기만 한다.
enum Result { HIT, EVADED, BLOCKED, PARRIED, ECHO }

const CRIT_VARIANCE := 0.08

var amount := 0.0
var is_crit := false
var kind := Kind.MELEE
var source: Combatant
var direction := Vector3.FORWARD
var hit_position := Vector3.ZERO
var knockback := 0.0
var poise_damage := 0.0
var breaks_armor := false
var blockable := true
## 시련에 실패한 벌은 구르는 순간에도 피하지 못한다.
var unavoidable := false
var is_proc := false
## 이 피해를 낸 증강. 판이 끝난 뒤 누가 얼마나 했는지 센다.
var by := &""
## 동료의 화면에서 맞받아친 타격.
var answered := false
var hitstop := 0.0
var shake := 0.0
var attack: AttackData
var element := AttackData.Element.NONE
var status_power := 0.0
## 특수 반응 이름. 피해 숫자 옆에 표시된다.
var label := ""


static func from_attack(attack: AttackData, attacker: Combatant, target_pos: Vector3) -> DamageInfo:
	var info := DamageInfo.new()
	info.source = attacker
	info.is_crit = randf() < attacker.crit_chance
	info.amount = attacker.attack_power * attack.damage_mult * attacker.outgoing_multiplier()
	info.amount *= randf_range(1.0 - CRIT_VARIANCE, 1.0 + CRIT_VARIANCE)
	if info.is_crit:
		info.amount *= attacker.crit_mult
	info.direction = (target_pos - attacker.global_position) * Vector3(1, 0, 1)
	info.direction = info.direction.normalized() if info.direction.length() > 0.01 else attacker.forward()
	info.hit_position = target_pos + Vector3.UP
	info.knockback = attack.knockback
	info.poise_damage = attack.poise_damage
	info.breaks_armor = attack.breaks_armor
	info.blockable = attack.blockable
	info.hitstop = attack.hitstop * (1.5 if info.is_crit else 1.0)
	info.shake = attack.shake
	info.attack = attack
	info.element = attack.element
	info.status_power = attack.status_power
	return info


func make_crit(multiplier: float) -> void:
	if not is_crit:
		is_crit = true
		amount *= multiplier


static func mitigate(raw: float, defense: float) -> float:
	## 방어력 100이면 피해가 절반이 되는 체감 공식.
	return maxf(1.0, raw * 100.0 / (100.0 + maxf(defense, 0.0)))
