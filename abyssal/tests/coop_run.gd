extends Node
## 봇 둘이 함께 던전을 돈다. 두 프로세스를 띄워 하나는 ROLE=host, 하나는 ROLE=guest로 돌린다.
## 환경변수: PORT CLASS REGION SEED SKILL DIFFICULTY LIMIT GOD LAG(초) LOSS(비율) VOWS
## CUT=초: 그때 방을 연 쪽의 연결이 끊긴다. FALL=초 FALLER=host|guest|both: 그때 그 모험가가 쓰러진다. RUNS=연달아 도는 횟수
## RUSH=1: 방을 연 쪽이 적을 바로 쓰러뜨린다. SHOTS=폴더: 문 앞에 선 모습과 동전이 도는 모습을 찍는다.
## REEL=시작,길이(초): 방을 연 쪽의 싸움을 세로 영상으로 찍는다 (--write-movie와 함께. 던전에 들어선 때부터 잰다)
## 1초마다 SNAP 줄을 남긴다. tools/coop_compare.py가 두 기록을 맞춰 본다.

var _clock := 0.0
var _host := OS.get_environment("ROLE") == "host"
var _step: Lockstep
var _outcome := ""
var _falls := 0
var _rises := 0
var _was_dead := false
var _alone := false
var _fell := false


func _env(key: String, fallback: float) -> float:
	return float(OS.get_environment(key)) if OS.has_environment(key) else fallback


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# 찍을 때는 싸움이 시작될 때까지 그리지 않는다.
	RenderingServer.render_loop_enabled = not (OS.has_environment("REEL") and _host)
	seed(int(_env("SEED", 1)) * 2 + int(_host))
	var id := StringName(OS.get_environment("CLASS"))
	Profile.path = "user://coop_%s_%s.json" % [OS.get_environment("ROLE"), OS.get_environment("PORT")]
	Profile.reset(id)
	for scene: String in ["prologue", "world"]:
		Profile.see(scene)
	Profile.difficulty = int(_env("DIFFICULTY", 1))
	for region in RegionData.ordered():
		Profile.region_clears[String(region.id)] = 1
	if OS.get_environment("REGION") == String(Run.DESCENT) and _env("NEW", 0) == 0:
		Profile.descent = {String(id): {"runs": 1, "best": 3}}
	if OS.has_environment("NIGHT"):
		# 밤은 방을 연 쪽만 열어 둔다. 손님은 따라 내려간다.
		Profile.night = int(_env("NIGHT", 0)) if _host else 0
		Profile.descent = {String(id): {"runs": 1, "best": 3, "deep2": Night.MAX if _host else 0}}
	Events.boss_rose.connect(func(boss: Boss) -> void:
		var part := boss.health / boss.max_health
		await get_tree().physics_frame
		print("TOAST 두 번째 숨 %.2f 낫지 않는다=%s" % [part, (get_tree().current_scene as Stage).player.parched]))
	DescentStage.first_step = int(_env("FROM", 1))
	Profile.vows.assign(Array(OS.get_environment("VOWS").split(" ", false)).map(func(v: String) -> StringName: return StringName(v)))
	Coop.set_meta(&"local", true)
	Coop.make_link = func() -> Link:
		var link := EnetLink.new()
		link.port = int(_env("PORT", 24117))
		link.lag = _env("LAG", 0.0)
		link.loss = _env("LOSS", 0.0)
		return link
	Coop.left.connect(func(reason: String) -> void:
		_alone = true
		print("LEFT@%.0f %s" % [_clock, reason]))
	Coop.failed.connect(func(reason: String) -> void: _fail("연결 실패 " + reason))
	Events.run_completed.connect(func() -> void: _outcome = "WIN")
	Events.player_died.connect(func() -> void: _outcome = "DEAD")
	_drive.call_deferred()


## 한 노드 아래에 자식이 끝없이 쌓이면 누가 만드는지 찍고 멈춘다.
func _watch(node: Node) -> void:
	var above := node.get_parent()
	if above and above.get_child_count() == 2500:
		print("FLOOD %s <- %s %s" % [above.get_path(), node.get_class(), node.get_script().resource_path if node.get_script() else ""])
		print_stack()
		_fail("자식이 넘친다")


func _drive() -> void:
	get_tree().node_added.connect(_watch)
	get_tree().current_scene = null
	_step = Lockstep.meet(_host, int(_env("PORT", 24117)) + 1000)
	if not _step.alive:
		_fail("두 게임이 만나지 못했다")
		return
	get_tree().root.add_child(_step)
	get_tree().change_scene_to_file(Router.HUB)
	Coop.went("hub")
	await get_tree().scene_changed
	await get_tree().create_timer(0.5).timeout
	if _host:
		Coop.host()
	else:
		await get_tree().create_timer(0.5).timeout
		Coop.join("123456")
	if not await _until(func() -> bool: return Coop.is_linked(), 10.0):
		_fail("이어지지 않았다")
		return
	print("LINKED %s + %s" % [Profile.class_id, Coop.friend])
	for i in int(_env("RUNS", 1)):
		await _play(i)
	get_tree().quit()


func _until(check: Callable, seconds: float) -> bool:
	var end := _clock + seconds
	while _clock < end:
		if check.call():
			return true
		await get_tree().process_frame
	return false


func _play(round: int) -> void:
	_outcome = ""
	if _host:
		await get_tree().create_timer(0.5).timeout
		await _until(func() -> bool: return Coop.friend_place in ["hub", "result"], 20.0)
		var why: String = Coop.depart(StringName(OS.get_environment("REGION")))
		if why:
			_fail("떠나지 못했다: " + why)
			return
	var old := get_tree().current_scene.get_instance_id()
	if not await _until(func() -> bool: return get_tree().current_scene is DungeonStage and get_tree().current_scene.get_instance_id() != old and get_tree().current_scene.is_node_ready() and not Router.busy, 60.0):
		_fail("던전에 들어서지 못했다")
		return
	var stage: DungeonStage = get_tree().current_scene
	print("START round=%d seed=%d rooms=%s together=%s gather=%.1f" % [round, Run.run_seed, stage.combat_rooms.keys(), Coop.together, _clock])
	var bot := CoopBot.new()
	bot.skill = int(_env("SKILL", 1))
	bot.stage = stage
	stage.player.add_child(bot)
	stage.player.input = bot
	if OS.has_environment("REEL") and _host:
		_film(stage)
	# OWN=증강,증강: 둘 다 처음부터 들고 시작한다.
	for id in OS.get_environment("OWN").split(",", false):
		Run.boons[StringName(id)] = Run.boons.get(StringName(id), 0) + 1
	if OS.has_environment("OWN"):
		Run.boons_changed.emit()
		Run.fortune.parted.connect(func() -> void: print("PARTED ", Run.boons.keys()))
	var limit := _clock + _env("LIMIT", 600)
	var begun := _clock
	if stage is DescentStage:
		Events.toast.connect(func(text: String, _icon: Texture2D, _color: Color) -> void:
			if text.begins_with("동전") or text.contains("힘을 맞췄다") or text.contains("의 운명:"):
				print("TOAST@%.0f %s" % [_clock, text]))
		# 싸움 속의 운: 두 화면이 같은 것을 같은 순서로 보았는지 맞춰 본다.
		var lucky: LuckyFight = (stage as DescentStage).lucky
		Events.room_cleared.connect(func(_room: DungeonLayout.Room) -> void:
			if lucky.wager:
				print("LUCK %d %s=%s" % [stage.wave, lucky.wager.id, "kept" if lucky.wager.state == Wager.State.KEPT else "lost"]))
		stage.child_entered_tree.connect(func(node: Node) -> void:
			if node is RunawayChest:
				print("LUCK %d chest" % stage.wave)
				node.opened.connect(func(face: StringName) -> void: print("LUCK %d open=%s" % [stage.wave, face]))
				node.escaped.connect(func() -> void: print("LUCK %d escaped" % stage.wave))
			elif node is FloorWheel:
				print("LUCK %d wheel" % stage.wave)
				node.landed.connect(func(slot: StringName) -> void: print("LUCK %d landed=%s" % [stage.wave, slot])))
		Events.room_locked.connect(func(_room: DungeonLayout.Room) -> void:
			await get_tree().create_timer(2.0).timeout
			for foe: Enemy in get_tree().get_nodes_in_group(&"enemies"):
				print("FOE step=%d %s hp=%.0f atk=%.1f" % [stage.wave, foe.data.id, foe.max_health, foe.attack_power]))
		Events.room_cleared.connect(func(_room: DungeonLayout.Room) -> void:
			print("CLEAR@%.0f step=%d door=%s hp=%d souls=%d luck=%d boons=%d income=%s" % [_clock, stage.wave, stage.door, roundi(stage.player.health), Run.fortune.souls, Run.fortune.luck, Run.boons.size(), Run.income]))
	var next := _step.frame - _step.frame % 60 + 60
	if is_instance_valid(stage.trace):
		stage.trace.spend()
	while _outcome == "":
		var player := stage.player
		if _env("GOD", 0) > 0 and not player.is_dead:
			player.health = player.max_health
		if player.is_dead != _was_dead:
			_was_dead = player.is_dead
			_falls += int(_was_dead)
			_rises += int(not _was_dead)
			print("%s@%.0f %s" % ["DOWN" if _was_dead else "UP", _clock, player.global_position])
		if OS.has_environment("FALL") and OS.get_environment("FALLER") in ["both", OS.get_environment("ROLE")] and not _fell and _clock - begun > _env("FALL", 0):
			_fell = true
			player._iframes = 0.0
			player.safe = false
			player.drain(99999.0)
		if OS.has_environment("CUT") and _host and Coop.link and _clock - begun > _env("CUT", 0):
			print("CUT@%.0f" % _clock)
			Coop.link.shut("시험으로 끊었다")
		if _env("RUSH", 0) > 0 and _host:
			for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
				if not enemy.is_dead and enemy.state != Enemy.State.SPAWN:
					enemy.accept_drain(99999.0, player)
		if OS.has_environment("SHOTS") and stage is DescentStage and stage.doors:
			_picture(stage)
		if stage.ui.is_open() and stage.ui.modal is DrawMenu:
			if randf() < 0.05:
				FateBot.step(stage.ui.modal)
		elif stage.ui.is_open() and stage.ui.modal is DestinyMenu:
			if randf() < 0.02:
				stage.ui.modal.pick(stage.ui.modal.offer.pick_random())
		elif stage.ui.is_open() and stage.ui.modal is EventMenu:
			stage.ui.modal._pick(stage.event.options().filter(func(c: Dictionary) -> bool: return EventData.affordable(c)).pick_random())
		if _step.frame >= next:
			next = _step.frame - _step.frame % 60 + 60
			_snap(stage)
		if _clock > limit:
			_outcome = "TIMEOUT goal=%s at=%s state=%s combat=%s modal=%s cleared=%s rooms=%s" % [bot._next_goal(player), player.global_position, player.state, stage.in_combat, stage.ui.is_open(), stage.cleared.keys(), stage.combat_rooms.values().map(func(r: CombatRoom) -> String: return "%d:%d:%d/%d:%d" % [r.room.id, r.state, r._wave, r._waves.size(), r._members.size()])]
		await get_tree().process_frame
	var stats := Run.stats
	print("RESULT %s %s %s %s night=%d deep2=%s parched=%s time=%.0f lv=%d kills=%d dmg=%.0f best=%.0f rooms=%d/%d gold=%d loot=%d trials=%d falls=%d rises=%d linked=%s draws=%d jackpots=%d gave=%d got=%d echoes=%d pair=%s did=%s" % [OS.get_environment("ROLE"), Profile.class_id, Run.region_id, _outcome, Run.night, Profile.descent_record().get("deep2", 0), stage.player.parched, stats.time, Run.level, stats.kills, stats.damage_taken, stats.best_hit, stats.rooms, stats.rooms_total, Run.gold, Run.loot.size(), stats.trials, _falls, _rises, Coop.is_linked(), Run.fortune.tally.draws, Run.fortune.tally.jackpots, Run.fortune.tally.gave, Run.fortune.tally.got, Run.fortune.tally.echoes, Run.boons.keys().filter(func(id: StringName) -> bool: return Database.boon(id).asks == &"pair"), stage.player.pair.tally])
	if not await _until(func() -> bool: return stage.ui.is_open() and stage.ui.modal is ResultMenu, 10.0):
		_fail("정산 화면이 뜨지 않았다")
		return
	await get_tree().create_timer(1.0).timeout
	Router.go(Router.HUB)
	await get_tree().scene_changed
	await _until(func() -> bool: return not Router.busy, 10.0)


func _film(stage: DungeonStage) -> void:
	get_window().content_scale_size = Vector2i(1080, 1920)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Music"), true)
	var hud := stage.ui.hud
	hud.self_modulate.a = 0.0
	for child in hud.get_children():
		if child is CanvasItem:
			child.modulate.a = 0.0
	var overlay: Control = preload("res://tests/reel_overlay.gd").new()
	overlay.hud = hud
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.get_parent().add_child(overlay)
	var rig: CameraRig = stage.find_children("*", "CameraRig", true, false)[0]
	rig.zoom = _env("ZOOM", 1.15)
	var plan := OS.get_environment("REEL").split(",")
	var begun := _clock
	await _until(func() -> bool: return _clock - begun >= float(plan[0]), 600.0)
	print("TAKE duo %d %d" % [Engine.get_process_frames(), int(float(plan[1]) * 30.0)])
	RenderingServer.render_loop_enabled = true
	for i in int(float(plan[1]) * 30.0):
		if is_instance_valid(Coop.mate):
			rig.look_at_event(Coop.mate, 0.3)
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = false
	get_tree().quit()


var _taken := {}

func _picture(stage: DescentStage) -> void:
	var tag := "flip" if stage._flipping else "will" if stage._will and stage._willed > 1.0 and mini(stage._will[0], stage._will[1]) >= 0 else "lone" if stage._willed > 2.0 else ""
	if tag == "" or _taken.has(tag) or DisplayServer.get_name() == "headless":
		return
	_taken[tag] = true
	get_viewport().get_texture().get_image().save_jpg("%s/duo_%s.jpg" % [OS.get_environment("SHOTS"), tag], 0.92)
	print("SHOT ", tag)


func _snap(stage: DungeonStage) -> void:
	var foes: PackedStringArray = []
	for id: int in Coop.foes:
		var enemy := Coop.foe(id)
		if enemy and not enemy.is_dead:
			foes.append("%d:%s:%d:%.1f:%.1f:%d" % [id, enemy.data.id, roundi(enemy.health), enemy.global_position.x, enemy.global_position.z, enemy.state])
	var mate := ""
	if is_instance_valid(Coop.mate):
		mate = "%.1f:%.1f:%d:%d" % [Coop.mate.global_position.x, Coop.mate.global_position.z, roundi(Coop.mate.health), Coop.mate.state]
	print("SNAP %d me=%.1f:%.1f:%d:%d mate=%s cleared=%s foes=%s" % [_step.frame, stage.player.global_position.x, stage.player.global_position.z, roundi(stage.player.health), stage.player.state, mate, ",".join(stage.cleared.keys().filter(func(i: int) -> bool: return stage.combat_rooms.has(i)).map(func(i: int) -> String: return str(i))), "|".join(foes)])


func _physics_process(delta: float) -> void:
	_clock += delta


func _fail(reason: String) -> void:
	print("FAIL ", reason)
	get_tree().quit(1)
