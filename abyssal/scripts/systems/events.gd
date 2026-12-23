extends Node
## 전역 이벤트 버스. 전투/던전/UI가 서로를 직접 참조하지 않게 한다.

signal hit_landed(info: DamageInfo, target: Combatant, result: int, dealt: float)
signal combatant_died(who: Combatant, info: DamageInfo)
signal enemy_spawned(enemy: Combatant)
signal room_entered(room: DungeonLayout.Room)
signal room_locked(room: DungeonLayout.Room)
signal room_cleared(room: DungeonLayout.Room)
signal boss_engaged(boss: Boss)
signal boss_phase(boss: Boss, phase: int)
signal status_damage(target: Combatant, amount: float)
signal player_healed(amount: float)
signal toast(text: String, icon: Texture2D, color: Color)
signal run_completed()
signal player_died()
signal camera_shake(amount: float)
