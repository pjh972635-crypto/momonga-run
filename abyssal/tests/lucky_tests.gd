extends "res://tests/descent_tests.gd"
## 싸움 속의 운 검증. PART=rules(셈)|bets(문에 걸린 내기)|chest(도망치는 상자)|wheel(운명의 바퀴)|quiet(싸움이 끝난 자리의 독)

func _ready() -> void:
	seed(7)
	Profile.path = "user://test_lucky_%s.json" % OS.get_environment("PART")
	Profile.reset(&"knight")
	Profile.coached = true
	_detach.call_deferred()


func _detach() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	match OS.get_environment("PART"):
		"bets": await _bets()
		"chest": await _chest()
		"wheel": await _wheel()
		"quiet": await _quiet()
		_: _rules()
	print("TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


# --- 셈 ---

func _rules() -> void:
	print("[내기의 셈]")
	Run.region_id = Run.DESCENT
	Run.begin(5)
	var plan := DescentPlan.plan_step(7, 5)
	var many: int = plan.groups.reduce(func(sum: int, g: Array) -> int: return sum + g.size(), 0)
	check("서둘러의 시간은 적의 수로 정한다", Wager.seconds(plan) == roundf(Wager.BASE + many * Wager.EACH[1]), [Wager.seconds(plan), many])
	var clean := Wager.open(&"clean", plan)
	for i in Wager.HITS:
		clean.hurt()
	check("무사히: 한 번은 괜찮다", clean.state == Wager.State.OPEN and clean.progress() == "1 / 1")
	clean.hurt()
	check("둘째에 깨진다", clean.state == Wager.State.BROKEN and not clean.settle())
	check("안 맞고 끝내면 지킨 것", Wager.open(&"clean", plan).settle())
	var pair := Wager.open(&"clean", plan, true)
	for i in Wager.HITS_PAIR:
		pair.hurt()
	check("둘이면 합쳐 셋까지", pair.settle())
	var swift := Wager.open(&"swift", plan)
	swift.tick(Wager.seconds(plan) - 0.5)
	check("서둘러: 시간이 남으면 지킨 것", swift.progress() == "1초" and swift.settle())
	swift = Wager.open(&"swift", plan)
	swift.tick(Wager.seconds(plan) + 0.1)
	check("시간이 다하면 깨진다", not swift.settle())
	check("셋째 막의 한꺼번에는 넷", Wager.open(&"sweep", DescentPlan.plan_step(12, 5)).goal == 4 and Wager.open(&"sweep", plan).goal == 3)
	var sweep := Wager.open(&"sweep", plan)
	sweep.fell()
	sweep.tick(1.5)
	sweep.fell()
	sweep.tick(1.0)
	sweep.fell()
	check("한꺼번에: 띄엄띄엄 쓰러뜨리면 아니다", sweep.state == Wager.State.OPEN and sweep.count == 2, [sweep.count])
	sweep.fell()
	check("2초 안의 셋이면 바로 지킨 것", sweep.state == Wager.State.KEPT and sweep.settle())
	check("끝까지 못 하면 깨진다", not Wager.open(&"sweep", plan).settle())
	for id in Wager.ORDER:
		check("조건 한 줄: %s" % id, Wager.rule(id, plan).length() > 6)
	print("[문]")
	var both := 0
	var wrong := 0
	var bets := {}
	var steps := 0
	for run_seed in range(1, 301):
		for step in range(2, DescentPlan.LAST):
			if DescentPlan.is_lord(step):
				continue
			steps += 1
			var doors := Doors.offer(step, run_seed)
			var dared := doors.filter(func(d: Dictionary) -> bool: return d.has("dare"))
			both += int(dared.size() > 1 or dared and doors.any(func(d: Dictionary) -> bool: return d.elite))
			for one: Dictionary in dared:
				wrong += int(not Doors.GUARDED.has(one.id))
				bets[one.dare] = bets.get(one.dare, 0) + 1
			wrong += int(doors != Doors.offer(step, run_seed))
	var total: int = bets.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	check("한 갈림길에 내기와 정예가 함께 서지 않는다", both == 0, both)
	check("두 배가 뜻 있는 문에만, 같은 시드면 같은 내기", wrong == 0, wrong)
	check("세 내기가 고루 나온다", bets.size() == 3 and bets.values().min() > total / 4, bets)
	check("갈림길 셋에 하나쯤 (%d%%)" % roundi(total * 100.0 / steps), total * 1.0 / steps > 0.25 and total * 1.0 / steps < 0.55)
	var shaded := range(1, 200).filter(func(s: int) -> bool:
		var doors := Doors.offer(8, s, true)
		return doors.filter(func(d: Dictionary) -> bool: return d.id == &"shade").size() != 1 or doors.any(func(d: Dictionary) -> bool: return d.id == &"shade" and d.has("dare")))
	check("그늘의 문에는 내기가 없다", shaded.is_empty(), shaded.size())
	print("[찾아오는 것]")
	var bad := 0
	var counts := {&"chest": 0, &"wheel": 0}
	var first := 0
	for run_seed in range(1, 501):
		var acts := {}
		for step in range(1, 40):
			var who := LuckyFight.visitor(step, run_seed)
			if who == &"":
				continue
			bad += int(step == 1 or DescentPlan.is_lord(step))
			var key := "%d%s" % [DescentPlan.act_of(step), who]
			bad += int(acts.has(key))
			acts[key] = true
			if step < DescentPlan.LAST:
				counts[who] += 1
		first += int(acts.has("0chest"))
	check("첫 걸음과 주인의 자리에는 오지 않고, 한 막에 한 번씩만", bad == 0, bad)
	check("첫 막에서는 상자를 꼭 만난다", first == 500, first)
	check("한 판에 상자와 바퀴가 두세 번씩", counts[&"chest"] / 500.0 > 2.2 and counts[&"wheel"] / 500.0 > 1.8 and counts[&"wheel"] / 500.0 < 2.8, counts)
	var slots := {}
	for i in 6000:
		var slot := FloorWheel.slot_of(i % 40 + 1, i * 7 + 3)
		slots[slot] = slots.get(slot, 0) + 1
	check("바퀴의 여섯 칸은 고르게 나온다", slots.size() == 6 and slots.values().min() > 880 and slots.values().max() < 1120, slots)
	check("상자의 그림은 여섯, 꽝은 하나", RunawayChest.FACES.size() == 6 and RunawayChest.FACES.count(&"blank") == 1)
	Run.active = false


# --- 실제 판 ---

## 이 내기가 걸린 문을 골라 온 것처럼 step의 싸움에 들어간다.
func _face(step: int, dare: StringName, id := &"souls") -> void:
	await _open(step)
	_stage.door = {"id": id, "elite": false}
	if dare:
		_stage.door.dare = dare
	await _fight(step)


func _hurt_me(by: Enemy) -> void:
	_player._iframes = 0.0
	_player.shield = 0.0
	_player._enter(Player.State.MOVE)
	var info := DamageInfo.new()
	info.amount = 1.0
	info.source = by
	info.direction = Vector3.FORWARD
	_player.receive_hit(info)


func _foe() -> Enemy:
	for enemy: Enemy in _stage.arena.members():
		if not enemy.is_dead:
			return enemy
	return null


func _bets() -> void:
	print("[무사히]")
	await _face(2, &"clean")
	check("화면에 내기가 뜬다", _stage.lucky.line().slice(1, 3) == ["무사히", "0 / 1"], _stage.lucky.line())
	_player.max_health = 9999.0
	_player.health = 9999.0
	_hurt_me(_foe())
	await ticks(2)
	check("맞은 것을 센다", _stage.lucky.wager.count == 1, _stage.lucky.wager.count)
	Run.fortune.souls = 0
	Run.fortune.debt = 0
	var gained: int = Run.fortune.tally.gained
	_player.drain(5.0)
	await ticks(2)
	check("독처럼 스미는 것은 맞은 것이 아니다", _stage.lucky.wager.count == 1)
	await _clear()
	var owed := Doors.souls_at(2) * 2
	check("지키면 문의 보상이 두 배", _stage.lucky.wager.state == Wager.State.KEPT and Run.fortune.tally.gained - gained >= owed, [Run.fortune.tally.gained - gained, owed])
	await _face(2, &"clean", &"dice")
	_player.max_health = 9999.0
	_player.health = 9999.0
	for i in Wager.HITS + 1:
		_hurt_me(_foe())
		await ticks(2)
	check("둘째에 깨진다", _stage.lucky.wager.state == Wager.State.BROKEN and _stage.lucky.line()[2] == "깨졌다", _stage.lucky.line())
	var dice: int = Run.fortune.dice
	await _clear()
	check("깨지면 문의 보상이 없다", Run.fortune.dice == dice, [dice, Run.fortune.dice])
	check("그래도 다음 문은 열린다", _stage.doors.size() == 3)
	print("[서둘러]")
	await _face(3, &"swift", &"dice")
	check("남은 시간이 뜬다", String(_stage.lucky.line()[2]).ends_with("초"), _stage.lucky.line())
	dice = Run.fortune.dice
	await _clear()
	check("서두르면 두 배", Run.fortune.dice == dice + Doors.DICE * 2, [dice, Run.fortune.dice])
	await _face(3, &"swift", &"dice")
	_stage.lucky.wager.left = 0.05
	await ticks(10)
	check("시간이 지나면 깨진다", _stage.lucky.wager.state == Wager.State.BROKEN)
	print("[한꺼번에]")
	await _face(3, &"sweep", &"dice")
	dice = Run.fortune.dice
	await _clear()
	check("셋을 한꺼번에 쓰러뜨리면 두 배", _stage.lucky.wager.state == Wager.State.KEPT and Run.fortune.dice == dice + Doors.DICE * 2, [_stage.lucky.wager.count, dice, Run.fortune.dice])
	print("[문의 모습]")
	var one := FateDoor.create(&"dice", 4, false, false, &"swift")
	_stage.add_child(one)
	await ticks(3)
	var lines := one.get_children().filter(func(n: Node) -> bool: return n is Label3D).map(func(l: Label3D) -> String: return l.text)
	check("이름, 두 배의 보상, 조건이 적힌다", lines.size() == 3 and lines[0].begins_with("내기") and lines[1] == "주사위 +4,  어기면 없다" and lines[2].begins_with("서둘러:") and lines[2].contains("초 안에"), lines)
	one.queue_free()
	print("[책갈피]")
	_stage.doors[1].dare = &"clean"
	Coop.anyone_choosing()
	Run.fortune.free = 0
	Run.fortune.souls = 0
	Run.fortune.board.clear()
	await _skip()
	await _enter(1)
	await ticks(80)
	check("고른 문의 내기가 책갈피에 남는다", Bookmark.read().get("door", {}).get("dare", &"") == &"clean", Bookmark.read().get("door"))


func _tap(chest: RunawayChest, proc := false) -> int:
	var info := DamageInfo.new()
	info.amount = 9999.0
	info.source = _player
	info.is_proc = proc
	return chest.receive_hit(info)


func _summon_chest(step: int) -> RunawayChest:
	_stage.lucky._send_chest()
	await ticks(2)
	return _stage.lucky.chest


func _chest() -> void:
	print("[때가 되면 온다]")
	var step := 0
	for i in [2, 3, 4]:
		if LuckyFight.visitor(i, 11) == &"chest":
			step = i
	await _face(step, &"")
	_player.max_health = 99999.0
	_player.health = 99999.0
	for foe in _stage.arena.members():
		foe._pause = 999.0
		foe.max_health = 99999.0
		foe.health = 99999.0
	for i in 420:
		await ticks(1)
		if is_instance_valid(_stage.lucky.chest):
			break
	var chest: RunawayChest = _stage.lucky.chest
	check("싸움이 한창일 때 뛰어든다", is_instance_valid(chest) and _stage.in_combat)
	check("처음 만나면 한 번 알려 준다", Profile.has_seen("tip.chest"))
	check("적의 수에는 들지 않는다", not _stage.arena.members().has(chest) and not chest.is_in_group(&"enemies"))
	print("[달아난다]")
	var far := 0.0
	var inside := true
	var moved := 0.0
	var before: Vector3 = chest.global_position
	for i in 480:
		await ticks(1)
		if not is_instance_valid(chest):
			break
		moved += chest.global_position.distance_to(before)
		before = chest.global_position
		inside = inside and _stage.layout.chunk_at(chest.global_position) == 0
		far += chest.global_position.distance_to(_player.global_position) / 480.0
	check("쉬지 않고 돌아다닌다 (%.0fm)" % moved, moved > 12.0)
	check("무대 밖으로 나가지 않는다", inside)
	check("나에게서 멀리 있는다 (평균 %.1fm)" % far, far > 4.0)
	print("[다섯 번]")
	_stage.lucky.clear()
	await ticks(2)
	chest = await _summon_chest(step)
	check("불길이나 별은 세지 않는다", _tap(chest, true) == DamageInfo.Result.EVADED and chest.health == RunawayChest.HITS)
	_tap(chest)
	_tap(chest)
	check("한순간에 여러 번 맞아도 한 번", chest.health == RunawayChest.HITS - 1, chest.health)
	for i in 3:
		await ticks(16)
		_tap(chest)
	check("마지막 한 대가 남으면 알린다", chest.health == 1.0 and chest._last)
	var hand := PlayerInput.new()
	_player.add_child(hand)
	chest._reel = RunawayChest.FACES.find(&"blank") * RunawayChest.FLIP + 0.1
	var shy := hand._seek_ward(_player, 99.0) == null
	chest._reel = RunawayChest.FACES.find(&"luck") * RunawayChest.FLIP + 0.1
	check("터치의 자동 조준은 꽝에 마지막 한 대를 쓰지 않는다", shy and hand._seek_ward(_player, 99.0) == chest)
	hand.queue_free()
	print("[그림]")
	var seen: Array[StringName] = []
	for i in 400:
		if seen.is_empty() or seen[-1] != chest.face():
			seen.append(chest.face())
		await ticks(1)
		if seen.size() > 7:
			break
	check("그림은 적힌 차례대로 돈다", range(1, 7).all(func(i: int) -> bool: return seen[i] == RunawayChest.FACES[(RunawayChest.FACES.find(seen[1], 1 if seen[1] == &"souls" and seen[2] == &"draw" else 0) + i - 1) % 6]), seen)
	for want: StringName in RunawayChest.TABLE:
		_stage.lucky.clear()
		await ticks(2)
		chest = await _summon_chest(step)
		chest.health = 1.0
		chest._reel = RunawayChest.FACES.find(want) * RunawayChest.FLIP + 0.1
		Run.fortune = Fortune.new()
		var fate := Run.fortune
		_tap(chest)
		await ticks(2)
		var ok := false
		match want:
			&"souls": ok = fate.souls == roundi(Doors.souls_at(step) * LuckyFight.CHEST_SOULS)
			&"dice": ok = fate.dice == Fortune.new().dice + 1
			&"luck": ok = fate.luck == 1
			&"draw": ok = fate.free == 1
			&"blank": ok = fate.souls == 0 and fate.free == 0 and fate.luck == 0
		check("떠 있던 것을 준다: %s" % RunawayChest.TABLE[want].name, ok and chest.is_dead, [fate.souls, fate.dice, fate.luck, fate.free])
	print("[놓친다]")
	_stage.lucky.clear()
	await ticks(2)
	chest = await _summon_chest(step)
	chest._age = RunawayChest.STAY - 0.1
	await ticks(60)
	check("오래 두면 땅속으로 달아난다", not is_instance_valid(chest) or chest.is_dead)
	chest = await _summon_chest(step)
	await _clear()
	check("싸움이 끝나면 곧 떠난다", chest._until <= chest._age + RunawayChest.LINGER + 0.1 and not _stage.doors.is_empty(), [chest._until, chest._age, _stage.doors.size()])
	await _skip()
	await _enter(0)
	await ticks(100)
	check("다음 무대로 따라오지 않는다", get_tree().get_nodes_in_group(&"runaway").is_empty())


func _wheel() -> void:
	print("[바퀴]")
	var step := 0
	for i in range(2, 15):
		if LuckyFight.visitor(i, 11) == &"wheel" and step == 0:
			step = i
	await _face(step, &"")
	check("싸움이 시작되면 놓인다", is_instance_valid(_stage.lucky.wheel) and not _stage.lucky.wheel.spent)
	var wheel: FloorWheel = _stage.lucky.wheel
	check("걸을 수 있는 바닥에 있다", _stage.layout.chunk_at(wheel.global_position) == 0 and not Ground.is_raised(wheel.global_position))
	check("두 화면에서 같은 자리", FloorWheel.slot_of(step, Run.run_seed) == wheel.fated)
	_player.max_health = 99999.0
	_player.health = 99999.0
	for foe in _stage.arena.members():
		foe._pause = 999.0
	_player.global_position = wheel.global_position + Vector3(1.0, 0, 0)
	await ticks(20)
	_player.global_position = wheel.global_position + Vector3(3.0, 0, 0)
	await ticks(40)
	check("스쳐 지나가면 돌지 않는다", not wheel.spinning and not wheel.spent and wheel.held < 0.05, wheel.held)
	_player.global_position = wheel.global_position
	for i in 90:
		await ticks(1)
		if wheel.spinning:
			break
	check("잠깐 서면 돈다", wheel.spinning)
	for i in 400:
		await ticks(1)
		if wheel.spent:
			break
	check("멈춘다", wheel.spent and int(wheel._paint.get_shader_parameter(&"lit")) == wheel.fated, [wheel._paint.get_shader_parameter(&"lit"), wheel.fated])
	await ticks(260)
	check("한 번 돌면 사라진다", not is_instance_valid(wheel))
	print("[여섯 칸]")
	for slot in FloorWheel.SLOTS:
		await _face(step, &"")
		_player.max_health = 1000.0
		_player.health = 500.0
		await ticks(90)
		var foes: Array[Enemy] = _stage.arena.members()
		for foe in foes:
			foe._pause = 999.0
			foe.max_health = 100000.0
			foe.health = 100000.0
			if slot == &"stars":
				# 별은 피할 수 있다. 빠른 적이 달아나지 못하게 붙들어 둔다.
				foe.statuses.hold(3.0)
		Run.fortune = Fortune.new()
		var many: int = _stage.arena.enemies_left()
		_stage.lucky._on_landed(slot)
		await ticks(3)
		var ok := false
		match slot:
			&"frost": ok = foes.all(func(e: Enemy) -> bool: return e.statuses.is_held())
			&"souls": ok = Run.fortune.souls == roundi(Doors.souls_at(step) * FloorWheel.SOULS)
			&"guest":
				ok = _stage.arena.enemies_left() == many + 1 and _stage.arena.members()[-1].data.rank == EnemyData.Rank.ELITE
			&"stars":
				await ticks(70)
				ok = foes.all(func(e: Enemy) -> bool: return not is_instance_valid(e) or e.health < e.max_health)
			&"cup": ok = absf(_player.health - 750.0) < 12.0
			&"blood":
				ok = is_equal_approx(_player.stat(&"resist"), -FloorWheel.ANGER) or _player.taken_multiplier() > 1.25
		check("%s: %s" % [FloorWheel.TABLE[slot].name, FloorWheel.TABLE[slot].text], ok, [_player.health, _stage.arena.enemies_left(), many, _player.taken_multiplier()])
	print("[끝난 뒤]")
	await _face(step, &"")
	await _clear()
	await _skip()
	await ticks(60)
	check("싸움이 끝나면 걷힌다", not is_instance_valid(_stage.lucky.wheel) and not _stage.doors.is_empty(), [_stage.doors.size()])


# --- 싸움이 끝난 자리 ---

## 생체수림의 마지막 적이 독안개를 남기고 쓰러졌을 때, 문을 고르다 죽지 않아야 한다.
func _quiet() -> void:
	print("[싸움이 끝나면 독도 끝난다]")
	await _face(2, &"")
	_player.max_health = 200.0
	# 마지막 적을 독에 잠긴 채 빈사로 쓰러뜨린다.
	for i in 900:
		_player.health = 12.0
		_player.statuses.poison(null, StatusEffects.POISON_MAX)
		LingerZone.place(_stage, &"poison", _player.global_position, 3.0, 5.0)
		_smite()
		if not _stage.in_combat:
			break
		_player.health = _player.max_health
		await ticks(4)
	await _skip()
	check("문이 열린다", _stage.doors.size() == 3)
	# 끝난 뒤에 피어오르는 구름까지.
	LingerZone.place(_stage, &"poison", _player.global_position, 3.0, 5.0)
	var after := _player.health
	var stood := 0
	for i in 60:
		await _skip()
		stood += int(not get_tree().paused)
	check("창 없이 문 앞에 서 있었다", stood > 50 and not _stage.ui.is_open(), stood)
	check("문을 고르는 동안 다치지 않는다", not _player.is_dead and _player.health >= after, [_player.is_dead, after, _player.health])
	check("몸의 독이 씻긴다", _player.statuses.poison_stacks == 0, _player.statuses.poison_stacks)
	print("[다음 싸움에서는 다시 아프다]")
	await _face(3, &"")
	_player.health = _player.max_health
	_player._iframes = 0.0
	LingerZone.place(_stage, &"poison", _player.global_position, 3.0, 5.0)
	_player._enter(Player.State.MOVE)
	await ticks(90)
	check("싸우는 동안의 독안개는 그대로", _player.health < _player.max_health or _player.statuses.poison_stacks > 0, [_player.health, _player.statuses.poison_stacks])
