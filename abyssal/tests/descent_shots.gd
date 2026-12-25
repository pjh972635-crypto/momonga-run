extends Node
## 이어지는 한 판의 화면을 찍는다. WHAT=destiny,doors,fight,lord,end,result,menu OUT=폴더 CLASS STEP=걸음 SEED NIGHT=밤

var _stage: DescentStage


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.has_environment(key) else fallback


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(3)
	Profile.path = "user://test_descent_shots.json"
	Profile.reset(StringName(_env("CLASS", "knight")))
	Profile.coached = true
	Profile.descent = {_env("CLASS", "knight"): {"runs": 7, "wins": 2, "best": 16, "time": 912, "fate:gambler": 1, "fate:clover": 1}}
	if OS.has_environment("NIGHT"):
		Profile.night = int(_env("NIGHT", "0"))
		Profile.descent[_env("CLASS", "knight")].deep = Night.MAX
	if OS.has_environment("DONE"):
		Profile.totals = {"draws": 30, "forges": 9, "jackpots": 3, "bets": 6, "bets_won": 4, "bets_lost": 2, "redraws": 5}
	DungeonStage.forced_seed = int(_env("SEED", "11"))
	(func() -> void:
		get_tree().current_scene = null
		reparent(get_tree().root)
		for what in _env("WHAT", "doors").split(","):
			await _take(what)
		get_tree().quit()).call_deferred()


func _open(step: int, fate := &"none") -> void:
	Router.busy = false
	get_tree().paused = false
	Run.region_id = Run.DESCENT
	DescentStage.first_step = step
	DescentStage.forced_destiny = fate
	get_tree().change_scene_to_file(Router.DESCENT)
	await get_tree().scene_changed
	_stage = get_tree().current_scene
	_stage.player.safe = true
	await get_tree().create_timer(0.5).timeout


func _snap(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var side := get_viewport().get_visible_rect().size
	get_viewport().get_texture().get_image().save_jpg("%s/ds_%s_%d%s.jpg" % [_env("OUT", "."), tag, int(DisplayServer.window_get_size().x), "t" if Controls.touch else ""], 0.92)
	print("SHOT %s %s draws=%d" % [tag, side, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])


func _quiet() -> void:
	Run.fortune.free = 0
	Run.fortune.souls = 0
	Run.fortune.board.clear()
	if _stage.ui.is_open():
		_stage.ui.modal.close()
	_stage.ui.hud.clear_banner()


func _take(what: String) -> void:
	var step := int(_env("STEP", "1"))
	match what:
		"destiny":
			await _open(1, &"")
			while not _stage.ui.is_open():
				await get_tree().process_frame
			await get_tree().create_timer(1.0).timeout
			await _snap("destiny")
			_stage.ui.modal.close()
		"doors":
			await _open(step, &"gambler" if step > 1 else &"none")
			_quiet()
			Run.stats.rooms = step
			_stage.wave = step
			var three := Doors.offer(step + 1, Run.run_seed)
			if OS.has_environment("DARE"):
				for one in three:
					one.elite = false
					one.erase("dare")
				three[int(_env("AT", "1"))].merge({"id": &"souls", "elite": false, "dare": StringName(_env("DARE", ""))}, true)
			_stage._open_doors(three)
			_stage.rest_left = 99.0
			await get_tree().create_timer(1.4).timeout
			_quiet()
			await get_tree().create_timer(0.3).timeout
			await _snap("doors%d" % step)
			_stage.doors[0].held = 0.5
			_stage.player.global_position = _stage.doors[0].global_position + Vector3(0.7, 0, 0.7)
			await get_tree().create_timer(0.12).timeout
			await _snap("doors%d_near" % step)
		"votes":
			# 표식의 모습만 본다. 실제로 이어진 두 기기의 규칙은 coop_run이 확인한다.
			await _open(step)
			_quiet()
			_stage._open_doors(Doors.offer(step + 1, Run.run_seed))
			_stage.rest_left = 99.0
			await get_tree().create_timer(1.6).timeout
			_quiet()
			Coop.friend = {"class": "mage"}
			_stage.doors[0].show_votes(true, false)
			_stage.doors[2].show_votes(false, true)
			for i in [0, 2]:
				_stage.doors[i].set_physics_process(false)
				_stage.doors[i].held = 0.4
			_stage.player.global_position = _stage.doors[0].global_position + Vector3(0.6, 0, 0.6)
			await get_tree().create_timer(0.3).timeout
			await _snap("votes")
			Coop.friend = {}
		"resume":
			Router.busy = false
			get_tree().change_scene_to_file(Router.MENU)
			await get_tree().scene_changed
			var page := FileAccess.get_file_as_string(_env("BOOK", ""))
			Profile.bookmark = page
			await get_tree().create_timer(1.0).timeout
			get_tree().current_scene.show_main()
			get_tree().current_scene._descend()
			await get_tree().create_timer(0.8).timeout
			await _snap("resume")
		"pause":
			await _open(step)
			_quiet()
			await get_tree().create_timer(0.6).timeout
			_quiet()
			Bookmark.write(_stage, false)
			_stage.ui.open_pause()
			await get_tree().create_timer(0.5).timeout
			await _snap("pause")
			_stage.ui.modal.close()
		"fight":
			await _open(step)
			_quiet()
			_stage.rest_left = 0.1
			await get_tree().create_timer(3.4).timeout
			_quiet()
			await _snap("fight%d" % step)
			await get_tree().create_timer(2.5).timeout
			_quiet()
			await _snap("fight%d_b" % step)
		"lucky":
			# 싸움에 끼어드는 운: 내기의 셈, 도망치는 상자, 운명의 바퀴 (DARE=clean|swift|sweep SLOT=멈출 칸)
			await _open(step)
			_quiet()
			_stage.door = {"id": &"souls", "elite": false, "dare": StringName(_env("DARE", "clean"))}
			_stage.rest_left = 0.1
			while not _stage.in_combat:
				await get_tree().process_frame
			await get_tree().create_timer(1.5).timeout
			_quiet()
			_stage.lucky._release(_stage.player.global_position + Vector3(-1.4, 0, 1.6), 1, false)
			_quiet()
			if not is_instance_valid(_stage.lucky.wheel):
				_stage.lucky.wheel = FloorWheel.lay(_stage, _stage.player.global_position + Vector3(2.0, 0, -2.0), step, _stage.player)
				_stage.lucky.wheel.landed.connect(_stage.lucky._on_landed)
			_stage.lucky.wheel.global_position = _stage.player.global_position + Vector3(2.4, 0, -2.4)
			_stage.lucky.chest._pace = -1.0
			await get_tree().create_timer(0.7).timeout
			_stage.ui.hud.clear_banner()
			await _snap("lucky")
			# 상자와 바퀴가 그리기에 얼마나 얹히는지 같은 장면에서 가린 채로도 잰다.
			_stage.lucky.chest.hide()
			_stage.lucky.wheel.hide()
			for i in 3:
				await get_tree().process_frame
			await _snap("lucky_bare")
			_stage.lucky.chest.show()
			_stage.lucky.wheel.show()
			_stage.lucky.chest.health = 1.0
			_stage.lucky.chest.mark_last()
			_stage.lucky.chest.global_position = _stage.player.global_position + Vector3(-1.2, 0, 1.4)
			_stage.lucky.wheel.fated = int(_env("SLOT", "3"))
			_stage.lucky.wheel.spin()
			_stage.lucky.wager.state = int(_env("STATE", "0")) as Wager.State
			await get_tree().create_timer(1.0).timeout
			_stage.lucky.chest.global_position = _stage.player.global_position + Vector3(-1.2, 0, 1.4)
			await get_tree().create_timer(0.05).timeout
			await _snap("lucky_spin")
			while _stage.lucky.wheel.spinning:
				await get_tree().process_frame
			await get_tree().create_timer(0.45).timeout
			_stage.lucky.chest.open(&"draw")
			await get_tree().create_timer(0.4).timeout
			await _snap("lucky_land")
		"die":
			# 던지는 주사위: 나온 눈마다 위를 향하는지
			await _open(step)
			_quiet()
			_stage.rest_left = 99.0
			await get_tree().create_timer(1.2).timeout
			_quiet()
			for value in 6:
				Die.toss(_stage.player, value + 1)
				await get_tree().create_timer(0.95).timeout
				_quiet()
				await _snap("die%d" % (value + 1))
				await get_tree().create_timer(1.0).timeout
		"orbit":
			# 도는 사슬 (CLASS=chainer)
			await _open(step)
			_quiet()
			Run.add_boon(&"ch_orbit")
			_stage.player.kit.value = 100.0
			_stage.rest_left = 0.1
			await get_tree().create_timer(3.2).timeout
			_quiet()
			_stage.player.kit.value = 100.0
			await get_tree().create_timer(0.8).timeout
			_quiet()
			await _snap("orbit")
			await get_tree().create_timer(0.2).timeout
			await _snap("orbit_b")
		"luck":
			# 운을 다루는 증강이 놓인 뽑기판
			await _open(step)
			_quiet()
			for id: StringName in _env("OWN", "f_void,f_crown,f_streak,f_nerve,c_brute,f_dice").split(","):
				Run.add_boon(id)
			Run.fortune.streak = 3
			Run.fortune.tally.jackpots = 4
			_stage.player.luck.pips = 5
			await get_tree().create_timer(0.3).timeout
			await _snap("luck_hud")
			Run.fortune.souls = 260
			_stage.ui.open_draw()
			await get_tree().create_timer(0.3).timeout
			for id: StringName in _env("CARDS", "f_double,f_net,f_wheel").split(","):
				Run.fortune.board.append(Database.boon(id))
			var menu: DrawMenu = _stage.ui.modal
			menu._lay_cards(true)
			menu.refresh()
			menu.pick(int(_env("PICK", "1")))
			await get_tree().create_timer(0.9).timeout
			await _snap("luck")
			_stage.ui.modal.close()
		"end":
			await _open(DescentPlan.LAST, &"clover")
			_quiet()
			_stage.wave = DescentPlan.LAST
			_stage.rest_left = 99.0
			_stage.won = true
			_stage._open_doors([{"id": &"home", "elite": false}, {"id": &"deeper", "elite": false}] as Array[Dictionary])
			await get_tree().create_timer(1.4).timeout
			_quiet()
			await get_tree().create_timer(0.3).timeout
			await _snap("end")
		"result":
			await _open(DescentPlan.LAST, &"clover")
			_quiet()
			for boon: BoonData in Database.table("boons").values():
				if not boon.relic and (not boon.classes or boon.classes.has(Profile.class_id)) and Run.boons.size() < 19 and hash(boon.id) % 4 == 0:
					Run.add_boon(boon.id)
			Run.stats.merge({"wagers": 4, "wagers_won": 3, "rooms": 16, "rooms_total": 16, "kills": 162, "time": 874.0, "best_hit": 1432.0, "share": {"combo": 4100.0, "skill": 7300.0, "card": 6100.0, "status": 2300.0, "other": 700.0}, "cards": {"l_star": 2900.0, "l_ninth": 1800.0}, "trail": [4, 22, 11, 9, 51, 3, 18, 33, 12, 46, 8, 12, 60, 19, 88, 41]}, true)
			Run.fortune.tally.merge({"draws": 36, "jackpots": 6, "forges": 14, "bets": 5, "bets_won": 3, "moment": "밀린 셈을 걸어 멈춘 시간을 얻었다  (18%)", "moment_tier": 4}, true)
			Run.gold = 2210
			for i in 7:
				Run.add_item(ItemFactory.roll(Run.rng, 1.0, 1, &"grove"))
			var lost := _env("LOST", "0") == "1"
			Run.daily = _env("DAY", "")
			if lost:
				Run.stats.trail.resize(11)
				Run.stats.rooms = 11
			if lost:
				Run.stats.slayer = "먹빛 수호자가 쏘아 보낸 것에"
			_stage.won = not lost
			_stage.ui.open_result(Run.finish(not lost))
			await get_tree().create_timer(0.8).timeout
			await _snap("result")
		"menu":
			Router.busy = false
			get_tree().paused = false
			get_tree().change_scene_to_file(Router.MENU)
			await get_tree().scene_changed
			await get_tree().create_timer(1.5).timeout
			await _snap("menu")
