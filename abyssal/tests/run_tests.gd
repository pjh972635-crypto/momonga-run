extends Node
## 기능 검증. 실제 씬과 물리 위에서 동작을 확인한다.
## 실행: godot --headless --fixed-fps 60 res://tests/run_tests.tscn

class StubInput extends PlayerInput:
	func poll(_player: Player) -> void:
		pass


var _passed := 0
var _failed := 0
var _stage: DungeonStage
var _player: Player


func check(label: String, ok: bool, detail: Variant = "") -> void:
	if ok:
		_passed += 1
		print("  ok    ", label)
	else:
		_failed += 1
		print("  FAIL  ", label, "  ", detail)


func _ready() -> void:
	seed(7)
	Profile.path = "user://test_unit.json"
	Profile.reset()
	_detach.call_deferred()


func _detach() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	test_layout()
	test_formulas()
	test_boon_offers()
	test_save()
	await _open_stage()
	await test_real_input()
	await test_movement()
	await test_attack()
	await test_defense()
	await test_enemy_states()
	await test_keep_inside()
	await test_effects()
	await test_skills()
	await test_equipment()
	await test_loot_reachable()
	await test_room_flow()
	await test_death_and_restart()
	print("TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


func ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _open_stage() -> void:
	DungeonStage.forced_seed = 5
	get_tree().change_scene_to_file(Router.DUNGEON)
	await get_tree().scene_changed
	_stage = get_tree().current_scene
	# 레벨업 창이 열려 멈추지 않도록 전투 중으로 둔다.
	_stage.in_combat = true
	_player = _stage.player
	await ticks(3)


func _use_stub() -> void:
	var stub := StubInput.new()
	_player.add_child(stub)
	_player.input = stub


func _spawn(id: StringName, offset: Vector3, patrol: Array[Vector3] = []) -> Enemy:
	var director := CombatDirector.new()
	_stage.add_child(director)
	var enemy: Enemy = CombatRoom.ENEMY_SCENE.instantiate()
	enemy.setup(Database.enemy(id), director)
	enemy.position = _player.global_position + offset
	if patrol:
		enemy.start_patrolling(patrol)
	_stage.add_child(enemy)
	return enemy


func _reset_player() -> void:
	_player.global_position = _stage.layout.room_of_type(DungeonLayout.RoomType.START).center()
	_player.health = _player.max_health
	_player.stamina = _player.max_stamina
	_player.input.move = Vector3.ZERO
	_player.input.guard_held = false
	_player.input.attack_pressed = false
	_player._enter(Player.State.MOVE)
	_player._iframes = 0.0
	_player._knock = Vector3.ZERO
	_player.face_direction(Vector3.BACK)
	_player.input.aim_point = _player.global_position + Vector3.BACK * 3.0


func _clear_enemies() -> void:
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if not enemy.get_parent() is CombatRoom:
			enemy.queue_free()
	await ticks(2)


# --- 순수 로직 ---

func test_layout() -> void:
	print("[던전 생성]")
	var bad := 0
	var shapes := {}
	for s in 1000:
		var layout := DungeonLayout.generate(s + 1)
		if layout.validate():
			bad += 1
		var types := {}
		for room in layout.rooms:
			types[room.type] = types.get(room.type, 0) + 1
		if types.get(DungeonLayout.RoomType.BOSS, 0) != 1 or types.get(DungeonLayout.RoomType.ELITE, 0) != 1 or types.get(DungeonLayout.RoomType.TREASURE, 0) < 2:
			bad += 1
		shapes[str(layout.cells)] = true
	check("시드 1000개 모두 연결성/겹침/필수방 조건 통과", bad == 0, bad)
	check("시드마다 배치가 다양함 (%d종)" % shapes.size(), shapes.size() > 950)
	check("같은 시드는 같은 던전", str(DungeonLayout.generate(42).cells) == str(DungeonLayout.generate(42).cells))
	var broken := DungeonLayout.generate(3)
	for cell in broken.cells.keys():
		if broken.cells[cell] >= DungeonLayout.CORRIDOR:
			broken.cells.erase(cell)
	check("검증기가 끊긴 통로를 실제로 잡아냄", not broken.validate().is_empty())


func test_formulas() -> void:
	print("[계산식]")
	check("방어력 0은 피해 그대로", is_equal_approx(DamageInfo.mitigate(50, 0), 50))
	check("방어력 100은 절반", is_equal_approx(DamageInfo.mitigate(50, 100), 25))
	check("최소 피해 1", DamageInfo.mitigate(0.1, 500) == 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var counts := [0, 0, 0, 0, 0, 0]
	for i in 4000:
		counts[ItemFactory.roll_rarity(rng)] += 1
	check("높은 등급일수록 드묾 %s" % str(counts), counts[0] > counts[1] and counts[1] > counts[2] and counts[2] > counts[3] and counts[3] > counts[4])
	var legendary := ItemFactory.create(&"iron_sword", 4, rng)
	check("전설 장비는 고유 효과를 가짐", legendary.effect != "" and Database.boon(legendary.effect) != null)
	check("등급이 높으면 전투력도 높음", ItemFactory.power(legendary) > ItemFactory.power(ItemFactory.create(&"iron_sword", 0, rng)))


func test_boon_offers() -> void:
	print("[능력 제시]")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var distinct := true
	var gated := true
	var special := true
	for i in 500:
		var picks := BoonData.offer({}, {}, &"knight", rng)
		var ids := {}
		for boon in picks:
			ids[boon.id] = true
			gated = gated and boon.requires == &""
		distinct = distinct and ids.size() == 3
		special = special and picks.any(func(b: BoonData) -> bool: return b.effect != &"")
	check("항상 서로 다른 3개", distinct)
	check("전제 조건 없는 능력은 나오지 않음", gated)
	check("매번 특수 효과가 하나 이상", special)
	var synergy := 0
	for i in 500:
		if BoonData.offer({&"burn": 1}, {&"burn": 1}, &"knight", rng, 3, 16).any(func(b: BoonData) -> bool: return b.id == &"burn_explode"):
			synergy += 1
	check("화상 보유 시 전설 연쇄 폭발 등장 (%d/500)" % synergy, synergy > 30)
	var maxed := {}
	for id: StringName in Database.table("boons"):
		maxed[id] = Database.boon(id).max_stacks
	check("모두 최대면 빈 목록", BoonData.offer(maxed, {}, &"knight", rng).is_empty())


func test_save() -> void:
	print("[저장]")
	Profile.reset()
	Profile.gold = 321
	var rng := RandomNumberGenerator.new()
	var sword := ItemFactory.create(&"raider_axe", 4, rng)
	Profile.add_item(sword)
	Profile.equip(sword)
	Profile.record_kill(&"skeleton_minion")
	Profile.add_mastery(500)
	Profile.save()
	var expected := [Profile.gold, Profile.permanent_mods(), Profile.bag.size(), Profile.mastery_level(), Profile.codex.duplicate()]
	Profile.gold = 0
	Profile.bag.clear()
	Profile.equipped = {}
	check("불러오기 성공", Profile.load_from_disk())
	check("금화/장비/숙련도/도감 복원", expected == [Profile.gold, Profile.permanent_mods(), Profile.bag.size(), Profile.mastery_level(), Profile.codex], [expected, Profile.gold, Profile.permanent_mods(), Profile.bag.size()])
	Profile.save()
	var file := FileAccess.open(Profile.path, FileAccess.WRITE)
	file.store_string("{ 깨진 파일")
	file.close()
	check("손상된 저장은 백업으로 복구", Profile.load_from_disk() and Profile.gold == 321)
	check("손상된 원본을 따로 남김", FileAccess.file_exists(Profile.path + ".broken"))
	Profile.save()
	check("복구 뒤 저장해도 예비본이 멀쩡", Profile._read(Profile.path + ".bak").get("gold") == 321 and Profile._read(Profile.path).get("gold") == 321)
	# 형식이 뒤섞인 저장본: 읽을 수 있는 것은 모두 살린다.
	file = FileAccess.open(Profile.path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 2, "class": "mage", "gold": 55, "bag": [null, 3, {"base": "없는장비"}, {"base": "mail"}], "loadouts": {"mage": [1, 2], "knight": {"weapon": 7}}, "history": ["x"], "looks": {"mage": 4}, "codex": [], "endless": {"mage": 1}, "materials": null}))
	file.close()
	check("형식이 어긋난 저장본도 읽음", Profile.load_from_disk() and Profile.gold == 55 and Profile.class_id == &"mage" and Profile.bag.size() == 1, [Profile.gold, Profile.bag])
	check("어긋난 뒤에도 장비가 있음", Profile.save() and not ItemFactory.describe(Profile.bag[0]).is_empty())
	_test_materials(rng)
	Profile.reset()
	Profile.add_item(sword)
	Profile.equip(sword)
	Profile.gold = 1000
	var before := ItemFactory.power(Profile.equipped.weapon)
	check("강화가 금화를 쓰고 전투력을 올림", Profile.upgrade(Profile.equipped.weapon) and Profile.gold < 1000 and ItemFactory.power(Profile.equipped.weapon) > before)
	Profile.gold = 0
	check("금화가 없으면 강화 불가", not Profile.upgrade(Profile.equipped.weapon))
	while Profile.bag.size() < Profile.BAG_SIZE:
		Profile.add_item(ItemFactory.create(&"mail", 0, rng))
	check("가방이 가득 차면 획득 거부", not Profile.add_item(ItemFactory.create(&"mail", 0, rng)))
	check("가득 찬 가방에서도 장비 교체 가능", _swap_when_full())
	Profile.reset()


func _test_materials(rng: RandomNumberGenerator) -> void:
	Profile.reset()
	var blade := ItemFactory.create(&"raider_axe", 1, rng)
	Profile.add_item(blade)
	check("재료 없이는 승급 불가", not Profile.promote(blade))
	Profile.gold = 9000
	for kind in MaterialData.ordered():
		Profile.add_material(kind.id, 40)
	check("재료 여덟 종", MaterialData.ordered().size() == 8 and RegionData.ordered().all(func(r: RegionData) -> bool: return MaterialData.of_region(r.id) != null))
	var first: Dictionary = blade.affixes.duplicate()
	var power := ItemFactory.power(blade)
	check("승급하면 등급과 전투력이 오름", Profile.promote(blade) and blade.rarity == 2 and ItemFactory.power(blade) > power)
	check("있던 옵션은 남고 하나 늘어남", blade.affixes.size() == 2 and first.keys().all(func(k: String) -> bool: return blade.affixes[k] >= first[k]))
	check("재료가 줄어듦", Profile.materials.bone_ash == 40 - ItemFactory.PROMOTE_MATERIAL[1], Profile.materials.bone_ash)
	Profile.promote(blade)
	Profile.promote(blade)
	check("전설이 되면 고유 효과가 생김", blade.rarity == 4 and blade.effect != "")
	Profile.add_material(&"bone_ash", 40)
	check("신화에는 심연의 핵이 듦", Profile.promote(blade) and blade.rarity == 5 and Profile.materials.abyss_core == 40 - ItemFactory.PROMOTE_CORES)
	check("신화 위는 없음", not Profile.promote(blade))
	var ember: MaterialData = Database.table("materials")[&"sun_ember"]
	check("각인이 능력치를 더함", Profile.imprint(blade, ember) and ItemFactory.mods(blade).get(&"attack_pct", 0.0) > 0.03)
	check("같은 각인은 거절", not Profile.imprint(blade, ember))
	check("각인한 장비는 정리 대상이 아님", Profile.junk(5).is_empty())
	Profile.save()
	Profile.load_from_disk()
	check("각인과 재료가 저장됨", Profile.bag[0].imprint == "sun_ember" and Profile.materials.sun_ember == 32 and Profile.bag[0].rarity == 5)


func _swap_when_full() -> bool:
	Profile.equip(Profile.bag[5])
	Profile.equip(Profile.bag[5])
	return Profile.bag.size() <= Profile.BAG_SIZE and Profile.equipped.has("armor")


# --- 실제 씬 ---

func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func test_real_input() -> void:
	print("[키 입력 8방향]")
	var yaw := deg_to_rad(_stage.camera_rig.yaw_deg)
	var combos := {
		"W": [KEY_W], "S": [KEY_S], "A": [KEY_A], "D": [KEY_D],
		"W+A": [KEY_W, KEY_A], "W+D": [KEY_W, KEY_D], "S+A": [KEY_S, KEY_A], "S+D": [KEY_S, KEY_D],
	}
	var vectors := {KEY_W: Vector3.FORWARD, KEY_S: Vector3.BACK, KEY_A: Vector3.LEFT, KEY_D: Vector3.RIGHT}
	for combo: String in combos:
		_player.global_position = _stage.layout.room_of_type(DungeonLayout.RoomType.START).center()
		var expected := Vector3.ZERO
		for code: Key in combos[combo]:
			_key(code, true)
			expected += vectors[code]
		expected = expected.normalized().rotated(Vector3.UP, yaw)
		var from := _player.global_position
		await ticks(24)
		var moved := _player.global_position - from
		check("%s 이동과 회전" % combo, moved.length() > 1.4 and moved.normalized().dot(expected) > 0.98 and _player.forward().dot(expected) > 0.95, [moved, expected, _player.forward()])
		for code: Key in combos[combo]:
			_key(code, false)
		await ticks(14)
	_key(KEY_SHIFT, true)
	_key(KEY_W, true)
	await ticks(20)
	check("Shift 걷기 애니메이션과 속도", _player.visual._anim.current_animation == "Walking_A" and _player.velocity.length() < 3.0, _player.velocity.length())
	_key(KEY_SHIFT, false)
	await ticks(12)
	check("달리기 애니메이션", _player.visual._anim.current_animation == "Running_A")
	_key(KEY_W, false)
	await ticks(12)
	check("정지 시 대기 애니메이션", _player.visual._anim.current_animation == String(_player.class_data.idle_anim))
	Settings.bind_key(&"dodge", KEY_C)
	_key(KEY_C, true)
	await ticks(3)
	_key(KEY_C, false)
	check("키 변경 후 새 키로 회피", _player.state == Player.State.DODGE)
	Settings.reset_keys()
	await ticks(40)
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await get_tree().process_frame
	await get_tree().process_frame
	check("ESC 일시정지", get_tree().paused and _stage.ui.modal is PauseMenu)
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await get_tree().process_frame
	await get_tree().process_frame
	check("ESC 다시 누르면 재개", not get_tree().paused)
	_key(KEY_TAB, true)
	_key(KEY_TAB, false)
	await get_tree().process_frame
	await get_tree().process_frame
	check("Tab 인벤토리", _stage.ui.modal is InventoryMenu)
	_stage.ui.modal.close()
	await ticks(2)


func test_movement() -> void:
	print("[충돌]")
	_use_stub()
	_reset_player()
	var center := _player.global_position
	var escaped := false
	for i in 16:
		_player.global_position = center
		_player.input.move = Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0)
		for step in 6:
			_player.input.dodge_pressed = true
			await ticks(1)
			_player.input.dodge_pressed = false
			await ticks(28)
			if _stage.layout.chunk_at(_player.global_position) < 0:
				escaped = true
	check("16방향 연속 회피로도 벽을 뚫지 못함", not escaped)
	_reset_player()


func test_attack() -> void:
	print("[공격]")
	_reset_player()
	var front := _spawn(&"skeleton_warrior", Vector3(0, 0, 1.8))
	var behind := _spawn(&"skeleton_warrior", Vector3(0, 0, -2.0))
	await ticks(80)
	for enemy: Enemy in [front, behind]:
		enemy.set_physics_process(false)
		enemy.state = Enemy.State.ENGAGE
	front.global_position = _player.global_position + Vector3(0, 0, 1.8)
	behind.global_position = _player.global_position + Vector3(0, 0, -2.0)
	await ticks(2)
	_player.crit_chance = 0.0
	_player.input.attack_pressed = true
	await ticks(1)
	_player.input.attack_pressed = false
	check("공격 상태 진입, 조준 방향을 봄", _player.state == Player.State.ATTACK and _player.forward().dot(Vector3.BACK) > 0.98)
	await ticks(5)
	check("선딜레이 중에는 피해 없음", front.health == front.max_health)
	await ticks(14)
	var expected := DamageInfo.mitigate(_player.attack_power, front.defense)
	var dealt := front.max_health - front.health
	check("정면 적에게 공식대로 피해 (%.1f / 기대 %.1f)" % [dealt, expected], absf(dealt - expected) < expected * 0.09)
	check("등 뒤의 적은 맞지 않음", behind.health == behind.max_health)
	check("넉백 발생", front._knock.length() > 0.5 or front.global_position.distance_to(_player.global_position) > 1.85)
	var hit_anim := _player.visual.anim_position()
	check("타격 시점에 모션도 타격 프레임 이후", hit_anim >= 0.26, hit_anim)
	await _clear_enemies()
	_reset_player()
	_player.crit_chance = 1.0
	var target := _spawn(&"skeleton_warrior", Vector3(0, 0, 1.6))
	await ticks(75)
	target.set_physics_process(false)
	target.global_position = _player.global_position + Vector3(0, 0, 1.6)
	target.health = target.max_health
	await ticks(1)
	var info := DamageInfo.from_attack(_player.class_data.combo[0], _player, target.global_position)
	check("치명타 배율 적용", info.is_crit and info.amount > _player.attack_power * _player.crit_mult * 0.9)
	_player.refresh_stats()
	await _clear_enemies()


## 벽 너머로 순간이동한 몸은 돌아온다.
func test_keep_inside() -> void:
	await _clear_enemies()
	_reset_player()
	var foe := _spawn(&"skeleton_warrior", Vector3(0, 0, 3))
	await ticks(60)
	for who: Combatant in [foe, _player]:
		var home := who.global_position
		who.global_position = Vector3(-500, 0, -500)
		await ticks(5)
		check("밖으로 나간 %s 돌아옴" % ("적이" if who == foe else "플레이어가"), who.global_position.distance_to(home) < 2.0, who.global_position)
	await _clear_enemies()


func _enemy_hit(kind: DamageInfo.Kind, amount := 20.0, direction := Vector3.FORWARD) -> DamageInfo:
	var info := DamageInfo.new()
	info.amount = amount
	info.kind = kind
	info.direction = direction
	info.poise_damage = 25.0
	info.source = _dummy
	return info


var _dummy: Enemy


func test_defense() -> void:
	print("[방어와 회피]")
	_dummy = _spawn(&"skeleton_minion", Vector3(0, 0, 5))
	_dummy.set_physics_process(false)
	_reset_player()
	await ticks(30)
	_player.input.guard_held = true
	await ticks(3)
	check("직전 방어는 완벽 방어", _player.receive_hit(_enemy_hit(DamageInfo.Kind.MELEE)) == DamageInfo.Result.PARRIED)
	await ticks(30)
	var stamina := _player.stamina
	check("늦은 방어는 일반 방어, 기력 소모", _player.receive_hit(_enemy_hit(DamageInfo.Kind.MELEE)) == DamageInfo.Result.BLOCKED and _player.stamina < stamina and _player.health == _player.max_health)
	await ticks(10)
	check("등 뒤 공격은 막지 못함", _player.receive_hit(_enemy_hit(DamageInfo.Kind.MELEE, 20.0, Vector3.BACK)) == DamageInfo.Result.HIT)
	check("강한 피격은 경직", _player.state == Player.State.HURT)
	check("피격 직후 무적", _player.receive_hit(_enemy_hit(DamageInfo.Kind.MELEE)) == DamageInfo.Result.EVADED)
	_reset_player()
	await ticks(35)
	_player.input.guard_held = true
	await ticks(20)
	_player.stamina = 5.0
	check("기력이 없으면 방어 붕괴", _player.receive_hit(_enemy_hit(DamageInfo.Kind.MELEE)) == DamageInfo.Result.HIT and _player._hurt_time > 0.5)
	_reset_player()
	await ticks(5)
	_player.input.move = Vector3.BACK
	_player.input.dodge_pressed = true
	await ticks(2)
	_player.input.dodge_pressed = false
	check("회피 중 무적", _player.receive_hit(_enemy_hit(DamageInfo.Kind.MELEE)) == DamageInfo.Result.EVADED)
	check("회피가 기력을 소모", _player.stamina < _player.max_stamina - 20)
	await ticks(40)
	_reset_player()
	# 화살 반사
	_player.input.aim_point = _dummy.global_position
	_dummy.global_position = _player.global_position + Vector3(0, 0, 5)
	_dummy.health = _dummy.max_health
	_dummy.state = Enemy.State.ENGAGE
	await ticks(40)
	Projectile.launch(_stage, _dummy, load("res://resources/attacks/archer_shot.tres"), load("res://assets/weapons/Skeleton_Arrow.gltf"), Vector3.FORWARD, MeleeQuery.PLAYER)
	await ticks(13)
	_player.input.guard_held = true
	await ticks(30)
	check("화살을 완벽 방어로 되돌려 맞힘", _dummy.health < _dummy.max_health and _player.health == _player.max_health, [_dummy.health, _player.health, _player.stamina])
	await _clear_enemies()


func test_enemy_states() -> void:
	print("[몬스터 AI]")
	_reset_player()
	var center := _player.global_position
	var enemy := _spawn(&"skeleton_minion", Vector3(-3, 0, -3), [center + Vector3(-3, 0, 0), center + Vector3(3, 0, 0), center + Vector3(0, 0, 3)])
	# 멈춰 두지 않으면 던전 밖에서 저절로 돌아온다.
	_player.set_physics_process(false)
	_player.global_position = center + Vector3(400, 0, 0)
	var walked := 0.0
	var idle_seen := false
	var last := enemy.global_position
	for i in 900:
		await ticks(1)
		walked += enemy.global_position.distance_to(last)
		last = enemy.global_position
		idle_seen = idle_seen or enemy.visual._anim.current_animation == "Idle_Combat"
	check("순찰하며 돌아다님 (%.1fm)" % walked, walked > 2.0 and enemy.state == Enemy.State.PATROL)
	_player.set_physics_process(true)
	check("순찰 중 대기", idle_seen)
	enemy.face_direction(center - enemy.global_position)
	_player.global_position = center
	await ticks(3)
	check("시야에 들어오면 감지", enemy.state == Enemy.State.ENGAGE)
	_player.global_position = center
	var seen := {}
	var hurt := false
	for i in 420:
		await ticks(1)
		seen[enemy.state] = true
		hurt = hurt or _player.health < _player.max_health
	check("추적 -> 예고 -> 타격 -> 빈틈 순환", seen.has(Enemy.State.WINDUP) and seen.has(Enemy.State.STRIKE) and seen.has(Enemy.State.RECOVER))
	check("몬스터 공격이 실제로 맞음", hurt)
	enemy.receive_hit(DamageInfo.from_attack(_player.class_data.combo[0], _player, enemy.global_position))
	check("피격 경직", enemy.state == Enemy.State.STAGGER)
	var xp := Run.xp + Run.level * 1000
	var gold := Run.gold
	enemy.health = 1.0
	enemy.receive_hit(DamageInfo.from_attack(_player.class_data.combo[0], _player, enemy.global_position))
	check("사망 처리와 경험치/금화 보상", enemy.is_dead and Run.xp + Run.level * 1000 > xp and Run.gold > gold)
	await ticks(260)
	check("시체 정리", not is_instance_valid(enemy))
	_reset_player()
	_player.set_locked(true)
	var crowd: Array[Enemy] = []
	for i in 12:
		crowd.append(_spawn(&"skeleton_minion", Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 12) * 4.0))
	await ticks(240)
	var ok := crowd.all(func(e: Enemy) -> bool: return _stage.layout.chunk_at(e.global_position) >= 0)
	check("12마리 동시 전투에서 맵 밖 이탈 없음", ok)
	_player.set_locked(false)
	await _clear_enemies()


func test_effects() -> void:
	print("[특수 효과]")
	_reset_player()
	var a := _spawn(&"skeleton_warrior", Vector3(0, 0, 2))
	var b := _spawn(&"skeleton_warrior", Vector3(1.5, 0, 3))
	await ticks(72)
	for enemy: Enemy in [a, b]:
		enemy.set_physics_process(false)
	a.global_position = _player.global_position + Vector3(0, 0, 2)
	b.global_position = _player.global_position + Vector3(1.5, 0, 3)
	await ticks(1)
	var strike := func(target: Enemy, crit: bool) -> void:
		var info := DamageInfo.from_attack(_player.class_data.combo[0], _player, target.global_position)
		info.is_crit = crit
		info.hitstop = 0.0
		target.receive_hit(info)
	Run.add_boon(&"burn")
	strike.call(a, false)
	check("화상 부여", a.statuses.is_burning() and not b.statuses.is_burning())
	var health := a.health
	for i in 60:
		a._tick_status(1.0 / 60.0)
	check("화상 지속 피해", a.health < health)
	Run.add_boon(&"chain")
	health = b.health
	strike.call(a, true)
	check("치명타 번개가 옆 적에게 전이", b.health < health)
	Run.add_boon(&"burn_explode")
	health = b.health
	a.health = 1.0
	strike.call(a, false)
	await ticks(3)
	check("불타는 적이 죽으면 폭발", a.is_dead and b.health < health)
	Run.add_boon(&"parry_nova")
	Run.add_boon(&"riposte")
	health = b.health
	b.global_position = _player.global_position + Vector3(0, 0, 2.5)
	await ticks(1)
	_player.parried.emit(null)
	await ticks(3)
	check("완벽 방어 충격파", b.health < health)
	check("응수 배율 2배", is_equal_approx(_player.boon_effects.damage_multiplier(), 2.0))
	Run.add_boon(&"crit_cdr")
	_player.cooldowns[0] = 5.0
	strike.call(b, true)
	check("치명타가 재사용 대기시간 감소", _player.cooldowns[0] < 4.5)
	Run.add_boon(&"rage")
	_player.health = _player.max_health * 0.1
	check("체력이 낮으면 피해 증가", _player.boon_effects.damage_multiplier() > 1.5)
	var power := _player.attack_power
	Run.add_boon(&"might")
	check("능력치 선택이 실제 공격력에 반영", _player.attack_power > power * 1.05)
	Run.boons.clear()
	Run.boons_changed.emit()
	await _clear_enemies()


func test_skills() -> void:
	print("[스킬]")
	for i in 4:
		_reset_player()
		Run.level = 5
		_player.cooldowns.fill(0.0)
		var enemy := _spawn(&"skeleton_warrior", Vector3(0, 0, 2.4))
		await ticks(72)
		enemy.set_physics_process(false)
		enemy.global_position = _player.global_position + Vector3(0, 0, 2.4)
		await ticks(1)
		_player.health = _player.max_health * 0.5
		var hp := _player.health
		_player.input.skill_pressed = i
		await ticks(1)
		_player.input.skill_pressed = -1
		var skill := _player.class_data.skills[i]
		check("%s 발동, 대기시간 시작" % skill.display_name, _player._skill == skill and _player.cooldowns[i] > 0.0)
		await ticks(70)
		if skill.kind == SkillData.Kind.WARCRY:
			check("함성 회복과 피해 증가", _player.health > hp and _player.outgoing_multiplier() > 1.3)
		else:
			check("%s 명중" % skill.display_name, enemy.health < enemy.max_health)
		_player.warcry_left = 0.0
		await _clear_enemies()
	Run.level = 1
	_player.cooldowns.fill(0.0)
	_reset_player()
	_player.input.skill_pressed = 3
	await ticks(2)
	_player.input.skill_pressed = -1
	check("잠긴 스킬은 사용 불가", _player.state == Player.State.MOVE)


func test_equipment() -> void:
	print("[장비]")
	var rng := RandomNumberGenerator.new()
	var helm := ItemFactory.create(&"knight_helm", 2, rng)
	var axe := ItemFactory.create(&"raider_axe", 2, rng)
	var part := func(id: String) -> bool: return (_player.visual.root.find_child(id, true, false) as Node3D).visible
	check("처음에는 투구가 보이지 않음", not part.call("Knight_Helmet") and part.call("1H_Sword"))
	var defense := _player.defense
	Profile.add_item(helm)
	Profile.equip(helm)
	check("투구 장착이 외형과 방어력에 반영", part.call("Knight_Helmet") and _player.defense > defense)
	Profile.add_item(axe)
	Profile.equip(axe)
	check("무기 교체 시 손의 모델이 바뀜", not part.call("1H_Sword") and _player.visual._hand_item != null)
	Profile.unequip("helmet")
	check("해제하면 외형도 원래대로", not part.call("Knight_Helmet"))
	Settings.values.auto_equip = 0
	var drop := ItemDrop.drop(_stage, ItemFactory.create(&"gem_ring", 3, rng), _player.global_position, _player.global_position)
	var had := Profile.bag.size()
	await ticks(40)
	check("바닥 아이템 줍기", Profile.bag.size() == had + 1 and not is_instance_valid(drop))


## 방 가장자리와 소품 옆에서 떨어진 전리품도 모두 주울 수 있는 자리에 놓여야 한다.
func test_loot_reachable() -> void:
	print("[전리품 위치]")
	var map := _stage.get_world_3d().navigation_map
	var buried := 0
	var total := 0
	for room in _stage.layout.rooms:
		for cell in _stage.layout.cells_of(room):
			_stage._scatter(3, DungeonLayout.to_world(cell) + Vector3(1.2, 0, 1.2), 0.0, 0)
	await ticks(2)
	for node in _stage.get_children():
		if node is ItemDrop:
			total += 1
			if node._to.distance_to(NavigationServer3D.map_get_closest_point(map, node._to) * Vector3(1, 0, 1)) > 0.3:
				buried += 1
			node.queue_free()
	await ticks(1)
	check("전리품 %d개가 모두 걸을 수 있는 바닥에" % total, total > 100 and buried == 0, buried)


func test_room_flow() -> void:
	print("[방 진행]")
	_reset_player()
	var room: CombatRoom = null
	for candidate: CombatRoom in _stage.combat_rooms.values():
		if candidate.room.type == DungeonLayout.RoomType.COMBAT and candidate.room.depth == 1:
			room = candidate
	_player.set_locked(true)
	room.awaken()
	await ticks(3)
	check("입장 전 순찰 배치", room.enemies_left() > 0 and room._members.all(func(e: Enemy) -> bool: return e.state == Enemy.State.PATROL))
	_player.global_position = room.room.center()
	await ticks(4)
	check("입장하면 철창이 닫힘", room.state == CombatRoom.State.FIGHTING and room._gates.all(func(g: Gate) -> bool: return g.closed and g.collision_layer == 1))
	var outsider: Enemy = room._members[0]
	outsider.global_position = _stage.layout.room_of_type(DungeonLayout.RoomType.START).center()
	await ticks(25)
	check("문 밖에 갇힌 적을 방 안으로 들인다", room._bounds.grow(CombatRoom.ENTRY_MARGIN).has_point(Vector2(outsider.global_position.x, outsider.global_position.z)))
	var waves := 1
	for i in 1200:
		if room.state == CombatRoom.State.CLEARED:
			break
		var before := room._wave
		for enemy: Enemy in room._members.duplicate():
			enemy.collapse()
		await ticks(1)
		waves = maxi(waves, room._wave)
		if before != room._wave:
			waves = room._wave
	check("모든 웨이브 뒤 문이 열림 (%d웨이브)" % waves, room.state == CombatRoom.State.CLEARED and room._gates.all(func(g: Gate) -> bool: return not g.closed))
	check("진행도 기록", Run.stats.rooms == 1 and _stage.cleared.has(room.room.id))
	_player.set_locked(false)


func test_death_and_restart() -> void:
	print("[사망과 재시작]")
	_reset_player()
	_stage.in_combat = true
	await ticks(30)
	Run.gold = 100
	var bank := Profile.gold
	var bag := Profile.bag.size()
	_player.health = 1.0
	_player.receive_hit(_death_blow())
	check("사망 상태와 애니메이션", _player.is_dead and _player.visual._anim.current_animation == "Death_A")
	check("금화 절반만 정산, 장비 유지", Profile.gold == bank + 50 and Profile.bag.size() == bag, Profile.gold)
	for i in 400:
		await get_tree().process_frame
		if _stage.ui.is_open() and _stage.ui.modal is ResultMenu:
			break
	check("사망 화면 표시", _stage.ui.is_open() and _stage.ui.modal is ResultMenu)
	var baseline := 0.0
	var nodes := 0
	# 여덟 지역을 두 바퀴 돈다. 첫 바퀴는 자원을 읽어 두는 몫이다.
	var regions: Array[StringName] = [&"frost", &"sunken", &"void", &"ash", &"grove", &"origin", &"ink", &"crypt"]
	for i in 16:
		Router.busy = false
		Run.region_id = regions[i % 8]
		get_tree().change_scene_to_file(Router.DUNGEON)
		await get_tree().scene_changed
		await ticks(20)
		if i == 7:
			baseline = Performance.get_monitor(Performance.MEMORY_STATIC)
			nodes = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var growth := (Performance.get_monitor(Performance.MEMORY_STATIC) - baseline) / 1048576.0
	check("여덟 지역 반복 진입 시 메모리 증가 %.1fMB (객체 %+d)" % [growth, int(Performance.get_monitor(Performance.OBJECT_COUNT)) - nodes], growth < 8.0)
	check("재시작하면 탐험 상태 초기화", Run.level == 1 and Run.gold == 0 and Run.boons.is_empty())
	# 돌파한 순간 남은 독이나 날아오던 화살에 쓰러지면 정산이 두 번 되어 결과 화면이 비었다.
	var last := get_tree().current_scene as DungeonStage
	last._complete()
	var wins := Profile.wins
	last.player.drain(99999.0)
	last.player.receive_hit(_death_blow())
	last._complete()
	last._on_player_died()
	await get_tree().create_timer(2.6).timeout
	check("돌파한 뒤에는 쓰러지지 않고 정산도 한 번뿐", not last.player.is_dead and Profile.wins == wins and last.ui.modal is ResultMenu and last.ui.modal.result.get("victory", false), last.player.health)
	check("고아 노드 없음", Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) < 5, Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _death_blow() -> DamageInfo:
	var info := DamageInfo.new()
	info.amount = 500.0
	info.direction = Vector3.FORWARD
	return info
