extends Node
## 뽑기: 확률표, 잭팟, 다시 굴리기, 걸기, 맡기기, 운, 천장, 합성, 칸, 그리고 창의 단추와 키.

var _passed := 0
var _failed := 0
var _stage: DungeonStage
var _rng := RandomNumberGenerator.new()


func check(title: String, ok: bool, note: Variant = "") -> void:
	print("  %s  %s  %s" % ["ok  " if ok else "FAIL", title, "" if ok else note])
	_passed += int(ok)
	_failed += int(not ok)


func _ready() -> void:
	Profile.path = "user://test_fate.json"
	Profile.reset(&"knight")
	Profile.coached = true
	_rng.seed = 5
	_rules()
	_forging()
	_state()
	(func() -> void:
		get_tree().current_scene = null
		reparent(get_tree().root)
		DungeonStage.forced_seed = 5
		Run.region_id = &"crypt"
		get_tree().change_scene_to_file(Router.DUNGEON)
		await get_tree().scene_changed
		await _wait(0.4)
		_stage = get_tree().current_scene
		await _menu()
		await _flow()
		print("TESTS passed=%d failed=%d" % [_passed, _failed])
		get_tree().quit(1 if _failed else 0)).call_deferred()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


## 화면에 적힌 확률이 정말 그대로 나오는가. 만 번 뽑아 표와 견준다.
func _rules() -> void:
	print("[확률]")
	check("운이 오르면 전설과 신화만 늘지 않고 일반이 준다", Fate.odds(0)[0] > Fate.odds(10)[0] and Fate.odds(0)[3] < Fate.odds(10)[3] and Fate.odds(0)[4] < Fate.odds(10)[4])
	for luck: int in [0, 5, 10]:
		check("운 %d의 합은 100%%" % luck, absf(Array(Fate.odds(luck)).reduce(func(a: float, b: float) -> float: return a + b) - 100.0) < 0.01)
	for luck: int in [0, 6]:
		var seen := [0, 0, 0, 0, 0]
		var jackpots := 0
		var rounds := 3000
		for i in rounds:
			var cards := Fate.deal({}, {}, &"knight", _rng, luck)
			for card in cards:
				seen[card.tier] += 1
			jackpots += int(Fate.is_jackpot(cards))
		var off := 0.0
		var hope := 0.0
		for tier in 5:
			off = maxf(off, absf(seen[tier] * 100.0 / (rounds * 3) - Fate.odds(luck)[tier]))
			hope += pow(Fate.odds(luck)[tier] / 100.0, 3)
		check("운 %d: 표와 실제의 차이 %.2f%%p" % [luck, off], off < 1.6)
		check("운 %d: 잭팟 %.1f%% (셈 %.1f%%)" % [luck, jackpots * 100.0 / rounds, hope * 100.0], absf(jackpots / float(rounds) - hope) < 0.02)
	var sure := true
	for i in 300:
		sure = sure and Fate.deal({}, {}, &"mage", _rng, 0, true).any(func(b: BoonData) -> bool: return b.tier >= BoonData.Tier.LEGENDARY)
	check("천장에서는 전설 이상이 반드시 한 장", sure)
	for tier in 4:
		var won := 0
		var card: BoonData = Database.table("boons").values().filter(func(b: BoonData) -> bool: return b.tier == tier and not b.relic and b.classes.is_empty())[0]
		var up := true
		for i in 1500:
			var next := Fate.gamble(card, {}, {}, &"knight", _rng, 3)
			won += int(next != null)
			up = up and (next == null or next.tier == tier + 1)
		check("%s 걸기 %.1f%% (적힌 값 %.0f%%)" % [BoonData.TIER_NAMES[tier], won / 15.0, Fate.raise_chance(tier, 3) * 100.0], up and absf(won / 1500.0 - Fate.raise_chance(tier, 3)) < 0.04)
	check("신화는 걸 수 없다", Fate.raise_chance(BoonData.Tier.MYTHIC, 10) == 0.0)


func _some(tier: int, count: int, tag := &"") -> Array[StringName]:
	var ids: Array[StringName] = []
	for boon: BoonData in Database.table("boons").values():
		if ids.size() < count and boon.tier == tier and not boon.relic and not boon.requires and (boon.classes.is_empty() or boon.classes.has(&"knight")) and (not tag or boon.tags.has(tag)):
			ids.append(boon.id)
	return ids


func _forging() -> void:
	print("[합성]")
	for tier in 4:
		var leaps := 0
		var good := true
		var kin := 0
		var from := _some(tier, 3)
		var tags: Array[StringName] = []
		for id in from:
			tags.append_array(Database.boon(id).tags)
		for i in 800:
			var made := Fate.forge(from, {}, {}, &"knight", _rng, 0)
			good = good and made != null and made.tier > tier
			leaps += int(made.tier > tier + 1)
			kin += int(made.tags.any(func(t: StringName) -> bool: return tags.has(t)))
		check("%s 셋 → 한 등급 위, 대박 %.1f%%, 같은 계열 %d%%" % [BoonData.TIER_NAMES[tier], leaps / 8.0, kin / 8], good and (absf(leaps / 800.0 - Fate.LEAP) < 0.04 if tier < 3 else leaps == 0))
	# 마지막 신화까지 다 가졌으면 합칠 재료를 삼키지 않고 그 아래라도 준다.
	var full := {}
	for boon: BoonData in Database.table("boons").values():
		if boon.tier == BoonData.Tier.MYTHIC:
			full[boon.id] = 1
	var spare := Fate.forge(_some(3, 3), full, {}, &"knight", _rng, 0)
	check("신화를 다 모았으면 전설로 돌려준다", spare != null and spare.tier == BoonData.Tier.LEGENDARY)
	# 추천은 낮은 등급부터, 깨어난 시너지는 남긴다.
	var data := Database.player_class(&"knight")
	var build := data.builds[0]
	var owned := {}
	for boon: BoonData in Database.table("boons").values():
		if boon.tier == 1 and boon.tags.has(build.id) and boon.classes.has(&"knight") and build.count(owned) < 3:
			owned[boon.id] = mini(boon.max_stacks, 3 - build.count(owned))
	for id in _some(1, 12).filter(func(i: StringName) -> bool: return not Database.boon(i).tags.has(build.id)).slice(0, 3):
		owned[id] = 1
	var three := Fate.suggest(owned, [build], [])
	var after := owned.duplicate()
	for id in three:
		after[id] -= 1
	check("추천은 깨어난 시너지를 깨지 않는다", three.size() == 3 and build.rank(owned) == 1 and build.rank(after) == 1, [three, build.id, build.count(owned), build.count(after), owned])
	check("재료가 모자라면 추천하지 않는다", Fate.suggest({&"burn": 1}, data.builds, []).is_empty())


func _state() -> void:
	print("[한 판의 운]")
	Run.region_id = &"crypt"
	Run.begin(5)
	var fate := Run.fortune
	var called := [0]
	fate.ready_to_draw.connect(func() -> void: called[0] += 1)
	fate.gain(10)
	check("혼이 모자라면 뽑을 수 없다", not fate.can_draw() and called[0] == 0 and not fate.deal({}, &"knight"))
	fate.gain(60)
	check("값이 차면 한 번만 알린다", fate.can_draw() and called[0] == 1)
	var price := fate.price()
	var level := Run.level
	check("뽑으면 혼을 내고 세 장을 편다", fate.deal({}, &"knight") and fate.board.size() == 3 and fate.souls == 70 - price)
	check("뽑을 때마다 몸이 자란다", Run.level == level + 1)
	check("다음 뽑기는 비싸진다", fate.price() > price)
	var kept := fate.board.duplicate()
	check("펴 놓은 판이 있으면 새로 펼 수 없다", not fate.deal({}, &"knight") and fate.board == kept)
	# 주사위 두 번은 공짜, 그 뒤는 혼을 낸다.
	fate.board.assign([Database.boon(_some(0, 1)[0]), Database.boon(_some(1, 1)[0]), Database.boon(_some(2, 1)[0])])
	fate.gain(500)
	var before := fate.souls
	for i in 2:
		if not fate.is_jackpot():
			fate.redraw(0, {}, &"knight")
	check("주사위 둘은 공짜", fate.dice == 0 and fate.souls == before, fate.dice)
	fate.board.assign([Database.boon(_some(0, 1)[0]), Database.boon(_some(1, 1)[0]), Database.boon(_some(2, 1)[0])])
	var first := fate.redraw_price()
	fate.redraw(0, {}, &"knight")
	check("그 뒤로는 혼을 내고, 거듭하면 비싸진다", first > 0 and fate.souls == before - first and fate.redraw_price() > first, [first, fate.redraw_price()])
	# 맡기기
	fate.board.assign([Database.boon(_some(0, 1)[0]), Database.boon(_some(1, 1)[0]), Database.boon(_some(2, 1)[0])])
	var card := fate.keep(2)
	fate.receive(card.id)
	check("맡긴 장은 판에서 빠진다", fate.board.size() == 2 and fate.keeps == Fortune.KEEPS - 1)
	fate.take(0)
	fate.deal({}, &"knight")
	check("맡긴 장은 다음 판에 덤으로 나온다", fate.board.size() == 4 and fate.board[3] == card and fate.extra == 1, fate.board.size())
	check("덤은 다시 굴리거나 또 맡길 수 없다", not fate.can_redraw(3) and not fate.can_keep(3))
	# 잭팟
	var same: Array[BoonData] = []
	for id in _some(2, 3):
		same.append(Database.boon(id))
	fate.board = same.duplicate()
	fate.board.append(card)
	fate.extra = 1
	check("덤은 색을 맞출 때 세지 않는다", fate.is_jackpot())
	var units := fate.used()
	fate.take_all()
	check("잭팟이면 셋을 모두 가진다", fate.used() == units + 3 and fate.board.is_empty() and fate.tally.jackpots == 1)
	# 걸기: 이기면 그 장만 남고, 지면 부스러기만 남는다.
	var won := false
	var lost := false
	for i in 200:
		fate.board.assign([Database.boon(_some(1, 1)[0]), Database.boon(_some(0, 1)[0]), Database.boon(_some(2, 1)[0])])
		fate.extra = 0
		var purse := fate.souls
		if fate.bet(0, {}, &"knight"):
			won = won or fate.board.size() == 1 and fate.board[0].tier == 2
		else:
			lost = lost or fate.board.is_empty() and fate.souls == purse + Fate.shard(1)
		fate.board.clear()
	check("걸어서 이기면 한 등급 위 한 장", won)
	check("걸어서 지면 부스러기 혼만", lost)
	# 운
	var luck_price := fate.luck_price()
	fate.gain(luck_price)
	before = fate.souls
	fate.raise_luck()
	check("운은 혼으로 키우고 점점 비싸진다", fate.luck == 1 and fate.souls == before - luck_price and fate.luck_price() > luck_price)
	# 천장
	fate.dry = Fate.PITY
	fate.gift(1)
	before = fate.souls
	fate.deal({}, &"knight")
	check("공짜 뽑기는 혼을 쓰지 않는다", fate.souls == before)
	check("열 번 굶으면 전설이 나오고 다시 센다", fate.board.any(func(b: BoonData) -> bool: return b.tier >= 3) and fate.dry == 0)
	fate.board.clear()
	# 칸
	Run.boons.clear()
	for id in _some(0, 13):
		Run.add_boon(id)
	fate.gain(1000)
	check("칸이 넘치면 뽑을 수 없다", fate.crowded() and not fate.can_draw() and fate.calls())
	var three: Array[StringName] = Fate.suggest(Run.boons, [], [])
	var made := fate.forge(three, &"knight")
	check("셋을 합치면 칸이 둘 빈다", made != null and fate.used() == 11 and fate.can_draw(), fate.used())
	check("없는 재료나 섞인 등급은 합칠 수 없다", not fate.can_forge([&"burn", &"burn", &"burn"] as Array[StringName]) and not fate.can_forge([_some(0, 9)[8], _some(1, 1)[0], _some(0, 9)[7]] as Array[StringName]))
	before = fate.souls
	var worth := fate.melt(Run.boons.keys()[0])
	check("녹이면 혼이 돌아온다", worth > 0 and fate.souls == before + worth and fate.used() == 10)
	fate.widen(99)
	check("칸은 스물까지", fate.room == Fortune.ROOM_MAX)
	# 같은 씨앗이면 같은 판
	var hands := []
	for i in 2:
		Run.begin(77)
		Run.fortune.gain(300)
		var hand := []
		for j in 4:
			Run.fortune.deal({}, &"knight")
			hand.append(Run.fortune.board.map(func(b: BoonData) -> StringName: return b.id))
			Run.fortune.take(0)
		hands.append(hand)
	check("같은 씨앗은 같은 운", hands[0] == hands[1])
	Run.active = false


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame


func _menu() -> void:
	print("[뽑기 창]")
	Run.boons.clear()
	Run.fortune = Fortune.new()
	Run.fortune.waiting = true
	Run.fortune.gain(500)
	await _key(KEY_C)
	var menu := _stage.ui.modal as DrawMenu
	check("C로 연다", menu != null and get_tree().paused)
	if menu == null:
		return
	await _wait(0.4)
	await _key(KEY_1)
	check("1로 뽑는다", menu.cards.size() == 3 and menu._dealing)
	await _wait(2.6)
	check("뜸을 들인 뒤 모두 뒤집힌다", not menu._dealing and menu.cards.all(func(c: FateCard) -> bool: return c.is_open))
	Run.fortune.board.assign([Database.boon(_some(0, 1)[0]), Database.boon(_some(1, 1)[0]), Database.boon(_some(2, 1)[0])])
	menu._lay_cards(true)
	menu.refresh()
	await _key(KEY_2)
	check("고르면 단추가 나온다", menu.picked == 1 and menu._acts.get_child_count() == 4, menu._acts.get_child_count())
	await _key(KEY_R)
	check("R로 그 장만 다시", Run.fortune.dice == 1 and menu._dealing)
	await _wait(1.6)
	Run.fortune.board.assign([Database.boon(_some(0, 1)[0]), Database.boon(_some(1, 1)[0]), Database.boon(_some(2, 1)[0])])
	menu._lay_cards(true)
	menu.refresh()
	await _key(KEY_1)
	await _key(KEY_K)
	check("K로 맡긴다", menu.cards.size() == 2 and Run.fortune.kept.size() == 1)
	var want := Run.fortune.board[1].id
	await _key(KEY_2)
	await _key(KEY_2)
	check("같은 수를 두 번 누르면 가진다", Run.boons.get(want, 0) == 1 and menu.cards.is_empty())
	await _key(KEY_U)
	check("U로 운을 키운다", Run.fortune.luck == 1)
	menu.draw()
	check("다음 판에 덤이 붙는다", menu.cards.size() == 4 and menu.cards[3].ribbon != "")
	await _key(KEY_ESCAPE)
	check("뜸 들이는 중의 ESC는 뒤집기만 한다", _stage.ui.is_open() and not menu._dealing)
	await _key(KEY_ESCAPE)
	await _wait(0.1)
	check("창을 닫아도 판은 남는다", not _stage.ui.is_open() and Run.fortune.board.size() == 4 and not get_tree().paused)
	await _wait(0.5)
	check("미루면 저절로 다시 열리지 않는다", not _stage.ui.is_open())
	await _key(KEY_C)
	menu = _stage.ui.modal
	check("다시 열면 같은 판", menu.cards.size() == 4 and menu.cards.all(func(c: FateCard) -> bool: return c.is_open))
	Run.fortune.board.assign([Database.boon(_some(2, 3)[0]), Database.boon(_some(2, 3)[1]), Database.boon(_some(2, 3)[2])])
	Run.fortune.extra = 0
	menu._lay_cards(true)
	menu.refresh()
	var units := Run.fortune.used()
	menu.take_all()
	check("잭팟 단추", Run.fortune.used() == units + 3 and menu.cards.is_empty())
	# 규칙 쪽: 지금 숫자가 적히고, 뒤로 가기는 판으로 돌아온다.
	if menu.cards:
		menu._clear_table()
	menu.open_rules()
	await _wait(0.1)
	check("규칙 쪽에 여덟 줄과 지금의 걸기 확률", menu.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.contains("%d%%" % roundi(Run.fortune.luck + Fate.RAISE[0] * 100.0))) and menu.page == DrawMenu.Page.RULES)
	menu.back()
	await _wait(0.1)
	check("규칙에서 뒤로 가면 판으로", menu.page == DrawMenu.Page.TABLE and is_instance_valid(menu) and not menu.is_queued_for_deletion())
	# 걸기의 연출이 끝까지 간다.
	await _wait(0.3)
	for i in 6:
		Run.fortune.board.assign([Database.boon(_some(0, 1)[0]), Database.boon(_some(1, 1)[0]), Database.boon(_some(2, 1)[0])])
		Run.fortune.extra = 0
		menu._lay_cards(true)
		menu.refresh()
		menu.pick(1)
		menu.bet()
		# 떨고 있는 동안 아무리 눌러도 판이 어긋나지 않는다.
		menu.hurry()
		menu.pick(2)
		menu.take()
		menu.close()
		await _wait(1.75)
		check("걸기 %d: %s" % [i + 1, "이김" if menu.cards else "짐"], not menu._dealing and menu.cards.size() == Run.fortune.board.size() and menu.cards.size() <= 1, [menu._dealing, menu.cards.size(), Run.fortune.board.size()])
		if menu.cards:
			menu.pick(0)
			menu.take()
	# 합성
	for id in _some(0, 12):
		Run.add_boon(id)
	menu.refresh()
	check("칸이 넘치면 뽑기 단추가 잠긴다", Run.fortune.crowded() and menu.primary_button.text.begins_with("합성"))
	menu.open_forge()
	units = Run.fortune.used()
	menu.suggest()
	check("알아서 고르기", Run.fortune.can_forge(menu.chosen))
	menu.forge()
	check("합치기 단추", Run.fortune.used() == units - 2 and menu.chosen.is_empty())
	menu.toggle(Run.boons.keys()[0])
	menu.melt()
	check("녹이기 단추", Run.fortune.used() == units - 3)
	menu.close_forge()
	menu.close()
	await _wait(0.2)


## 자동 플레이가 창을 끝까지 비울 수 있는가. 막히는 곳이 없어야 한다.
func _flow() -> void:
	print("[이어 뽑기]")
	Run.boons.clear()
	Run.fortune = Fortune.new()
	Run.fortune.gain(3500)
	_stage.ui.open_draw()
	var steps := 0
	while _stage.ui.is_open() and steps < 6000:
		FateBot.step(_stage.ui.modal)
		steps += 1
		await get_tree().process_frame
	var fate := Run.fortune
	check("혼을 다 쓸 때까지 %d번 뽑고 잭팟 %d, 합성 %d, 걸기 %d승/%d" % [fate.tally.draws, fate.tally.jackpots, fate.tally.forges, fate.tally.bets_won, fate.tally.bets], not _stage.ui.is_open() and fate.tally.draws >= 18 and fate.used() <= fate.room, [steps, fate.used(), fate.souls])
	check("어느 증강도 최대를 넘지 않는다", Run.boons.keys().all(func(id: StringName) -> bool: return Run.boons[id] > 0 and Run.boons[id] <= Database.boon(id).max_stacks))
	check("능력치와 효과가 가진 것과 맞는다", Run.boons.keys().all(func(id: StringName) -> bool: return not Database.boon(id).effect or _stage.player.effects.has(Database.boon(id).effect)) and _stage.player.effects.keys().all(func(e: StringName) -> bool: return Run.boons.keys().any(func(id: StringName) -> bool: return Database.boon(id).effect == e)))
