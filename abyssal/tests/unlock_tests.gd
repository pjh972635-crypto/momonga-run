extends "res://tests/descent_tests.gd"
## 해금 검증: 무엇이 언제 열리는가, 잠긴 것이 판에 새지 않는가, 옛 저장본, 그리고 덱의 크기.

func _ready() -> void:
	seed(7)
	Profile.path = "user://test_unlocks.json"
	Profile.reset(&"knight")
	Profile.coached = true
	_detach.call_deferred()


func _detach() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	_table()
	_rules()
	_deck()
	_old_saves()
	await _whole_run()
	print("TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


func _table() -> void:
	print("[잠긴 것의 표]")
	var all: Array = Unlocks.FATES.keys() + Unlocks.CARDS.keys()
	check("운명 일곱, 카드 열여섯", Unlocks.FATES.size() == 7 and Unlocks.CARDS.size() == 16)
	check("모두 실제로 있는 것", Unlocks.FATES.keys().all(func(id: StringName) -> bool: return Destiny.TABLE.has(id)) and Unlocks.CARDS.keys().all(func(id: StringName) -> bool: return Database.boon(id) != null))
	check("여는 법과 이름과 그림이 있다", all.all(func(id: StringName) -> bool: return Unlocks.how(id) != "" and Unlocks.title(id) != "" and Unlocks.icon(id) != null), all.filter(func(id: StringName) -> bool: return Unlocks.how(id) == ""))
	var owners := {}
	for id: StringName in Unlocks.CARDS:
		var one := Unlocks.rule(id)
		if one.size() > 2:
			owners[one[2]] = Database.boon(id).classes.has(one[2]) and Database.boon(id).classes.size() == 1 and Database.boon(id).tier == BoonData.Tier.LEGENDARY
	check("직업마다 자기 전설 하나", owners.size() == 10 and owners.values().all(func(ok: bool) -> bool: return ok), owners)
	check("처음에는 모두 잠겨 있다", Unlocks.sealed().size() == 23)
	check("처음에도 운명은 다섯", Unlocks.fates().size() == 5, Unlocks.fates())
	check("잠긴 카드가 있어야만 쓸모 있는 카드는 없다", CardBook.all().all(func(b: BoonData) -> bool:
		return not b.requires or not Unlocks.CARDS.keys().any(func(id: StringName) -> bool: return Database.boon(id).effect == b.requires)))
	check("잠긴 채로도 모든 계열이 융합에 닿는다", Database.table("fusions").values().all(func(f: FusionData) -> bool:
		return [f.first, f.second].all(func(build: BuildData) -> bool:
			return CardBook.all().filter(func(b: BoonData) -> bool: return b.tags.has(build.id) and not Unlocks.CARDS.has(b.id) and (not b.classes or b.classes.has(f.class_id))).size() >= FusionData.NEED + 1)))


func _open(from := 1, fate := &"none") -> void:
	await super(from, fate)
	Run.stats.rooms = from


func _rules() -> void:
	print("[여는 법]")
	Profile.totals.draws = 39
	check("하나 모자라면 잠겨 있다", not Unlocks.is_open(&"debtor") and Unlocks.nearest(1, &"knight")[0] == &"debtor")
	Profile.totals.draws = 40
	check("마흔 번 뽑으면 빚쟁이", Unlocks.is_open(&"debtor") and Unlocks.fates().has(&"debtor"))
	Profile.descent.mage = {"runs": 1, "best": 6}
	check("마도사로 여섯 걸음이면 쌍둥이 별", Unlocks.is_open(&"mg_twincast") and not Unlocks.is_open(&"kn_return"))
	check("남의 직업의 전설은 가까운 것에 없다", not Unlocks.nearest(30, &"knight").has(&"ra_focus") and Unlocks.nearest(30, &"knight").has(&"kn_return"))
	Profile.reset(&"knight")
	check("다시 펴면 못 본 것부터", range(1, 40).all(func(run_seed: int) -> bool:
		var first := Destiny.offer(run_seed, 0, 3, Unlocks.fates())
		var next := Destiny.offer(run_seed, 1, 3, Unlocks.fates(), first)
		return first.size() == 3 and next.size() == 3 and next.filter(func(id: StringName) -> bool: return not first.has(id)).size() == 2 and next.all(Unlocks.is_open)))


func _deck() -> void:
	print("[덱]")
	var sealed := Unlocks.sealed()
	var right := true
	var sizes := {}
	for run_seed in range(1, 60):
		var gone := Deck.missing(run_seed, sealed)
		right = right and Unlocks.CARDS.keys().all(func(id: StringName) -> bool: return gone.has(id))
		var plain := Deck.missing(run_seed)
		for tier in range(2, 5):
			var count := func(out: Dictionary) -> int: return CardBook.all().filter(func(b: BoonData) -> bool: return b.tier == tier and Deck.is_mixed(b) and not b.requires and not out.has(b.id)).size()
			sizes[[tier, count.call(plain), count.call(gone)]] = true
	check("잠긴 카드는 어느 판에도 섞이지 않는다", right)
	check("덱의 크기는 줄지 않는다", sizes.keys().all(func(one: Array) -> bool: return one[1] == one[2]), sizes.keys())


func _old_saves() -> void:
	print("[옛 저장본]")
	Profile.reset(&"knight")
	for boon in CardBook.all().slice(0, 70):
		Profile.cards[String(boon.id)] = {"runs": 2, "best": 9}
	Profile.totals = {"jackpots": 20, "bets_won": 12, "forges": 44}
	Profile.descent = {"knight": {"runs": 9, "wins": 2, "best": 16}}
	Profile.save()
	Profile.load_from_disk()
	check("뽑은 수를 패첩에서 되살린다", Profile.totals.draws == 140 and Profile.totals.bets == 12, Profile.totals)
	var open := Unlocks.fates()
	check("해 온 만큼 열려 있다", [&"debtor", &"giant", &"gambler", &"blind", &"pact"].all(func(id: StringName) -> bool: return open.has(id)) and Unlocks.is_open(&"f_mirror") and Unlocks.is_open(&"f_alive") and Unlocks.is_open(&"kn_return"), open)
	Profile.save()
	Profile.load_from_disk()
	check("두 번 세지 않는다", Profile.totals.draws == 140)


func _whole_run() -> void:
	print("[한 판에서]")
	Profile.reset(&"knight")
	Profile.coached = true
	await _open(1)
	check("판이 시작될 때 잠긴 것이 정해진다", Run.open_fates.size() == 5 and Unlocks.CARDS.keys().all(func(id: StringName) -> bool: return Run.fortune.absent.has(id)))
	var leak := 0
	Run.fortune.luck = 8
	for i in 300:
		Run.boons.clear()
		Run.fortune.free = 1
		Run.fortune.board.clear()
		Run.fortune.deal(_player.effects, &"knight")
		leak += Run.fortune.board.filter(func(b: BoonData) -> bool: return Unlocks.CARDS.has(b.id)).size()
	check("삼백 번을 뽑아도 잠긴 카드는 없다", leak == 0, leak)
	Run.boons.clear()
	Run.stats.rooms = 7
	Run.fortune.tally.merge({"draws": 44, "forges": 12, "jackpots": 3, "bets": 6, "bets_won": 2, "redraws": 3}, true)
	var done := Run.finish(false)
	check("져도 열린다", done.unsealed.has(&"debtor") and done.unsealed.has(&"kn_return") and done.unsealed.size() == 2, done.unsealed)
	check("누계가 쌓인다", Profile.totals.draws == 44 and Profile.totals.bets == 6 and Profile.totals.bets_lost == 4 and Profile.totals.redraws == 3, Profile.totals)
	await _open(1)
	check("다음 판에는 나온다", Run.open_fates.has(&"debtor") and not Run.fortune.absent.has(&"kn_return"))
	Run.fortune.tally.bets = 5
	done = Run.finish(false)
	check("한 번 열린 것을 다시 알리지 않는다", not done.unsealed.has(&"debtor"), done.unsealed)
	Run.active = false
