extends "res://tests/descent_tests.gd"
## 오늘의 판 검증: 날짜가 정하는 것, 누구에게나 같은가, 직업 빌려 입기, 책갈피, 첫 판만 남는 기록, 글로 옮기기.

const DAY := "2026-12-25"

## 여느 판의 책갈피. 단추 시험에서 하던 판으로 쓴다.
var _plain := ""


func _ready() -> void:
	seed(7)
	Profile.path = "user://test_daily.json"
	Profile.reset(&"knight")
	Profile.coached = true
	Daily.forced = DAY
	_detach.call_deferred()


func _detach() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	_calendar()
	_records()
	await _same_for_all()
	await _borrowed()
	await _by_hand()
	print("TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


func _date(after: int) -> String:
	return Time.get_date_string_from_unix_time((Daily.count_of(DAY) + after) * Daily.DAY)


func _calendar() -> void:
	print("[날짜]")
	check("같은 날은 같은 판", Daily.seed_of(DAY) == Daily.seed_of(DAY) and Daily.class_of(DAY) == Daily.class_of(DAY) and Daily.destiny_of(DAY) == Daily.destiny_of(DAY))
	var seeds := {}
	var nights := {}
	for i in 120:
		seeds[Daily.seed_of(_date(i))] = true
		nights[Daily.night_of(_date(i))] = true
	check("날마다 다른 판", seeds.size() == 120)
	check("요일마다 다른 밤", nights.size() == 7 and Daily.night_of("2026-12-27") == 6 and Daily.night_of("2026-12-28") == 0, nights.keys())
	var from := 10 - Daily.count_of(DAY) % 10
	var classes := {}
	for i in 10:
		classes[Daily.class_of(_date(from + i))] = true
	check("열흘이면 열 직업", classes.size() == 10, classes.keys())
	from = 12 - Daily.count_of(DAY) % 12
	var fates := {}
	for i in 12:
		fates[Daily.destiny_of(_date(from + i))] = true
	check("열이틀이면 열두 운명", fates.size() == 12, fates.keys())
	check("날짜를 읽는다", Daily.title_of(DAY) == "12월 25일 (금)", Daily.title_of(DAY))


func _records() -> void:
	print("[기록]")
	var luck := {"draws": 28, "jackpots": 5, "best": 4}
	check("첫 판이 기록이 된다", Daily.settle(DAY, 12, false, 600, luck, [3, 20, 50, 90, 10, 5, 5, 5, 5, 5, 5, 30]))
	check("두 번째 판은 남지 않는다", not Daily.settle(DAY, 16, true, 700, luck, []) and Daily.record(DAY).step == 12 and Profile.totals.dailies == 1)
	var text := Daily.share(DAY)
	var lines := text.split("\n")
	check("다섯 줄의 글", lines.size() == 5 and lines[0].contains("12월 25일"), text)
	check("걸음마다 한 칸, 막마다 띄운다", lines[2] == "🟩🟨🟧🟥🟩 🟩🟩🟩🟩🟩 🟩🟨💀", lines[2])
	check("이긴 판의 글", (func() -> bool:
		Daily.settle(_date(1), 16, true, 874, luck, [1, 1])
		return Daily.share(_date(1)).contains("끝까지 내려갔다  14분 34초")).call())
	check("이어진 날을 센다", Daily.streak(_date(1)) == 2 and Daily.streak(_date(2)) == 2 and Daily.streak(_date(3)) == 0 and Profile.totals.day_streak == 2)
	for i in range(2, 90):
		Daily.settle(_date(i), 3, false, 60, luck, [1])
	var goals := Database.table("achievements")
	check("오늘의 판 의뢰가 끝난다", goals[&"dailies_20"].is_done() and goals[&"day_streak_7"].is_done())
	check("밤을 이기기 전에는 달이 없다", Profile.deepest_night() == 0 and not Database.table("cosmetics")[&"back_moon_new"].is_unlocked())
	Profile.descent = {"mage": {"wins": 3, "deep": 8}}
	check("일곱째 밤을 이기면 차오르는 달이 열린다", Profile.deepest_night() == 7 and Database.table("cosmetics")[&"back_moon_half"].is_unlocked() and not Database.table("cosmetics")[&"back_moon_blood"].is_unlocked() and goals[&"nights_5"].is_done() and not goals[&"nights_10"].is_done())
	Profile.descent = {}
	check("예순 날만 남긴다", Profile.daily.size() == Daily.KEEP and Profile.daily.has(_date(89)))
	Profile.save()
	var kept := Profile.daily.duplicate(true)
	Profile.load_from_disk()
	check("저장하고 읽어도 같다", Profile.daily == kept)
	Profile.reset(&"knight")
	Profile.coached = true


func _today() -> void:
	Router.busy = false
	get_tree().paused = false
	DescentStage.first_step = 1
	DescentStage.forced_destiny = &""
	DungeonStage.forced_seed = 99
	Daily.start()
	get_tree().change_scene_to_file(Router.DESCENT)
	await get_tree().scene_changed
	_stage = get_tree().current_scene
	_player = _stage.player
	_player.input = StubInput.new()
	_player.add_child(_player.input)
	await ticks(6)


## 뽑기판을 닫고 열 번을 뽑아, 언제나 첫 장을 가진다.
func _ten() -> Array:
	var seen := []
	if _stage.ui.is_open():
		_stage.ui.modal.close()
	for i in 10:
		Run.fortune.free = 1
		Run.fortune.deal(_player.effects, Run.fortune.who if "who" in Run.fortune else Profile.class_id)
		seen.append(Run.fortune.board.map(func(b: BoonData) -> StringName: return b.id))
		Run.fortune.board.clear()
	return seen


func _same_for_all() -> void:
	print("[누구에게나 같은 판]")
	seed(1)
	await _today()
	var who := Daily.class_of(DAY)
	check("날짜의 시드와 밤과 운명", Run.run_seed == Daily.seed_of(DAY) and Run.night == Daily.night_of(DAY) and Run.destiny == Daily.destiny_of(DAY), [Run.night, Run.destiny])
	check("오늘의 직업으로 선다", _player.class_data.id == who and Profile.own_class == "knight")
	check("잠긴 카드도 섞인다", Run.fortune.absent == Deck.missing(Run.run_seed))
	var mine := [_player.max_health, _player.attack_power, _player.defense, _stage.edge]
	var doors := Doors.offer(2, Run.run_seed)
	var cards := _ten()
	Run.active = false
	Profile.day_page = ""
	# 오래 한 사람: 숙련도도 높고 장비도 좋고 이야기도 다 보았다.
	Profile.take_back()
	Profile.select_class(who)
	Profile.mastery[String(who)] = 90000
	for i in 12:
		var rng := RandomNumberGenerator.new()
		rng.seed = i + 3
		var item := ItemFactory.roll(rng, 2.0, 3, &"void")
		Profile.add_item(item)
		if Profile.is_better(item):
			Profile.equip(item)
	Profile.descent = {String(who): {"runs": 40, "wins": 9, "best": 20, "deep": 9}}
	Profile.haul = "luck"
	Profile.night = 9
	seed(999)
	await _today()
	check("장비와 숙련도가 힘을 바꾸지 않는다", mine == [_player.max_health, _player.attack_power, _player.defense, _stage.edge], [mine, _player.max_health, _player.attack_power, _player.defense, _stage.edge])
	check("같은 문", doors == Doors.offer(2, Run.run_seed))
	check("같은 카드", cards == _ten())
	check("건져 둔 덤은 쓰이지 않고 남는다", Profile.haul == "luck" and Run.more_fates == 0)
	Run.active = false
	Profile.day_page = ""
	Profile.take_back()


func _borrowed() -> void:
	print("[빌려 입기와 책갈피]")
	Profile.reset(&"knight")
	Profile.coached = true
	Daily.forced = "2026-12-23"
	var who := Daily.class_of(Daily.today())
	check("오늘은 다른 직업이다", who != &"knight", who)
	Profile.bookmark = "여느 판의 책갈피"
	await _today()
	check("책갈피는 따로 꽂힌다", Bookmark.exists(true) and Profile.bookmark == "여느 판의 책갈피" and Bookmark.read(true).daily == "2026-12-23")
	await _fight(1)
	_frail = true
	_player.health = _player.max_health
	Run.stats.damage_taken += _player.max_health * 0.3
	await _clear()
	_frail = false
	await ticks(4)
	check("걸음마다 잃은 만큼이 적힌다", Run.stats.trail.size() == 1 and Run.stats.trail[0] >= 30, Run.stats.trail)
	Profile.save()
	# 앱이 꺼졌다 켜진다.
	Run.active = false
	Profile.load_from_disk()
	check("다시 켜면 본래의 직업", Profile.class_id == &"knight" and Profile.own_class == "")
	Profile.bookmark = ""
	await _today()
	check("하던 자리에서 잇는다", _stage.wave == 1 and Profile.class_id == who and Run.daily == "2026-12-23" and Run.stats.trail.size() == 1 and _stage.doors.size() > 0, [_stage.wave, Profile.class_id])
	var done := Run.finish(false)
	check("지면 기록이 된다", done.official and done.daily == "2026-12-23" and Daily.record("2026-12-23").step == 1 and not Bookmark.exists(true), done.official)
	check("밤은 열리지 않고 판은 센다", Profile.open_night(false, who) == 0 and Profile.descent_record(who).runs == 1)
	Router.busy = false
	get_tree().change_scene_to_file(Router.HUB)
	await get_tree().scene_changed
	check("야영지에서는 본래의 직업", Profile.class_id == &"knight" and get_tree().current_scene.player.class_data.id == &"knight")
	await _today()
	Run.stats.rooms = 5
	done = Run.finish(false)
	check("한 번 더 해도 기록은 첫 판", not done.official and Daily.record("2026-12-23").step == 1)
	# 이긴 판은 밤을 열지 않는다.
	Daily.forced = "2026-12-24"
	await _today()
	Run.stats.rooms = 16
	done = Run.finish(true)
	check("이겨도 밤은 열리지 않는다", done.official and done.opened == 0 and Profile.open_night(false, Daily.class_of("2026-12-24")) == 0)
	# 하다 만 판은 날이 바뀌면 거기까지로 적힌다.
	Daily.forced = "2026-12-25"
	await _today()
	await ticks(3)
	Run.active = false
	Daily.forced = "2026-12-26"
	Daily.tidy()
	check("날이 바뀌면 하다 만 판을 적는다", not Bookmark.exists(true) and Daily.record("2026-12-25").step == 0 and not Daily.record("2026-12-25").won)
	await _open(1)
	check("여느 판은 본래의 직업으로", Run.daily == "" and Profile.class_id == &"knight" and _player.class_data.id == &"knight")
	Bookmark.write(_stage, false)
	_plain = Profile.bookmark
	Run.active = false
	Daily.forced = ""


func _until(what: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if what.call():
			return true
		await get_tree().process_frame
	return false


func _press(root: Node, title: String) -> bool:
	for node in root.find_children("*", "Button", true, false):
		if (node as Button).text.begins_with(title) and not node.is_queued_for_deletion() and (node as Button).is_visible_in_tree():
			node.pressed.emit()
			return true
	return false


## 단추를 눌러 가는 길: 야영지의 구덩이와 첫 화면, 그리고 결과 화면.
func _by_hand() -> void:
	print("[단추를 눌러서]")
	Profile.reset(&"knight")
	Profile.coached = true
	Daily.forced = "2026-12-23"
	var who := Daily.class_of("2026-12-23")
	var in_descent := func() -> bool: return get_tree().current_scene is DescentStage and not Router.busy and Run.active
	Profile.descent = {"knight": {"runs": 2, "wins": 0, "best": 7}}
	Router.busy = false
	get_tree().paused = false
	get_tree().change_scene_to_file(Router.HUB)
	await get_tree().scene_changed
	await get_tree().create_timer(0.4).timeout
	var camp: CampStage = get_tree().current_scene
	camp.descend()
	await get_tree().create_timer(0.2).timeout
	check("이긴 적이 없어도 고르는 창이 뜬다", camp.ui.modal is NightMenu, camp.ui.modal)
	check("오늘의 판 단추가 있다", _press(camp.ui, "오늘의 판"))
	await get_tree().create_timer(0.3).timeout
	check("오늘의 판 창이 뜬다", camp.ui.modal is DailyMenu, camp.ui.modal)
	check("내려간다", _press(camp.ui, "내려간다"))
	await get_tree().create_timer(0.2).timeout
	check("뛰는 동안에는 아직 내 직업이다", Profile.class_id == &"knight" and camp.leaping)
	check("오늘의 판이 시작된다", await _until(in_descent, 14.0) and Run.daily == "2026-12-23" and Profile.class_id == who, [Run.daily, Profile.class_id])
	_stage = get_tree().current_scene
	await ticks(6)
	Run.stats.rooms = 3
	Run.stats.trail = [5, 30, 12]
	var done := Run.finish(false)
	_stage.ui.open_result(done)
	await get_tree().create_timer(0.4).timeout
	var menu: Modal = _stage.ui.modal
	check("결과에 복사 단추가 있고 다시 하기는 없다", _press(menu, "결과 복사") and not _press(menu, "한 번 더"))
	check("글이 복사된다", DisplayServer.get_name() == "headless" or DisplayServer.clipboard_get() == Daily.share("2026-12-23"), DisplayServer.clipboard_get())
	check("야영지로 돌아간다", _press(menu, "야영지"))
	check("돌아오면 내 직업이다", await _until(func() -> bool: return get_tree().current_scene is CampStage and not Router.busy, 14.0) and Profile.class_id == &"knight")
	Profile.bookmark = _plain
	camp = get_tree().current_scene
	camp.descend()
	await get_tree().create_timer(0.2).timeout
	check("하던 판이 있어도 오늘의 판으로 간다", camp.ui.modal is ResumeMenu and _press(camp.ui, "오늘의 판"))
	await get_tree().create_timer(0.3).timeout
	check("하던 판은 그대로다", camp.ui.modal is DailyMenu and Profile.bookmark == _plain and _plain != "")
	Profile.bookmark = ""
	get_tree().change_scene_to_file(Router.MENU)
	await get_tree().scene_changed
	await get_tree().create_timer(0.4).timeout
	check("첫 화면의 단추에 오늘의 기록이 있다", _press(get_tree().current_scene, "오늘의 판  ·  3걸음"))
	await get_tree().create_timer(0.3).timeout
	check("한 번 더 할 수 있다", _press(get_tree().current_scene, "한 번 더 내려간다"))
	check("첫 화면에서도 시작된다", await _until(in_descent, 14.0) and Run.daily == "2026-12-23" and Profile.class_id == who)
	Run.active = false
	Profile.take_back()
	Daily.forced = ""
