extends Node
## 운을 다루는 증강(계열 fate): 뽑기판의 규칙을 바꾸는 것, 싸움에 닿는 것, 규칙이 없으면 나오지 않는 것.

const LINE: Array[StringName] = [&"f_purse", &"f_nerve", &"f_spare", &"f_anvil", &"f_hope", &"f_void", &"f_dice", &"f_net", &"f_mirror", &"f_recycle", &"f_crown", &"f_streak", &"f_double", &"f_upside", &"f_wheel", &"f_alive"]

var _passed := 0
var _failed := 0
var _stage: DungeonStage


func check(title: String, ok: bool, note: Variant = "") -> void:
	print("  %s  %s  %s" % ["ok  " if ok else "FAIL", title, "" if ok else note])
	_passed += int(ok)
	_failed += int(not ok)


func _ready() -> void:
	Profile.path = "user://test_luck.json"
	Profile.reset(&"knight")
	Profile.coached = true
	_offers()
	_bets()
	_draws()
	_forge()
	(func() -> void:
		get_tree().current_scene = null
		reparent(get_tree().root)
		DungeonStage.forced_seed = 5
		Run.region_id = &"crypt"
		get_tree().change_scene_to_file(Router.DUNGEON)
		await get_tree().scene_changed
		await _wait(0.4)
		_stage = get_tree().current_scene
		await _fight()
		await _menu()
		print("TESTS passed=%d failed=%d" % [_passed, _failed])
		get_tree().quit(1 if _failed else 0)).call_deferred()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _new(boons: Array = [], seed_ := 5) -> Fortune:
	Run.begin(seed_)
	for id: StringName in boons:
		Run.add_boon(id)
	return Run.fortune


func _board(tiers: Array) -> Array[BoonData]:
	var cards: Array[BoonData] = []
	for tier: int in tiers:
		for boon: BoonData in Database.table("boons").values():
			if boon.tier == tier and not boon.relic and boon.classes.is_empty() and not boon.tags.has(&"fate") and not cards.has(boon):
				cards.append(boon)
				break
	return cards


func _near(a: float, b: float, gap := 0.001) -> bool:
	return absf(a - b) <= gap


func _offers() -> void:
	print("[나올 때와 나오지 않을 때]")
	_new()
	var ids := Fate.pool({}, {}, &"mage").map(func(b: BoonData) -> StringName: return b.id)
	check("열여섯이 모두 뽑기에 있다", LINE.all(func(id: StringName) -> bool: return ids.has(id)), LINE.filter(func(id: StringName) -> bool: return not ids.has(id)))
	for rule: Array in [[{"bets": false}, [&"f_nerve", &"f_hope", &"f_net", &"f_streak", &"f_wheel"]], [{"jackpots": false}, [&"f_crown", &"f_double"]], [{"merge": 0}, [&"f_anvil", &"f_recycle"]], [{"seats": 1}, [&"f_spare", &"f_crown", &"f_double"]]]:
		_new()
		for key: String in rule[0]:
			Run.fortune.set(key, rule[0][key])
		var left := Fate.pool({}, {}, &"mage").map(func(b: BoonData) -> StringName: return b.id)
		check("%s이면 쓸모없는 것이 빠진다" % rule[0], rule[1].all(func(id: StringName) -> bool: return not left.has(id)) and left.has(&"f_void"))
	check("전설 장비의 효과로는 나오지 않는다", not BoonData.standalone_effects().any(func(id: StringName) -> bool: return LINE.has(id)))
	for id in LINE:
		var boon := Database.boon(id)
		check("%s: 이름, 그림, 글" % boon.display_name, boon.icon != null and FateCard.words(boon).length() > 5 and boon.tags == ([&"fate"] as Array[StringName]))


func _bets() -> void:
	print("[걸기]")
	var fate := _new()
	fate.board = _board([0, 1, 2])
	var base := fate.bet_chance(0)
	check("맨손의 확률은 표 그대로", _near(base, Fate.RAISE[0]))
	_new([&"f_nerve", &"f_nerve"]).board = _board([0, 1, 2])
	check("떨리지 않는 손: 하나에 3%", _near(Run.fortune.bet_chance(0), base + 0.06), Run.fortune.bet_chance(0))
	_new([&"f_nerve", &"f_nerve", &"f_nerve"]).board = _board([0, 1, 2])
	check("셋이면 운명의 손이 깨어나 5%를 더한다", _near(Run.fortune.bet_chance(0), base + 0.14), Run.fortune.bet_chance(0))
	_new([&"f_wheel"]).board = _board([0, 1, 3])
	check("바퀴의 주인: 두 배, 95%까지", _near(Run.fortune.bet_chance(0), 0.95) and _near(Run.fortune.bet_chance(2), 2.0 * (Fate.RAISE[3] + 0.05)), [Run.fortune.bet_chance(0), Run.fortune.bet_chance(2)])
	# 적힌 확률이 그대로 쓰이는가
	var wins := 0
	for i in 1500:
		_new([&"f_wheel"], i + 1).board = _board([2, 1, 0])
		wins += int(Run.fortune.bet(0, {}, &"knight"))
	var hope := 0.0
	_new([&"f_wheel"]).board = _board([2, 1, 0])
	hope = Run.fortune.bet_chance(0)
	check("걸어 보면 적힌 만큼 이긴다 (%.2f, %.2f)" % [hope, wins / 1500.0], _near(wins / 1500.0, hope, 0.035))
	var kept := 0
	var lost := 0
	for i in 1200:
		_new([&"f_net"], i + 1).board = _board([2, 1, 0])
		if not Run.fortune.bet(0, {}, &"knight"):
			lost += 1
			kept += int(Run.fortune.netted and Run.fortune.board.size() == 1 and Run.fortune.board[0].tier == 2)
	check("그물: 진 것의 절반은 장이 남는다 (%d / %d)" % [kept, lost], _near(float(kept) / lost, 0.5, 0.05))
	fate = _new([&"f_hope"])
	check("본전치기: 부스러기가 네 배", fate.shard(1) == Fate.shard(1) * 4)
	while true:
		fate.board = _board([1, 2, 0])
		var before := fate.souls
		if not fate.bet(0, {}, &"knight"):
			check("진 뒤에 실제로 네 배가 들어온다", fate.souls - before == Fate.shard(1) * 4, fate.souls - before)
			break
	fate = _new([], 3)
	var run := 0
	var ok := true
	for i in 60:
		fate.board = _board([0, 1, 2])
		run = run + 1 if fate.bet(0, {}, &"knight") else 0
		ok = ok and fate.streak == run
		fate.board.clear()
	check("이어서 이긴 수를 센다", ok)


func _draws() -> void:
	print("[뽑기]")
	_new([&"f_purse", &"f_purse"])
	check("두둑한 주머니: 하나에 8%", _near(Run.fortune.sum(&"souls"), 0.16))
	Run.add_souls(100)
	var rich := Run.fortune.souls
	_new()
	Run.add_souls(100)
	check("혼이 정말 더 들어온다 (%d, %d)" % [Run.fortune.souls, rich], _near(float(rich) / Run.fortune.souls, 1.16, 0.02))
	var fate := _new([&"f_double"])
	fate.board = _board([1, 1, 1])
	fate.take_all()
	check("겹친 별: 잭팟에 공짜 뽑기 하나", fate.free == 1 and fate.tally.jackpots == 1)
	var follows := 0
	for i in 1000:
		fate = _new([&"f_mirror"], i + 1)
		fate.board = _board([0, 2, 1])
		fate.take(0)
		follows += int(fate.mimicked == _board([0, 2, 1])[1].id and fate.kept.size() == 1)
	check("흉내쟁이: 열에 셋, 남은 것 가운데 가장 좋은 장 (%d / 1000)" % follows, _near(follows / 1000.0, 0.3, 0.045))
	var common: BoonData = Database.boon(&"c_brute")
	_new([&"c_brute"])
	var plain: float = Run.fortune.worth(common)[&"skill"]
	_new([&"c_brute", &"f_upside"])
	check("거꾸로 된 왕관: 일반만 세 배, 원래 자료는 그대로", _near(Run.fortune.worth(common)[&"skill"], plain * 3.0) and _near(common.mods[&"skill"], plain) and Run.fortune.worth(Database.boon(&"u_duel")) == Database.boon(&"u_duel").mods)
	check("카드의 글도 세 배로 적힌다", FateCard.words(common).contains("+30%"), FateCard.words(common))


func _forge() -> void:
	print("[합성과 자라기]")
	_new([&"f_anvil"])
	check("달군 모루: 대박 확률 +8%", _near(Run.fortune.leap_chance(), Fate.LEAP + 0.08))
	var spares := 0
	var leaps := 0
	for i in 900:
		var fate := _new([&"f_recycle", &"f_anvil", &"f_anvil", &"c_brute", &"c_ward", &"c_flow"], i + 1)
		fate.forge([&"c_brute", &"c_ward", &"c_flow"] as Array[StringName], &"knight")
		spares += int(fate.spared != &"" and Run.boons.has(fate.spared))
		leaps += fate.tally.leaps
	check("아껴 쓴 재료: 열에 셋 (%d / 900)" % spares, _near(spares / 900.0, 0.3, 0.045))
	check("대박이 적힌 만큼 난다 (%d / 900)" % leaps, _near(leaps / 900.0, 0.1 + 0.16, 0.045))
	var fine := true
	for i in 200:
		var fate := _new([&"f_alive", &"c_brute", &"u_duel", &"r_giant"], i + 1)
		var grown := fate.ripen({}, &"knight")
		fine = fine and grown.size() == 2 and grown[0].id == &"c_brute" and grown[1].tier == 1 and Run.boons.has(grown[1].id) and not Run.boons.has(&"c_brute") and Fate.units(Run.boons) == 4
	check("살아 있는 카드: 가장 낮은 하나가 한 등급 자란다", fine)
	var fate := _new([&"f_alive"])
	check("신화뿐이면 자라지 않는다", fate.ripen({}, &"knight").is_empty())


func _fight() -> void:
	print("[싸움]")
	var player := _stage.player
	Run.boons.clear()
	Run.boons_changed.emit()
	check("아무것도 없으면 그대로", _near(player.luck.damage_multiplier(), 1.0))
	Run.fortune.room = 12
	Run.add_boon(&"f_void")
	check("빈 주머니: 빈 칸 열하나에 33%", _near(player.luck.damage_multiplier(), 1.33), player.luck.damage_multiplier())
	Run.fortune.room = 40
	check("열둘까지만 센다", _near(player.luck.damage_multiplier(), 1.36))
	Run.fortune.room = 12
	Run.drop_boon(&"f_void")
	Run.add_boon(&"f_crown")
	Run.fortune.tally.jackpots = 7
	check("잭팟의 왕관: 일곱이면 21%", _near(player.luck.damage_multiplier(), 1.21))
	Run.fortune.tally.jackpots = 40
	check("열다섯까지만", _near(player.luck.damage_multiplier(), 1.45))
	Run.drop_boon(&"f_crown")
	Run.add_boon(&"f_streak")
	Run.fortune.streak = 3
	check("걸기의 열: 셋이면 30%", _near(player.luck.damage_multiplier(), 1.3))
	check("몸이 주는 피해에 실제로 곱해진다", player.outgoing_multiplier() >= 1.29, player.outgoing_multiplier())
	Run.drop_boon(&"f_streak")
	Run.fortune.streak = 0
	Run.add_boon(&"f_dice")
	var room := _stage.layout.rooms[0]
	var seen := {}
	var six := 0
	Run.fortune.dice = 0
	for i in 80:
		Events.room_locked.emit(room)
		seen[player.luck.pips] = true
		six += int(player.luck.pips == 6)
	check("던지는 주사위: 여섯 눈이 모두 나온다", seen.size() == 6, seen.keys())
	check("여섯마다 주사위 하나", Run.fortune.dice == six, [Run.fortune.dice, six])
	check("눈 하나에 4%", _near(player.luck.damage_multiplier(), 1.0 + 0.04 * player.luck.pips))
	check("상태 칸에 적힌다", player.luck.status().size() == 1 and String(player.luck.status()[0][3]).contains("%"))
	await _wait(0.8)
	check("주사위가 머리 위에 뜬다", player.get_parent().get_children().any(func(n: Node) -> bool: return n is Die))
	Events.room_cleared.emit(room)
	check("싸움이 끝나면 눈도 사라진다", player.luck.pips == 0)
	await _wait(1.6)
	check("주사위는 스스로 사라진다", not player.get_parent().get_children().any(func(n: Node) -> bool: return n is Die))
	Run.add_boon(&"f_spare")
	Run.add_boon(&"f_spare")
	Run.fortune.dice = 0
	for i in 100:
		Events.room_cleared.emit(room)
	check("여벌 주사위 둘: 싸움마다 평균 하나 (%d)" % Run.fortune.dice, absi(Run.fortune.dice - 100) < 30)
	Run.boons.clear()
	for id: StringName in [&"f_alive", &"c_brute"]:
		Run.add_boon(id)
	Events.room_cleared.emit(room)
	check("싸움에서 이기면 카드가 자란다", not Run.boons.has(&"c_brute") and Fate.units(Run.boons) == 2, Run.boons)


## 진짜 창에서: 그물에 걸린 장이 남고, 시너지 칸이 화면을 넘지 않는다.
func _menu() -> void:
	print("[뽑기판]")
	Run.boons.clear()
	Run.add_boon(&"f_net")
	Run.fortune.souls = 5000
	Run.fortune.free = 0
	_stage.ui.open_draw()
	await _wait(0.4)
	var menu: DrawMenu = _stage.ui.modal
	var strip := menu._strip
	check("운명의 손까지 일곱 칸", strip.get_child_count() == 7, strip.get_child_count())
	check("칸이 창의 폭을 넘지 않는다", strip.get_combined_minimum_size().x <= DrawMenu._wide() + 1.0, strip.get_combined_minimum_size().x)
	var caught := false
	for i in 40:
		Run.fortune.board = _board([2, 1, 0])
		Run.fortune.extra = 0
		menu._lay_cards(true)
		menu.refresh()
		menu.pick(0)
		menu.bet()
		await _wait(1.8)
		if Run.fortune.netted and Run.fortune.board.size() == 1 and Run.fortune.streak == 0:
			caught = true
			break
		Run.fortune.board.clear()
		menu._clear_table()
	check("그물에 걸리면 한 장이 펴진 채 남는다", caught and menu.cards.size() == 1 and not menu.betting and menu.cards[0].is_open)
	menu.pick(0)
	check("남은 장은 가질 수 있다", menu.picked == 0)
	menu.take()
	check("가졌다", Fate.units(Run.boons) == 2 and menu.cards.is_empty())
