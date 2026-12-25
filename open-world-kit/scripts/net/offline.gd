extends Node
## 함께하기의 빈자리. 이 킷은 혼자 하는 세계라 언제나 "이어져 있지 않다"고 답한다.
## 적과 플레이어는 때리고 맞는 순간마다 이곳에 알리므로, 온라인을 붙일 때는 이 파일만 바꿔 끼우면 된다.

## 함께일 때 적의 체력에 곱하던 값.
const TOUGH := 1.0

var hush := 0
var trusted := false


func is_on() -> bool:
	return false


func leads() -> bool:
	return false


func follows() -> bool:
	return false


func mate_stands() -> bool:
	return false


func anyone_choosing() -> bool:
	return false


func heroes() -> Array[Combatant]:
	return []


## 쓰러졌을 때 누군가 일으켜 줄 수 있는가.
func fall() -> bool:
	return false


func relay(_what: String, _data: Array) -> void:
	pass


func show_strike(_enemy: Combatant, _attack: AttackData, _target: Combatant) -> void:
	pass


func show_hit(_enemy: Combatant, _info: DamageInfo, _dealt: float) -> void:
	pass


func show_drain(_enemy: Combatant, _amount: float) -> void:
	pass


func show_dodge(_way: Vector3) -> void:
	pass


func show_attack(_player: Combatant, _attack: AttackData, _skill: SkillData) -> void:
	pass
