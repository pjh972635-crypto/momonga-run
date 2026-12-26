extends "res://tests/run_tests.gd"
## 이어지는 한 판 검증. PART=plan(설계와 운명)|flow(처음부터 끝까지)|fates(운명마다 실제 창으로)|book(책갈피)|part(동료가 떠난 뒤)

func _ready() -> void:
	seed(7)
	Profile.path = "user://test_descent_tests_%s.json" % OS.get_environment("PART")
	Profile.reset(&"knight")
	Profile.coached = true
	_detach.call_deferred()


func _detach() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	match OS.get_environment("PART"):
		"flow": await test_flow()
		"fates": await test_fates()
		"book": await test_bookmark()
		"part": await test_parting()
		_:
			test_plan()
			test_doors()
	print("TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


func _open(from := 1, fate := &"none") -> void:
	Router.busy = false
	get_tree().paused = false
	DescentStage.first_step = from
	DescentStage.forced_destiny = fate
	DungeonStage.forced_seed = int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 11
	Run.region_id = Run.DESCENT
	get_tree().change_scene_to_file(Router.DESCENT)
	await get_tree().scene_changed
	_stage = get_tree().current_scene
	_player = _stage.player
	_player.input = StubInput.new()
	# 나무에 붙여야 무대와 함께 사라진다.
	_player.add_child(_player.input)
	await ticks(6)


# --- 설계 ---

func test_plan() -> void:
	print("[설계]")
	var routes := {}
	var empty := 0
	var wrong := 0
	var kinds := {}
	var most := 0
	var same := true
	for run_seed in range(1, 121):
		routes[str(DescentPlan.route(run_seed))] = true
		for step in range(1, DescentPlan.LAST + 6):
			var plan := DescentPlan.plan_step(step, run_seed)
			var again := DescentPlan.plan_step(step, run_seed)
			same = same and plan.groups == again.groups and plan.gimmicks == again.gimmicks
			empty += int(plan.groups.is_empty() or plan.groups.any(func(g: Array) -> bool: return g.is_empty()))
			var lords := plan.groups.any(func(g: Array) -> bool: return g.any(func(e: EnemyData) -> bool: return e.rank >= EnemyData.Rank.BOSS))
			wrong += int(lords != plan.boss)
			kinds[plan.kind] = kinds.get(plan.kind, 0) + 1
			most = maxi(most, plan.groups.reduce(func(sum: int, g: Array) -> int: return sum + g.size(), 0))
	check("가는 길이 여러 갈래", routes.size() == 12, routes.size())
	check("빈 싸움이 없다", empty == 0, empty)
	check("주인은 주인의 자리에만", wrong == 0, wrong)
	check("같은 시드는 같은 판", same)
	check("다섯 성격의 싸움이 모두 나온다", kinds.size() == WavePlan.Kind.size(), kinds)
	check("한 싸움의 적이 너무 많지 않다", most <= 24, most)
	var lords := range(1, DescentPlan.LAST + 1).filter(DescentPlan.is_lord)
	check("주인은 막마다 하나와 끝에 하나", lords == [5, 10, 15, 16], lords)
	check("끝에는 첫 목소리", DescentPlan.plan_step(DescentPlan.LAST, 3).groups[0][0].id == &"first_voice")
	check("갈수록 단단하고 아프다", range(2, 30).all(func(s: int) -> bool: return DescentPlan.toughness(s) > DescentPlan.toughness(s - 1) and DescentPlan.sharpness(s) > DescentPlan.sharpness(s - 1)))
	var plain := DescentPlan.plan_step(7, 3)
	var cursed := DescentPlan.plan_step(7, 3, false, true)
	check("저주받은 걸음은 더 세다", cursed.health > plain.health and cursed.attack > plain.attack and cursed.affix_chance > plain.affix_chance)
	var paired := DescentPlan.plan_step(7, 3, false, false, true)
	check("둘이면 더 많고 더 세다", paired.health > plain.health and paired.attack > plain.attack and paired.groups.size() == plain.groups.size() and paired.groups[0].size() == plain.groups[0].size() + 1)
	check("정예의 걸음에는 정예가 있다", range(1, 60).all(func(s: int) -> bool: return DescentPlan.plan_step(8, s, true).groups.any(func(g: Array) -> bool: return g.any(func(e: EnemyData) -> bool: return e.rank >= EnemyData.Rank.ELITE))))


func test_doors() -> void:
	print("[문]")
	var seen := {}
	var bad := 0
	var no_spring := 0
	var guarded := 0
	var dared := 0
	var steps := 0
	for run_seed in range(1, 301):
		for step in range(2, DescentPlan.LAST + 1):
			var doors := Doors.offer(step, run_seed)
			if DescentPlan.is_lord(step):
				bad += int(doors.size() != 1 or doors[0].id != &"lord")
				continue
			steps += 1
			var ids := doors.map(func(d: Dictionary) -> StringName: return d.id)
			bad += int(doors.size() != 3 or ids[0] == ids[1] or ids[1] == ids[2] or ids[0] == ids[2])
			bad += int(doors.any(func(d: Dictionary) -> bool: return d.elite and not Doors.GUARDED.has(d.id)) or doors.filter(func(d: Dictionary) -> bool: return d.elite).size() > 1)
			guarded += int(doors.any(func(d: Dictionary) -> bool: return d.elite))
			dared += int(doors.any(func(d: Dictionary) -> bool: return d.has("dare")))
			if DescentPlan.place_of(step) == DescentPlan.FIGHTS:
				no_spring += int(not ids.has(&"heal"))
			for id: StringName in ids:
				seen[id] = seen.get(id, 0) + 1
	check("서로 다른 문 셋, 주인 앞에는 하나", bad == 0, bad)
	check("아홉 문이 모두 나온다", seen.size() == 9, seen)
	check("주인 바로 전에는 언제나 샘", no_spring == 0, no_spring)
	check("정예의 문이 적당히 나온다 (%d%%)" % roundi(guarded * 100.0 / steps), guarded * 1.0 / steps > 0.28 and guarded * 1.0 / steps < 0.45)
	# 6.0.0에서 정예의 자리 일부를 내기에 내주었다. 둘을 합치면 예전의 정예만큼은 두 배를 노릴 수 있다.
	check("정예나 내기로 두 배를 노릴 갈림길 (%d%%)" % roundi((guarded + dared) * 100.0 / steps), (guarded + dared) * 1.0 / steps > 0.6 and (guarded + dared) * 1.0 / steps < 0.9)
	Run.region_id = Run.DESCENT
	Run.begin(3)
	for id: StringName in Doors.TABLE:
		check("문에 적힌 글: %s" % id, Doors.note(id, 4).length() > 3)
	Run.fortune.luck = Fate.LUCK_MAX
	check("운이 가득하면 네잎의 문은 혼으로 적힌다", Doors.note(&"luck", 4) == "혼 +%d" % Doors.souls_at(4))
	Run.fortune.tight = true
	check("칸이 늘지 않는 운명에서는 주머니도 혼으로", Doors.note(&"bag", 4, 2) == "혼 +%d" % (Doors.souls_at(4) * 2))
	print("[운명]")
	var fates := {}
	var twice := 0
	for run_seed in range(1, 301):
		var three := Destiny.offer(run_seed)
		twice += int(three[0] == three[1] or three[1] == three[2] or three[0] == three[2])
		for id in three:
			fates[id] = fates.get(id, 0) + 1
	check("열두 운명이 고루 나온다", fates.size() == 12 and fates.values().min() > 40, fates)
	check("한 자리에 같은 운명이 둘 놓이지 않는다", twice == 0)
	check("바꾸는 값의 이름이 모두 맞다", Destiny.TABLE.values().all(func(d: Dictionary) -> bool: return d.set.keys().all(func(key: String) -> bool: return key in Run.fortune)))
	Run.active = false


# --- 운명 ---

func _some(tier: int, count: int) -> Array[StringName]:
	var list: Array[StringName] = []
	for boon: BoonData in Database.table("boons").values():
		if boon.tier == tier and not boon.relic and not boon.classes and not boon.requires and list.size() < count:
			list.append(boon.id)
	return list


func test_fates() -> void:
	print("[운명의 규칙]")
	await _open()
	var fate := Run.fortune
	for id: StringName in Destiny.TABLE:
		Run.boons.clear()
		Run.pacts.clear()
		Run.fortune = Fortune.new()
		fate = Run.fortune
		_player.mending = 1.0
		_player.refresh_stats()
		_player.health = _player.max_health
		var body := _player.max_health
		Destiny.apply(id, _player)
		_player.refresh_stats()
		match id:
			&"clover":
				check("네잎의 아이", fate.luck == 3 and fate.cost_at(1) - fate.cost_at(0) == Destiny.TABLE.clover.set.step and Destiny.TABLE.clover.set.step > Fate.DRAW_STEP, [fate.luck, fate.step])
			&"single":
				fate.gain(500)
				var price := fate.price()
				var dealt := true
				for i in 12:
					fate.free = 1
					fate.deal({}, &"knight")
					dealt = dealt and fate.board.size() == 1 and fate.board[0].tier >= 1 and not fate.is_jackpot()
					fate.board.clear()
				check("외길", price == 12 and dealt, [price, dealt])
			&"gambler":
				fate.board = [Database.boon(_some(0, 1)[0])]
				check("도박꾼", is_equal_approx(fate.bet_chance(0), 0.75) and fate.dice == 0 and fate.keeps == 0)
			&"twins":
				var two := _some(1, 2)
				fate.board = [Database.boon(two[0]), Database.boon(two[1]), Database.boon(_some(0, 1)[0])]
				var pair := fate.partners(0).size() == 1 and fate.partners(2).is_empty()
				fate.take(0)
				check("쌍둥이", pair and Run.boons.has(two[0]) and Run.boons.has(two[1]) and fate.room == 10)
			&"smith":
				var two := _some(1, 2)
				Run.add_boon(two[0])
				Run.add_boon(two[1])
				var made := fate.forge(two, &"knight")
				check("대장장이", made != null and made.tier >= 2 and not fate.can_forge(_some(1, 3)) and not fate.jackpots)
			&"debtor":
				fate.gain(100)
				check("빚쟁이", fate.souls == 350 and fate.debt == 350, [fate.souls, fate.debt])
				fate.gain(900)
				check("빚을 다 갚으면 모두 들어온다", fate.debt == 0 and fate.souls == 900, [fate.souls, fate.debt])
			&"dice":
				fate.free = 1
				fate.deal({}, &"knight")
				while fate.is_jackpot():
					fate.board.clear()
					fate.free = 1
					fate.deal({}, &"knight")
				var before := fate.souls
				for i in 3:
					fate.redraw(0 if not fate.is_jackpot() else -1, {}, &"knight")
				check("주사위 왕", fate.souls == before and (fate.free_rolls() == 0 or fate.is_jackpot()) and not fate.can_bet(0))
			&"blind":
				var low := true
				for i in 30:
					fate.free = 1
					fate.deal({}, &"knight")
					low = low and fate.board.all(func(b: BoonData) -> bool: return b.tier >= 1)
					fate.board.clear()
				fate.free = 1
				fate.deal({}, &"knight")
				check("눈먼 별", low and not fate.can_bet(0) and not fate.can_keep(0) and is_zero_approx(fate.odds()[0]), fate.odds())
			&"keeper":
				fate.gain(9000)
				var longest := 0
				var dry := 0
				for i in 60:
					fate.free = 1
					fate.deal({}, &"knight")
					dry = 0 if fate.board.any(func(b: BoonData) -> bool: return b.tier >= 3) else dry + 1
					longest = maxi(longest, dry)
					fate.board.clear()
				check("천장지기", longest <= 4 and not fate.can_raise(), longest)
			&"collector":
				check("수집가", fate.room == 24 and not fate.can_forge(_some(0, 3)))
				fate.widen(2)
				check("넓은 칸이 다시 줄지 않는다", fate.room == 24)
			&"giant":
				fate.widen(2)
				check("거인의 손", fate.room == 8 and fate.lift == 1 and fate.cost_at(0) == 36, [fate.room, fate.cost_at(0)])
			&"pact":
				check("심연의 계약", Run.boons.keys().any(func(b: StringName) -> bool: return Database.boon(b).tier == 4) and _player.max_health < body * 0.75 and _player.mending < 0.6, [_player.max_health, body])
		# 실제 창에서 자동 플레이가 끝까지 비울 수 있는가.
		fate.board.clear()
		fate.gain(1400)
		_stage.ui.open_draw()
		var steps := 0
		while _stage.ui.is_open() and steps < 5000:
			FateBot.step(_stage.ui.modal)
			steps += 1
			await get_tree().process_frame
		check("  창을 비운다: 뽑기 %d 잭팟 %d 합성 %d" % [fate.tally.draws, fate.tally.jackpots, fate.tally.forges], not _stage.ui.is_open() and fate.tally.draws >= 6 and not fate.can_draw(), [steps, fate.used(), fate.room, fate.souls])
		await ticks(2)
	Run.active = false


# --- 책갈피 ---

func _state() -> Dictionary:
	var fate := Run.fortune
	return {
		"seed": Run.run_seed, "wave": _stage.wave, "door": _stage.door, "won": _stage.won, "destiny": Run.destiny, "level": Run.level, "gold": Run.gold,
		"boons": Run.boons.duplicate(), "met": Run.met.duplicate(), "pacts": Run.pacts.duplicate(true), "loot": Run.loot.size() + get_tree().get_nodes_in_group(&"drops").filter(func(d: Node) -> bool: return d is ItemDrop).size(), "laws": _stage.laws.duplicate(), "kills": Run.stats.kills,
		"fate": [fate.souls, fate.paid, fate.free, fate.luck, fate.dice, fate.dry, fate.room, fate.keeps, fate.kept.duplicate(), fate.step, fate.rate, fate.merge, fate.debt, fate.tally.duplicate()],
		"dice": [Run.rng.state, _stage._law_rng.state], "attack": roundi(_player.attack_power), "body": [roundi(_player.health), roundi(_player.max_health)], "mending": snappedf(_player.mending, 0.01),
		"edge": _stage.edge.snappedf(0.001), "doors": _stage.doors.map(func(d: FateDoor) -> StringName: return d.id), "theme": _stage.region.id}


## 저장본만 남기고 모두 껐다 켠 것처럼 다시 연다.
func _reboot() -> void:
	Run.active = false
	Router.busy = false
	get_tree().paused = false
	get_tree().change_scene_to_file(Router.MENU)
	await get_tree().scene_changed
	Run.boons.clear()
	Run.met.clear()
	Run.pacts.clear()
	Run.fortune = Fortune.new()
	Run.gold = 0
	Run.destiny = &""
	Profile.bookmark = ""
	Profile.load_from_disk()
	DescentStage.resume = true
	DescentStage.first_step = 1
	Run.region_id = Run.DESCENT
	get_tree().change_scene_to_file(Router.DESCENT)
	await get_tree().scene_changed
	_stage = get_tree().current_scene
	_player = _stage.player
	_player.input = StubInput.new()
	_player.add_child(_player.input)
	await ticks(4)


func _compare(what: String, before: Dictionary, after: Dictionary) -> void:
	var off := before.keys().filter(func(key: String) -> bool: return before[key] != after[key])
	check(what, off.is_empty(), off.map(func(key: String) -> String: return "%s: %s -> %s" % [key, before[key], after[key]]))


func test_bookmark() -> void:
	print("[책갈피]")
	# 장비가 좋은 저장본이어야 힘을 덜어 내는 셈까지 확인된다.
	for i in 6:
		var rng := RandomNumberGenerator.new()
		rng.seed = i + 3
		var item := ItemFactory.roll(rng, 2.0, 3, &"void")
		Profile.add_item(item)
		if Profile.is_better(item):
			Profile.equip(item)
	await _open(1, &"pact")
	await ticks(4)
	check("시작하자마자 적힌다", Bookmark.exists() and Bookmark.read().wave == 0 and Bookmark.read().destiny == &"pact")
	check("장비로 앞선 만큼을 잰다", _stage.edge.x > 1.2, _stage.edge)
	_stage.ui.modal.close() if _stage.ui.is_open() else null
	await _fight(1)
	await _clear()
	await ticks(3)
	if _stage.ui.is_open():
		_stage.ui.modal.close()
	Run.fortune.gain(420)
	Run.fortune.luck = 2
	Run.fortune.free = 0
	Run.fortune.kept.append(&"swift")
	for id in _some(2, 3) + _some(1, 2):
		Run.add_boon(id)
	Run.add_gold(300)
	_player.health = _player.max_health * 0.6
	Run.fortune.waiting = true
	await ticks(30)
	var before := _state()
	check("문 앞에서 적힌다", Bookmark.read().at_doors and Bookmark.read().gold == Run.gold)
	await _reboot()
	_compare("문 앞에서 그대로 이어진다", before, _state())
	check("운명을 다시 묻지 않는다", not _stage.ui.modal is DestinyMenu and _stage._begun)
	Run.fortune.souls = 0
	_stage.doors[0].locked = true
	_stage._choose(_stage.doors[0])
	while Router.busy or _stage._falling:
		await get_tree().process_frame
	before = _state()
	await _fight(2)
	Run.add_gold(900)
	await _reboot()
	_compare("싸우다 꺼지면 그 싸움의 처음부터", before, _state())
	await _fight(2)
	check("이어서 둘째 싸움이 시작된다", _stage.wave == 2 and _stage.in_combat)
	# 뽑기판을 펴 놓은 채로 꺼지면 뽑기 전으로 돌아가고, 다시 뽑아도 같은 장이 나온다.
	await _clear()
	await ticks(3)
	if _stage.ui.is_open():
		_stage.ui.modal.close()
	Run.fortune.gain(500)
	Run.fortune.waiting = true
	await ticks(20)
	Run.fortune.deal(_player.effects, &"knight")
	var cards := Run.fortune.board.map(func(b: BoonData) -> StringName: return b.id)
	await ticks(20)
	await _reboot()
	Run.fortune.deal(_player.effects, &"knight")
	check("껐다 켜도 같은 장이 나온다", Run.fortune.board.map(func(b: BoonData) -> StringName: return b.id) == cards, cards)
	Run.fortune.board.clear()
	print("[나가기와 버리기]")
	_stage.ui.toggle_pause() if _stage.ui.has_method(&"toggle_pause") else _stage.ui.show_modal(PauseMenu.new())
	await ticks(3)
	var words := _stage.ui.modal.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	check("적어 두고 나갈 수 있다", words.has("적어 두고 나가기") and words.has("탐험 포기") and not words.has("메인 메뉴"), words)
	_stage.ui.modal.close()
	var gold := Profile.gold
	var held: int = Bookmark.read().gold
	var runs := Profile.descent_runs()
	Run.active = false
	Bookmark.forfeit()
	check("버리면 금화는 절반, 판은 센다", Profile.gold == gold + int(held * 0.5) and Profile.descent_runs() == runs + 1 and not Bookmark.exists(), [Profile.gold - gold, held])
	Profile.bookmark = "깨진 글"
	check("깨진 책갈피는 없는 것으로 친다", not Bookmark.exists())
	Profile.bookmark = Marshalls.raw_to_base64(var_to_bytes({"format": 99}))
	check("모르는 형식도 없는 것으로 친다", not Bookmark.exists())
	Profile.bookmark = ""
	await _open(1)
	await ticks(4)
	Run.finish(false)
	check("판이 끝나면 책갈피가 사라진다", not Bookmark.exists())
	Run.active = false


# --- 처음부터 끝까지 ---

## 참이면 정리하는 동안 체력을 채워 주지 않는다.
var _frail := false


func _clear() -> void:
	for i in 900:
		if not _stage.in_combat:
			return
		_smite()
		if not _frail:
			_player.health = _player.max_health
		await ticks(4)


func _smite() -> void:
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if not enemy.is_dead and enemy.state != Enemy.State.SPAWN:
			enemy.health = 1.0
			var info := DamageInfo.new()
			info.amount = 9999.0
			info.source = _player
			info.kind = DamageInfo.Kind.MELEE
			info.direction = Vector3.FORWARD
			info.is_proc = true
			if enemy is Boss:
				enemy._transition = 0.0
				enemy.phase = enemy.data.phase_thresholds.size()
			enemy.statuses.immunities.clear()
			enemy.armor = 0.0
			enemy.receive_hit(info)


func _skip() -> void:
	for i in 4:
		await ticks(2)
		if _stage.ui.is_open() and _stage.ui.modal is DrawMenu:
			Run.fortune.board.clear()
			Run.fortune.free = 0
			Run.fortune.souls = 0
			_stage.ui.modal.close()


func _fight(step: int) -> void:
	for i in 900:
		await get_tree().physics_frame
		if _stage.ui.is_open() and _stage.ui.modal is DrawMenu:
			await _skip()
		if _stage.wave == step and _stage.in_combat and _stage.arena.enemies_left() > 0:
			return


func _enter(which: int) -> void:
	var one: FateDoor = _stage.doors[which]
	_player.global_position = one.global_position + Vector3(2.4, 0, 2.4)
	_player.reset_physics_interpolation()
	await ticks(45)
	_player.global_position = one.global_position
	_player.reset_physics_interpolation()
	for i in 90:
		await ticks(1)
		if one.locked:
			return


func test_flow() -> void:
	print("[처음]")
	Profile.descent = {"knight": {"runs": 1, "best": 2}}
	await _open(1, &"")
	while not _stage.ui.is_open():
		await get_tree().process_frame
	var menu := _stage.ui.modal as DestinyMenu
	check("운명을 고르는 창", menu != null and menu.offer.size() == 3)
	var first := menu.offer.duplicate()
	menu.again()
	check("한 번은 다시 편다", menu.offer != first and menu.tries == 1 and menu._again.disabled)
	check("ESC로는 닫히지 않는다", not menu.dismissible)
	await get_tree().create_timer(0.5, true, false, true).timeout
	var key := InputEventKey.new()
	key.pressed = true
	key.physical_keycode = KEY_2
	var wanted := menu.offer[1]
	Input.parse_input_event(key)
	await get_tree().process_frame
	await get_tree().process_frame
	check("숫자 키로 고른다", Run.destiny == wanted, [Run.destiny, wanted])
	for i in 60:
		await get_tree().process_frame
		if _stage.ui.is_open():
			break
	check("첫 장은 공짜로 뽑는다", _stage.ui.modal is DrawMenu and (Run.fortune.free >= 1))
	Run.fortune = Fortune.new()
	Run.destiny = &""
	_stage.ui.modal.close()
	await _fight(1)
	check("첫 싸움", _stage.wave == 1 and _stage.in_combat and _stage.objective().begins_with("남은 적"))
	check("문은 아직 없다", _stage.doors.is_empty())
	await _clear()
	check("이기면 문이 셋 열린다", _stage.doors.size() == 3 and _stage.objective() == "문 하나를 고르기", _stage.doors.size())
	check("첫 싸움의 보상은 공짜 뽑기", Run.fortune.free == 1 or Run.fortune.tally.draws > 0)
	await _skip()
	await ticks(200)
	check("고르기 전에는 싸움이 오지 않는다", _stage.wave == 1 and not _stage.in_combat)
	var map: Array = _stage.landmarks().filter(func(m: Array) -> bool: return _stage.doors.any(func(d: FateDoor) -> bool: return d.global_position == m[0]))
	check("지도에 문이 보인다", map.size() == 3, map.size())
	# 문을 고른다. 다른 문은 가라앉고 새 무대로 간다.
	var before: DungeonBuilder = _stage.dungeon
	var one: FateDoor = _stage.doors[0]
	var picked := {"id": one.id, "elite": one.elite}
	var side := one.global_position + Vector3(0.9, 0, 0.9)
	_player.global_position = side + Vector3(2, 0, 2)
	await ticks(45)
	_player.global_position = side
	await ticks(15)
	_player.global_position = side + Vector3(2, 0, 2)
	await ticks(60)
	check("잠깐 스치면 고르지 않는다", not one.locked and is_zero_approx(one.held))
	await _enter(0)
	check("머물면 고른다", one.locked and _stage.door == picked, [_stage.door, picked])
	await _fight(2)
	check("새 무대에서 둘째 싸움", _stage.wave == 2 and not is_instance_valid(before) and _stage.doors.is_empty())
	check("무대가 하나만 남는다", _stage.get_children().filter(func(n: Node) -> bool: return n is DungeonBuilder or n is EndlessRoom).size() == 2)
	check("바닥 위에 서 있다", _stage.layout.chunk_at(_player.global_position) == 0)
	print("[문의 보상]")
	_player.mending = 1.0
	Run.pacts.clear()
	_player.refresh_stats()
	for id: StringName in Doors.TABLE:
		if Doors.TABLE[id].weight <= 0.0 and id != &"lord":
			continue
		var fate := Fortune.new()
		Run.fortune = fate
		_player.health = _player.max_health * 0.3
		var drops := get_tree().get_nodes_in_group(&"drops").size()
		_stage._grant(id, 2 if Doors.GUARDED.has(id) else 1)
		await ticks(2)
		var after := get_tree().get_nodes_in_group(&"drops").size()
		var ok := false
		match id:
			&"souls": ok = fate.souls == Doors.souls_at(2) * 2
			&"luck": ok = fate.luck == 2
			&"draw": ok = fate.free == 2
			&"dice": ok = fate.dice == 2 + 4
			&"gear": ok = after == drops + 2
			&"heal": ok = absf(_player.health / _player.max_health - 0.75) < 0.02
			&"bag": ok = fate.room == 16
			&"curse": ok = fate.free == 1 and fate.blessed == 1 and is_zero_approx(fate.odds()[0]) and is_zero_approx(fate.odds()[1])
			&"fog": ok = fate.souls > 0 or fate.luck > 0 or fate.free > 1 or fate.dice > 3 or after > drops
			&"lord": ok = fate.free == 1 and fate.dry == fate.pity and fate.room == 14
		check("  " + Doors.TABLE[id].name, ok, [fate.souls, fate.luck, fate.free, fate.dice, fate.room, after - drops, _player.health, _player.max_health, _player.mending, _player.statuses.healing()])
	Run.fortune = Fortune.new()
	Run.fortune.blessed = 1
	Run.fortune.gift(2)
	Run.fortune.deal({}, &"knight")
	var tiers := Run.fortune.board.map(func(b: BoonData) -> int: return b.tier)
	check("저주의 뽑기는 희귀 이상", tiers.min() >= 2 and Run.fortune.blessed == 0, tiers)
	Run.fortune = Fortune.new()
	print("[내려가기]")
	await _clear()
	while _stage.wave < DescentPlan.LAST:
		await _skip()
		var next: int = _stage.wave + 1
		var lord := DescentPlan.is_lord(next)
		if _stage.doors.size() != (1 if lord else 3):
			check("걸음 %d의 문" % next, false, _stage.doors.size())
			break
		_stage.doors[0].locked = true
		_stage._choose(_stage.doors[0])
		await _fight(next)
		if _stage.wave != next or not _stage.in_combat:
			check("걸음 %d" % next, false, [_stage.wave, _stage.in_combat])
			break
		if lord:
			for boss: Enemy in get_tree().get_nodes_in_group(&"enemies"):
				if boss is Boss and boss.data.move_speed <= 0.0:
					var stood := boss.global_position
					boss.shove(Vector3(40, 0, 0))
					await ticks(20)
					check("뿌리내린 주인은 밀리지 않는다: " + boss.data.display_name, boss.global_position.distance_to(stood) < 0.05, boss.global_position)
			check("걸음 %d: %s" % [next, _stage.region.boss_title], get_tree().get_nodes_in_group(&"enemies").any(func(e: Enemy) -> bool: return e is Boss) and _stage.region.id == _stage.plan.theme.id)
			await ticks(150)
		await _clear()
	check("끝까지 이어진다", _stage.wave == DescentPlan.LAST and _stage.won, _stage.wave)
	check("돌아가는 문과 끝 아래의 문", _stage.doors.map(func(d: FateDoor) -> StringName: return d.id) == [&"home", &"deeper"])
	await _skip()
	print("[끝 아래]")
	_stage._choose(_stage.doors[1])
	await _fight(DescentPlan.LAST + 1)
	check("끝 아래로 이어진다", _stage.wave == DescentPlan.LAST + 1 and _stage.in_combat)
	Run.gold = 400
	Run.fortune.tally.merge({"jackpots": 3, "bets_won": 2, "forges": 4}, true)
	_player.receive_hit(_death_blow())
	for i in 600:
		await get_tree().process_frame
		if _stage.ui.is_open() and _stage.ui.modal is ResultMenu:
			break
	var result := _stage.ui.modal as ResultMenu
	check("쓰러져도 이긴 판", result != null and result.result.victory and result.result.gold_kept == result.result.gold_found)
	var mine := Profile.descent_record()
	check("기록이 남는다", mine.wins == 1 and mine.runs == 2 and mine.best == DescentPlan.LAST and Profile.wins == 1, mine)
	check("잭팟과 걸기와 합성이 의뢰에 쌓인다", ["jackpots", "bets_won", "forges"].map(func(key: String) -> int: return Goals.progress(StringName(key), &"")) == [3, 2, 4], Profile.totals)
	var lords := {"origin": 1}
	for act: int in 3:
		lords[String(DescentPlan.region_of(act * DescentPlan.PACE + 1, Run.run_seed).id)] = 1
	check("이긴 막의 주인은 그 지역의 돌파로 센다", Profile.region_clears.recursive_equal(lords, 1), [Profile.region_clears, lords])
	Profile.save()
	Profile.load_from_disk()
	check("저장하고 다시 읽는다", Profile.descent_record().get("best", 0) == DescentPlan.LAST and Profile.descent_wins() == 1)
	print("[다시]")
	Profile.descent = {}
	await _open(1, &"")
	await ticks(20)
	check("처음 온 이에게는 운명을 묻지 않는다", Run.destiny == &"" and not _stage.ui.modal is DestinyMenu)
	await _fight(1)
	Run.gold = 400
	_player.receive_hit(_death_blow())
	for i in 600:
		await get_tree().process_frame
		if _stage.ui.is_open() and _stage.ui.modal is ResultMenu:
			break
	result = _stage.ui.modal as ResultMenu
	check("도중에 쓰러지면 진 판", result != null and not result.result.victory and result.result.gold_kept < result.result.gold_found)
	check("곧바로 다시 내려갈 수 있다", result.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == "다시 내려가기"))
	var nodes := 0
	for i in 4:
		await _open(1)
		await ticks(60)
		if i == 1:
			nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	check("드나들어도 쌓이지 않는다", int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - nodes < 300, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - nodes)
	Node.print_orphan_nodes()
	check("고아 노드 없음", Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) < 5)
	Run.active = false


# --- 동료가 떠난 뒤 ---

## 직업마다 모든 기술을 쓰던 도중에 떠나도, 남은 것이 떠난 몸을 부르지 않는다.
func test_parting() -> void:
	print("[떠난 뒤]")
	var before := Coop.friend
	var only := OS.get_environment("CLASSES").split(",", false)
	for id: StringName in Database.table("classes"):
		if only and not only.has(String(id)):
			continue
		await _open(3)
		await _fight(3)
		var gifts := {}
		for boon: BoonData in Database.table("boons").values():
			if boon.effect and (boon.classes.is_empty() or boon.classes.has(id)):
				gifts[boon.effect] = 1
		var ranks := {}
		for skill in Database.player_class(id).skills:
			ranks[skill.id] = 2
		Coop.friend = {"class": String(id), "name": "시험"}
		var mate := Comrade.arrive(_player, {"class": String(id), "effects": gifts, "ranks": ranks})
		Coop.mate = mate
		var foes := get_tree().get_nodes_in_group(&"enemies")
		var at: Vector3 = foes[0].global_position + Vector3(1.6, 0, 0) if foes else _player.global_position
		mate.settle_at(at)
		for i in 9:
			_player.health = _player.max_health
			var foe: Enemy = foes.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not e.is_dead).pop_front()
			var aim := foe.global_position if foe else at + Vector3.RIGHT
			mate.act([0, 0, 1, 2, 2, 2, 2, 0, 0][i], [0, 1, 0, 0, 1, 2, 3, 2, 0][i], {}, atan2(aim.x - at.x, aim.z - at.z), aim, at, 1.0, 1.0)
			if foe and mate.kit.has_method(&"gaze"):
				mate.kit.call(&"gaze", foe, 30.0)
			await ticks(22)
		var seen := _stage.find_children("*", "WatchMark", true, false).size()
		Coop._split("")
		var left := get_tree().get_nodes_in_group(&"comrades").size()
		await ticks(150)
		var marks := _stage.find_children("*", "WatchMark", true, false).size()
		check("%s: 떠난 몸이 무대에 남아 있지 않다" % id, left == 0 and Coop.mate == null and not mate.visible and mate.is_dead)
		check("%s: 표식도 함께 사라진다" % id, marks == 0 and (seen > 0 or id != &"abyssal"), [seen, marks])
		await _stage_gone(mate)
	Coop.friend = before


func _stage_gone(mate: Comrade) -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(Router.MENU)
	await get_tree().scene_changed
	await ticks(3)
	check("무대와 함께 지워진다", not is_instance_valid(mate))
