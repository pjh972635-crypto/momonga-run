extends Node
## 직업을 가리지 않는 전설 여덟 장. 진짜 던전에 진짜 적을 세워 하나씩 본다.
## SNAP=폴더 를 주면 효과가 나오는 순간을 찍는다.

const LINE: Array[StringName] = [&"l_lights", &"l_star", &"l_axe", &"l_debt", &"l_door", &"l_gold", &"l_bones", &"l_blood"]

var _passed := 0
var _failed := 0
var _stage: DungeonStage
var _player: Player
var _foes: Array[Enemy] = []


func check(title: String, ok: bool, note: Variant = "") -> void:
	print("  %s  %s  %s" % ["ok  " if ok else "FAIL", title, "" if ok else note])
	_passed += int(ok)
	_failed += int(not ok)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(3)
	Profile.path = "user://test_legend.json"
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
		_player = _stage.player
		_player.safe = true
		if OS.get_environment("SNAP"):
			get_tree().root.disable_3d = true
		_cards()
		await _lights()
		await _star()
		await _axe()
		await _debt()
		await _door()
		_gold()
		await _bones()
		await _blood()
		_tally()
		print("TESTS passed=%d failed=%d" % [_passed, _failed])
		get_tree().quit(1 if _failed else 0)).call_deferred()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _snap(what: String) -> void:
	var folder := OS.get_environment("SNAP")
	if not folder:
		return
	# 찍을 때만 그린다. 소프트웨어 렌더러는 한 장에 몇 초씩 걸린다.
	get_tree().root.disable_3d = false
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/legend_%s.png" % [folder, what])
	get_tree().root.disable_3d = true


func _own(list: Array) -> void:
	Run.boons.clear()
	for id: StringName in list:
		Run.boons[id] = Run.boons.get(id, 0) + 1
	Run.boons_changed.emit()


## 움직이지 않는 튼튼한 적을 세운다.
func _stand(places: Array, id := &"skeleton_warrior", life := 100000.0) -> void:
	for foe in _foes:
		if is_instance_valid(foe):
			foe.queue_free()
	_foes.clear()
	await _ticks(2)
	# 적을 쓰러뜨려 혼이 차면 뽑기판이 스스로 열린다. 여기서는 닫는다.
	while _stage.ui.is_open():
		_stage.ui.modal.close()
		await _ticks(2)
	Run.fortune.souls = 0
	var director := CombatDirector.new()
	_stage.add_child(director)
	for at: Vector3 in places:
		var foe: Enemy = CombatRoom.ENEMY_SCENE.instantiate()
		foe.setup(Database.enemy(id), director)
		_stage.add_child(foe)
		foe.global_position = _player.global_position + at
		foe.max_health = life
		foe.health = life
		foe.statuses.held_left = 0.0
		foe.set_physics_process(false)
		foe.state = Enemy.State.ENGAGE
		_foes.append(foe)
	await _ticks(3)


func _lost(foe: Enemy) -> float:
	return foe.max_health - foe.health


## 플레이어가 직접 때린 한 방.
func _hit(foe: Enemy, amount := 100.0) -> void:
	var info := DamageInfo.new()
	info.source = _player
	info.amount = amount
	info.hit_position = foe.global_position + Vector3.UP
	foe.receive_hit(info)


func _cards() -> void:
	print("[카드]")
	for id in LINE:
		var boon := Database.boon(id)
		check("%s: 전설이고 그림과 글이 있다" % boon.display_name, boon.tier == BoonData.Tier.LEGENDARY and boon.icon != null and FateCard.words(boon).length() > 15 and Deck.is_mixed(boon))
	var classes := {}
	for data in ClassMenu.ordered():
		classes[data.id] = LINE.filter(func(id: StringName) -> bool: return data.builds.any(func(b: BuildData) -> bool: return Database.boon(id).tags.has(b.id))).size()
	check("어느 직업이든 셋 이상이 시너지에 닿는다", classes.values().all(func(n: int) -> bool: return n >= 3), classes)


func _lights() -> void:
	print("[길잃은 등불]")
	await _stand([Vector3(4.5, 0, 0)])
	_own([&"l_lights"])
	await _ticks(20)
	var lights: LostLights = _player.legends._lights
	check("등불 셋이 몸을 맴돈다", is_instance_valid(lights) and lights._lamps.size() == 3 and lights._lamps.all(func(l: Node3D) -> bool: return l.global_position.distance_to(_player.global_position) < 2.6))
	await _snap("lights")
	await _ticks(75)
	await _snap("lights_fly")
	await _ticks(45)
	var one := _lost(_foes[0])
	check("날아가 터진다: 셋이면 공격력의 180%쯤", absf(one / DamageInfo.mitigate(_player.attack_power, _foes[0].defense) - LostLights.POWER * 3.0) < 0.6, one / _player.attack_power)
	check("터진 등불은 꺼져 있다", lights._lamps.any(func(l: Node3D) -> bool: return not l.visible))
	await _ticks(260)
	check("되살아나 다시 날아간다", _lost(_foes[0]) > one * 1.5, [_lost(_foes[0]), one])
	_own([])
	await _ticks(3)
	check("카드가 사라지면 등불도 사라진다", not is_instance_valid(lights))


func _star() -> void:
	print("[떨어지는 별]")
	await _stand([Vector3(3.5, 0, 0), Vector3(-8, 0, 0)])
	_own([&"l_star"])
	_player.legends.on_skill()
	await _ticks(24)
	await _snap("star")
	check("떨어지기 전에는 다치지 않는다", _lost(_foes[0]) == 0.0)
	await _ticks(26)
	await _snap("star_hit")
	var ratio := _lost(_foes[0]) / DamageInfo.mitigate(_player.attack_power, _foes[0].defense)
	check("가까운 쪽에 떨어진다. 공격력의 180%", absf(ratio - FallingStar.POWER) < 0.3 and _lost(_foes[1]) == 0.0, [ratio, _lost(_foes[1])])
	for k in 3:
		_player.skill_ranks.clear()
		_player.cooldowns.fill(0.0)
	_player._skill_index = 0
	var started := _player._try_skill()
	await _ticks(60)
	check("진짜 스킬을 써도 떨어진다", not started or _lost(_foes[0]) > _player.attack_power * 2.0, [started, _lost(_foes[0])])


func _axe() -> void:
	print("[사형 집행]")
	await _stand([Vector3(2.5, 0, 0), Vector3(-2.5, 0, 0)])
	_own([&"l_axe"])
	_foes[0].health = _foes[0].max_health * 0.16
	_hit(_foes[0], 10.0)
	await _ticks(3)
	check("16%면 아직 서 있다", not _foes[0].is_dead)
	_foes[0].health = _foes[0].max_health * 0.149
	_hit(_foes[0], 10.0)
	await _ticks(1)
	await _snap("axe")
	await _ticks(2)
	check("15% 아래면 맞는 순간 쓰러진다", _foes[0].is_dead)
	check("맞지 않은 적은 그대로", not _foes[1].is_dead and _lost(_foes[1]) == 0.0)
	var big: EnemyData = Database.table("enemies").values().filter(func(e: EnemyData) -> bool: return e.rank == EnemyData.Rank.ELITE)[0]
	await _stand([Vector3(2.5, 0, 0)], big.id)
	_foes[0].health = _foes[0].max_health * 0.1
	_hit(_foes[0], 10.0)
	await _ticks(4)
	check("정예는 10%에서 버틴다", not _foes[0].is_dead)
	_foes[0].health = _foes[0].max_health * 0.045
	_hit(_foes[0], 10.0)
	await _ticks(4)
	check("5% 아래면 쓰러진다", _foes[0].is_dead)
	# 동료 화면의 적은 비친 모습이라 그 자리에서 죽지 않는다. 같은 순간에 끝없이 다시 베면 게임이 멈춘다.
	await _stand([Vector3(2.5, 0, 0)])
	var foe := _foes[0]
	foe.echo = true
	foe.health = foe.max_health * 0.1
	var cuts := [0]
	var count := func(info: DamageInfo, _t: Combatant, _r: int, _d: float) -> void:
		cuts[0] += int(info.by == &"l_axe")
		if cuts[0] >= 40:
			foe.is_dead = true
	Events.hit_landed.connect(count)
	_hit(foe, 10.0)
	await _ticks(4)
	check("비친 적은 한 번만 벤다", cuts[0] == 1, cuts[0])
	await _ticks(40)
	_hit(foe, 10.0)
	await _ticks(4)
	check("그래도 서 있으면 조금 뒤에 다시 벤다", cuts[0] == 2, cuts[0])
	Events.hit_landed.disconnect(count)
	foe.echo = false


func _debt() -> void:
	print("[밀린 셈]")
	await _stand([Vector3(2.5, 0, 0), Vector3(3.5, 0, 1.0), Vector3(-6, 0, 0)])
	_own([&"l_debt"])
	_hit(_foes[0], 1000.0)
	_hit(_foes[0], 1000.0)
	await _ticks(30)
	await _snap("debt")
	var before := _lost(_foes[0])
	check("3초 전에는 그대로", _player.legends._debts.size() == 1, _player.legends._debts.size())
	await _ticks(165)
	var paid := _lost(_foes[0]) - before
	check("3초 뒤 준 피해의 40%가 한꺼번에", absf(paid / before - 0.4) < 0.02 and _player.legends._debts.is_empty(), [paid, before])
	check("그 자신이 버티면 옆은 다치지 않는다", _lost(_foes[1]) == 0.0)
	_hit(_foes[0], 1000.0)
	_foes[0].health = 5.0
	_hit(_foes[0], 50.0)
	await _ticks(4)
	check("먼저 쓰러지면 옆의 적이 대신 치른다", _foes[0].is_dead and _lost(_foes[1]) > 100.0 and _lost(_foes[2]) == 0.0, [_lost(_foes[1]), _lost(_foes[2])])


func _door() -> void:
	print("[잠긴 문]")
	await _stand([Vector3(2.5, 0, 0)])
	_own([&"l_door"])
	_player.safe = false
	await _ticks(20)
	await _snap("door")
	check("쇠판이 몸을 두른다", _player.legends._plates and _player.legends._plates.visible)
	check("상태 칸에 보인다", _player.legends.status().size() == 1 and _player.legends.status()[0][3] == "잠김")
	var full := _player.health
	var info := DamageInfo.new()
	info.source = _foes[0]
	info.amount = 40.0
	info.poise_damage = 100.0
	_player.receive_hit(info)
	check("첫 공격은 통째로 막힌다", _player.health == full)
	await _ticks(2)
	check("막고 나면 쇠판이 사라진다", not _player.legends._plates.visible and _player.legends.door_wait > 7.5)
	await _ticks(60)
	info = DamageInfo.new()
	info.source = _foes[0]
	info.amount = 40.0
	_player.receive_hit(info)
	check("다음 공격은 맞는다", _player.health < full, _player.health)
	await _ticks(440)
	check("8초 뒤 다시 잠긴다", _player.legends._plates.visible)
	_player.safe = true
	_player.health = _player.max_health


func _gold() -> void:
	print("[황금의 무게]")
	_own([&"l_gold"])
	Run.gold = 0
	var bare := _player.outgoing_multiplier()
	Run.gold = 1250
	check("1250닢이면 24%", is_equal_approx(_player.outgoing_multiplier() / bare, 1.24), _player.outgoing_multiplier() / bare)
	check("상태 칸에 보인다", _player.legends.status()[0][3] == "+24%")
	Run.gold = 99999
	check("40%에서 멈춘다", is_equal_approx(_player.outgoing_multiplier() / bare, 1.4))
	Run.gold = 0


func _bones() -> void:
	print("[흩어지는 뼈]")
	await _stand([Vector3(3, 0, 0), Vector3(5, 0, 2), Vector3(6, 0, -2)])
	_own([&"l_bones"])
	_foes[0].health = 5.0
	_hit(_foes[0], 100.0)
	await _ticks(14)
	await _snap("bones")
	await _ticks(50)
	var got := (_lost(_foes[1]) + _lost(_foes[2])) / DamageInfo.mitigate(_player.attack_power, _foes[1].defense)
	check("뼛조각 셋이 남은 적에게: 합쳐서 공격력의 180%", absf(got - 1.8) < 0.25, got)
	check("둘 다 맞는다", _lost(_foes[1]) > 0.0 and _lost(_foes[2]) > 0.0)


func _blood() -> void:
	print("[넘치는 피]")
	await _stand([Vector3(2.5, 0, 0)])
	_own([&"l_blood"])
	_player.shield = 0.0
	_player.health = _player.max_health * 0.5
	var was := _player.health
	_hit(_foes[0], 200.0)
	var dealt := _lost(_foes[0])
	check("준 피해의 2%를 회복한다", absf(_player.health - was - minf(dealt * 0.02, _player.max_health * Player.LEECH_CAP)) < 0.05 and _player.shield == 0.0, [_player.health - was, dealt])
	_player.health = _player.max_health
	_hit(_foes[0], 200.0)
	check("가득 차 있으면 보호막이 된다", _player.shield > 1.0, _player.shield)


## 결과 화면에 쓰는 셈: 피해가 어디서 왔는가.
func _tally() -> void:
	print("[피해의 몫]")
	var share: Dictionary = Run.stats.share
	var cards: Dictionary = Run.stats.cards
	check("때린 카드가 저마다 세어진다", ["l_lights", "l_star", "l_axe", "l_debt", "l_bones"].all(func(id: String) -> bool: return cards.get(id, 0.0) > 0.0), cards)
	var sum := 0.0
	for id: String in cards:
		sum += cards[id]
	check("카드의 합이 카드 몫과 같다", absf(sum - share.card) < 1.0, [sum, share])
	var swing := DamageInfo.new()
	swing.attack = _player.class_data.combo[1]
	var cast := DamageInfo.new()
	cast.attack = _player.class_data.skills[0].scaled_attack(0)
	check("기본 공격과 스킬을 가른다", _player._origin_of(swing) == &"combo" and _player._origin_of(cast) == &"skill", [_player._origin_of(swing), _player._origin_of(cast)])
	check("책갈피에 그대로 적힌다", JSON.parse_string(JSON.stringify(cards)).size() == cards.size() and cards.keys().all(func(k: Variant) -> bool: return k is String))
	var info := DamageInfo.new()
	info.source = _foes[0]
	info.kind = DamageInfo.Kind.PROJECTILE
	check("누구의 무엇에 쓰러졌는지 말로 적는다", _player._slayer(info).ends_with("쏘아 보낸 것에") and _player._slayer(DamageInfo.new()) == "심연의 함정에", _player._slayer(info))
