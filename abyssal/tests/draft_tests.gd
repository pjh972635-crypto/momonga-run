extends "res://tests/run_tests.gd"
## 지워진 초고 검증: 맹약을 걸면 초고가 나서는가, 새 공격은 읽고 피할 수 있는가, 이야기와 보상이 이어지는가.
## 실행: godot --headless --fixed-fps 60 res://tests/draft_tests.tscn

var _boss: Boss


func _ready() -> void:
	seed(5)
	Profile.path = "user://test_drafts.json"
	Profile.reset(&"knight")
	_detach.call_deferred()


func _detach() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	_test_table()
	await _test_vow()
	await _test_attacks()
	await _test_look()
	print("DRAFT TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


func _test_table() -> void:
	print("[자료]")
	for region in RegionData.ordered():
		var data := Database.enemy("draft_" + region.id)
		check("%s의 초고" % region.display_name, data != null and data.sketch and data.region == region.id and data.trials.size() == data.phase_thresholds.size() and data.phase_titles.size() == data.trials.size())
		var rng := RandomNumberGenerator.new()
		check("%s: 보통 때는 진짜 주인만 나온다" % region.display_name, range(20).all(func(_i: int) -> bool: return not EncounterData.pick("boss", 9, rng, [], region.id).wave_1[0].sketch) and EncounterData.pick("draft", 9, rng, [], region.id).wave_1[0] == data)
	for who: StringName in Database.table("classes"):
		var story := StoryData.of(who)
		check("%s: 초고 앞의 대사 열" % story.hero, (["first", "full"] + RegionData.ordered().map(func(r: RegionData) -> String: return r.id)).all(func(m: String) -> bool: return story.lines("draft." + m).size() >= 2))


func _test_vow() -> void:
	print("[맹약]")
	Profile.region_clears["crypt"] = 1
	Profile.vows.assign([&"draft"])
	check("주인을 이겨 보지 못한 직업에게는 없다", not Vow.fits(&"draft", &"crypt"))
	Profile.see("crypt.won")
	Profile.see("crypt.again")
	Profile.see("vow.take")
	Profile.see("vow.kept")
	check("이겨 본 뒤에는 걸 수 있다", Vow.fits(&"draft", &"crypt"))
	await _open_stage()
	_use_stub()
	var seat := _stage.layout.room_of_type(DungeonLayout.RoomType.BOSS)
	check("왕의 방에서 초고가 기다린다", _stage.combat_rooms[seat.id].encounter.id == &"draft_crypt")
	_player.global_position = seat.center() + Vector3(0, 0, 4)
	for i in 600:
		_player._iframes = 1.0
		await get_tree().physics_frame
		for foe in get_tree().get_nodes_in_group(&"enemies"):
			if foe is Boss:
				_boss = foe
		if _boss and _boss.state == Enemy.State.ENGAGE:
			break
	check("초고 모르그란이 나선다", _boss != null and _boss.data.id == &"draft_crypt")
	check("처음 만난 말과 왕에게 건네는 말", Profile.has_seen("draft.first") and Profile.has_seen("draft.crypt") and not Profile.has_seen("crypt.boss"))
	for id in ["frost", "sunken", "ash", "grove", "void", "origin", "ink"]:
		Profile.codex["draft_" + id] = 1
	check("넷을 이기면 종이날", Database.table("cosmetics")[&"weapon_paper"].is_unlocked() and not Database.table("cosmetics")[&"outfit_sketch"].is_unlocked())
	var blow := _enemy_hit(DamageInfo.Kind.MELEE, 1e7)
	blow.source = _player
	blow.breaks_armor = true
	for i in 900:
		if not is_instance_valid(_boss) or _boss.is_dead:
			break
		_player._iframes = 1.0
		if i % 30 == 0:
			_boss.receive_hit(blow)
		await get_tree().physics_frame
	for i in 240:
		# 능력을 고르는 창이 시험을 멈추지 않게 한다.
		Run.fortune.waiting = true
		_player._iframes = 1.0
		if i % 40 == 0:
			for foe in get_tree().get_nodes_in_group(&"enemies"):
				if foe is Enemy and not foe.is_dead:
					foe.receive_hit(blow)
		await get_tree().physics_frame
	check("쓰러뜨리면 도감에 남고 마지막 이야기가 흐른다", Goals.progress(&"drafts") == 8 and Profile.has_seen("draft.full"))
	check("여덟을 이기면 종이 옷", Database.table("cosmetics")[&"outfit_sketch"].is_unlocked())
	check("책갈피에 열 장면", StoryData.of(&"knight").chapters().any(func(c: Dictionary) -> bool: return c.id == "draft" and c.scenes.size() == 10))


func _summon(id: StringName) -> void:
	await _clear_enemies()
	for node in _stage.get_children():
		if node is InkBoard or node is InkSerpent or node is GroundBlast or node is Projectile or node is BossTrial:
			node.queue_free()
	_reset_player()
	_player.health = _player.max_health
	var room := _stage.layout.room_of_type(DungeonLayout.RoomType.BOSS)
	_stage.combat_rooms[room.id].set_physics_process(false)
	_player.global_position = room.center() + Vector3(0, 0, 4)
	var director := CombatDirector.new()
	_stage.add_child(director)
	_boss = CombatRoom.BOSS_SCENE.instantiate()
	_boss.setup(Database.enemy(id), director)
	_boss.position = room.center()
	_stage.add_child(_boss)
	await ticks(int(Boss.INTRO_TIME * 60.0) + 10)


## 공격 하나를 쓰게 하고 받은 피해를 잰다. follow면 보이는 대로 비킨다.
func _face(attack: AttackData, follow: bool) -> float:
	await _summon(&"draft_crypt")
	_boss.data = _boss.data.duplicate()
	_boss.data.attacks.clear()
	_player.health = _player.max_health
	_boss._start_attack(attack)
	var lost := 0.0
	for i in 420:
		_player._iframes = 0.0
		if follow:
			var here := _player.global_position
			var way := Vector3.ZERO
			for node in _stage.get_children():
				if node is InkBoard and node == InkBoard.nearest(_stage, here, 1.6):
					way = node.refuge(here) - here
				elif node is GroundBlast and here.distance_to(node.global_position * Vector3(1, 0, 1) + Vector3.UP * here.y) < node.attack.aoe_radius + 0.6:
					way += ((here - node.global_position) * Vector3(1, 0, 1)).normalized() * 2.0
				elif node is InkSerpent and here.distance_to(node.global_position) < 5.0:
					# 뱀은 급히 꺾지 못한다. 옆으로 돌며 멀어진다.
					var gone: Vector3 = ((here - node.global_position) * Vector3(1, 0, 1)).normalized()
					way += gone + gone.cross(Vector3.UP) * 0.6
				elif node is Projectile and way == Vector3.ZERO:
					# 날이 오는 길에서 옆으로 비킨다.
					var off: Vector3 = (here - node.global_position) * Vector3(1, 0, 1)
					var side: Vector3 = node._direction.cross(Vector3.UP)
					if off.dot(node._direction) > -0.3 and off.dot(node._direction) < 5.0 and absf(off.dot(side)) < 1.05:
						way = side * (1.0 if off.dot(side) >= 0.0 else -1.0)
			_player.global_position += (way * Vector3(1, 0, 1)).limit_length(_player.class_data.move_speed / 60.0) if way.length() > 0.05 else Vector3.ZERO
		await get_tree().physics_frame
		lost += _player.max_health - _player.health
		_player.health = _player.max_health
	return lost / _player.max_health


func _test_attacks() -> void:
	print("[공격]")
	get_tree().paused = false
	await _open_stage()
	_use_stub()
	for id: String in ["draft_board", "draft_board_long", "draft_noose", "draft_noose_three", "draft_serpents", "draft_serpents_three", "draft_return", "draft_return_wide"]:
		var attack: AttackData = load("res://resources/attacks/%s.tres" % id)
		var still := await _face(attack, false)
		# 올가미는 판이 놓이는 자리가 매번 달라, 이 단순한 회피는 다섯에 한 번쯤 스친다. 세 번의 평균으로 본다.
		var tries := 3 if id.begins_with("draft_noose") else 1
		var moved := 0.0
		for k in tries:
			moved += await _face(attack, true) / tries
		check("%s: 서 있으면 %d%%, 보고 비키면 %d%%" % [id, roundi(still * 100.0), roundi(moved * 100.0)], still > 0.05 and moved < still * 0.35)
		check("%s: 남는 것이 없다" % id, _stage.get_children().filter(func(n: Node) -> bool: return (n is InkBoard or n is InkSerpent) and not n.is_queued_for_deletion()).is_empty())
	# 주인이 쓰러지면 바닥의 무늬도 지워진다.
	await _summon(&"draft_ink")
	_boss._start_attack(load("res://resources/attacks/draft_board_long.tres"))
	await ticks(30)
	_boss.is_dead = true
	await ticks(3)
	check("주인이 쓰러지면 판도 사라진다", _stage.get_children().filter(func(n: Node) -> bool: return n is InkBoard and not n.is_queued_for_deletion()).is_empty())


func _test_look() -> void:
	print("[외형]")
	for region in RegionData.ordered():
		await _summon("draft_" + region.id)
		var drawn := _boss.visual.root.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.visible and m.material_override is ShaderMaterial and m.material_override.shader.resource_path.ends_with("sketch.gdshader"))
		check("초고 %s: 먹과 종이의 몸" % region.id, drawn.size() > 0)
	await _clear_enemies()
	var sketched := func() -> int: return _player.visual.root.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.material_override is ShaderMaterial and m.material_override.shader.resource_path.ends_with("sketch.gdshader")).size()
	check("종이 옷을 입는다", Profile.set_look(&"knight", "outfit", Database.table("cosmetics")[&"outfit_sketch"]))
	_player.look.refresh(Profile.equipped, Profile.looks_of(&"knight"))
	await ticks(3)
	# 얼굴 그림과 손에 든 것만 빼고 모두 그림이어야 한다.
	var bare := _player.visual.root.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.name != CharacterVisual.FACE and not _player.visual._in_hand(m) and not (m.material_override is ShaderMaterial and m.material_override.shader.resource_path.ends_with("sketch.gdshader")))
	check("온몸이 그림이 된다", sketched.call() > 0 and bare.is_empty(), [sketched.call(), bare])
	check("얼굴은 남는다", _player.visual.root.find_child(CharacterVisual.FACE, true, false).material_override == null)
	Profile.set_look(&"knight", "outfit", null)
	_player.look.refresh(Profile.equipped, Profile.looks_of(&"knight"))
	await ticks(3)
	check("벗으면 돌아온다", sketched.call() == 0, sketched.call())
