extends Node
## 둘이서만 나오는 증강. 가짜 통로로 이은 척하고 규칙을 하나씩 본다. 진짜 두 프로세스는 coop_run이 돈다.

const LINE: Array[StringName] = [&"d_hand", &"d_lift", &"d_follow", &"d_share", &"d_echo", &"d_fury", &"d_star"]


class Wire extends Link:
	var notes := []

	func send(bytes: PackedByteArray, _sure := true) -> void:
		notes.append(bytes_to_var(bytes))

	func heard(kind: String) -> Array:
		return notes.filter(func(n: Array) -> bool: return n[1] == kind).map(func(n: Array) -> Array: return n[2])


var _passed := 0
var _failed := 0
var _stage: DungeonStage
var _wire := Wire.new()


func check(title: String, ok: bool, note: Variant = "") -> void:
	print("  %s  %s  %s" % ["ok  " if ok else "FAIL", title, "" if ok else note])
	_passed += int(ok)
	_failed += int(not ok)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(3)
	Profile.path = "user://test_pair.json"
	Profile.reset(&"knight")
	Profile.coached = true
	(func() -> void:
		get_tree().current_scene = null
		reparent(get_tree().root)
		DungeonStage.forced_seed = 5
		Run.region_id = &"crypt"
		get_tree().change_scene_to_file(Router.DUNGEON)
		await get_tree().scene_changed
		await _wait(0.4)
		_stage = get_tree().current_scene
		_stage.player.safe = true
		_letters()
		await _alone()
		_join()
		await _together()
		await _part()
		print("TESTS passed=%d failed=%d" % [_passed, _failed])
		get_tree().quit(1 if _failed else 0)).call_deferred()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _pool() -> Array:
	return Fate.pool({}, {}, &"knight").map(func(b: BoonData) -> StringName: return b.id)


func _own(list: Array) -> void:
	Run.boons.clear()
	for id: StringName in list:
		Run.boons[id] = Run.boons.get(id, 0) + 1
	Run.boons_changed.emit()


## 공개 중개 서버가 신청을 버리지 않게 하는 칸들. 6.0.0까지 두 칸이 비어 아무도 이어지지 못했다.
func _letters() -> void:
	print("[중개 서버에 건네는 말]")
	var offer := RtcLink.letter("OFFER", "abyssal-1", "dc_1", {"sdp": {"type": "offer", "sdp": "v=0"}})
	check("신청에는 label과 serialization이 있다", offer.payload.get("label") == "dc_1" and offer.payload.get("serialization") == "binary", offer)
	check("받을 이와 이야기의 이름, 소개가 그대로 실린다", offer.type == "OFFER" and offer.dst == "abyssal-1" and offer.payload.connectionId == "dc_1" and offer.payload.type == "data" and offer.payload.sdp.sdp == "v=0", offer)
	var answer := RtcLink.letter("ANSWER", "abyssal-2", "dc_1", {"sdp": {"type": "answer", "sdp": "v=0"}})
	check("대답에는 군더더기가 없다", not answer.payload.has("label") and answer.payload.connectionId == "dc_1", answer)
	check("막힌 곳에 따라 다른 말을 한다", RtcLink.why_not(true) != RtcLink.why_not(false))


func _alone() -> void:
	print("[혼자]")
	var pool := _pool()
	check("혼자일 때는 나오지 않는다", not LINE.any(func(id: StringName) -> bool: return pool.has(id)))
	_own([&"d_fury", &"d_hand"])
	check("혼자 들고 있어도 아무 일 없다", is_equal_approx(_stage.player.pair.damage_multiplier(), 1.0) and is_equal_approx(_stage.player.pair.taken_multiplier(), 1.0))


## 이어진 척한다. 동료는 마도사다.
func _join() -> void:
	Coop.add_child(_wire)
	_wire.is_open = true
	Coop.link = _wire
	Coop.friend = {"class": "mage", "name": "마도사"}
	Coop.hosting = true
	Coop.stage = _stage
	Coop.set_process(false)
	Coop.set_physics_process(false)
	Coop.mate = Comrade.arrive(_stage.player, {"class": "mage"})
	Coop.mate.set_physics_process(false)


func _together() -> void:
	print("[둘이서]")
	var player := _stage.player
	var mate := Coop.mate
	var pool := _pool()
	check("둘이면 일곱 장이 모두 나온다", LINE.all(func(id: StringName) -> bool: return pool.has(id)), LINE.filter(func(id: StringName) -> bool: return not pool.has(id)))
	for id in LINE:
		check("%s: 그림과 글이 있다" % Database.boon(id).display_name, Database.boon(id).icon != null and FateCard.words(Database.boon(id)).length() > 8)
	_own([&"d_hand", &"d_hand"])
	mate.global_position = player.global_position + Vector3(4, 0, 0)
	check("맞잡은 손 둘: 4m면 24%", is_equal_approx(player.pair.damage_multiplier(), 1.24), player.pair.damage_multiplier())
	mate.global_position = player.global_position + Vector3(9, 0, 0)
	check("9m면 없다", is_equal_approx(player.pair.damage_multiplier(), 1.0))
	mate.global_position = player.global_position + Vector3(1.5, 0, 0)
	_own([&"d_fury"])
	check("홀로 남은 분노: 동료가 서 있으면 그대로", is_equal_approx(player.pair.damage_multiplier(), 1.0))
	mate.collapse()
	check("동료가 쓰러지면 +80%, 받는 피해 -40%", is_equal_approx(player.pair.damage_multiplier(), 1.8) and is_equal_approx(player.pair.taken_multiplier(), 0.6))
	check("몸의 피해에 실제로 곱해진다", player.outgoing_multiplier() > 1.75 and player.taken_multiplier() < 0.62, [player.outgoing_multiplier(), player.taken_multiplier()])
	check("상태 칸에 보인다", player.pair.status().size() == 1)
	# 일으키기
	for on in 2:
		_own([&"d_lift"] if on else [])
		mate.collapse()
		_wire.notes.clear()
		Coop._lift = 0.0
		var spent := 0.0
		while _wire.heard("rise").is_empty() and spent < 6.0:
			Coop._tick_lift(0.05)
			spent += 0.05
		var told: Array = _wire.heard("rise")
		check("일으키는 손 %s: %.1f초, 체력 %d%%로" % ["있음" if on else "없음", spent, told[0][0] * 100.0], absf(spent - (1.25 if on else 2.5)) < 0.12 and is_equal_approx(told[0][0], 0.7 if on else 0.4) and not mate.is_dead)
	# 나눠 마시기
	_own([&"d_share"])
	_wire.notes.clear()
	player.health = player.max_health * 0.5
	player.heal(20.0)
	await _wait(0.6)
	var given: Array = _wire.heard("share")
	check("나눠 마시기: 20을 마시면 10을 보낸다", given.size() == 1 and absf(given[0][0] - 10.0) < 0.6, given)
	_wire.notes.clear()
	var hp := player.health
	Coop._hear_share(12.0)
	await _wait(0.6)
	check("받은 것은 마시고, 되돌려 보내지 않는다", player.health > hp + 8.0 and _wire.heard("share").is_empty(), [player.health - hp, _wire.heard("share")])
	Coop._hear_share(NAN)
	check("엉터리 소식은 무시한다", is_finite(player.health))
	# 겹운
	for on in 2:
		_own([&"d_echo"] if on else [])
		Run.fortune.free = 0
		Coop._hear_jackpot(90 + on, 1)
		check("겹운 %s: 동료의 잭팟에 공짜 뽑기 %d" % ["있음" if on else "없음", Run.fortune.free], Run.fortune.free == on)
	# 이어치기
	var foe := _foe(Vector3(0, 0, 2.0))
	_own([&"d_follow"])
	check("이어치기: 동료가 때리지 않은 적은 그대로", is_equal_approx(player.pair.against(foe), 1.0))
	var blow := DamageInfo.new()
	blow.source = mate
	blow.amount = 5.0
	Events.hit_landed.emit(blow, foe, DamageInfo.Result.HIT, 5.0)
	check("동료가 때린 뒤에는 +30%", is_equal_approx(player.pair.against(foe), 1.3))
	await _wait(2.4)
	check("2초가 지나면 사라진다", is_equal_approx(player.pair.against(foe), 1.0))
	# 쌍성
	for on in 2:
		_own([&"d_star"] if on else [])
		foe.health = foe.max_health
		foe.global_position = player.global_position + Vector3(0, 0, 3.0)
		Coop._hear_act(2, 0, {}, 0.0, foe.global_position, mate.global_position, 100.0, 1.0)
		await _wait(0.3)
		var hurt := foe.max_health - foe.health
		check("쌍성 %s: 동료의 기술에 %d" % ["있음" if on else "없음", hurt], hurt > player.attack_power * 1.2 if on else hurt == 0.0, hurt)
		await _wait(1.2)
	foe.queue_free()


func _foe(offset: Vector3) -> Enemy:
	var director := CombatDirector.new()
	_stage.add_child(director)
	var foe: Enemy = CombatRoom.ENEMY_SCENE.instantiate()
	foe.setup(Database.enemy(&"skeleton_warrior"), director)
	foe.position = _stage.player.global_position + offset
	_stage.add_child(foe)
	foe.set_physics_process(false)
	foe.max_health = 5000.0
	foe.health = 5000.0
	foe.defense = 0.0
	foe.state = Enemy.State.ENGAGE
	return foe


## 동료가 떠나면 같은 등급의 다른 증강으로 바뀐다. 펴 놓은 장도.
func _part() -> void:
	print("[동료가 떠나면]")
	_own([&"d_hand", &"d_hand", &"d_fury", &"d_star", &"c_brute"])
	Run.fortune.kept.assign([&"d_share"])
	Run.fortune.free = 0
	Run.fortune.souls = 500
	Run.fortune.waiting = true
	_stage.ui.open_draw()
	await _wait(0.4)
	var menu: DrawMenu = _stage.ui.modal
	Run.fortune.board.assign([Database.boon(&"d_follow"), Database.boon(&"might"), Database.boon(&"d_echo")])
	menu._lay_cards(true)
	menu.refresh()
	_wire.is_open = false
	Coop._split("동료가 떠났다")
	await _wait(0.2)
	var tiers := {}
	for id in Run.boons:
		tiers[Database.boon(id).tier] = tiers.get(Database.boon(id).tier, 0) + Run.boons[id]
	check("가진 것은 같은 등급으로 (일반 1, 고급 2, 전설 1, 신화 1)", tiers == {0: 1, 1: 2, 3: 1, 4: 1}, tiers)
	check("협동 증강은 하나도 남지 않는다", not Run.boons.keys().any(func(id: StringName) -> bool: return LINE.has(id)) and not LINE.has(Run.fortune.kept[0]) and Database.boon(Run.fortune.kept[0]).tier == 2)
	check("펴 놓은 장도 같은 등급으로 바뀐다", Run.fortune.board.map(func(b: BoonData) -> int: return b.tier) == [2, Database.boon(&"might").tier, 3] and not Run.fortune.board.any(func(b: BoonData) -> bool: return b.asks == &"pair"), Run.fortune.board.map(func(b: BoonData) -> StringName: return b.id))
	check("화면의 카드도 바뀌었다", menu.cards.size() == 3 and range(3).all(func(i: int) -> bool: return menu.cards[i].boon == Run.fortune.board[i]))
	menu.pick(0)
	menu.take()
	check("바뀐 장을 가질 수 있다", Fate.units(Run.boons) == 6)
	Coop.link = null
	Coop.friend = {}
