class_name EndlessRoom
extends CombatRoom
## 물결이 이어지는 무대. 앞 무리가 거의 쓰러지면 다음 무리가 온다.

const OVERLAP := 2

var plan: WavePlan
var laws: Dictionary[StringName, int] = {}


func start(next: WavePlan) -> void:
	plan = next
	_waves = plan.groups
	_wave = 0
	state = State.FIGHTING
	sealed = true
	_director.melee_slots = 2 + laws.get(&"frenzy", 0)
	_director.ranged_slots = 2 + laws.get(&"frenzy", 0)
	Events.room_locked.emit(room)
	Sfx.music(&"" if WavePlan.is_boss_wave(plan.number) else Run.region().music_combat, 0.6)
	_queue_wave(0.7)


func _spawn(group: Array, _patrolling: bool) -> void:
	var used: Array[Vector3] = []
	for index in group.size():
		var data: EnemyData = group[index]
		var is_boss := data.rank >= EnemyData.Rank.BOSS
		var pos := room.center() + Vector3((index * 2 - group.size() + 1) * 3.2, 0, 0) if is_boss else _pick_spawn(used)
		used.append(pos)
		_place(data, pos, EliteAffix.pick() if not is_boss and randf() < plan.affix_chance else &"")


func _empower(enemy: Enemy) -> void:
	enemy.empower(plan.health, plan.attack)
	enemy.pause_scale = pow(0.72, laws.get(&"frenzy", 0))
	enemy.stride = 1.0 + 0.25 * mini(laws.get(&"haste", 0), 3)
	enemy.extra_regen = 0.012 * laws.get(&"mending", 0)
	enemy.armor = 1.0 - pow(0.82, laws.get(&"shell", 0))


func _check_progress() -> void:
	if state != State.FIGHTING or _spawning:
		return
	if _wave < _waves.size():
		if _members.size() <= OVERLAP:
			_queue_wave(WAVE_DELAY)
	elif _members.is_empty():
		_clear()


func _clear() -> void:
	state = State.CLEARED
	Sfx.play(&"clear", -2.0)
	if WavePlan.is_boss_wave(plan.number):
		Sfx.music(Run.region().music_ambient, 2.0)
	Events.room_cleared.emit(room)
