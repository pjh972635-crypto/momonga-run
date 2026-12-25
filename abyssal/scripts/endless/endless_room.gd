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
	Sfx.music(&"" if plan.boss else theme().music_combat, 0.6)
	if not echo:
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


## 비친 적도 법칙의 껍질을 두른다. 체력과 힘은 알려 온 대로다.
func mirror_enemy(id: int, data: EnemyData, pos: Vector3, affix: StringName, patrolling: bool, facing: float) -> Enemy:
	var enemy := super(id, data, pos, affix, patrolling, facing)
	enemy.armor = 1.0 - pow(0.82, laws.get(&"shell", 0))
	return enemy


func _check_progress() -> void:
	if state != State.FIGHTING or _spawning:
		return
	if _wave < _waves.size():
		if _members.size() <= (0 if plan.boss else OVERLAP):
			_queue_wave(WAVE_DELAY)
	elif _members.is_empty():
		_clear()


func _clear() -> void:
	state = State.CLEARED
	if not echo:
		Coop.relay("open", [room.id])
	Sfx.play(&"clear", -2.0)
	if plan.boss:
		Sfx.music(theme().music_ambient, 2.0)
	Events.room_cleared.emit(room)
