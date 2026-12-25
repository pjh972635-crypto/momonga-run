extends Node
## 전역 이벤트 버스. 전투/던전/UI가 서로를 직접 참조하지 않게 한다.

signal hit_landed(info: DamageInfo, target: Combatant, result: int, dealt: float)
signal combatant_died(who: Combatant, info: DamageInfo)
signal enemy_spawned(enemy: Combatant)
signal room_entered(room: DungeonLayout.Room)
signal room_locked(room: DungeonLayout.Room)
signal room_cleared(room: DungeonLayout.Room)
signal boss_engaged(boss: Boss)
## 쓰러졌다가 다시 일어섰다.
signal boss_rose(boss: Boss)
signal boss_phase(boss: Boss, phase: int)
signal status_damage(target: Combatant, amount: float)
signal player_healed(amount: float)
## 떠밀린 이가 구덩이에 떨어졌다.
signal pit_fell(who: Combatant, at: Vector3)
signal toast(text: String, icon: Texture2D, color: Color)
## 환경 장치의 예고. seconds 동안 화면에 남는다.
signal region_warning(title: String, advice: String, seconds: float, color: Color)
signal secret_found()
## 세계에서 새로운 곳을 찾았다.
signal discovered(place: StringName)
signal run_completed()
signal player_died()
signal camera_shake(amount: float)
