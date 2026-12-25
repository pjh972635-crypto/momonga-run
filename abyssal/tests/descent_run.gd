extends Node
## 봇이 이어지는 한 판을 처음부터 끝까지 내려간다. 걸음마다 걸린 시간, 남은 체력, 세기를 적는다.
## 환경변수: CLASS SEED SKILL START=저장파일 DESTINY=이름|none FROM=걸음 NIGHT=-1~15 LIMIT=게임 시간(초) DEEP=1(끝 아래로) GOD=1 DAY=2026-12-25(그날의 오늘의 판)

var _curve: PackedStringArray = []
var _log: PackedStringArray = []
var _book := ""
var _from := 0.0
var _hurt := 0.0
var _met := false


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.has_environment(key) else fallback


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(int(_env("SEED", "1")))
	Profile.path = "user://test_descent_%s_%s.json" % [_env("CLASS", "knight"), _env("SEED", "1")]
	if OS.has_environment("START"):
		DirAccess.copy_absolute(OS.get_environment("START"), Profile.path)
		Profile.load_from_disk()
	else:
		Profile.reset(StringName(_env("CLASS", "knight")))
	Profile.night = int(_env("NIGHT", "0"))
	Profile.descent.get_or_add(String(Profile.class_id), {}).merge({"deep": Night.MAX, "deep2": Night.MAX}, true)
	Profile.coached = true
	# 그늘의 문을 만나려면 지난 하루 셋을 되짚은 뒤라야 한다.
	if _env("SHADE", "0") == "1":
		for i in StoryData.TRAIL_AFTER.size():
			Profile.see("trail.%d" % (i + 1))
	DungeonStage.forced_seed = int(_env("SEED", "1"))
	DescentStage.forced_destiny = StringName(_env("DESTINY", "none"))
	DescentStage.first_step = int(_env("FROM", "1"))
	_go.call_deferred()


func _go() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	Run.region_id = Run.DESCENT
	if OS.has_environment("DAY"):
		Daily.forced = OS.get_environment("DAY")
		DungeonStage.forced_seed = 0
		DescentStage.forced_destiny = &""
		Daily.start()
	Router.go(Router.DESCENT)
	await get_tree().scene_changed
	var stage: DescentStage = get_tree().current_scene
	while Router.busy:
		await get_tree().process_frame
	var bot := BotInput.new()
	bot.skill = int(_env("SKILL", "1"))
	bot.stage = stage
	stage.player.add_child(bot)
	stage.player.input = bot
	Events.room_locked.connect(func(_r: DungeonLayout.Room) -> void:
		_from = Run.stats.time
		_hurt = Run.stats.damage_taken)
	Events.room_cleared.connect(func(_r: DungeonLayout.Room) -> void:
		var hand := [0, 0, 0, 0, 0]
		for id in Run.boons:
			hand[Database.boon(id).tier] += Run.boons[id]
		_curve.append("/".join(hand.map(func(n: int) -> String: return str(n))))
		var plan := stage.plan as DescentPlan
		_log.append("%d%s%s:%.0fs hp%d%% -%d%% d%d" % [stage.wave - (0 if stage.wave == Run.stats.rooms else 1), "L" if DescentPlan.is_lord(int(Run.stats.rooms)) else "E" if stage.door.elite else "C" if stage.door.id == &"curse" else "S" if stage.door.id == &"shade" else "", ["", "떼", "냥", "폭", "저"][plan.kind if plan.number == Run.stats.rooms else 0], Run.stats.time - _from, roundi(stage.player.health * 100.0 / stage.player.max_health), roundi((Run.stats.damage_taken - _hurt) * 100.0 / stage.player.max_health), Run.fortune.tally.draws]))
	var outcome := {"value": ""}
	var luck := []
	# 내기의 조건을 잡으려고 모든 싸움을 잰다: 걸음/막/적의 수/걸린 시간/맞은 횟수/2초 안에 가장 많이 쓰러뜨린 수
	var gauge := []
	var fight := {"at": 0.0, "hits": 0, "falls": []}
	Events.room_locked.connect(func(_r: DungeonLayout.Room) -> void: fight.merge({"at": Run.stats.time, "hits": 0, "falls": []}, true))
	Events.hit_landed.connect(func(info: DamageInfo, target: Combatant, result: int, dealt: float) -> void:
		if target == stage.player and result == DamageInfo.Result.HIT and dealt > 0.0 and not info.is_proc:
			fight.hits += 1)
	Events.combatant_died.connect(func(who: Combatant, _i: DamageInfo) -> void:
		if who is Enemy:
			fight.falls.append(Run.stats.time))
	Events.room_cleared.connect(func(_r: DungeonLayout.Room) -> void:
		var best := 0
		for at: float in fight.falls:
			best = maxi(best, fight.falls.filter(func(t: float) -> bool: return t >= at and t <= at + 2.0).size())
		gauge.append("%d/%d/%d/%.0f/%d/%d" % [stage.wave, DescentPlan.act_of(stage.wave), fight.falls.size(), Run.stats.time - fight.at, fight.hits, best]))
	Events.room_cleared.connect(func(_r: DungeonLayout.Room) -> void:
		if stage.lucky.wager:
			luck.append("%d%s%s" % [stage.wave, stage.lucky.wager.id, "+" if stage.lucky.wager.state == Wager.State.KEPT else "-"]))
	stage.child_entered_tree.connect(func(node: Node) -> void:
		if node is RunawayChest:
			node.opened.connect(func(face: StringName) -> void: luck.append("%dchest=%s" % [stage.wave, face]))
			node.escaped.connect(func() -> void: luck.append("%dchest=X%d" % [stage.wave, int(node.health)]))
		elif node is FloorWheel:
			node.landed.connect(func(slot: StringName) -> void: luck.append("%dwheel=%s" % [stage.wave, slot])))
	Events.run_completed.connect(func() -> void: outcome.value = "WIN")
	Events.player_died.connect(func() -> void: outcome.value = "WON-DEEP" if stage.won else "DEAD")
	print("START %s edge=%s route=%s" % [_env("CLASS", "knight"), stage.edge, DescentPlan.route(Run.run_seed)])
	var limit := float(_env("LIMIT", "1800"))
	while outcome.value == "":
		await get_tree().process_frame
		if _env("GOD", "0") == "1":
			stage.player.health = stage.player.max_health
		# RUSH=1: 적을 바로 쓰러뜨려 뽑기의 경제만 빨리 잰다.
		if _env("RUSH", "0") == "1":
			for foe: Enemy in get_tree().get_nodes_in_group(&"enemies"):
				if not foe.is_dead and foe.state != Enemy.State.SPAWN:
					foe.accept_drain(99999.0, stage.player)
		if stage.ui.is_open() and stage.ui.modal is DrawMenu:
			FateBot.step(stage.ui.modal)
		elif stage.ui.is_open() and stage.ui.modal is DestinyMenu:
			stage.ui.modal.pick(stage.ui.modal.offer[0])
		elif stage.ui.is_open() and stage.ui.modal is TalkMenu:
			var menu: TalkMenu = stage.ui.modal
			if menu.is_waiting():
				(menu._options.get_child(menu._options.get_child_count() - 1) as Button).pressed.emit()
			else:
				menu.next()
		if is_instance_valid(stage.foil) and is_instance_valid(stage.foil.enemy) and not _met:
			_met = true
			print("FOIL %s step=%d hp=%.0f atk=%.0f lv=%d me=%d%%" % [stage.foil.title(), stage.wave, stage.foil.enemy.max_health, stage.foil.enemy.data.attack_power, Run.level, roundi(stage.player.health * 100.0 / stage.player.max_health)])
		if Profile.bookmark and Run.daily == "":
			_book = Profile.bookmark
		if Run.stats.time > limit:
			outcome.value = "TIMEOUT"
			for foe: Enemy in get_tree().get_nodes_in_group(&"enemies"):
				print("LEFT %s %s %s hp=%.0f%% sees=%s" % [foe.data.id, foe.global_position, Enemy.State.keys()[foe.state], foe.health / foe.max_health * 100.0, MeleeQuery.has_line_of_sight(foe.get_world_3d(), foe.global_position, stage.player.global_position)])
			print("AT %s goal %s doors %d fight %s" % [stage.player.global_position, bot._next_goal(stage.player), stage.doors.size(), stage.in_combat])
	var tally := Run.fortune.tally
	var total := 0.0
	for key: String in Run.stats.share:
		total += Run.stats.share[key]
	var tops: Array = Run.stats.cards.keys()
	tops.sort_custom(func(x: String, y: String) -> bool: return Run.stats.cards[x] > Run.stats.cards[y])
	print("SHARE %s %s | %s" % [_env("CLASS", "knight"), " ".join(Run.stats.share.keys().map(func(k: String) -> String: return "%s=%d%%" % [k, roundi(Run.stats.share[k] * 100.0 / maxf(total, 1.0))])), " ".join(tops.map(func(k: String) -> String: return "%s=%d%%" % [k, roundi(Run.stats.cards[k] * 100.0 / maxf(total, 1.0))]))])
	print("GAUGE %s %s" % [_env("CLASS", "knight"), " ".join(gauge)])
	print("LUCK %s seed=%d %s" % [_env("CLASS", "knight"), Run.run_seed, " ".join(luck)])
	print("RESULT descent %s seed=%d fate=%s %s step=%d time=%.0f lv=%d kills=%d draws=%d luck=%d jack=%d forge=%d bets=%d/%d melt=%d souls=%d room=%d gold=%d loot=%d free=%d gained=%d curve=%s own=%s | %s" % [_env("CLASS", "knight"), Run.run_seed, Run.destiny if Run.destiny else &"-", outcome.value, stage.wave, Run.stats.time, Run.level, Run.stats.kills, tally.draws, Run.fortune.luck, tally.jackpots, tally.forges, tally.bets_won, tally.bets, tally.melts, Run.fortune.souls, Run.fortune.room, Run.gold, Run.loot.size(), tally.free, tally.gained, ",".join(_curve), ",".join(Run.boons.keys().map(func(id: StringName) -> String: return "%s%s" % [id, "" if Run.boons[id] == 1 else "x%d" % Run.boons[id]])), ", ".join(_log)])
	if Run.daily:
		var wait := Time.get_ticks_msec() + 20000
		while Daily.record(Run.daily).is_empty() and Time.get_ticks_msec() < wait:
			await get_tree().process_frame
		print("DAILY %s %s %s night=%d kept=%s | %s" % [Run.daily, Profile.class_id, Run.destiny, Run.night, not Bookmark.exists(true), Daily.share(Run.daily).replace("\n", " / ")])
	if OS.has_environment("BOOK"):
		FileAccess.open(OS.get_environment("BOOK"), FileAccess.WRITE).store_string(_book)
	get_tree().quit(0)
