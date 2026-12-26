extends "res://tests/run_tests.gd"
## 세로 소개 영상의 컷을 찍는다. 싸움은 실제 규칙 그대로이고, 화면에 숫자와 체력만 크게 얹는다.
## MODE=cast  : CLASSES="mage rogue"를 차례로 다른 지역에 세우고 기술 하나를 쓴다 (SKILL=0~3, LEN=초)
## MODE=boss  : LORDS="frost:mage sunken:ranger" 지역의 주인과 싸운다 (START, LEN)
## MODE=draw  : 신화가 실제로 나오는 난수를 찾아 뽑기판에서 뽑는다 (LUCK, WANT=증강)
## MODE=chest : 도망치는 상자를 쫓는다
## MODE=swarm : CLASS가 REGION의 트인 방에서 몰려오는 무리와 싸운다 (COUNT, START, LEN)
## OWN=증강,증강  ZOOM=1.0  GEAR=0(기본 차림). 찍힌 구간은 "TAKE 이름 시작프레임 길이"로 남는다.

const PLACES: Array[StringName] = [&"crypt", &"frost", &"grove", &"sunken", &"ash", &"void", &"origin"]

var _overlay: Control
var _rig: CameraRig


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.has_environment(key) else fallback


func _ready() -> void:
	seed(int(_env("SEED", "7")))
	Profile.path = "user://reel_cuts_%s_%s.json" % [_env("MODE", "cast"), _env("TAG", "0")]
	Profile.reset(&"knight")
	Profile.coached = true
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Music"), true)
	RenderingServer.render_loop_enabled = false
	_detach.call_deferred()


func _detach() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	get_window().content_scale_size = Vector2i(1080, 1920)
	match _env("MODE", "cast"):
		"cast":
			var cast := _env("CLASSES", "knight").split(" ")
			for i in cast.size():
				var parts := cast[i].split(":")
				await _cast(StringName(parts[0]), StringName(parts[1]) if parts.size() > 1 else PLACES[i % PLACES.size()], int(parts[2]) if parts.size() > 2 else 3)
		"boss":
			for one in _env("LORDS", "frost:mage").split(" "):
				await _lord(StringName(one.get_slice(":", 1)), StringName(one.get_slice(":", 0)))
		"draw":
			await _draw_luck()
		"chest":
			await _chest()
		"swarm":
			await _swarm(StringName(_env("CLASS", "knight")), StringName(_env("REGION", "crypt")))
	get_tree().quit()


func _enter(who: StringName, where: StringName) -> void:
	Router.busy = false
	get_tree().paused = false
	Profile.reset(who)
	Profile.coached = true
	Run.region_id = where
	var luck := RandomNumberGenerator.new()
	luck.seed = 9
	for i in 60 if _env("GEAR", "1") == "1" else 0:
		Profile.add_item(ItemFactory.roll(luck, 1.5, 0))
	for item in Profile.bag.duplicate():
		var worn: Dictionary = Profile.equipped.get(Profile.slot_for(item), {})
		if Profile.can_equip(item) and (worn.is_empty() or ItemFactory.power(item) > ItemFactory.power(worn)):
			Profile.equip(item)
	await _open_stage()
	Run.level = 10
	_dress_screen()


func _dress_screen() -> void:
	for id in _env("OWN", "").split(",", false):
		Run.add_boon(StringName(id))
	_player.refresh_stats()
	_player.health = _player.max_health
	var hud := _stage.ui.hud
	hud.self_modulate.a = 0.0
	for child in hud.get_children():
		if child is CanvasItem:
			child.modulate.a = 0.0
	_overlay = preload("res://tests/reel_overlay.gd").new()
	_overlay.hud = hud
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.get_parent().add_child(_overlay)
	_rig = _stage.find_children("*", "CameraRig", true, false)[0]
	_rig.zoom = float(_env("ZOOM", "1.0"))


func _roll(tag: String, frames: int, each := Callable()) -> void:
	RenderingServer.render_loop_enabled = true
	print("TAKE %s %d %d" % [tag, Engine.get_process_frames(), frames])
	for i in frames:
		if each.is_valid():
			each.call(i)
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = false


## 지역의 보통 몬스터에게 둘러싸인 채 기술 하나를 쓴다.
func _cast(who: StringName, where: StringName, index: int) -> void:
	await _enter(who, where)
	_use_stub()
	var room := _stage.layout.room_of_type(DungeonLayout.RoomType.BOSS)
	_stage.combat_rooms[room.id].state = CombatRoom.State.CLEARED
	_stage.dungeon.reveal(room.id)
	var home := room.center() + Vector3(2, 0, 2)
	_player.global_position = home
	_player.reset_physics_interpolation()
	var kinds: Array[StringName] = []
	for data: EnemyData in Database.table("enemies").values():
		if data.region == where and data.rank == EnemyData.Rank.NORMAL:
			kinds.append(data.id)
	var dir := Vector3(-1, 0, -1).normalized()
	var melee := _player.class_data.combo[0].kind == AttackData.Kind.MELEE
	for k in 7:
		var way := dir.rotated(Vector3.UP, (k - 3) * 0.42)
		_spawn(kinds[k % kinds.size()], way * ((2.6 if melee else 4.4) + 0.7 * (k % 2)))
	await ticks(48)
	_player.health = _player.max_health
	_player.kit.value = _player.kit.maximum
	_player.cooldowns.fill(0.0)
	_player.input.aim_point = home + dir * (2.6 if melee else 4.6)
	_player.input.skill_pressed = index
	print("SKILL %s %s" % [who, _player.class_data.skills[index].id])
	await _roll(String(who), int(float(_env("LEN", "2.0")) * 30.0), func(i: int) -> void:
		if i == 2:
			_player.input.skill_pressed = -1
		_player.health = _player.max_health)


func _swarm(who: StringName, where: StringName) -> void:
	await _enter(who, where)
	var bot := BotInput.new()
	bot.skill = 2
	bot.stage = _stage
	_player.add_child(bot)
	_player.input = bot
	var room := _stage.layout.room_of_type(DungeonLayout.RoomType.BOSS)
	_stage.combat_rooms[room.id].state = CombatRoom.State.CLEARED
	_stage.dungeon.reveal(room.id)
	_player.global_position = room.center() + Vector3(2, 0, 2)
	_player.reset_physics_interpolation()
	_player.kit.value = _player.kit.maximum
	var kinds: Array[StringName] = []
	for data: EnemyData in Database.table("enemies").values():
		if data.region == where and data.rank == EnemyData.Rank.NORMAL:
			kinds.append(data.id)
	var clock := [0]
	Events.hit_landed.connect(func(_i: DamageInfo, target: Combatant, _r: int, dealt: float) -> void:
		if target is Enemy and dealt >= 40.0:
			print("HIT %d %.0f %d" % [clock[0], dealt, int(target.health <= 0.0)]))
	var each := func(i: int) -> void:
		clock[0] = i
		_player.health = maxf(_player.health, _player.max_health * 0.7)
		_stage.in_combat = true
		if i % 40 == 0:
			var alive := get_tree().get_nodes_in_group(&"enemies").filter(func(e: Enemy) -> bool: return not e.is_dead).size()
			for k in maxi(0, int(_env("COUNT", "8")) - alive):
				_spawn(kinds[(i / 40 + k) % kinds.size()], Vector3(-1, 0, -1).normalized().rotated(Vector3.UP, (k - 3) * 0.5) * (3.6 + 0.8 * (k % 3)))
	for i in int(float(_env("START", "1.2")) * 30.0):
		each.call(i)
		await get_tree().process_frame
	clock[0] = 0
	await _roll("swarm", int(float(_env("LEN", "5")) * 30.0), func(i: int) -> void: each.call(i + 1))


func _lord(who: StringName, where: StringName) -> void:
	await _enter(who, where)
	var bot := BotInput.new()
	bot.skill = 2
	bot.stage = _stage
	_player.add_child(bot)
	_player.input = bot
	_stage.in_combat = false
	var room := _stage.layout.room_of_type(DungeonLayout.RoomType.BOSS)
	_stage.combat_rooms[room.id].awaken()
	_stage.dungeon.reveal(room.id)
	_player.global_position = room.center() + Vector3(3, 0, 3)
	_player.reset_physics_interpolation()
	for i in int(float(_env("START", "4.5")) * 30.0):
		await get_tree().process_frame
	await _roll("lord_" + String(where), int(float(_env("LEN", "4")) * 30.0), func(_i: int) -> void:
		_player.health = maxf(_player.health, _player.max_health * 0.6)
		var hud := _stage.ui.hud
		if hud._bosses:
			_frame_pair(hud._bosses[0].boss))


## 둘을 잇는 선이 화면에서 세로가 되게 천천히 돌리고, 멀어지면 물러난다.
func _frame_pair(foe: Node3D) -> void:
	_rig.look_at_event(foe, 0.3)
	var line := (_player.global_position - foe.global_position) * Vector3(1, 0, 1)
	if line.length() > 2.5:
		var turn := wrapf(atan2(line.x, line.z) - deg_to_rad(45.0), -PI * 0.5, PI * 0.5)
		_rig.rotation.y = lerp_angle(_rig.rotation.y, deg_to_rad(45.0) + clampf(turn, -0.7, 0.7), 0.05)
	_rig.zoom = lerpf(_rig.zoom, float(_env("ZOOM", "1.0")) + clampf((line.length() - 5.0) * 0.06, 0.0, 0.5), 0.06)


func _descend(who: StringName, step: int) -> void:
	Router.busy = false
	Profile.reset(who)
	Profile.coached = true
	DungeonStage.forced_seed = int(_env("SEED", "11"))
	Run.region_id = Run.DESCENT
	DescentStage.first_step = step
	DescentStage.forced_destiny = &"none"
	get_tree().change_scene_to_file(Router.DESCENT)
	await get_tree().scene_changed
	_stage = get_tree().current_scene
	_player = _stage.player
	await ticks(30)


## 난수를 하나씩 넣어 보며 신화가 마지막 자리에 나오는 판을 찾고, 그 난수로 화면에서 뽑는다. 확률은 게임 그대로다.
func _draw_luck() -> void:
	await _descend(StringName(_env("CLASS", "knight")), int(_env("STEP", "4")))
	var fate := Run.fortune
	if _stage.ui.is_open():
		_stage.ui.modal.close()
	fate.board.clear()
	fate.luck = int(_env("LUCK", "0"))
	var want := StringName(_env("WANT", ""))
	var found := 0
	var tried := 0
	for s in 400000:
		tried += 1
		Run.rng.seed = s
		var hand := Fate.deal(Run.boons, _player.effects, Profile.class_id, Run.rng, fate.luck, false, fate.seats, fate.floor_tier(), fate.lift)
		if hand.size() == 3 and hand[2].tier == 4 and hand[0].tier < 3 and hand[1].tier < 3 and hand[0].tier != hand[1].tier and (want == &"" or hand[2].id == want):
			found = s
			break
	print("ODDS %s tried=%d seed=%d" % [fate.odds(), tried, found])
	Run.rng.seed = found
	fate.free = 1
	get_window().content_scale_size = Vector2i(1250, 2222)
	_stage.ui.open_draw()
	var menu: DrawMenu = _stage.ui.modal
	await ticks(40)
	await _roll("draw", int(float(_env("LEN", "5")) * 30.0), func(i: int) -> void:
		if i == 8:
			menu.draw()
			print("HAND ", fate.board.map(func(b: BoonData) -> String: return "%s/%d" % [b.display_name, b.tier]))
		if i == 105:
			menu.pick(2))


func _chest() -> void:
	await _descend(StringName(_env("CLASS", "rogue")), int(_env("STEP", "3")))
	var stage: DescentStage = _stage
	Run.fortune.free = 0
	Run.fortune.board.clear()
	if stage.ui.is_open():
		stage.ui.modal.close()
	_dress_screen()
	stage.rest_left = 0.1
	while not stage.in_combat:
		await get_tree().process_frame
	await ticks(40)
	var bot := BotInput.new()
	bot.skill = 2
	bot.stage = stage
	_player.add_child(bot)
	_player.input = bot
	stage.lucky._release(_player.global_position + Vector3(-1.6, 0, -1.2), 0, false)
	await _roll("chest", int(float(_env("LEN", "8")) * 30.0), func(_i: int) -> void:
		_player.health = _player.max_health
		if stage.ui.is_open() and stage.ui.modal is DrawMenu:
			FateBot.step(stage.ui.modal)
		var chest := stage.lucky.chest
		if is_instance_valid(chest) and not chest.is_dead:
			_frame_pair(chest))
