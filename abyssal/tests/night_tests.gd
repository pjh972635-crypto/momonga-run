extends "res://tests/descent_tests.gd"
## 밤 검증: 표의 셈, 열리는 차례와 옛 저장본, 그리고 실제 판에서 규칙이 도는가.

func _ready() -> void:
	seed(7)
	Profile.path = "user://test_nights.json"
	Profile.reset(&"knight")
	Profile.coached = true
	_detach.call_deferred()


func _detach() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	_table()
	_ladder()
	await _rules()
	await _deepest()
	print("TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


func _table() -> void:
	print("[밤의 표]")
	check("열다섯 밤", Night.TABLE.size() == Night.MAX and Night.ORDER.size() == Night.MAX)
	check("셋에 하나는 규칙을 바꾼다", range(1, Night.MAX + 1).all(func(n: int) -> bool: return Night.is_rule(n) == (n % 3 == 0)))
	check("본래의 심연은 그대로다", Night.might(true, 0) == Vector2.ONE and Night.might(false, Night.STORY) == Vector2.ONE)
	var rising := range(1, Night.MAX + 1).all(func(n: int) -> bool: return Night.might(true, n).x >= Night.might(true, n - 1).x and Night.might(true, n).y >= Night.might(true, n - 1).y)
	check("밤이 깊을수록 단단하고 아프다", rising and Night.might(false, 15).is_equal_approx(Vector2(1.2, 1.28)), [Night.might(false, 15), Night.might(true, 15)])
	check("깊은 곳의 힘은 셋째 막부터", Night.might(false, 14, 10) == Night.might(false, 13, 10) and Night.might(false, 14, 11).is_equal_approx(Night.might(false, 13, 11) * Night.DEEP))
	var total := func(on: int, step: int) -> float:
		var plan := DescentPlan.plan_step(step, 7)
		Night.bend(plan, 7, on)
		return Night._souls(plan) * plan.bounty
	check("무리가 늘어도 혼은 그대로다", range(1, 5).all(func(step: int) -> bool: return is_equal_approx(total.call(8, step), total.call(7, step))), [total.call(7, 2), total.call(8, 2)])
	var plain := DescentPlan.plan_step(3, 9)
	var bent := DescentPlan.plan_step(3, 9)
	Night.bend(bent, 9, 8)
	check("무리마다 하나가 더 온다", range(plain.groups.size()).all(func(i: int) -> bool: return bent.groups[i].size() == plain.groups[i].size() + int(plain.groups[i].any(func(e: EnemyData) -> bool: return e.rank < EnemyData.Rank.ELITE))))
	check("변이가 잦아진다", is_equal_approx(bent.affix_chance, plain.affix_chance + Night.TWISTED))
	var again := DescentPlan.plan_step(3, 9)
	Night.bend(again, 9, 8)
	check("같은 시드는 같은 판", again.groups == bent.groups)
	var lord := DescentPlan.plan_step(5, 9)
	var size: int = lord.groups[0].size()
	Night.bend(lord, 9, 15)
	check("주인의 자리에는 끼어들지 않는다", lord.groups[0].size() == size)
	var hidden := {}
	for run_seed in range(1, 60):
		for step: int in [2, 3, 4, 7]:
			var doors := Doors.offer(step, run_seed)
			var at := Night.veiled(doors, step, run_seed, 9)
			hidden[at] = true
			if at >= 0 and doors[at].id in [&"heal", &"fog"]:
				hidden["bad"] = true
	check("가려진 문은 자리를 바꿔 가며 하나", hidden.has(0) and hidden.has(1) and hidden.has(2) and not hidden.has("bad"), hidden.keys())
	check("주인의 문은 가리지 않는다", Night.veiled(Doors.offer(5, 3), 5, 3, 15) == -1)


func _ladder() -> void:
	print("[열리는 차례]")
	check("처음에는 밤이 없다", Profile.open_night() == 0)
	Profile.night = 5
	check("열지 못한 밤에는 갈 수 없다", Profile.night_now() == 0)
	Profile.record_descent(9, 300, false, &"", &"knight", 0)
	check("지면 열리지 않는다", Profile.open_night() == 0)
	Profile.record_descent(16, 700, true, &"", &"knight", Night.STORY)
	check("이야기로 이기면 열리지 않는다", Profile.open_night() == 0)
	Profile.record_descent(16, 700, true, &"", &"knight", 0)
	check("이기면 첫째 밤이 열린다", Profile.open_night() == 1 and Profile.open_night(true) == 0 and Profile.open_night(false, &"mage") == 0)
	Profile.record_descent(16, 700, true, &"", &"knight", 0, true)
	check("둘의 밤은 따로 연다", Profile.open_night(true) == 1)
	Profile.record_descent(16, 700, true, &"", &"knight", 1)
	Profile.record_descent(16, 700, true, &"", &"knight", 0)
	check("얕은 밤을 다시 이겨도 닫히지 않는다", Profile.open_night() == 2)
	Profile.record_descent(16, 700, true, &"", &"knight", Night.MAX)
	check("열다섯에서 멈춘다", Profile.open_night() == Night.MAX)
	Profile.night = 7
	Profile.save()
	Profile.load_from_disk()
	check("저장된다", Profile.night == 7 and Profile.open_night() == Night.MAX and Profile.open_night(true) == 1)
	# 밤이 없던 때의 저장본
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Profile.path))
	old.erase("night")
	old.descent = {"knight": {"runs": 5, "wins": 2, "best": 16}, "mage": {"runs": 2, "best": 9}}
	FileAccess.open(Profile.path, FileAccess.WRITE).store_string(JSON.stringify(old))
	Profile.load_from_disk()
	check("전에 이긴 직업은 첫째 밤이 열려 있다", Profile.open_night() == 1 and Profile.open_night(false, &"mage") == 0 and Profile.night == 0)
	old.difficulty = 0
	FileAccess.open(Profile.path, FileAccess.WRITE).store_string(JSON.stringify(old))
	Profile.load_from_disk()
	check("이야기로 하던 이는 이야기에서 잇는다", Profile.night == Night.STORY)


func _rules() -> void:
	print("[실제 판]")
	Profile.night = Night.STORY
	await _open(1)
	check("이야기는 적이 덜 아프다", Run.difficulty == 0 and Run.night == 0 and Run.rules().attack < 1.0)
	Profile.difficulty = 2
	Profile.night = 0
	await _open(1)
	check("옛길의 난이도는 끌려오지 않는다", Run.difficulty == 1 and Run.night == 0 and Run.fortune.step == Fate.DRAW_STEP and Run.fortune.room == Fate.ROOM)
	Profile.difficulty = 1
	Profile.descent.knight.deep = 15
	Profile.night = 12
	await _open(1, &"twins")
	_stage.ui.modal.close() if _stage.ui.is_open() else null
	check("뽑기 값이 더 빨리 오른다", Run.night == 12 and Run.fortune.step == Fate.DRAW_STEP + Night.COST, [Run.night, Run.fortune.step])
	check("운명이 정한 칸에서 둘이 준다", Run.fortune.room == 8 and Run.fortune.top == Night.POCKET_TOP, Run.fortune.room)
	Run.fortune.widen(20)
	check("칸은 열일곱까지", Run.fortune.room == 17)
	await _fight(1)
	var foe: Enemy = get_tree().get_nodes_in_group(&"enemies")[0]
	check("적이 빨라진다", foe.stride > 1.1, foe.stride)
	_player.health = _player.max_health * 0.5
	var before := _player.health
	_frail = true
	await _clear()
	_frail = false
	await ticks(3)
	check("저절로 낫지 않는다", _player.health <= before + 1.0, [before, _player.health])
	if _stage.ui.is_open():
		_stage.ui.modal.close()
	Run.fortune.waiting = true
	await ticks(20)
	var veiled: Array = _stage.doors.filter(func(d: FateDoor) -> bool: return d.veiled)
	check("문 하나가 가려졌다", _stage.doors.size() == 3 and veiled.size() == 1 and veiled[0].title().ends_with("가려진 문"))
	check("적힌 것을 책갈피가 잇는다", Bookmark.read().night == 12 and "열두째 밤" in Bookmark.line(Bookmark.read()), Bookmark.line(Bookmark.read()))
	await _reboot()
	check("이어도 같은 밤이다", Run.night == 12 and Run.difficulty == 1 and Run.fortune.step == Fate.DRAW_STEP + Night.COST and Run.fortune.top == 17)
	check("같은 문이 가려져 있다", _stage.doors.filter(func(d: FateDoor) -> bool: return d.veiled).size() == 1)
	Bookmark.clear()


## 열다섯째 밤의 끝: 끝의 목소리가 한 번 더 일어선다.
func _deepest() -> void:
	print("[열다섯째 밤의 끝]")
	Profile.night = 15
	await _open(DescentPlan.LAST)
	_stage.ui.modal.close() if _stage.ui.is_open() else null
	var opened_before: int = Profile.open_night()
	await _fight(DescentPlan.LAST)
	var boss: Boss = null
	for foe in get_tree().get_nodes_in_group(&"enemies"):
		if foe is Boss:
			boss = foe
	check("끝의 목소리가 있다", boss != null and boss.breaths == 1)
	boss.state = Enemy.State.ENGAGE
	boss._transition = 0.0
	var rose := [0]
	Events.boss_rose.connect(func(_b: Boss) -> void: rose[0] += 1)
	boss.accept_drain(boss.health + 10.0, _player)
	check("쓰러지는 대신 일어선다", not boss.is_dead and rose[0] == 1 and is_equal_approx(boss.health, boss.max_health * Night.RISE), [boss.is_dead, boss.health / boss.max_health])
	_player.health = _player.max_health * 0.5
	_player.heal(50.0)
	check("그 뒤로는 낫지 않는다", _player.parched and is_equal_approx(_player.health, _player.max_health * 0.5), _player.health / _player.max_health)
	var blow := DamageInfo.from_attack(_player.class_data.combo[0], _player, boss.global_position)
	check("일어서는 동안은 다치지 않는다", boss.receive_hit(blow) == DamageInfo.Result.EVADED)
	await ticks(int(Boss.PHASE_TIME * 60.0) + 5)
	boss.accept_drain(boss.health + 10.0, _player)
	check("두 번째에는 쓰러진다", boss.is_dead and rose[0] == 1)
	await _clear()
	await ticks(4)
	check("이긴 판이 된다", _stage.won)
	check("이기고 나면 다시 낫는다", not _player.parched)
	var done := Run.finish(true)
	check("열다섯째 밤이 적힌다", done.night == 15 and done.opened == 0 and opened_before == 15 and Profile.descent_record().deep == 16, [done.night, done.opened, Profile.descent_record()])
	Profile.night = 0
	Profile.descent.knight.deep = 1
	await _open(1)
	Run.stats.rooms = 16
	done = Run.finish(true)
	check("이미 연 밤은 새로 열렸다고 하지 않는다", done.opened == 0)
	Profile.night = 1
	await _open(1)
	Run.stats.rooms = 16
	done = Run.finish(true)
	check("새로 열린 밤을 알려 준다", done.opened == 2, done.opened)
