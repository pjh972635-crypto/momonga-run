class_name CombatDirector
extends Node
## 동시에 공격하는 적의 수를 제한해, 다수전에서도 읽고 대응할 수 있게 한다.

## 한 명이 플레이어를 발견하면 방 전체가 깨어난다.
signal alerted()

@export var melee_slots := 2
@export var ranged_slots := 2

var _attackers: Array[Enemy] = []


func alert() -> void:
	alerted.emit()


func can_attack(enemy: Enemy) -> bool:
	_attackers = _attackers.filter(func(e: Enemy) -> bool: return is_instance_valid(e) and not e.is_dead)
	var busy := 0
	for attacker in _attackers:
		if attacker == enemy:
			return true
		if attacker.data.ranged == enemy.data.ranged:
			busy += 1
	return busy < (ranged_slots if enemy.data.ranged else melee_slots)


func request(enemy: Enemy) -> bool:
	if not can_attack(enemy):
		return false
	if not _attackers.has(enemy):
		_attackers.append(enemy)
	return true


func release(enemy: Enemy) -> void:
	_attackers.erase(enemy)
