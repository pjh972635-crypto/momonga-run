extends Node
## 전체 플레이 사이클 검증: 메인 메뉴 -> 직업 선택 -> 던전 -> 보스 -> 거점 귀환.
## 메뉴는 실제 버튼을 누르고, 던전은 봇이 플레이한다.
## "-- --touch"를 붙이면 봇이 화면 터치로만 조작한다.
## CAMPAIGN=1이면 매번 열려 있는 가장 깊은 지역으로 가고, 여덟 지역을 모두 돌파하면 끝난다.
## 환경변수: REGION SKILL SEED SHOTS EVERY LIMIT RUNS DIFFICULTY=0..2 GOD=1(피해 무시, 화면 점검용)
## START=저장파일: 새 게임 대신 그 저장본으로 여덟 지역을 차례로 돈다. VOWS="iron edge" 맹약을 건다. KEEP=파일: 모두 돌파한 저장본을 남긴다.

var _clock := 0.0
var _shots := OS.get_environment("SHOTS")
var _log: PackedStringArray = []
var _shot_index := 0
var _runs := 0
var _share := {}
var _entered := false


func _env(key: String, fallback: float) -> float:
	return float(OS.get_environment(key)) if OS.has_environment(key) else fallback


func _class() -> String:
	return OS.get_environment("CLASS") if OS.has_environment("CLASS") else "knight"


## 이번 탐험에서 가장 낮았던 체력 비율.
var _low := 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(int(_env("SEED", 1)))
	DungeonStage.forced_seed = int(_env("SEED", 1))
	Profile.path = "user://test_%s_%s_%s.json" % [_class(), OS.get_environment("SKILL"), OS.get_environment("SEED") + OS.get_environment("DIFFICULTY")]
	Profile.exists = false
	# 난이도는 새 게임이 처음으로 되돌린 뒤에 고른다.
	Profile.changed.connect(func() -> void: Profile.difficulty = int(_env("DIFFICULTY", 1)))
	Events.room_cleared.connect(func(room: DungeonLayout.Room) -> void:
		var player: Player = get_tree().get_first_node_in_group(&"player")
		_log.append("%s@%.0f lv%d hp%.0f/%.0f" % ["SCETRBHVX"[room.type], Run.stats.time, Run.level, player.health, player.max_health]))
	Events.boss_phase.connect(func(_b: Boss, p: int) -> void: _log.append("phase%d@%.0f" % [p, Run.stats.time]))
	Events.boss_engaged.connect(func(_b: Boss) -> void: _log.append("boss@%.0f lv%d" % [Run.stats.time, Run.level]))
	Events.hit_landed.connect(_count)
	Events.status_damage.connect(func(target: Combatant, amount: float) -> void:
		if target is Enemy:
			_share["지속"] = _share.get("지속", 0.0) + amount)
	# 씬 전환에도 남도록 루트로 옮긴다.
	_detach.call_deferred()


## 피해가 어디서 나오는지 직업별로 비교하기 위한 기록.
func _count(info: DamageInfo, target: Combatant, _result: int, dealt: float) -> void:
	if target is not Enemy or info.source is not Player:
		return
	var data: ClassData = info.source.class_data
	var kind := "부가"
	if info.attack and not info.is_proc:
		kind = "기본" if data.combo.any(func(a: AttackData) -> bool: return a.id == info.attack.id) else "우클릭" if info.attack.id == data.secondary.id else "스킬"
	elif info.attack:
		kind = "스킬"
	elif info.element == AttackData.Element.LIGHTNING and data.id == &"mage":
		kind = "스킬"
	_share[kind] = _share.get(kind, 0.0) + dealt


func _shares() -> String:
	var total := 0.0
	for kind: String in _share:
		total += _share[kind]
	var parts: PackedStringArray = []
	for kind: String in _share:
		parts.append("%s %d%%" % [kind, roundi(_share[kind] * 100.0 / total)])
	return " ".join(parts)


## 진행이 막혔을 때 원인을 볼 수 있도록 남은 적과 목표를 적는다.
func _stuck_report(stage: DungeonStage, bot: BotInput) -> String:
	var lines: PackedStringArray = ["combat=%s modal=%s goal=%s move=%s" % [stage.in_combat, stage.ui.is_open(), bot._next_goal(stage.player), bot.move]]
	lines.append("player state %s hp %.0f stamina %.0f vel %s time_scale %.2f" % [Player.State.keys()[stage.player.state], stage.player.health, stage.player.stamina, stage.player.velocity, Engine.time_scale])
	for foe: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if foe is Boss:
			lines.append("BOSS %s hp %.0f/%.0f pos %s trial %s transition %.1f exposed %.1f visible %s" % [Enemy.State.keys()[foe.state], foe.health, foe.max_health, foe.global_position, foe.trial.get_script().resource_path if foe.trial else "-", foe._transition, foe.exposed, foe.visible])
	for id: int in stage.combat_rooms:
		var room := stage.combat_rooms[id]
		if room.state == CombatRoom.State.FIGHTING:
			lines.append("ROOM %d wave %d/%d members %d spawning %s" % [id, room._wave, room._waves.size(), room._members.size(), room._spawning])
	var query := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 1.2
	query.shape = ball
	query.transform.origin = stage.player.global_position + Vector3.UP
	for hit in stage.get_world_3d().direct_space_state.intersect_shape(query):
		var body: Node3D = hit.collider
		var owner_id: int = body.shape_find_owner(hit.shape) if body is CollisionObject3D else 0
		lines.append("near %s@%s" % [body.name, (body.shape_owner_get_owner(owner_id) as Node3D).global_position if body is CollisionObject3D else body.global_position])
	var map := stage.get_world_3d().navigation_map
	lines.append("path %s" % NavigationServer3D.map_get_path(map, stage.player.global_position, bot._next_goal(stage.player), true).slice(0, 4))
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if not enemy.is_dead:
			lines.append("%s@%s %s" % [enemy.data.id, enemy.global_position, Enemy.State.keys()[enemy.state]])
	for drop in stage.get_children():
		if drop is ItemDrop:
			lines.append("drop@%s" % drop.global_position)
	return "; ".join(lines)


func _detach() -> void:
	get_tree().current_scene = null
	get_tree().change_scene_to_file(Router.MENU)
	_drive()
	if _shots:
		_capture()


func _capture() -> void:
	while true:
		await get_tree().create_timer(_env("EVERY", 2.0)).timeout
		await snap("")


func snap(tag: String) -> void:
	if not _shots:
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%03d%s.jpg" % [_shots, _shot_index, tag], 0.9)
	_shot_index += 1


func _press(text: String) -> void:
	for i in 300:
		for button: Button in get_tree().root.find_children("*", "Button", true, false):
			if button.text.begins_with(text) and button.is_visible_in_tree() and not button.is_queued_for_deletion():
				button.pressed.emit()
				return
		await get_tree().process_frame
	_fail("버튼을 찾을 수 없음: " + text)


func _wait_scene(type: Script) -> Node:
	for i in 1200:
		var scene := get_tree().current_scene
		if scene and is_instance_of(scene, type) and scene.is_node_ready() and not Router.busy:
			return scene
		await get_tree().process_frame
	_fail("씬 전환 실패")
	return null


func _drive() -> void:
	await get_tree().create_timer(1.2).timeout
	if OS.has_environment("START"):
		await _tour()
		return
	await snap("_menu")
	await _press("새 게임")
	await get_tree().create_timer(0.6).timeout
	await snap("_class")
	await _press(Database.player_class(StringName(_class())).display_name)
	if OS.has_environment("REGION"):
		var place := OS.get_environment("REGION")
		get_tree().root.child_entered_tree.connect(func(_n: Node) -> void: Run.region_id = StringName(place))
	await _press("이 직업으로 시작")
	# 직업마다의 첫 무대는 prologue_tests가 따로 본다. 봇은 곧장 던전으로 간다.
	await _wait_scene(PrologueStage)
	Run.active = false
	Profile.see("prologue")
	Profile.see("world")
	Run.region_id = StringName(OS.get_environment("REGION")) if OS.has_environment("REGION") else &"crypt"
	Router.go(Router.DUNGEON)
	await get_tree().scene_changed
	for i in int(_env("RUNS", 1)):
		await _play_run()
	get_tree().quit(0)


## 이미 다 돌파한 저장본으로 여덟 지역을 한 번씩.
func _tour() -> void:
	DirAccess.copy_absolute(OS.get_environment("START"), Profile.path)
	Profile.load_from_disk()
	Profile.difficulty = int(_env("DIFFICULTY", 1))
	if OS.has_environment("FELLOW"):
		Profile.fellows = {_class(): OS.get_environment("FELLOW")}
	Profile.vows.assign(Array(OS.get_environment("VOWS").split(" ", false)).map(func(v: String) -> StringName: return StringName(v)))
	for region in RegionData.ordered():
		if OS.has_environment("ONLY") and not OS.get_environment("ONLY").contains(String(region.id)):
			continue
		Run.region_id = region.id
		DungeonStage.forced_seed += 100
		Router.go(Router.DUNGEON)
		await get_tree().scene_changed
		await _play_run()
	get_tree().quit(0)


func _play_run() -> void:
	var stage: DungeonStage = await _wait_scene(DungeonStage)
	var bot := BotInput.new()
	bot.skill = int(_env("SKILL", 1))
	bot.stage = stage
	stage.player.add_child(bot)
	if Controls.touch:
		var driver := TouchDriver.new()
		driver.bot = bot
		driver.player = stage.player
		driver.pad = stage.ui.pad
		stage.add_child(driver)
	else:
		stage.player.input = bot
	var outcome := {"value": ""}
	Events.run_completed.connect(func() -> void: outcome.value = "WIN", CONNECT_ONE_SHOT)
	Events.player_died.connect(func() -> void: outcome.value = "DEAD", CONNECT_ONE_SHOT)
	_low = 1.0
	var limit := _clock + _env("LIMIT", 600)
	while outcome.value == "":
		_low = minf(_low, stage.player.health / stage.player.max_health)
		if _env("GOD", 0) > 0:
			stage.player.health = stage.player.max_health
		if stage.ui.is_open() and stage.ui.modal is DrawMenu:
			var board := Run.fortune.board.duplicate()
			var owned := Run.boons.duplicate()
			FateBot.step(stage.ui.modal)
			if board and Run.fortune.board.is_empty():
				await snap("_draw")
				var got := Run.boons.keys().filter(func(id: StringName) -> bool: return Run.boons[id] > owned.get(id, 0))
				_log.append("+".join(got) if got else "깨짐")
		if stage.ui.is_open() and stage.ui.modal is EventMenu:
			await snap("_event")
			var options: Array = stage.event.options().filter(func(c: Dictionary) -> bool: return EventData.affordable(c))
			var pick: Dictionary = options.pick_random()
			_log.append("event:%s/%s" % [stage.event.id, pick.label])
			stage.ui.modal._pick(pick)
		if stage.ui.is_open() and stage.ui.modal is TalkMenu:
			_converse(stage.ui.modal)
		if _clock > limit:
			outcome.value = "TIMEOUT@%s chunk %d state %d {%s}" % [stage.player.global_position, stage.chunk, stage.player.state, _stuck_report(stage, bot)]
		await get_tree().process_frame
	_runs += 1
	var stats := Run.stats
	print("RESULT %s %s %s skill=%d seed=%d run=%d time=%.0f lv=%d kills=%d dmg=%.0f low=%d%% parry=%d rooms=%d/%d gold=%d loot=%d %s [%s] | %s" % [_class(), Run.region_id, outcome.value, bot.skill, Run.run_seed, _runs, stats.time, Run.level, stats.kills, stats.damage_taken, roundi(_low * 100.0), stats.parries, stats.rooms, stats.rooms_total, Run.gold, Run.loot.size(), _fate(), _shares(), ", ".join(_log)])
	_log.clear()
	if outcome.value.begins_with("TIMEOUT"):
		get_tree().quit(1)
		return
	await _press("야영지로 귀환")
	var hub: CampStage = await _wait_scene(CampStage)
	await get_tree().create_timer(1.0).timeout
	await snap("_hub")
	print("HUB power=%d gold=%d bag=%d mastery=%d save=%s" % [Profile.equipped.values().reduce(func(sum: int, i: Dictionary) -> int: return sum + ItemFactory.power(i), 0), Profile.gold, Profile.bag.size(), Profile.mastery_level(), FileAccess.file_exists(Profile.path)])
	# 더 좋은 장비로 갈아입는다.
	for item in Profile.bag.duplicate():
		var worn: Dictionary = Profile.equipped.get(Profile.slot_for(item), {})
		if worn.is_empty() or ItemFactory.power(item) > ItemFactory.power(worn):
			Profile.equip(item)
	for item in Profile.junk(5 if Profile.bag.size() > 30 else 3):
		Profile.dismantle(item)
	# 모은 재료로 승급하고 각인한다.
	for slot: String in Profile.equipped:
		if slot != "relic":
			while Profile.promote(Profile.equipped[slot]):
				_log.append("승급 %s" % slot)
	for slot: String in ["weapon", "armor"]:
		if Profile.equipped.has(slot) and not Profile.equipped[slot].get("imprint", ""):
			for kind in MaterialData.ordered():
				if Profile.imprint(Profile.equipped[slot], kind):
					_log.append("각인 %s" % kind.id)
					break
	for i in 40:
		for slot: String in ["weapon", "armor", "helmet"]:
			if Profile.equipped.has(slot):
				Profile.upgrade(Profile.equipped[slot])
	if _shots:
		await get_tree().create_timer(0.3).timeout
		var menu := InventoryMenu.new()
		menu.player = hub.player
		hub.ui.show_modal(menu)
		await get_tree().create_timer(0.5).timeout
		if Profile.bag:
			menu.show_detail(Profile.bag[0], false)
			await get_tree().process_frame
		await snap("_inventory")
		menu.close()
	if _runs < int(_env("RUNS", 1)):
		DungeonStage.forced_seed += 100
		var place := Run.region_id
		if _env("CAMPAIGN", 0) > 0:
			for region in RegionData.ordered():
				if region.is_open():
					place = region.id
			if Profile.region_clears.has("ink"):
				if OS.has_environment("KEEP"):
					Profile.save()
					DirAccess.copy_absolute(Profile.path, OS.get_environment("KEEP"))
				get_tree().quit()
				return
		if hub.ui.is_open():
			hub.ui.modal.close()
		Run.region_id = place
		Router.go(Router.DUNGEON)
		await get_tree().scene_changed


## 흔적 앞의 대화를 넘기고 첫 대답을 고른다.
func _converse(menu: TalkMenu) -> void:
	if not menu.is_waiting():
		menu.next()
		return
	var entry: Dictionary = menu.line() if menu._index < menu.lines.size() else {}
	if entry.get("options", []):
		menu.choose(entry.options[0])
	elif menu._options.get_child_count():
		(menu._options.get_child(0) as Button).pressed.emit()


## 사람처럼 등급이 높은 것을 고른다.
func _physics_process(delta: float) -> void:
	_clock += delta


func _fail(reason: String) -> void:
	print("FAIL ", reason)
	get_tree().quit(1)


## 이 판의 운: 뽑기, 잭팟, 합성, 걸기, 운, 남은 혼, 등급별 증강 수
func _fate() -> String:
	var fate := Run.fortune
	var tiers := [0, 0, 0, 0, 0]
	for id in Run.boons:
		tiers[Database.boon(id).tier] += Run.boons[id]
	return "뽑기%d 잭팟%d 합성%d 걸기%d/%d 운%d 남은혼%d 등급%s" % [fate.tally.draws, fate.tally.jackpots, fate.tally.forges, fate.tally.bets_won, fate.tally.bets, fate.luck, fate.souls, "/".join(tiers.map(func(n: int) -> String: return str(n)))]
