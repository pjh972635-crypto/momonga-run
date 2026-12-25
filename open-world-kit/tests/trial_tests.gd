extends "res://tests/run_tests.gd"
## 보스 시련 검증: 시키는 대로 하면 풀리고, 가만히 있으면 벌을 받는가. 여덟 보스의 연결까지 본다.
## 실행: godot --headless --fixed-fps 60 res://tests/trial_tests.tscn

var _boss: Boss
var _summoned := 0


func _ready() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 5)
	Profile.path = "user://test_trials.json"
	Profile.reset(&"knight")
	_detach.call_deferred()


func _detach() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	await _open_stage()
	_use_stub()
	for room: CombatRoom in _stage.combat_rooms.values():
		room.state = CombatRoom.State.CLEARED
	await test_table()
	await test_counter()
	for kind: StringName in BossTrial.KINDS:
		if OS.has_environment("KIND") and OS.get_environment("KIND") != kind:
			continue
		await test_trial(kind)
	print("TRIAL TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


func _call_boss(id: StringName) -> void:
	await _clear_enemies()
	_reset_player()
	_player.health = _player.max_health
	var room := _stage.layout.room_of_type(DungeonLayout.RoomType.BOSS)
	_stage.dungeon.reveal(room.id)
	_stage.combat_rooms[room.id].set_physics_process(false)
	_player.global_position = room.center() + Vector3(0, 0, 4)
	var director := CombatDirector.new()
	_stage.add_child(director)
	_boss = CombatRoom.BOSS_SCENE.instantiate()
	_boss.setup(Database.table("enemies")[id], director)
	_boss.position = room.center()
	_stage.add_child(_boss)
	_summoned = 0
	_boss.summon_requested.connect(func(list: Array[EnemyData]) -> void: _summoned += list.size())
	await ticks(int(Boss.INTRO_TIME * 60.0) + 10)


func test_table() -> void:
	print("[시련 자료]")
	var used := {}
	for data: EnemyData in Database.table("enemies").values():
		if data.rank < EnemyData.Rank.MINIBOSS:
			continue
		check("%s: 맞받아칠 공격" % data.display_name, data.attacks.any(func(a: AttackData) -> bool: return a.counterable and a.windup >= 0.6))
		if data.rank < EnemyData.Rank.BOSS:
			continue
		check("%s: 페이즈마다 시련" % data.display_name, data.trials.size() == data.phase_thresholds.size() and data.trials.all(func(id: StringName) -> bool: return BossTrial.KINDS.has(id)), data.trials)
		for id in data.trials:
			used[id] = true
	check("모든 시련이 쓰임", used.size() == BossTrial.KINDS.size(), used.keys())


func test_counter() -> void:
	print("[맞받아치기]")
	await _call_boss(&"crypt_king")
	var blow: AttackData = load("res://resources/attacks/king_leap.tres")
	for case: Array in [["skill_shield_charge", true, 1.0], ["knight_slash_1", false, 1.0], ["skill_shield_charge", false, -1.0]]:
		_boss.exposed = 0.0
		_boss._enter(Enemy.State.ENGAGE)
		_boss._start_attack(blow)
		await ticks(10)
		var info := _enemy_hit(DamageInfo.Kind.MELEE, 30.0, -_boss.forward() * case[2])
		info.source = _player
		info.attack = load("res://resources/attacks/%s.tres" % case[0])
		_boss.receive_hit(info)
		check("%s %s: %s" % [case[0], "앞" if case[2] > 0.0 else "뒤", "무너짐" if case[1] else "그대로"], (_boss.exposed > 0.0) == case[1] and (_boss.state == Enemy.State.STAGGER) == case[1], [_boss.exposed, _boss.state])
		await ticks(5)
	_boss.exposed = 2.0
	check("무방비면 더 아픔", is_equal_approx(_boss.taken_multiplier(), Boss.EXPOSED))


## 시련 하나를 열어 끝날 때까지 돌린다. follow면 화면이 시키는 대로 움직인다.
func _play(kind: StringName, follow: bool, limit := 1900) -> Dictionary:
	await _call_boss(&"crypt_king")
	_boss.data = _boss.data.duplicate()
	_boss.data.trials.assign([kind, kind])
	_boss._transition = 0.0
	_boss.phase = 0
	_player.health = _player.max_health
	var hit := _enemy_hit(DamageInfo.Kind.MELEE, 60.0)
	hit.source = _player
	_boss.health = _boss.max_health * 0.65 + 1.0
	_boss.receive_hit(hit)
	_player._iframes = 1.6
	await ticks(int(Boss.PHASE_TIME * 60.0) + 2)
	for blast in _stage.get_children():
		if blast is GroundBlast:
			blast.queue_free()
	var opened: bool = _boss.trial != null
	# 싸움을 잇는 시련에서는 보스의 공격을 빼고 규칙만 본다.
	_boss.data.attacks.clear()
	var before := _player.health
	var trial := _boss.trial
	var low_health := false
	var lasted := 0
	while _boss.trial and lasted < limit:
		lasted += 1
		_player._iframes = 0.0
		if follow:
			var todo := trial.task()
			if todo.has("go"):
				var way: Vector3 = (todo.go - _player.global_position) * Vector3(1, 0, 1)
				_player.global_position += way.limit_length(_player.class_data.move_speed * 0.85 / 60.0)
			elif todo.has("hit") and lasted % 30 == 0:
				var target: Combatant = todo.hit
				var blow := DamageInfo.from_attack(_player.class_data.combo[0], _player, target.global_position)
				blow.hitstop = 0.0
				if target == _boss:
					blow.amount = _boss.max_health * 0.011
				target.receive_hit(blow)
		else:
			_player.global_position = _player.global_position * Vector3(1, 0, 1)
		await get_tree().physics_frame
	return {"opened": opened, "lasted": lasted, "hurt": before - _player.health, "exposed": _boss.exposed, "over": _boss.trial == null, "summoned": _summoned, "left": _stage.get_children().filter(func(n: Node) -> bool: return (n is BossTrial or n is ChainLine or n.is_in_group(&"wards")) and not n.is_queued_for_deletion()).size()}


func test_trial(kind: StringName) -> void:
	print("[시련 %s]" % kind)
	var good := await _play(kind, true)
	check("열리고 끝남 (%.1f초)" % (good.lasted / 60.0), good.opened and good.over)
	check("시키는 대로 하면 다치지 않고 보스가 무방비", good.hurt <= 0.0 and good.exposed > 1.0, good)
	check("끝나면 부하를 부르고 남는 것이 없음", good.summoned > 0 and good.left == 0, good)
	var bad := await _play(kind, false)
	var share: float = bad.hurt / _player.max_health
	check("가만히 있으면 체력 %d%%를 잃음" % roundi(share * 100.0), bad.over and share > 0.12 and share < 0.8 and bad.exposed == 0.0, bad)
	# 시련 도중에 보스가 쓰러지면 깨끗이 닫힌다.
	await _call_boss(&"crypt_king")
	_boss.trial = BossTrial.open(kind, _boss)
	await ticks(30)
	var last := _enemy_hit(DamageInfo.Kind.MELEE, 500.0)
	last.source = _player
	_boss.health = 0.5
	_boss.receive_hit(last)
	await ticks(10)
	check("도중에 쓰러뜨리면 닫힘", _boss.is_dead and _boss.trial == null and _stage.get_children().filter(func(n: Node) -> bool: return n is BossTrial).is_empty())
