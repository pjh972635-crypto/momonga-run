class_name CombatRoom
extends Node3D
## 전투방 하나의 진행: 순찰 -> 진입 시 봉쇄 -> 웨이브 -> 정리.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS_SCENE := preload("res://scenes/boss.tscn")
const SPAWN_CLEARANCE := 6.5
const SPAWN_SPACING := 2.4
const WAVE_DELAY := 1.2
const MEMBER_MAX := 12
## 기둥 뒤에 끼어 서로 닿지 못한 채 이만큼 지나면 트인 자리로 옮긴다.
const SEEP := 5.0
const CHECK := 20
## 문턱에서 이만큼 안으로 들어와야 문이 닫힌다.
const ENTRY_MARGIN := 1.7

enum State { DORMANT, WAITING, FIGHTING, CLEARED }

var state := State.DORMANT
var room: DungeonLayout.Room
var encounter: EncounterData

var _wave := 0
var _waves: Array[Array] = []
var _gates: Array = []
var _spawn_points: Array[Vector3] = []
var _bounds := Rect2()
var _layout: DungeonLayout
var _player: Player
var _director := CombatDirector.new()
var _members: Array[Enemy] = []
var _spawning := false
var _affixed := false
## 적 -> 마지막으로 움직인 자리, 그 뒤로 지난 시간
var _seen := {}
var _stuck := {}
## 협동에서 방을 연 쪽이 움직이는 방인가. 여기서는 시키는 대로 비추기만 한다.
var echo := false
## 문이 없어도 밖으로 나간 이를 들인다.
var sealed := false


func setup(layout: DungeonLayout, target: DungeonLayout.Room, gates: Array, data: EncounterData, player: Player) -> void:
	room = target
	encounter = data
	_waves = data.waves()
	if Vow.on(&"more") and data.kind == "combat":
		_waves.append(_waves[0].duplicate())
	_gates = gates
	_player = player
	echo = Coop.follows()
	if Coop.is_on():
		_director.melee_slots += 1
		_director.ranged_slots += 1
	add_child(_director)
	_layout = layout
	for cell in layout.cells_of(room):
		# 구석에는 소품이 있다.
		if not layout.ramps.has(cell) and not layout.is_corner(cell):
			_spawn_points.append(DungeonLayout.to_world(cell))
	var corner := (Vector2(room.rect.position) - Vector2(0.5, 0.5)) * DungeonLayout.CELL
	_bounds = Rect2(corner, Vector2(room.rect.size) * DungeonLayout.CELL).grow(-ENTRY_MARGIN)
	Events.combatant_died.connect(_on_combatant_died)


## 방이 보이기 시작하면 첫 웨이브를 순찰 상태로 배치한다.
func awaken() -> void:
	if state != State.DORMANT:
		return
	if echo:
		state = State.WAITING
		Coop.relay("wake", [room.id])
		return
	state = State.WAITING
	if room.type == DungeonLayout.RoomType.BOSS:
		return
	_spawn(_waves[0], true)
	_advance(1)


## 싸움의 소리를 정하는 지역.
func theme() -> RegionData:
	return Run.region()


func members() -> Array[Enemy]:
	return _members.filter(func(e: Enemy) -> bool: return is_instance_valid(e))


func enemies_left() -> int:
	return _members.size()


func _physics_process(_delta: float) -> void:
	if state == State.WAITING:
		if not echo and _entered() and not Coop.anyone_choosing():
			_begin()
	elif state == State.FIGHTING and Engine.get_physics_frames() % CHECK == 0:
		if _gates or sealed:
			_keep_inside()
		if not echo:
			_seep(CHECK / float(Engine.physics_ticks_per_second))


## 살아 있는 누군가 들어섰는가.
func _entered() -> bool:
	if not Coop.is_on():
		return _bounds.has_point(Vector2(_player.global_position.x, _player.global_position.z))
	return Coop.heroes().any(func(who: Combatant) -> bool: return _bounds.has_point(Vector2(who.global_position.x, who.global_position.z)))


## 가장 가까운 모험가.
func _nearest(at: Vector3) -> Combatant:
	var best: Combatant = _player
	for who in Coop.heroes() if Coop.is_on() else []:
		if best.is_dead or who.global_position.distance_squared_to(at) < best.global_position.distance_squared_to(at):
			best = who
	return best


func _advance(next: int) -> void:
	_wave = next
	if not echo:
		Coop.relay("wave", [room.id, _wave])


## 문이 닫히는 순간 문턱에 있던 적이 밖에 갇히면 방이 끝나지 않는다. 밖으로 나간 이는 안으로 들인다.
func _keep_inside() -> void:
	var inner := _bounds.grow(ENTRY_MARGIN)
	var everyone: Array = [_player]
	if not echo:
		everyone.append_array(_members)
	for who: Combatant in everyone:
		if not is_instance_valid(who) or who.is_dead and not Coop.is_on():
			continue
		var flat := Vector2(who.global_position.x, who.global_position.z)
		if inner.has_point(flat) and _layout.chunk_at(who.global_position) == room.id:
			continue
		who.global_position = _indoors(flat.clamp(_bounds.position, _bounds.end))
		who.reset_physics_interpolation()
		Vfx.dust(who.global_position, 8)


## 밀려나 기둥 뒤나 구석에 끼면 때릴 수도 맞을 수도 없어 싸움이 끝나지 않는다. 스며들었다가 보이는 자리에서 솟는다.
func _seep(passed: float) -> void:
	for enemy: Enemy in members():
		var at := enemy.global_position
		var prey := _nearest(at)
		if enemy.is_dead or enemy.state == Enemy.State.SPAWN or enemy.data.move_speed <= 0.5 or at.distance_to(_seen.get(enemy, Vector3.INF)) > 0.35 or MeleeQuery.has_line_of_sight(get_world_3d(), at, prey.global_position):
			_seen[enemy] = at
			_stuck[enemy] = 0.0
			continue
		_stuck[enemy] += passed
		if _stuck[enemy] < SEEP:
			continue
		_stuck[enemy] = 0.0
		var best := Vector3.INF
		for point in _spawn_points:
			var gap := point.distance_to(prey.global_position)
			if gap > 3.0 and (not best.is_finite() or gap < best.distance_to(prey.global_position)) and MeleeQuery.has_line_of_sight(get_world_3d(), point, prey.global_position):
				best = point
		if best.is_finite():
			Vfx.dust(at, 10)
			enemy.global_position = best
			enemy.reset_physics_interpolation()
			enemy.face_direction(prey.global_position - best)
			Vfx.dust(best, 10)


## 방의 윤곽 안쪽에서 가장 가까운 자리.
func _indoors(flat: Vector2) -> Vector3:
	var at := Vector3(flat.x, 0, flat.y)
	if _layout.chunk_at(at) == room.id:
		return at
	var best := _spawn_points[0]
	for point in _spawn_points:
		if point.distance_squared_to(at) < best.distance_squared_to(at):
			best = point
	return best


func _begin() -> void:
	state = State.FIGHTING
	if not echo:
		Coop.relay("seal", [room.id, false])
	for gate: Gate in _gates:
		gate.set_closed(true)
	Events.camera_shake.emit(0.3)
	Events.room_locked.emit(room)
	if room.type == DungeonLayout.RoomType.BOSS:
		Sfx.music(&"", 0.8)
		if not echo:
			_queue_wave(1.0)
		return
	Sfx.music(theme().music_combat, 0.6)
	if echo:
		return
	_director.alert()
	_check_progress()


## 문을 닫지 않고 바로 시작하는 싸움.
func ambush() -> void:
	state = State.FIGHTING
	Events.room_locked.emit(room)
	Sfx.music(theme().music_combat, 0.6)
	if echo:
		return
	Coop.relay("seal", [room.id, true])
	_queue_wave(0.4)


func _queue_wave(delay: float) -> void:
	_spawning = true
	get_tree().create_timer(delay, false, true).timeout.connect(func() -> void:
		_spawning = false
		if _nearest(room.center()).is_dead:
			return
		Sfx.play(&"summon", -4.0)
		_advance(_wave + 1)
		_spawn(_waves[_wave - 1], false))


func _spawn(group: Array, patrolling: bool) -> void:
	var used: Array[Vector3] = []
	var special := -1
	if encounter.kind == "rare":
		special = 0
	elif not _affixed and encounter.kind == "combat" and room.depth >= 2 and randf() < EliteAffix.CHANCE or Vow.on(&"named") and not _affixed and encounter.kind == "combat":
		_affixed = true
		special = randi() % group.size()
	for index in group.size():
		var data: EnemyData = group[index]
		var is_boss := data.rank >= EnemyData.Rank.BOSS
		var pos := room.center() if is_boss else _pick_spawn(used, data.retreat_distance > 0.0)
		used.append(pos)
		_place(data, pos, EliteAffix.pick() if index == special else &"", patrolling)


## 태어나기 직전의 적을 더 다듬는다.
func _empower(enemy: Enemy) -> void:
	enemy.empower(Run.rules().health, Run.rules().attack)
	Vow.burden(enemy)
	if Coop.is_on():
		enemy.empower(Coop.TOUGH, 1.0)


func _place(data: EnemyData, pos: Vector3, affix := &"", patrolling := false) -> Enemy:
	var enemy: Enemy = (BOSS_SCENE if data.rank >= EnemyData.Rank.BOSS else ENEMY_SCENE).instantiate()
	enemy.setup(Vow.enrage(data) if data.rank >= EnemyData.Rank.BOSS and not Run.is_endless() else data, _director)
	enemy.scale_to(room.depth, Run.region())
	_empower(enemy)
	enemy.affix = affix
	enemy.room = self
	enemy.position = pos
	if patrolling:
		enemy.start_patrolling(_spawn_points)
	if enemy is Boss:
		Sfx.music(theme().music_boss, 0.5)
		enemy.summon_requested.connect(_spawn.bind(false))
	_members.append(enemy)
	add_child(enemy)
	enemy.reset_physics_interpolation()
	if Coop.leads():
		Coop.enlist(enemy)
		Coop.announce(enemy, room.id, patrolling)
	return enemy


# --- 협동: 방을 연 쪽이 시키는 대로 ---

func mirror_enemy(id: int, data: EnemyData, pos: Vector3, affix: StringName, patrolling: bool, facing: float) -> Enemy:
	if state == State.DORMANT:
		state = State.WAITING
	var enemy: Enemy = (BOSS_SCENE if data.rank >= EnemyData.Rank.BOSS else ENEMY_SCENE).instantiate()
	enemy.net_id = id
	enemy.become_echo()
	enemy.setup(Vow.enrage(data) if data.rank >= EnemyData.Rank.BOSS else data, _director)
	enemy.scale_to(room.depth, Run.region())
	enemy.affix = affix
	enemy.room = self
	enemy.position = pos * Vector3(1, 0, 1)
	if patrolling:
		enemy.start_patrolling(_spawn_points)
	if enemy is Boss:
		Sfx.music(theme().music_boss, 0.5)
	_members.append(enemy)
	add_child(enemy)
	enemy.face_direction(Vector3(sin(facing), 0, cos(facing)))
	enemy.reset_physics_interpolation()
	return enemy


func mirror_wave(wave: int) -> void:
	_wave = wave
	if wave > 1 or state == State.FIGHTING:
		Sfx.play(&"summon", -4.0)


func mirror_seal(ambushed: bool) -> void:
	if state in [State.FIGHTING, State.CLEARED]:
		return
	if ambushed:
		ambush()
	else:
		_begin()


func mirror_open() -> void:
	if state != State.CLEARED:
		_clear()


## 혼자 남았다. 이 방을 넘겨받는다.
func come_alive() -> void:
	_director.melee_slots -= 1
	_director.ranged_slots -= 1
	for enemy in members():
		enemy.come_alive()
	if not echo:
		return
	echo = false
	for enemy in members():
		if enemy is Boss and not enemy.summon_requested.is_connected(_spawn):
			enemy.summon_requested.connect(_spawn.bind(false))
	if state == State.WAITING and _wave == 0 and room.type != DungeonLayout.RoomType.BOSS:
		state = State.DORMANT
		awaken()
	elif state == State.FIGHTING:
		_director.alert()
		_check_progress()


## 전투 중에 새 적이 끼어든다: 알에서 깨어나거나, 갈라지거나, 숙주에서 기어 나온다.
## 끝없이 불어나지 않게 상한이 있다.
func join(data: EnemyData, pos: Vector3) -> Enemy:
	if echo or state != State.FIGHTING or _members.size() >= MEMBER_MAX:
		return null
	var inner := _bounds.grow(ENTRY_MARGIN * 0.4)
	var flat := Vector2(pos.x, pos.z).clamp(inner.position, inner.end)
	return _place(data, _indoors(flat))


## 멀리서 쏘는 적은 2층을 좋아한다.
func _pick_spawn(used: Array[Vector3], shooter := false) -> Vector3:
	var best := _spawn_points[0]
	var best_score := -INF
	for point in _spawn_points:
		var pos := point + Vector3(randf_range(-0.7, 0.7), 0, randf_range(-0.7, 0.7))
		var to_player := pos.distance_to(_nearest(pos).global_position)
		var score := randf() * 4.0 - absf(to_player - SPAWN_CLEARANCE - 2.5) * 0.4
		if to_player < SPAWN_CLEARANCE:
			score -= 50.0
		if shooter and Ground.is_raised(pos):
			score += 5.0
		for other in used:
			if pos.distance_to(other) < SPAWN_SPACING:
				score -= 20.0
		if score > best_score:
			best_score = score
			best = pos
	return best


func _on_combatant_died(who: Combatant, _info: DamageInfo) -> void:
	if who is not Enemy or not _members.has(who):
		return
	_members.erase(who)
	if echo:
		return
	if who is Boss and not _members.any(func(e: Enemy) -> bool: return e is Boss):
		# 왕이 쓰러지면 소환된 망자도 무너진다.
		for minion: Enemy in _members.duplicate():
			minion.collapse()
	_check_progress()


func _check_progress() -> void:
	if state != State.FIGHTING or _members or _spawning:
		return
	if _wave < _waves.size():
		_queue_wave(WAVE_DELAY)
	else:
		_clear()


func _clear() -> void:
	state = State.CLEARED
	if not echo:
		Coop.relay("open", [room.id])
	for gate: Gate in _gates:
		gate.set_closed(false)
	Sfx.music(theme().music_ambient, 2.0)
	Sfx.play(&"clear", -2.0)
	Events.room_cleared.emit(room)
