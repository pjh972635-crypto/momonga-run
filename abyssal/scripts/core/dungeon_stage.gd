class_name DungeonStage
extends Stage
## 한 지역의 탐험 진행. 어느 지역인지는 Run.region_id가 정한다.

## 테스트용 고정 시드. 0이면 무작위.
static var forced_seed := 0

## 함께 내려온 다른 주인공
var fellow: Fellow

const TRACE_HEAL := 0.35
const TRACE_TIME := 240.0
const TRACE_POWER := 0.12
const SOUL_COLOR := Color(0.55, 0.8, 1.0)
const MATERIAL_CHANCE := 0.14
## 지역 이름이 떴다 사라진 뒤에 첫마디를 뗀다.
const ARRIVE_DELAY := 3.2
const RoomType := DungeonLayout.RoomType

var combat_rooms: Dictionary[int, CombatRoom] = {}
var discovered: Dictionary[int, bool] = {}
var cleared: Dictionary[int, bool] = {}
var chunk := -1
var in_combat := false
## 지금까지 들어선 가장 깊은 막.
var act := 0
var region: RegionData
var seal: SecretSeal
var valve: SluiceValve
## 방 id -> 그 방의 환경 장치
var gimmicks: Dictionary[int, Array] = {}
var event: EventData
var altar: EventAltar
var trace: TraceMark
## 보스를 쓰러뜨린 뒤 열리는 귀환의 문.
var _pit_told := false
var way_out: ExitPortal

var _hurt_before_boss := 0.0
var _told: Dictionary[String, bool] = {}
## 쓰러진 적이 장비를 떨어뜨릴 확률에 곱한다.
var _spoils := 1.0

var _loot_rng := RandomNumberGenerator.new()


func _build() -> void:
	if Coop.wants_run():
		Run.begin(Coop.plan.seed, Coop.plan)
		if not Coop.hosting:
			# 같은 던전이라도 능력과 전리품은 저마다 다르게 나온다.
			Run.rng.seed ^= 0x3a7e
	else:
		Run.begin(forced_seed)
	Angling.unpack()
	region = Run.region()
	layout = DungeonLayout.generate(Run.run_seed, region)
	dungeon.build(layout, Run.run_seed, region)
	dungeon.hide_all()
	_loot_rng.seed = Run.run_seed ^ (0x6b0f1 if Coop.wants_run() and not Coop.hosting else 0x10075)


func _start_position() -> Vector3:
	return layout.room_of_type(RoomType.START).center()


func _populate() -> void:
	if Coop.wants_run():
		Coop.enter(self)
	var rng := RandomNumberGenerator.new()
	rng.seed = Run.run_seed ^ 0xe4c0
	var used: Array[StringName] = []
	for room in layout.rooms:
		var holder := dungeon.chunks[room.id]
		if room.locks():
			var kind := "boss" if room.type == RoomType.BOSS else "elite" if room.type == RoomType.ELITE else "combat"
			if kind == "boss" and Vow.on(&"draft"):
				kind = "draft"
			var encounter := EncounterData.pick(kind, room.depth, rng, used, region.id)
			used.append(encounter.id)
			var combat := CombatRoom.new()
			add_child(combat)
			combat.setup(layout, room, dungeon.gates[room.id], encounter, player)
			combat_rooms[room.id] = combat
			if room.type != RoomType.BOSS:
				gimmicks[room.id] = RoomGimmick.place(holder, region, combat, layout, player, rng)
		elif room.type in [RoomType.TREASURE, RoomType.SECRET]:
			var chest := TreasureChest.new()
			chest.position = room.center()
			chest.rotation.y = PI * 0.25
			chest.opened.connect(_on_chest_opened.bind(room))
			holder.add_child(chest)
		elif room.type == RoomType.REST:
			var shrine := RestShrine.new()
			shrine.position = room.center()
			holder.add_child(shrine)
		elif room.type == RoomType.EVENT:
			event = EventData.pick(region.id, rng)
			altar = EventAltar.create(region, event)
			altar.position = room.center()
			altar.touched.connect(_open_event)
			holder.add_child(altar)
		if room.type == RoomType.SECRET:
			_drop_page(room.center() + Vector3(2.2, 0, 1.2), holder)
	_place_seal(rng)
	_place_trace()
	Run.stats.rooms_total = combat_rooms.size()
	ui.hud.minimap.setup(self)
	_listen()
	Sfx.music(region.music_ambient)
	ui.hud.show_banner(region.display_name, region.subtitle)
	_enter_chunk(layout.chunk_at(player.global_position))
	if Coop.is_on():
		Coop.settle()
	if not Profile.coached and not Coop.is_on():
		ui.hud.coach = Coach.start(self)
	_swear()
	if Run.fellow:
		fellow = Fellow.join(player, Run.fellow, ui.hud.subtitles)
	_narrate()


## 걸어 둔 맹약이 이 탐험에 내려앉는다.
func _swear() -> void:
	if Vow.on(&"drought"):
		player.mending = 0.5
	if Vow.on(&"cracked"):
		Run.add_pact(Vow.TABLE[&"cracked"].name, {&"max_health": -roundf(player.max_health * 0.3)})
		player.health = player.max_health
		player.health_changed.emit(player.health, player.max_health)


## 직업마다의 이야기. 이곳을 이야기로 돌파하기 전까지, 싸움을 멈추지 않고 자막으로 흐른다.
func _narrate() -> void:
	Events.boss_engaged.connect(func(boss: Boss) -> void:
		if boss.data.sketch:
			_meet_draft()
		else:
			tell("boss"))
	Events.boss_phase.connect(func(_boss: Boss, _phase: int) -> void: tell("half"))
	Events.room_entered.connect(func(room: DungeonLayout.Room) -> void:
		if room.type == RoomType.REST:
			tell("rest")
		_warn_pit(room))
	Events.pit_fell.connect(func(who: Combatant, _at: Vector3) -> void:
		if who is Enemy:
			Profile.tally("pits")
			_once("pit." + region.id))
	Events.run_completed.connect(func() -> void: Profile.see("%s.won" % region.id))
	get_tree().create_timer(ARRIVE_DELAY, false).timeout.connect(_greet)


## 구덩이가 있는 방에 들면 한 판에 한 번 알려 준다. 열 번 떨어뜨려 본 이에게는 말하지 않는다.
func _warn_pit(room: DungeonLayout.Room) -> void:
	if _pit_told or Profile.totals.get("pits", 0) >= 10 or not layout.pits.values().has(room.id):
		return
	_pit_told = true
	Events.toast.emit("%s. 세게 밀린 적은 떨어진다" % Pit.style(region.id).name, null, Color(0.8, 0.9, 1.0))


## 처음 온 곳이면 첫마디를, 다시 온 곳이면 다시 온 이의 말을 한다. 맹약을 처음 건 날은 그 이야기부터.
func _greet() -> void:
	_first_words()
	if fellow:
		# 하던 말이 끝나면 동행이 한마디 보탠다.
		while is_instance_valid(ui.hud.subtitles) and ui.hud.subtitles.is_talking():
			await get_tree().create_timer(0.6, false).timeout
			if not is_inside_tree():
				return
		fellow.say(String(region.id))


func _first_words() -> void:
	if Run.vows and _once("vow.take"):
		return
	if not Profile.has_walked(region.id):
		tell("arrive")
	else:
		_once("%s.again" % region.id)


## 초고를 처음 만난 놀라움과, 이 초고에게 건네는 말.
func _meet_draft() -> void:
	var story := StoryData.of(Profile.class_id)
	var lines: Array[Dictionary] = []
	for scene: String in ["draft.first", "draft.%s" % region.id]:
		if not Profile.has_seen(scene) and story.has_scene(scene):
			Profile.see(scene)
			lines.append_array(story.lines(scene))
	if lines:
		ui.hud.subtitles.say(lines)


## 마지막 초고까지 쓰러뜨렸다면. 방이 비는 것이 도감에 적히는 것보다 먼저라 한 박자 늦게 센다.
func _close_book() -> void:
	if Goals.progress(&"drafts") >= RegionData.ordered().size():
		_once("draft.full")


## 평생 한 번뿐인 장면. 흘렸으면 참.
func _once(scene: String) -> bool:
	var story := StoryData.of(Profile.class_id)
	if story == null or Profile.has_seen(scene) or not story.has_scene(scene):
		return false
	Profile.see(scene)
	ui.hud.subtitles.say(story.lines(scene))
	return true


## 이곳의 장면 하나를 흘린다. 한 탐험에 한 번뿐이다.
## 들려줄 말이 있었으면 참.
func tell(moment: String) -> bool:
	var story := StoryData.of(Profile.class_id)
	var scene := "%s.%s" % [region.id, moment]
	if story == null or _told.has(moment) or Profile.has_walked(region.id) or not story.has_scene(scene):
		return false
	_told[moment] = true
	Profile.see(scene)
	ui.hud.subtitles.say(story.lines(scene))
	return true


func _listen() -> void:
	Events.room_locked.connect(func(_room: DungeonLayout.Room) -> void: in_combat = true)
	Events.room_cleared.connect(_on_room_cleared)
	Events.combatant_died.connect(_on_combatant_died)
	Events.player_died.connect(_on_player_died)
	Events.boss_engaged.connect(func(boss: Boss) -> void:
		_hurt_before_boss = Run.stats.damage_taken
		camera_rig.look_at_event(boss, Boss.INTRO_TIME - 0.5))
	Run.fortune.ready_to_draw.connect(_on_ready_to_draw)
	Run.loot_gained.connect(_on_loot)


func _physics_process(_delta: float) -> void:
	var current := layout.chunk_at(player.global_position)
	if current >= 0 and current != chunk:
		_enter_chunk(current)
	if wants_draw() and not in_combat and not player.is_dead and not player.is_busy() and not ui.is_open() and not Router.busy:
		ui.open_draw()


## 뽑을 것이 있고, 나중에 하겠다고 미루지 않았다.
func wants_draw() -> bool:
	return Run.active and not Run.fortune.waiting and Run.fortune.calls()


func _process(_delta: float) -> void:
	dungeon.reveal_enemies(player.global_position)


func _enter_chunk(id: int) -> void:
	chunk = id
	for shown in layout.revealed_by(id):
		if dungeon.reveal(shown):
			if not discovered.has(shown):
				_announce_room(shown)
			discovered[shown] = true
			if combat_rooms.has(shown):
				combat_rooms[shown].awaken()
	if id < DungeonLayout.CORRIDOR:
		Events.room_entered.emit(layout.rooms[id])
		_enter_act(layout.rooms[id].stage)


## 여러 막으로 된 던전에서 새 막에 들어섰을 때 알린다.
func _enter_act(next: int) -> void:
	if next <= act or next >= region.stage_names.size():
		return
	act = next
	Run.fortune.widen(2)
	ui.hud.show_banner(region.stage_names[act], "%d막  /  %d막" % [act + 1, region.stages])
	Sfx.play(&"secret", -4.0)


const DISCOVERY := {RoomType.TREASURE: "보물방을 찾았다", RoomType.REST: "쉬어 갈 곳을 찾았다", RoomType.EVENT: "수상한 기척이 느껴진다", RoomType.ELITE: "강한 적의 기척이 느껴진다", RoomType.BOSS: "이곳의 주인이 가까이 있다"}

func _announce_room(id: int) -> void:
	if id < DungeonLayout.CORRIDOR and DISCOVERY.has(layout.rooms[id].type):
		var type := layout.rooms[id].type
		Events.toast.emit(DISCOVERY[type], Minimap.ICONS[type], region.accent.lightened(0.35))


## 지금 해야 할 일 한 줄.
func objective() -> String:
	var boss := layout.room_of_type(RoomType.BOSS)
	if in_combat:
		return "%s 쓰러뜨리기" % region.boss_title if chunk == boss.id else "적을 모두 처치하기"
	if cleared.has(boss.id):
		return "귀환의 문으로 들어가기"
	var left := 0
	for id in combat_rooms:
		if id != boss.id and not cleared.has(id):
			left += 1
	if left == 0:
		return "이곳의 주인에게 가기"
	return "적이 남은 방 %d곳 정리하기" % left


## 다음에 갈 곳. 싸우는 중이거나 갈 곳이 없으면 Vector3.INF.
func destination() -> Vector3:
	if in_combat:
		return Vector3.INF
	if way_out:
		return way_out.global_position
	var boss := layout.room_of_type(RoomType.BOSS)
	var best := Vector3.INF
	var nearest := INF
	for id in combat_rooms:
		if id == boss.id or cleared.has(id):
			continue
		# 이미 찾은 방을 먼저 가리킨다.
		var away := layout.rooms[id].center().distance_to(player.global_position) + (0.0 if discovered.has(id) else 1000.0)
		if away < nearest:
			nearest = away
			best = layout.rooms[id].center()
	return best if nearest < INF else boss.center()


## 지도에 찍을 상호작용 대상: [위치, 색]
func landmarks() -> Array:
	var list := []
	if way_out:
		list.append([way_out.global_position, Color(0.55, 0.8, 1.0)])
	if valve and discovered.has(valve.room.id):
		list.append([valve.global_position, Color(0.4, 1.0, 0.85)])
	for drop: Node3D in get_tree().get_nodes_in_group(&"drops"):
		list.append([drop.global_position, drop.get_meta(&"map_color", Color.WHITE)])
	return list


# --- 숨겨진 방과 사건 ---

## 이곳을 이야기로 돌파하기 전까지, 전투방 하나에 흔적이 남아 있다.
func _place_trace() -> void:
	var story := StoryData.of(Profile.class_id)
	if story == null or not story.has_scene("%s.trace" % region.id) or Profile.has_walked(region.id):
		return
	var pick := RandomNumberGenerator.new()
	pick.seed = layout.rooms.size() * 131 + Profile.runs
	var hosts := layout.rooms.filter(func(r: DungeonLayout.Room) -> bool: return r.type == RoomType.COMBAT and (valve == null or valve.room != r))
	while hosts:
		var host: DungeonLayout.Room = hosts.pop_at(pick.randi() % hosts.size())
		var middle := host.macro * DungeonLayout.PITCH
		var spots := layout.cells_of(host).filter(func(c: Vector2i) -> bool: return c.x != middle.x and c.y != middle.y and not layout.is_corner(c) and not layout.near_ledge(c) and not layout.raised.has(c) and not layout.ramps.has(c))
		if spots.is_empty():
			continue
		trace = TraceMark.create(region, host)
		trace.ready_check = func() -> bool: return cleared.has(host.id) and not in_combat
		trace.position = DungeonLayout.to_world(spots[pick.randi() % spots.size()])
		trace.touched.connect(_read_trace)
		dungeon.chunks[host.id].add_child(trace)
		return


## 흔적 앞의 선택: 빛은 상처를 덜고, 어둠은 한동안 힘을 준다.
func _read_trace() -> void:
	if ui.is_open() or in_combat:
		return
	var scene := "%s.trace" % region.id
	var menu := TalkMenu.new()
	menu.lines = StoryData.of(Profile.class_id).lines(scene)
	menu.shelters = true
	menu.replay = Profile.has_seen(scene)
	var leaning := [0]
	menu.chose.connect(func(mind: int) -> void: leaning[0] = mind)
	menu.finished.connect(func() -> void:
		Profile.see(scene)
		Profile.save()
		trace.spend()
		if leaning[0] >= 0:
			player.heal(player.max_health * TRACE_HEAL)
			Events.toast.emit("마음이 가벼워졌다   체력 회복", preload("res://assets/icons/aura.svg"), UiStyle.GOOD)
		else:
			player.add_buff(&"trace", "흔적", TRACE_TIME, {&"attack_pct": TRACE_POWER})
			Events.toast.emit("마음이 단단해졌다   %d분 동안 공격 +%d%%" % [roundi(TRACE_TIME / 60.0), roundi(TRACE_POWER * 100.0)], preload("res://assets/icons/aura.svg"), Color(0.85, 0.65, 1.0)))
	ui.show_modal(menu)


func _place_seal(rng: RandomNumberGenerator) -> void:
	var edge := layout.seal_edge()
	if edge == null:
		return
	seal = SecretSeal.create(edge, dungeon, region.secret_seal)
	seal.opened.connect(_on_seal_opened)
	dungeon.chunks[edge.chunk].add_child(seal)
	if region.secret_seal != RegionData.Seal.FLOODGATE:
		return
	# 밸브는 봉인과 다른 방에 둔다.
	var hosts := layout.rooms.filter(func(r: DungeonLayout.Room) -> bool: return r.type == RoomType.COMBAT and r.id != edge.chunk)
	var host: DungeonLayout.Room = hosts[rng.randi() % hosts.size()]
	valve = SluiceValve.new()
	valve.room = host
	valve.ready_check = func() -> bool: return cleared.has(host.id)
	var middle := host.macro * DungeonLayout.PITCH
	var spots := layout.cells_of(host).filter(func(c: Vector2i) -> bool: return c.x != middle.x and c.y != middle.y and not layout.is_corner(c) and not layout.near_ledge(c) and not layout.raised.has(c))
	valve.position = DungeonLayout.to_world(spots[0] if spots else middle + Vector2i(-1, -1))
	valve.turned.connect(seal.open)
	dungeon.chunks[host.id].add_child(valve)


func _on_seal_opened() -> void:
	Coop.relay("secret", [])
	layout.secret_open = true
	Run.stats.secrets += 1
	Events.secret_found.emit()
	Events.toast.emit("숨겨진 길이 열렸다", null, region.accent.lightened(0.3))
	_enter_chunk(chunk)


func _drop_page(pos: Vector3, holder: Node3D) -> void:
	var page := PageData.next_missing(region.id)
	if page == null:
		return
	var node := LorePage.new()
	node.data = page
	node.position = pos
	holder.add_child(node)


func _open_event() -> void:
	if ui.is_open() or in_combat:
		return
	var menu := EventMenu.new()
	menu.event = event
	menu.chosen.connect(func(choice: Dictionary) -> void:
		altar.spend()
		cleared[layout.room_of_type(RoomType.EVENT).id] = true
		Run.stats.events += 1
		apply_event(choice))
	ui.show_modal(menu)


## 선택의 결과. 확률이 있으면 실패했을 때 fail을 대신 적용한다.
func apply_event(choice: Dictionary) -> void:
	if choice.has("gold") and choice.gold < 0:
		Run.add_gold(choice.gold)
	var outcome := choice
	if choice.has("odds") and _loot_rng.randf() > choice.odds:
		outcome = choice.fail
	var here := altar.global_position + Vector3(0, 0, 1.5)
	if outcome.get("gold", 0) > 0:
		Run.add_gold(outcome.gold)
	if outcome.has("hp"):
		player.pay_health(player.max_health * outcome.hp)
	if outcome.has("heal"):
		player.heal(player.max_health * outcome.heal)
	if outcome.has("item"):
		_scatter(outcome.get("items", 1), here, _luck() + 0.3, outcome.item)
	if outcome.has("boon"):
		Run.fortune.gift(int(outcome.boon))
	if outcome.has("xp"):
		Run.add_souls(outcome.xp)
	if outcome.has("mods"):
		Run.add_pact(outcome.pact, outcome.mods)
	if outcome.get("page", false):
		_drop_page(here, dungeon.chunks[layout.room_of_type(RoomType.EVENT).id])
	if outcome.get("ambush", false):
		_ambush()
	if outcome.has("say"):
		ui.hud.show_banner(event.title, outcome.say)
	if choice.has("own"):
		ui.hud.subtitles.say(StoryData.of(Profile.class_id).lines(choice.own))
		AnswerData.remember(choice)


## 사건방에서 벌어지는 특수 정예와의 싸움.
func _ambush() -> void:
	if Coop.follows():
		Coop.tell("ambush", [])
	else:
		open_ambush()


func open_ambush() -> void:
	var room := layout.room_of_type(RoomType.EVENT)
	# 둘이 거의 함께 고르면 싸움은 하나만 벌인다.
	if Coop.is_on() and combat_rooms.has(room.id) and combat_rooms[room.id].state == CombatRoom.State.FIGHTING:
		return
	if Coop.leads():
		Coop.tell("ambush", [])
	var combat := CombatRoom.new()
	add_child(combat)
	combat.setup(layout, room, [], EncounterData.pick("rare", room.depth, _loot_rng, [], region.id), player)
	combat_rooms[room.id] = combat
	cleared.erase(room.id)
	Run.stats.rooms_total += 1
	if not combat.echo:
		combat.ambush()


# --- 보상 ---

## 적이 떨구는 혼에 곱하는 배율.
func _bounty() -> float:
	return 1.0


func _on_combatant_died(who: Combatant, _info: DamageInfo) -> void:
	var enemy := who as Enemy
	if enemy == null:
		return
	Profile.record_kill(enemy.data.id)
	Run.add_souls(roundi(enemy.data.xp * _bounty() * (Vow.MORE_SOULS if Vow.on(&"more") else 1.0)))
	Run.add_gold(roundi(enemy.data.gold * _loot_rng.randf_range(0.8, 1.25)), "처치")
	if enemy.affix:
		Run.stats.specials += 1
		Run.add_souls(roundi(enemy.data.xp * (EliteAffix.XP_MULT - 1.0)))
		Run.add_gold(roundi(enemy.data.gold * (EliteAffix.GOLD_MULT - 1.0)), "정예")
		if _loot_rng.randf() < _spoils:
			_scatter(1, enemy.global_position, 0.6 + _luck(), 1)
	elif enemy.data.rank < EnemyData.Rank.ELITE and _loot_rng.randf() < MATERIAL_CHANCE:
		_drop_material(1, enemy.global_position)
	if enemy.data.rank in [EnemyData.Rank.ELITE, EnemyData.Rank.MINIBOSS] or enemy.affix:
		_drop_material(2, enemy.global_position)
	if not enemy.affix and _loot_rng.randf() < enemy.data.item_chance * (_spoils if enemy.data.rank < EnemyData.Rank.BOSS else 1.0):
		_scatter(enemy.data.item_count, enemy.global_position, 0.8 + _luck(), enemy.data.min_item_rarity)
	if enemy.data.rank >= EnemyData.Rank.BOSS:
		if is_equal_approx(Run.stats.damage_taken, _hurt_before_boss):
			Run.stats.flawless += 1
		_drop_relic(enemy.global_position)
		_drop_material(_loot_rng.randi_range(4, 6), enemy.global_position)
	elif enemy.data.rank == EnemyData.Rank.ELITE and _loot_rng.randf() < 0.5:
		_drop_page(enemy.global_position * Vector3(1, 0, 1), self)


func _on_chest_opened(pos: Vector3, room: DungeonLayout.Room) -> void:
	Run.add_gold(_loot_rng.randi_range(25, 45) + room.depth * 5, "상자")
	cleared[room.id] = true
	_drop_material(2 if room.type == RoomType.TREASURE else 4, pos)
	var hidden := room.type == RoomType.SECRET
	_scatter(3 if hidden else 2, pos, 0.25 + room.depth * 0.08 + _luck(), 2 if hidden else 1)
	if hidden and _loot_rng.randf() < 0.45:
		_drop_relic(pos)


## 이 지역의 재료. 땅에서 빛이 솟아 몸으로 들어온다.
func _drop_material(amount: int, pos: Vector3) -> void:
	var kind := MaterialData.of_region(_home())
	if kind == null:
		return
	Run.add_material(kind.id, amount)
	Events.toast.emit("%s  +%d" % [kind.display_name, amount], kind.icon, kind.color)
	Vfx.hit(pos + Vector3.UP * 0.6, Vector3.UP, false, kind.color)


## 장비 운의 바탕.
func _luck() -> float:
	return Vow.reward_region().luck


## 전리품을 고를 지역.
func _loot_region() -> StringName:
	return region.id


## 재료와 유물의 고향.
func _home() -> StringName:
	return _loot_region()


## 지역 유물. 아직 없는 것을 먼저 준다.
func _drop_relic(pos: Vector3) -> void:
	var relic := ItemFactory.roll_relic(_loot_rng, _home())
	if relic:
		ItemDrop.drop(self, relic, pos * Vector3(1, 0, 1), _open_floor(pos, _loot_rng.randf() * TAU, 1.4))


## 소품이나 벽 속에 떨어지면 주울 수 없으므로 걸을 수 있는 바닥으로 옮긴다.
func _open_floor(pos: Vector3, angle: float, distance: float) -> Vector3:
	var to := pos + Vector3.FORWARD.rotated(Vector3.UP, angle) * distance
	if not MeleeQuery.has_line_of_sight(get_world_3d(), pos, to) or layout.chunk_at(to) != layout.chunk_at(pos):
		to = pos
	return NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, to) * Vector3(1, 0, 1)


func _scatter(count: int, pos: Vector3, luck: float, minimum: int) -> void:
	var start := _loot_rng.randf() * TAU
	for i in count:
		var item := ItemFactory.roll(_loot_rng, luck + Run.rules().luck + Vow.LUCK * Vow.weight(), minimum, _loot_region())
		ItemDrop.drop(self, item, pos * Vector3(1, 0, 1), _open_floor(pos, start + TAU * i / count, 2.0))


## 등급, 주요 옵션, 지금 장비와의 차이를 줍는 순간 보여준다.
func _on_loot(item: Dictionary) -> void:
	var worn: Dictionary = Profile.equipped.get(Profile.slot_for(item), {})
	var change := ItemFactory.power(item) - (ItemFactory.power(worn) if worn else 0)
	var better := Profile.can_equip(item) and change > 0 and worn != item
	Events.toast.emit("%s  %s   %s%s" % [ItemFactory.RARITY_NAMES[item.rarity], ItemFactory.title(item), ItemFactory.summary(item), "   ▲%d" % change if better else ""], ItemFactory.data(item).icon, ItemFactory.color(item))


func _on_ready_to_draw() -> void:
	Sfx.play(&"level_up", -5.0)
	Vfx.explosion(player.global_position, 1.3, SOUL_COLOR)
	if in_combat:
		Events.toast.emit("혼이 모였다. 싸움이 끝나면 뽑을 수 있다", DrawMenu.CLOVER, SOUL_COLOR)


# --- 협동: 방을 연 쪽이 시키는 대로 ---

## 동료가 이 방을 보았다.
func wake_room(id: int) -> void:
	if combat_rooms.has(id):
		combat_rooms[id].awaken()


func mirror_enemy(id: int, room: int, kind: StringName, affix: StringName, at: Vector3, patrolling: bool, facing: float) -> Enemy:
	var data: EnemyData = Database.table("enemies").get(kind)
	return combat_rooms[room].mirror_enemy(id, data, at, affix, patrolling, facing) if data and combat_rooms.has(room) else null


func mirror_wave(room: int, wave: int) -> void:
	if combat_rooms.has(room):
		combat_rooms[room].mirror_wave(wave)


func mirror_seal(room: int, ambushed: bool) -> void:
	if combat_rooms.has(room):
		combat_rooms[room].mirror_seal(ambushed)


func mirror_open(room: int) -> void:
	if combat_rooms.has(room):
		combat_rooms[room].mirror_open()


func mirror_secret() -> void:
	if seal:
		seal.open()


## 혼자 남았다. 모든 방을 넘겨받는다.
func adopt_all() -> void:
	for room: CombatRoom in combat_rooms.values():
		room.come_alive()


func _exit_tree() -> void:
	Coop.exit(self)


# --- 진행 ---

## 싸움이 끝나면 바닥의 독도, 몸에 남은 독과 불도 함께 끝난다. 이기고 나서 독에 쓰러지면 안 된다.
func _quiet() -> void:
	LingerZone.clear_all(get_tree())
	player.statuses.cleanse()
	_shelter()


## 늦게 피어오르는 구름과 날아오던 것이 지나갈 동안.
func _shelter() -> void:
	player.brace(1.5)


func _on_room_cleared(room: DungeonLayout.Room) -> void:
	in_combat = false
	_quiet()
	cleared[room.id] = true
	Run.stats.rooms += 1
	# 지역의 주인을 이기면 판이 끝난다. 쓸 데 없는 뽑기를 권하지 않는다. 직접 열 수는 있다.
	Run.fortune.waiting = room.type == RoomType.BOSS
	Profile.save()
	if room.type != RoomType.BOSS:
		ui.hud.show_banner("정적이 돌아왔다", "막혔던 길이 열렸다")
		return
	ui.hud.show_banner(region.clear_title, "귀환의 문이 열렸다")
	if Run.vows and not _once("vow.kept"):
		_close_book.call_deferred()
	if fellow and not fellow.is_dead:
		fellow.say("win")
	var portal := ExitPortal.new()
	portal.position = room.center()
	portal.on_enter = func() -> void:
		if Coop.is_on():
			Coop.step_out()
		else:
			_complete()
	add_child(portal)
	portal.activate()
	way_out = portal


func _complete() -> void:
	if player.is_dead or not Run.active:
		return
	player.play_victory()
	Events.run_completed.emit()
	var result := Run.finish(true)
	await get_tree().create_timer(1.6).timeout
	ui.open_result(result)


func _on_player_died() -> void:
	if not Run.active:
		return
	Sfx.music(&"", 1.0)
	var result := Run.finish(false)
	Engine.time_scale = 0.35
	await get_tree().create_timer(0.9, true, false, true).timeout
	Engine.time_scale = 1.0
	await get_tree().create_timer(0.8).timeout
	ui.open_result(result)
