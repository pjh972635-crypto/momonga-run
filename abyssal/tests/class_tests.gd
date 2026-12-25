extends "res://tests/run_tests.gd"
## 직업별 검증. CLASS 환경변수로 직업을 고른다.
## 실행: CLASS=mage godot --headless --fixed-fps 60 res://tests/class_tests.tscn

var _foes: Array[Enemy] = []


func _ready() -> void:
	seed(7)
	var id := StringName(OS.get_environment("CLASS"))
	Profile.path = "user://test_class_%s.json" % id
	Profile.reset(id)
	_detach.call_deferred()


func _detach() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	test_data()
	test_loadouts()
	await _open_stage()
	_use_stub()
	if OS.get_environment("PART") == "legends":
		await test_legends()
		print("%s TESTS passed=%d failed=%d" % [OS.get_environment("CLASS"), _passed, _failed])
		get_tree().quit(1 if _failed else 0)
		return
	await test_basic_combo()
	await test_animations()
	await test_every_skill()
	await test_cooldowns()
	await test_interrupt()
	await test_ranks()
	await test_builds()
	await test_stats_shown()
	await call(StringName("test_" + _player.class_data.id))
	await test_legends()
	await test_hub_switch()
	print("%s TESTS passed=%d failed=%d" % [OS.get_environment("CLASS"), _passed, _failed])
	get_tree().quit(1 if _failed else 0)


# --- 도구 ---

## 움직이지 않는 튼튼한 표적. 처음부터 전투 상태다.
func _dummies(spots: Array, health := 5000.0, id := &"skeleton_warrior") -> void:
	await _clear_enemies()
	for node in get_tree().get_nodes_in_group(&"companions") + get_tree().get_nodes_in_group(&"decoys") + get_tree().get_nodes_in_group(&"allies"):
		node.queue_free()
	for node in _stage.get_children():
		if node is SkillZone or node is SnareTrap or node is GroundBlast or node is Projectile or node is Tentacle or node is AbyssEye or node is Maelstrom or node is Shade or node is Demon or node is Soul or node is IronStake or node is ChainLine:
			node.queue_free()
	_reset_player()
	_player.kit.value = _player.kit.start_value()
	_player.shield = 0.0
	_player.buffs.clear()
	_player.warcry_left = 0.0
	_player.refresh_stats()
	_player.health = _player.max_health
	_player.cooldowns.fill(0.0)
	_player._combo_index = 0
	_player._secondary_wait = 0.0
	_foes.clear()
	for spot: Vector3 in spots:
		_foes.append(_spawn(id, spot))
	await ticks(70)
	for i in spots.size():
		var foe := _foes[i]
		foe.set_physics_process(false)
		foe.max_health = health
		foe.health = health
		foe.defense = 0.0
		foe.global_position = _player.global_position + spots[i]
	await ticks(1)


func _boons(list: Dictionary) -> void:
	Run.boons.clear()
	for id: StringName in list:
		if not Database.boon(id):
			check("능력 존재 " + id, false)
			continue
		Run.boons[id] = list[id]
	Run.boons_changed.emit()


func _tap_attack(count := 1) -> void:
	for i in count:
		_player.input.attack_pressed = true
		await ticks(1)
		_player.input.attack_pressed = false
		for wait in 90:
			if _player.state == Player.State.MOVE or _player._time > _player._attack.windup + _player._attack.active + _player._attack.cancel_after:
				break
			await ticks(1)


func _cast(index: int, wait := 80) -> void:
	_player.input.skill_pressed = index
	await ticks(1)
	_player.input.skill_pressed = -1
	await ticks(wait)


func _secondary(wait := 60) -> void:
	_player.input.guard_held = true
	await ticks(1)
	_player.input.guard_held = false
	await ticks(wait)


func _index(id: StringName) -> int:
	for i in _player.class_data.skills.size():
		if _player.class_data.skills[i].id == id:
			return i
	return -1


func _lost(foe: Enemy) -> float:
	return foe.max_health - foe.health


## 같은 난수로 두 번 재서 치명타 운을 없앤다.
func _measure(action: Callable, boons: Dictionary, spots: Array, crit := false) -> float:
	_boons(boons)
	await _dummies(spots)
	if not crit:
		_player.crit_chance = 0.0
	await action.call()
	var total := 0.0
	for foe in _foes:
		total += _lost(foe)
	return total


func _hit(foe: Enemy, attack: AttackData, crit := false) -> float:
	var before := foe.health
	# 치명타 운이 배율 비교를 흔들지 않게 한다.
	var luck := _player.crit_chance
	_player.crit_chance = 0.0
	var info := DamageInfo.from_attack(attack, _player, foe.global_position)
	_player.crit_chance = luck
	info.is_crit = crit
	info.hitstop = 0.0
	foe.receive_hit(info)
	return before - foe.health


func _incoming(amount: float, kind := DamageInfo.Kind.MELEE) -> DamageInfo:
	var info := _enemy_hit(kind, amount, -_player.forward())
	info.source = _foes[0]
	return info


# --- 공통 ---

func test_data() -> void:
	print("[데이터]")
	var data := Database.player_class(Profile.class_id)
	check("선택 정보가 모두 채워짐", data.description != "" and data.playstyle != "" and data.strength != "" and data.weakness != "" and data.power_note != "" and data.builds.size() == 3 and data.skills.size() == 4)
	for build in data.builds:
		var own := Database.table("boons").values().filter(func(b: BoonData) -> bool: return b.tags.has(build.id) and b.classes.has(data.id))
		check("%s: 전용 능력 %d개" % [build.display_name, own.size()], own.size() >= 3)
	var sources := FileAccess.get_file_as_string((data.kit as Script).resource_path) + FileAccess.get_file_as_string("res://scripts/skills/skill_runner.gd") + FileAccess.get_file_as_string("res://scripts/units/decoy.gd")
	for boon: BoonData in Database.table("boons").values():
		if boon.classes.has(data.id) and boon.effect and boon.mods.is_empty() and not boon.effect in [&"combo_wave", &"parry_nova", &"riposte"]:
			check("효과 구현 있음: " + boon.display_name, sources.contains('&"%s"' % boon.effect))
		if boon.skill and boon.classes.has(data.id):
			check("강화 대상 스킬 있음: " + boon.display_name, data.skills.any(func(s: SkillData) -> bool: return s.id == boon.skill))


func test_loadouts() -> void:
	print("[직업별 장비]")
	var mine := Profile.class_id
	var weapon: String = Profile.equipped.weapon.base
	var other := &"knight" if mine != &"knight" else &"mage"
	Profile.select_class(other)
	check("직업마다 장비를 따로 보관", Profile.equipped.weapon.base != weapon)
	var foreign := ItemFactory.create(StringName(weapon), 1, RandomNumberGenerator.new())
	Profile.bag.append(foreign)
	Profile.equip(foreign)
	check("다른 직업 무기는 장착 불가", Profile.equipped.weapon.base != weapon and Profile.bag.has(foreign))
	Profile.bag.erase(foreign)
	Profile.select_class(mine)
	Profile.save()
	Profile.load_from_disk()
	check("저장 후 불러와도 직업과 장비 유지", Profile.class_id == mine and Profile.equipped.weapon.base == weapon)
	var rolls := range(60).map(func(i: int) -> Dictionary:
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		return ItemFactory.roll(rng, 0.0))
	check("전리품은 쓸 수 있는 것만", rolls.all(func(item: Dictionary) -> bool: return Profile.can_equip(item)))


func test_basic_combo() -> void:
	print("[기본 공격]")
	await _dummies([Vector3(0, 0, 1.7)])
	var combo := _player.class_data.combo
	for i in combo.size():
		var before := _foes[0].health
		_foes[0].global_position = _player.global_position + Vector3(0, 0, 1.7)
		await _tap_attack()
		await ticks(6)
		check("%d타 명중 (%s)" % [i + 1, combo[i].id], _foes[0].health < before)
	var info := DamageInfo.from_attack(combo[0], _player, _foes[0].global_position)
	check("피해 공식 = 공격력 × 배율", absf(info.amount / (_player.attack_power * combo[0].damage_mult * _player.outgoing_multiplier()) - 1.0) <= 0.11 or info.is_crit, info.amount)


func test_animations() -> void:
	print("[애니메이션]")
	var anim := _player.visual._anim
	var data := _player.class_data
	var need: Array[StringName] = [data.idle_anim, data.walk_anim, data.run_anim, data.dodge_anim, &"m/hurt_a", &"m/hurt_b", &"Death_A"]
	for attack in data.combo:
		need.append(attack.anim)
	need.append(data.secondary.anim)
	for skill in data.skills:
		need.append(skill.attack.anim)
	var missing := need.filter(func(id: StringName) -> bool: return not anim.has_animation(id))
	check("모든 동작이 실제 골격 애니메이션 (%d개)" % need.size(), missing.is_empty(), missing)
	await _dummies([Vector3(0, 0, 9)])
	_player.input.move = Vector3.RIGHT
	await ticks(12)
	check("이동 중 달리기", anim.current_animation == data.run_anim)
	_player.input.move = Vector3.ZERO
	await ticks(12)
	check("멈추면 대기", anim.current_animation == data.idle_anim)
	_player.input.dodge_pressed = true
	await ticks(1)
	_player.input.dodge_pressed = false
	await ticks(1)
	check("회피 동작", _player.state == Player.State.DODGE and anim.current_animation == data.dodge_anim)
	await ticks(40)
	var blow := _incoming(5.0)
	blow.poise_damage = 60.0
	_player.receive_hit(blow)
	await ticks(1)
	check("피격 동작", _player.state == Player.State.HURT and anim.current_animation == &"m/hurt_a")
	await ticks(40)


func test_every_skill() -> void:
	print("[스킬 발동]")
	Run.level = 5
	for i in 4:
		var skill := _player.class_data.skills[i]
		_boons({})
		await _dummies([Vector3(0, 0, 2.2), Vector3(1.4, 0, 2.6)])
		_player.kit.value = _player.kit.maximum
		_player.health = _player.max_health * 0.5
		var hp := _player.health
		var power := _player.kit.value
		_player.input.skill_pressed = i
		await ticks(1)
		_player.input.skill_pressed = -1
		check("%s: 비용과 대기시간" % skill.display_name, _player._skill == skill and _player.cooldowns[i] > 0.0 and (skill.resource_cost == 0.0 or _player.kit.value < power - skill.resource_cost + 2.0))
		await ticks(150)
		var hurt := _lost(_foes[0]) + _lost(_foes[1])
		match skill.kind:
			SkillData.Kind.WARCRY:
				check("  회복", _player.health > hp)
			SkillData.Kind.HEAL:
				check("  회복 %d" % roundi(_player.health - hp), _player.health > hp + _player.max_health * 0.14)
			SkillData.Kind.BUFF:
				check("  강화 상태와 체력 대가", _player.buffs.has(skill.id) and _player.haste() > 1.2)
			SkillData.Kind.DECOY:
				check("  분신 생성과 강화", not get_tree().get_nodes_in_group(&"decoys").is_empty() and _player.buffs.has(skill.id))
			_:
				check("  피해 %d" % roundi(hurt), hurt > 0.0)
	Run.level = 1
	_player.refresh_stats()
	await _dummies([Vector3(0, 0, 2.2)])
	_player.kit.value = _player.kit.maximum
	await _cast(3, 2)
	check("레벨 1에서 4번째 스킬은 잠김", _player.cooldowns[3] == 0.0)
	var costly := -1
	for i in 2:
		if _player.class_data.skills[i].resource_cost > 0.0:
			costly = i
	if costly >= 0:
		await _dummies([Vector3(0, 0, 2.2)])
		_player.kit.value = 0.0
		_player.kit.set_process(false)
		await _cast(costly, 2)
		check("자원이 없으면 발동하지 않음", _player.cooldowns[costly] == 0.0)


func test_cooldowns() -> void:
	print("[재사용 대기시간]")
	_boons({})
	await _dummies([Vector3(0, 0, 9)])
	_player.kit.value = _player.kit.maximum
	var skill := _player.class_data.skills[0]
	_player.input.skill_pressed = 0
	await ticks(1)
	_player.input.skill_pressed = -1
	var frames := 0
	while _player.cooldowns[0] > 0.0 and frames < 2000:
		await ticks(1)
		frames += 1
	check("%s %.1f초 = 실측 %.2f초" % [skill.display_name, skill.cooldown, frames / 60.0], absf(frames / 60.0 - _player.skill_cooldown(0)) < 0.1)


func test_interrupt() -> void:
	print("[시전 끊김]")
	await _dummies([Vector3(0, 0, 9)])
	_player.kit.value = _player.kit.maximum
	var skill := _player.class_data.skills[1]
	await _cast(1, 2)
	var blow := _incoming(5.0)
	blow.poise_damage = 60.0
	_player._iframes = 0.0
	_player.receive_hit(blow)
	check("%s 시전이 끊기면 대기시간 1초" % skill.display_name, _player.state == Player.State.HURT and _player.cooldowns[1] <= Player.INTERRUPT_COOLDOWN)
	await ticks(40)


func test_ranks() -> void:
	print("[스킬 강화]")
	for boon: BoonData in Database.table("boons").values():
		if not boon.skill or not boon.classes.has(_player.class_data.id):
			continue
		var i := _index(boon.skill)
		_boons({})
		var skill := _player.class_data.skills[i]
		var base := _player.skill_cooldown(i)
		_boons({boon.id: 2})
		check("%s 2단계: 피해 +50%%, 대기 -16%%" % skill.display_name, is_equal_approx(skill.scaled_attack(_player.skill_ranks[skill.id]).damage_mult, skill.attack.damage_mult * 1.5) and is_equal_approx(_player.skill_cooldown(i), base * 0.84))
	_boons({})


func test_builds() -> void:
	print("[빌드 완성]")
	for build in _player.class_data.builds:
		# 등급마다 시너지를 당기는 힘이 다르다. 낮은 등급부터 모아 셋을 채운다.
		var pool := Database.table("boons").values().filter(func(b: BoonData) -> bool: return b.tags.has(build.id) and b.classes.has(_player.class_data.id) and b.effect)
		pool.sort_custom(func(a: BoonData, b: BoonData) -> bool: return a.tier < b.tier)
		var picks := {}
		var two := {}
		for boon: BoonData in pool:
			if build.count(picks) >= 3:
				break
			two = picks.duplicate()
			picks[boon.id] = 1
		_boons(two)
		var before := _player.active_builds.has(build.id)
		_boons(picks)
		check("%s: 3개째에 발동 (%s)" % [build.display_name, build.bonus_text()], not before and _player.active_builds.has(build.id))
		for key: StringName in build.bonus:
			check("  보너스가 능력치에 반영: " + key, _player.stat(key) >= build.bonus[key] - 0.001)
	_boons({})
	# 선택지는 직업 전용이 많되, 공용도 섞인다.
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var own := 0
	var total := 0
	for i in 200:
		for boon in Fate.deal({}, {}, _player.class_data.id, rng, 5):
			# 일반 등급은 모든 직업이 함께 쓰는 능력치뿐이다.
			total += 1 if boon.tier else 0
			own += 1 if boon.classes else 0
			if boon.classes and not boon.classes.has(_player.class_data.id):
				check("다른 직업 능력이 나옴", false)
	check("고급 이상 가운데 직업 전용 %d%%" % (own * 100 / total), own > total * 0.38 and own < total * 0.9)


## 화면에 적힌 능력치와 실제 계산에 쓰는 값이 같은지.
func test_stats_shown() -> void:
	print("[UI 능력치]")
	_boons({&"might": 1})
	var data := _player.class_data
	var lines := "\n".join(_player.stat_table().map(func(l: Array) -> String: return "%s  %s" % [l[0], l[1]]))
	check("체력/공격력/방어력 표시 일치", lines.contains("최대 체력  %d" % roundi(_player.max_health)) and lines.contains("공격력  %d" % roundi(_player.attack_power)) and lines.contains("방어력  %d" % roundi(_player.defense)))
	var expected: float = (data.attack_power + ItemFactory.mods(Profile.equipped.weapon).get(&"attack", 0.0)) * (1.0 + Database.boon(&"might").mods[&"attack_pct"])
	check("공격력 = (기본 + 장비) × 능력", absf(_player.attack_power - expected) < 0.01, [_player.attack_power, expected])
	_boons({})


## 거점의 직업의 제단: 실제 버튼을 눌러 다른 직업으로 바꾼다.
func test_hub_switch() -> void:
	print("[거점에서 직업 변경]")
	var target := &"mage" if Profile.class_id == &"knight" else &"knight"
	Router.go(Router.HUB)
	var hub := await _hub()
	hub._open_classes()
	await ticks(5)
	var menu: ClassMenu = hub.ui.modal
	check("모든 직업이 보임", menu._tabs.size() == Database.table("classes").size())
	for tab in menu._tabs:
		tab.pressed.emit()
		await ticks(1)
	for tab in menu._tabs:
		if tab.get_meta(&"id") == target:
			tab.pressed.emit()
	(menu.find_child("Confirm", true, false) as Button).pressed.emit()
	await ticks(5)
	hub = await _hub()
	check("바꾼 직업으로 거점에 선다", hub.player.class_data.id == target and Profile.class_id == target)


func _hub() -> CampStage:
	for i in 600:
		if get_tree().current_scene is CampStage and not Router.busy:
			break
		await get_tree().process_frame
	return get_tree().current_scene


## 5.8.0에서 더한 직업 전설. 직업마다 전설이 셋 이상이어야 한다.
func test_legends() -> void:
	print("[전설 증강]")
	var own := Database.table("boons").values().filter(func(b: BoonData) -> bool: return b.classes.has(_player.class_data.id) and b.tier == BoonData.Tier.LEGENDARY)
	check("전설이 %d장" % own.size(), own.size() >= 3)
	Run.level = 5
	var kit := _player.kit
	var near := [Vector3(0, 0, 1.9)]
	match _player.class_data.id:
		&"knight":
			for on in 2:
				_boons({&"kn_return": 1} if on else {})
				await _dummies([Vector3(-0.7, 0, 1.6), Vector3(0, 0, 1.8), Vector3(0.7, 0, 1.6)])
				for charges: float in [0.0, 3.0]:
					kit.value = charges
					_player.input.guard_held = true
					await ticks(2)
					_player.input.attack_pressed = true
					await ticks(1)
					_player.input.attack_pressed = false
					_player.input.guard_held = false
					await ticks(60)
					check("돌아온 방패 %s, 반격력 %d을 실으면 %d 남음" % ["있음" if on else "없음", charges, kit.value], kit.value == (2.0 if on and charges else 0.0), kit.value)
		&"mage":
			var boom := func() -> void:
				kit.value = 100.0
				await _cast(0, 90)
			for before in 3:
				_boons({&"mg_twincast": 1})
				await _dummies([Vector3(0, 0, 4)])
				_player.crit_chance = 0.0
				kit.set("_twin", before)
				await boom.call()
				print("     %d번째 화염구 피해 %d" % [before + 1, _lost(_foes[0])])
				set_meta(StringName("cast%d" % before), _lost(_foes[0]))
			check("쌍둥이 별: 세 번째만 두 번 나간다", get_meta(&"cast2") > get_meta(&"cast0") * 1.7 and get_meta(&"cast1") < get_meta(&"cast0") * 1.2)
			check("한 번 더 나간 것은 세지 않는다", kit.get("_twin") == 0)
		&"rogue":
			for on in 2:
				_boons({&"rg_knives": 1} if on else {})
				await _dummies([Vector3(0, 0, -4)])
				kit.on_evade(null)
				await ticks(40)
				check("칼비 %s: 등 뒤의 적에게 %d, 출혈 %d" % ["있음" if on else "없음", _lost(_foes[0]), _foes[0].statuses.bleed_stacks], (_lost(_foes[0]) > _player.attack_power * 1.2 and _foes[0].statuses.bleed_stacks > 0) if on else _lost(_foes[0]) == 0.0)
		&"ranger":
			for on in 2:
				for full: float in [70.0, 100.0]:
					_boons({&"ra_focus": 1} if on else {})
					await _dummies([Vector3(0, 0, 3.5)])
					kit.value = full
					await _secondary(70)
					check("멈춘 숨 %s, 집중 %d → %d" % ["있음" if on else "없음", full, kit.value], kit.value >= 99.0 if on and full == 100.0 else kit.value < full - 15.0, kit.value)
		&"cleric":
			var ring := func() -> void:
				kit.value = 40.0
				await _secondary(110)
			var once: float = await _measure(ring, {}, near)
			var twice: float = await _measure(ring, {&"cl_bell": 1}, near)
			check("울리는 종 %d → %d" % [once, twice], twice > once * 1.45 and twice < once * 1.8)
		&"chainer":
			for power: float in [20.0, 100.0]:
				_boons({&"ch_orbit": 1})
				await _dummies([Vector3(0, 0, -2.6), Vector3(0, 0, 5.5)])
				_player.crit_chance = 0.0
				kit.value = power
				await ticks(122)
				var spun := _lost(_foes[0]) / _player.attack_power
				check("도는 사슬, 장력 %d: 2초에 공격력의 %d%%, 닿지 않는 적은 멀쩡" % [power, spun * 100.0], (spun > 1.3 and spun < 2.6 if power > 60.0 else spun == 0.0) and _lost(_foes[1]) == 0.0 and _count(OrbitChain) == (1 if power > 60.0 else 0), [_lost(_foes[1]), _count(OrbitChain)])
			kit.value = 0.0
			await ticks(40)
			check("장력이 풀리면 거둬들인다", _count(OrbitChain) == 0 and _count(ChainLine) == 0, [_count(OrbitChain), _count(ChainLine)])
		&"abyssal":
			_boons({&"ab_mirror": 1})
			await _dummies(near)
			_player.crit_chance = 0.0
			var hp := _player.health
			_player._iframes = 0.0
			_player.receive_hit(_incoming(30.0))
			var bare := hp - _player.health
			await ticks(2)
			check("응시당하지 않은 적은 그대로 때린다", _lost(_foes[0]) == 0.0 and bare > 0.0)
			_player.health = _player.max_health
			hp = _player.health
			kit.gaze(_foes[0], 5.0)
			_player._iframes = 0.0
			_player.receive_hit(_incoming(30.0))
			var held := hp - _player.health
			await ticks(3)
			check("마주 보는 심연: %.1f 대신 %.1f 받고 %.1f 돌려준다" % [bare, held, _lost(_foes[0])], absf(held / bare - 0.5) < 0.12 and _lost(_foes[0]) > held * 2.4)
			_boons({&"ab_tide": 1})
			await _dummies([Vector3(0, 0, 9)])
			kit.value = 80.0
			kit.set("_idle", -10.0)
			check("깊은 숨: 심도 80에도 더 아프지 않다", kit.taken_multiplier() == 1.0)
			_player.health = _player.max_health * 0.5
			hp = _player.health
			await ticks(185)
			check("3초에 최대 체력의 3%% (%.1f)" % (_player.health - hp), absf((_player.health - hp) / _player.max_health - 0.03) < 0.011)
		&"shade":
			for on in 2:
				_boons({&"sh_blink": 1} if on else {})
				await _dummies(near)
				var shade := Shade.rise(_player, _player.global_position + Vector3(0, 0, 4), 8.0, true)
				kit.shades.assign([shade])
				await _secondary(10)
				var swapped: float = kit.echo_power()
				await ticks(130)
				check("두 곳의 칼 %s: 바꾼 직후 %.1f, 2초 뒤 %.1f" % ["있음" if on else "없음", swapped, kit.echo_power()], is_equal_approx(swapped, 1.0 if on else 0.4) and is_equal_approx(kit.echo_power(), 0.4))
			for power: float in [20.0, 80.0]:
				_boons({&"sh_moonrise": 1})
				await _dummies([Vector3(0, 0, 1.7), Vector3(0, 0, 8.0)])
				kit.value = power
				await _tap_attack(3)
				await ticks(60)
				check("떠오르는 달, 어둠 %d: 멀리 있는 적에게 %d" % [power, _lost(_foes[1])], _lost(_foes[1]) > _player.attack_power * 0.8 if power > 60.0 else _lost(_foes[1]) == 0.0)
		&"warlock":
			for on in 2:
				_boons({&"wl_echo": 1} if on else {})
				await _dummies([Vector3(0, 0, 3)])
				kit.curse(_foes[0], 5)
				kit.value = 60.0
				await _secondary(20)
				check("되돌아온 저주 %s: 다섯 겹을 거두고 %d겹 남음" % ["있음" if on else "없음", kit.curses(_foes[0])], kit.curses(_foes[0]) == (2 if on else 0))
			_boons({&"wl_bloodpact": 1})
			await _dummies([Vector3(0, 0, 9)])
			await _cast(2, 1)
			for i in 60:
				if _player.shield > 0.0:
					break
				await ticks(1)
			check("피의 계약서: 낸 체력의 1.5배 보호막 (%.1f)" % _player.shield, absf(_player.shield / _player.max_health - 0.12) < 0.01)
			_player.health = 1.0
			_player.shield = 0.0
			_player.pay_health(50.0)
			check("낼 체력이 없으면 보호막도 없다", _player.shield == 0.0)
	Run.level = 1
	_boons({})


# --- 직업별 ---

func test_knight() -> void:
	print("[기사]")
	var foe := [Vector3(0, 0, 1.9)]
	var counter := func(charges: float) -> Callable:
		return func() -> void:
			_player.kit.value = charges
			_player.input.guard_held = true
			await ticks(2)
			_player.input.attack_pressed = true
			await ticks(1)
			_player.input.attack_pressed = false
			_player.input.guard_held = false
			await ticks(50)
	var weak: float = await _measure(counter.call(0.0), {}, foe)
	var strong: float = await _measure(counter.call(3.0), {}, foe)
	check("반격력 3 = 피해 %.1f배" % (strong / weak), strong > weak * 2.4)
	await _dummies(foe)
	_player.input.guard_held = true
	await ticks(30)
	_player.receive_hit(_incoming(8.0))
	check("방어하면 반격력 1", _player.kit.value == 1.0)
	_player.input.guard_held = false
	await ticks(40)
	_player.input.guard_held = true
	await ticks(3)
	_player.receive_hit(_incoming(8.0))
	check("완벽 방어하면 2 더", _player.kit.value == 3.0, _player.kit.value)
	_player.input.guard_held = false
	_boons({&"kn_aegis": 1, &"kn_fortress": 1, &"kn_counter": 1, &"kn_bastion": 1})
	await _dummies(foe)
	_player.input.guard_held = true
	await ticks(30)
	var stamina := _player.stamina
	_player.receive_hit(_incoming(10.0))
	check("철벽: 방어 기력 30%% 감소 (%.1f)" % (stamina - _player.stamina), absf(stamina - _player.stamina - 10.0 * Player.GUARD_COST_RATIO * 0.7) < 1.0)
	check("수호 방패: 보호막 %d" % _player.shield, _player.shield > _player.max_health * 0.07)
	check("요새: 보호막 중 공방 상승", is_equal_approx(_player.kit.damage_multiplier(), 1.2) and is_equal_approx(_player.kit.taken_multiplier(), 0.75))
	_player.input.guard_held = false
	await ticks(40)
	_player.input.guard_held = true
	await ticks(3)
	_player.receive_hit(_incoming(8.0))
	check("되받아치기: 최대 4, 완벽 방어로 가득", _player.kit.value == 4.0, _player.kit.value)
	_player.input.guard_held = false
	await _squire_checks()
	var wide := [Vector3(0, 0, 1.9), Vector3(0, 0, -2.2)]
	var plain: float = await _measure(counter.call(3.0), {}, wide)
	var judged: float = await _measure(counter.call(3.0), {&"kn_judge": 1}, wide)
	check("응징: 등 뒤까지 내리찍음", judged > plain * 1.2, [plain, judged])
	var charge := func() -> void: await _cast(0, 70)
	var bare: float = await _measure(charge, {}, foe)
	var shock: float = await _measure(charge, {&"kn_shock": 1}, foe)
	check("충격파 %d → %d" % [bare, shock], shock > bare)
	_boons({&"kn_breakthrough": 2})
	await _dummies(foe)
	await _cast(0, 1)
	var full := _player.cooldowns[0]
	await ticks(40)
	check("돌파: 맞히면 대기시간 추가 감소", _player.cooldowns[0] < full - 40 / 60.0 - 2.0, [full, _player.cooldowns[0]])
	_boons({&"kn_momentum": 1})
	await _dummies(foe)
	_player.input.dodge_pressed = true
	await ticks(1)
	_player.input.dodge_pressed = false
	check("기세: 회피 뒤 피해 +25%", is_equal_approx(_player.kit.damage_multiplier(), 1.25))


func test_mage() -> void:
	print("[마도사]")
	await _dummies([Vector3(0, 0, 4)])
	var kit := _player.kit
	kit.value = 20.0
	await ticks(60)
	check("마나 초당 7 회복", absf(kit.value - 27.0) < 0.3, kit.value)
	kit.value = 20.0
	await _tap_attack()
	await ticks(20)
	check("기본 공격이 맞으면 마나 추가", kit.value > 28.0 and _lost(_foes[0]) > 0.0, kit.value)
	kit.value = 50.0
	await _dummies([Vector3(0, 0, 2.4)])
	await _secondary()
	check("비전 파동이 밀쳐내고 마나를 쓴다", _lost(_foes[0]) > 0.0 and kit.value < 100.0)
	await _dummies([Vector3(0, 0, 4)])
	await _cast(0, 60)
	check("화염구가 불을 붙인다", _foes[0].statuses.is_burning())
	var storm := _player.class_data.skills[2]
	Run.level = 5
	await _dummies([Vector3(0, 0, 3), Vector3(1.5, 0, 3), Vector3(3, 0, 3), Vector3(-1.5, 0, 3), Vector3(-3, 0, 3)])
	await _cast(2, 40)
	check("%s가 다섯 모두에게" % storm.display_name, _foes.all(func(f: Enemy) -> bool: return _lost(f) > 0.0))
	# 빙결과 반응
	await _dummies([Vector3(0, 0, 2)])
	var foe := _foes[0]
	foe.statuses.add_chill(0.5)
	check("냉기 = 느려짐", foe.statuses.time_scale() < 0.8)
	foe.statuses.add_chill(0.6)
	check("가득 차면 빙결", foe.statuses.frozen and foe.statuses.time_scale() == 0.0)
	var fire := _player.class_data.skills[0].attack
	_player.crit_chance = 0.0
	var melted := _hit(foe, fire)
	var normal := _hit(foe, fire)
	check("융해: 언 적에게 화염 %.2f배" % (melted / normal), melted > normal * 1.3 and not foe.statuses.frozen)
	foe.statuses.consume_burn()
	_player.boon_effects.strike(foe, 1.0, AttackData.Element.LIGHTNING)
	var spark := foe.health
	_player.boon_effects.strike(foe, 1.0, AttackData.Element.LIGHTNING)
	var dry := spark - foe.health
	foe.statuses.burn(_player, 1.0, 3.0)
	spark = foe.health
	_player.boon_effects.strike(foe, 1.0, AttackData.Element.LIGHTNING)
	check("과전: 불타는 적에게 번개 %.2f배" % ((spark - foe.health) / dry), is_equal_approx((spark - foe.health) / dry, 1.3))
	foe.statuses.resists_control = true
	foe.statuses.add_chill(1.0)
	check("보스는 얼지 않음", not foe.statuses.frozen and foe.statuses.time_scale() > 0.7)
	# 능력
	var ball := func() -> void: await _cast(0, 60)
	var row := [Vector3(0, 0, 4), Vector3(2.9, 0, 4.4)]
	var a: float = await _measure(ball, {}, row)
	var b: float = await _measure(ball, {&"mg_blast": 2}, row)
	check("폭렬 %d → %d" % [a, b], b > a * 1.3)
	var fan := [Vector3(0, 0, 4), Vector3(3.3, 0, 3), Vector3(-3.3, 0, 3)]
	a = await _measure(ball, {}, fan)
	b = await _measure(ball, {&"mg_inferno": 1}, fan)
	check("업화 세 갈래 %d → %d" % [a, b], b > a)
	_boons({&"mg_combust": 1})
	await _dummies([Vector3(0, 0, 2)])
	_player.crit_chance = 0.0
	var first := _hit(_foes[0], fire)
	var second := _hit(_foes[0], fire)
	check("연소: 두 번째 화염이 더 아픔 %d → %d" % [first, second], second > first * 1.2)
	_boons({&"mg_frost": 1})
	await _dummies([Vector3(0, 0, 2)])
	_hit(_foes[0], _player.class_data.combo[0])
	check("서리 손길: 기본 공격이 냉기", _foes[0].statuses.chill > 0.1)
	_boons({&"mg_shatter": 1})
	await _dummies([Vector3(0, 0, 2), Vector3(1.5, 0, 2)])
	_foes[0].statuses.add_chill(1.0)
	_foes[0].health = 1.0
	_hit(_foes[0], _player.class_data.combo[0])
	await ticks(4)
	check("분쇄: 언 적이 죽으며 터짐", _lost(_foes[1]) > 0.0)
	_boons({&"mg_icearmor": 1})
	await _dummies([Vector3(0, 0, 2)])
	await _cast(1, 5)
	check("얼음 갑옷 보호막 %d" % _player.shield, _player.shield > _player.max_health * 0.15)
	_boons({&"mg_static": 1, &"mg_overload": 1})
	await _dummies([Vector3(0, 0, 2), Vector3(1.5, 0, 2)])
	for i in 4:
		_hit(_foes[0], _player.class_data.combo[0])
	check("정전기: 네 번째에 번개", _lost(_foes[1]) > 0.0)
	check("과부하: 공격 속도 상승", _player.haste() >= 1.19, _player.haste())
	_boons({&"mg_conduct": 1})
	check("전도체: 두 명 더", _player.kit.call(&"chain_bonus") == 2)


func test_abyssal() -> void:
	print("[심연술사]")
	var kit := _player.kit
	var ring := [Vector3(0, 0, 4), Vector3(2.6, 0, 5), Vector3(-2.6, 0, 5)]
	await _dummies([Vector3(0, 0, 4)])
	await _tap_attack(3)
	await ticks(40)
	check("맞힐 때마다 심도", kit.value >= 15.0, kit.value)
	kit.value = 100.0
	check("심도 100이면 피해 +35%%, 받는 피해 +10%%", is_equal_approx(kit.damage_multiplier(), 1.35) and is_equal_approx(kit.taken_multiplier(), 1.1))
	await ticks(320)
	check("쉬면 떠오름", kit.value < 90.0, kit.value)
	await _dummies(ring)
	check("심도 없이는 손아귀 불가", not kit.can_secondary())
	kit.value = 50.0
	_player.input.aim_point = _player.global_position + Vector3(0, 0, 5)
	for foe in _foes:
		foe.set_physics_process(true)
		foe.statuses.held_left = 9.0
	var wide := _foes[1].global_position.distance_to(_foes[2].global_position)
	await _secondary(50)
	var tight := _foes[1].global_position.distance_to(_foes[2].global_position)
	check("손아귀가 끌어모음 %.1fm → %.1fm" % [wide, tight], tight < wide * 0.5 and _lost(_foes[1]) > 0.0 and kit.value < 40.0)
	await _dummies([Vector3(0, 0, 4)])
	for i in 3:
		_player.cooldowns.fill(0.0)
		_player.stamina = 100.0
		await _cast(0, 50)
	check("촉수는 둘까지", _count(Tentacle) == 2, _count(Tentacle))
	_boons({&"ab_swarm": 1})
	_player.cooldowns.fill(0.0)
	await _cast(0, 50)
	check("늘어나는 팔: 셋", _count(Tentacle) == 3, _count(Tentacle))
	_boons({})
	await _dummies([Vector3(0, 0, 4)])
	await _cast(0, 60)
	var early := _lost(_foes[0])
	await ticks(180)
	check("촉수가 혼자 계속 때림 %d → %d" % [early, _lost(_foes[0])], _lost(_foes[0]) > early * 2.0 and early > 0.0)
	await ticks(360)
	check("8초 뒤 사라짐", _count(Tentacle) == 0)
	Run.level = 5
	var cut := _player.class_data.combo[0]
	await _dummies([Vector3(0, 0, 4)])
	var plain := _hit(_foes[0], cut)
	await _cast(2, 60)
	kit.value = 0.0
	check("심연의 눈이 응시를 새김", kit.is_gazed(_foes[0]) and _lost(_foes[0]) > plain)
	var seen := 0.0
	var free := 0.0
	for i in 12:
		kit.value = 0.0
		seen += _hit(_foes[0], cut)
	kit._gazed.clear()
	for i in 12:
		kit.value = 0.0
		free += _hit(_foes[0], cut)
	check("응시당하면 더 다침 x%.2f" % (seen / free), seen > free * 1.05)
	await _dummies(ring)
	for foe in _foes:
		foe.set_physics_process(true)
		foe.statuses.held_left = 9.0
	_player.input.aim_point = _player.global_position + Vector3(0, 0, 5)
	await _cast(3, 200)
	var held := _foes[1].global_position.distance_to(_foes[2].global_position)
	var drained := _lost(_foes[0])
	await ticks(110)
	check("해구가 빨아들이고 터짐 %.1fm, %d → %d" % [held, drained, _lost(_foes[0])], held < 3.0 and drained > 0.0 and _lost(_foes[0]) > drained * 2.0)
	Run.level = 1
	var tap := func() -> void:
		await _tap_attack(3)
		await ticks(40)
	var near := [Vector3(0, 0, 4)]
	var deep := func() -> void:
		_player.kit.value = 80.0
		await tap.call()
	# 피해에는 무작위 폭이 있어 한 번으로는 갈리지 않는다. 세 번씩 재어 평균한다.
	var r := [0.0, 0.0]
	for i in 3:
		r[0] += await _measure(deep, {}, near) / 3.0
		r[1] += await _measure(deep, {&"ab_crush": 1}, near) / 3.0
	check("으스러지는 물 %d → %d" % r, r[1] > r[0] * 1.08 and _foes[0].statuses.chill > 0.0)
	var pull := func() -> void:
		_player.kit.value = 50.0
		_player.input.aim_point = _player.global_position + Vector3(0, 0, 4)
		await _secondary(70)
	r = [await _measure(pull, {}, near), await _measure(pull, {&"ab_implode": 1}, near)]
	check("안으로 터짐 %d → %d" % r, r[1] > r[0] * 1.6)
	_boons({&"ab_deep": 2})
	await ticks(2)
	check("더 깊은 곳: 최대 심도 160", kit.maximum == 160.0)
	_boons({&"ab_glare": 2})
	await _dummies(near)
	_player.crit_chance = 0.0
	kit.gaze(_foes[0], 9.0)
	var sharp := 0
	for i in 60:
		var info := DamageInfo.from_attack(cut, _player, _foes[0].global_position)
		_player.prepare_hit(info, _foes[0])
		sharp += 1 if info.is_crit else 0
	check("꿰뚫는 눈: 치명타 %d/60" % sharp, sharp > 6 and sharp < 34)
	_boons({&"ab_mark": 1})
	await _dummies(near)
	for i in 4:
		_hit(_foes[0], cut)
	check("눈꺼풀 문신: 네 번째에 응시", kit.is_gazed(_foes[0]))
	_boons({&"ab_feed": 2})
	await _dummies(near)
	_player.health = _player.max_health * 0.5
	var hp := _player.health
	await _cast(0, 120)
	check("나눠 먹기: 촉수가 때리면 회복", _player.health > hp + _player.max_health * 0.01)
	var lash := func() -> void: await _cast(0, 300)
	r = [await _measure(lash, {}, near), await _measure(lash, {&"ab_reach": 2}, near)]
	check("긴 팔 %d → %d" % r, r[1] > r[0] * 1.12)
	Run.level = 3
	var stare := func() -> void: await _cast(2, 560)
	r = [await _measure(stare, {}, near), await _measure(stare, {&"ab_wide": 1}, near)]
	check("감기지 않는 눈 %d → %d" % r, r[1] > r[0] * 1.6)
	Run.level = 1


func _count(kind: Variant) -> int:
	return _stage.get_children().filter(func(n: Node) -> bool: return is_instance_of(n, kind) and not n.is_queued_for_deletion()).size()


func test_shade() -> void:
	print("[그림자기사]")
	var kit := _player.kit
	var near := [Vector3(0, 0, 1.7)]
	var both := [Vector3(0, 0, 1.7), Vector3(0, 0, 6.5)]
	await _dummies(near)
	await _tap_attack(2)
	await ticks(10)
	check("칼질마다 어둠", kit.value >= 14.0, kit.value)
	await _dummies(near)
	check("어둠이 없으면 부르지 못함", not kit.can_secondary())
	var aim := func(z: float) -> void: _player.input.aim_point = _player.global_position + Vector3(0, 0, z)
	await _dummies(both)
	kit.value = 50.0
	aim.call(6.5)
	await _secondary(30)
	check("그림자가 조준한 곳에 서서 벰", _count(Shade) == 1 and kit.value == 25.0 and _lost(_foes[1]) > 0.0 and _lost(_foes[0]) == 0.0, [_count(Shade), kit.value, _lost(_foes[1]), _lost(_foes[0])])
	var before := _lost(_foes[1])
	var mine := _lost(_foes[0])
	# 치명타가 한쪽에만 터지면 비율을 견줄 수 없다.
	_player.crit_chance = 0.0
	aim.call(1.7)
	await _tap_attack(1)
	await ticks(30)
	var echo := _lost(_foes[1]) - before
	mine = _lost(_foes[0]) - mine
	check("내 칼질 %d을 그림자가 %d로 되풀이" % [mine, echo], echo > mine * 0.25 and echo < mine * 0.9)
	var here := _player.global_position
	var there: Vector3 = kit.partner().global_position
	var power := kit.value
	await _secondary(20)
	check("자리 바꾸기", _player.global_position.distance_to(there) < 0.8 and kit.partner().global_position.distance_to(here) < 0.8 and kit.value >= power)
	_player.global_position = here
	await ticks(480)
	check("시간이 지나면 사라짐", _count(Shade) == 0)
	# 스킬도 함께
	Run.level = 5
	for i: int in [0, 1, 3]:
		await _dummies([Vector3(0, 0, 2.2), Vector3(0, 0, 7.4)])
		kit.value = 60.0
		aim.call(6.5)
		_player.input.aim_point += Vector3(1.2, 0, 0)
		var shade := Shade.rise(_player, _player.global_position + Vector3(0, 0, 6.2), 8.0, true)
		kit.shades.assign([shade])
		var health := _foes[1].health
		_foes[0].global_position = _player.global_position + Vector3(0, 0, -2.2)
		_player.input.aim_point = _foes[0].global_position
		await _cast(i, 90)
		check("그림자도 %s" % _player.class_data.skills[i].display_name, _foes[1].health < health and _lost(_foes[0]) > 0.0)
		for left in kit.shades:
			if is_instance_valid(left):
				left.queue_free()
	await _dummies(near)
	await _cast(2, 30)
	check("월식 갑주: 보호막과 속도", _player.shield > _player.max_health * 0.18 and _player.buffs.has(&"eclipse_mail") and _count(Shade) == 0)
	var mail := func() -> void:
		await _cast(2, 30)
		_player.shield = 0.0
		await ticks(20)
	var r := [await _measure(mail, {}, near), await _measure(mail, {&"sh_umbra": 1}, near)]
	check("본그림자 %d → %d" % r, r[1] > r[0] * 1.8)
	var fall := func() -> void: await _cast(3, 100)
	# 피해마다 주사위가 굴러가므로 세 번을 더해 견준다.
	r = [0.0, 0.0]
	for i in 3:
		r[0] += await _measure(fall, {}, near)
		r[1] += await _measure(fall, {&"sh_fall": 1}, near)
	check("떨어지는 달 %d → %d, 어둠 환급" % r, r[1] > r[0] * 1.15 and kit.value >= 40.0)
	Run.level = 1
	var swing := func() -> void:
		_player.kit.value = 75.0
		await _tap_attack(3)
		await ticks(30)
	r = [0.0, 0.0]
	for i in 3:
		r[0] += await _measure(swing, {}, near)
		r[1] += await _measure(swing, {&"sh_moon": 1}, near)
	check("차오르는 달 %d → %d" % r, r[1] > r[0] * 1.08)
	var duet := func() -> void:
		_player.kit.shades.assign([Shade.rise(_player, _player.global_position + Vector3(1.6, 0, 1.6), 8.0, true)])
		await _tap_attack(3)
		await ticks(30)
	r = [await _measure(duet, {}, near), await _measure(duet, {&"sh_echo": 2}, near)]
	check("짙은 메아리 %d → %d" % r, r[1] > r[0] * 1.05)
	_boons({&"sh_second": 1})
	await _dummies(near)
	kit.value = 50.0
	aim.call(3.0)
	await _secondary(20)
	check("두 번째 그림자", _count(Shade) == 2)
	_boons({&"sh_linger": 1})
	await _dummies(near)
	var rusher := Shade.rise(_player, _player.global_position + Vector3(0, 0, 4), 8.0, true)
	var rush: SkillData = _player.class_data.skills[0]
	rusher.perform(rush.attack, rush, 0.0)
	await ticks(3)
	rusher.perform(_player.class_data.combo[0], null, 0.1)
	await ticks(20)
	check("그림자: 돌진하다 칼질로 바뀌어도 멀쩡하다", is_instance_valid(rusher) and rusher._dash <= 0.0 and rusher._delay < 0.0, rusher._dash)
	rusher.queue_free()
	kit.shades.assign([Shade.rise(_player, _foes[0].global_position, 0.1, true)])
	await ticks(30)
	check("질긴 그림자: 사라지며 터짐", _lost(_foes[0]) > _player.attack_power)
	_boons({&"sh_feast": 2, &"sh_hunger": 1})
	await _dummies(near)
	_player.health = _player.max_health * 0.4
	var hp := _player.health
	await _tap_attack(2)
	check("어둠의 식탁: 베면 회복", _player.health > hp)
	hp = _player.health
	kit.value = 0.0
	_foes[0].health = 1.0
	_hit(_foes[0], _player.class_data.combo[0])
	check("끝없는 허기: 처치하면 회복과 어둠", _player.health > hp + _player.max_health * 0.02 and kit.value >= 24.0, kit.value)
	_boons({&"sh_veil": 1})
	await _dummies(both)
	kit.shades.assign([Shade.rise(_player, _player.global_position + Vector3(0, 0, 4), 8.0, true)])
	await ticks(2)
	_player.shield = 0.0
	await _secondary(15)
	check("그림자 장막", _player.shield > _player.max_health * 0.05, _player.shield)


func test_rogue() -> void:
	print("[도적]")
	var near := [Vector3(0, 0, 1.6)]
	await _dummies(near)
	var kit := _player.kit
	await _tap_attack(2)
	await ticks(4)
	check("타격마다 연계", kit.value >= 2.0, kit.value)
	check("연계만큼 공격 속도", _player.haste() > 1.07)
	kit.value = 5.0
	var stab := func(points: float) -> Callable:
		return func() -> void:
			_player.kit.value = points
			await _secondary()
	var light: float = await _measure(stab.call(1.0), {}, near, false)
	var heavy: float = await _measure(stab.call(5.0), {}, near, false)
	check("급소 찌르기: 연계 5가 1보다 %.1f배" % (heavy / light), heavy > light * 2.0 and kit.value == 0.0)
	await _dummies(near)
	kit.value = 3.0
	await ticks(320)
	check("쉬면 흩어짐", kit.value < 3.0)
	await _dummies([Vector3(0, 0, 4)])
	_player.input.dodge_pressed = true
	await ticks(1)
	_player.input.dodge_pressed = false
	await ticks(2)
	_player.receive_hit(_incoming(20.0))
	_player.receive_hit(_incoming(20.0))
	check("흘려내면 연계 2 (한 번만)", kit.value == 2.0 and _player.health == _player.max_health, kit.value)
	await _dummies([Vector3(0, 0, 3)])
	var from := _player.global_position.z
	await _cast(0, 40)
	check("그림자 습격이 적을 지나쳐 벤다", _player.global_position.z > _foes[0].global_position.z and _lost(_foes[0]) > 0.0, _player.global_position.z - from)
	await _dummies([Vector3(0, 0, 3), Vector3(2, 0, 2.4)])
	await _cast(1, 50)
	check("칼날 부채가 출혈", _foes[0].statuses.bleed_stacks > 0 and _foes[1].statuses.bleed_stacks > 0)
	Run.level = 3
	await _dummies([Vector3(0, 0, 3)])
	await _cast(2, 20)
	_foes[0].set_physics_process(true)
	_player.input.move = Vector3.BACK * -1.0
	await ticks(50)
	_player.input.move = Vector3.ZERO
	check("적이 분신을 노린다", _foes[0]._target is Decoy)
	Run.level = 1
	var cut := _player.class_data.combo[0]
	_boons({&"rg_assassin": 1})
	await _dummies(near)
	_player.crit_chance = 0.0
	var opener := _hit(_foes[0], cut)
	_foes[0].health = _foes[0].max_health * 0.5
	_foes[0].face_direction(-_player.forward())
	kit.value = 0.0
	var later := _hit(_foes[0], cut)
	check("암살: 멀쩡한 적에게 %.1f배" % (opener / later), opener > later * 1.7)
	_foes[0].face_direction(_player.forward())
	kit.value = 0.0
	check("암살: 등 뒤도", _hit(_foes[0], cut) > later * 1.7)
	_boons({&"rg_execute": 1})
	await _dummies(near)
	_foes[0].health = 1.0
	kit.value = 5.0
	await _secondary()
	check("처형: 연계 3 돌려받음", kit.value >= 3.0, kit.value)
	_boons({&"rg_assassin": 1, &"rg_shadow": 1})
	await _dummies(near)
	_player.cooldowns[0] = 5.0
	_foes[0].health = 1.0
	_hit(_foes[0], cut)
	check("그림자 사냥: 처치하면 초기화", _player.cooldowns[0] == 0.0)
	_boons({&"rg_serrate": 1, &"rg_scent": 1})
	await _dummies(near)
	_player.health = 40.0
	_hit(_foes[0], cut)
	_hit(_foes[0], cut)
	check("톱니 칼날 출혈 2, 피 냄새 회복", _foes[0].statuses.bleed_stacks == 2 and _player.health > 40.0)
	var before := _foes[0].health
	for i in 60:
		_foes[0]._tick_status(1.0 / 60.0)
	check("출혈 지속 피해", _foes[0].health < before)
	_boons({&"rg_serrate": 1, &"rg_hemorrhage": 1})
	await _dummies([Vector3(0, 0, 1.6), Vector3(1.4, 0, 1.6)])
	for i in 6:
		_hit(_foes[0], cut)
	await ticks(3)
	check("과다출혈: 옆까지 터짐", _lost(_foes[1]) > 0.0)
	_boons({&"rg_afterimage": 1, &"rg_blade": 1, &"rg_elusive": 1})
	await _dummies([Vector3(0, 0, 1.6)])
	check("무영: 회피 비용 감소", is_equal_approx(kit.dodge_cost_multiplier(), 0.7))
	kit.on_evade(null)
	await ticks(1)
	check("잔상: 분신", get_tree().get_nodes_in_group(&"decoys").size() == 1)
	(get_tree().get_first_node_in_group(&"decoys") as Decoy)._vanish()
	await ticks(4)
	check("환영 칼날: 사라지며 폭발", _lost(_foes[0]) > 0.0 and _foes[0].statuses.bleed_stacks > 0)


func test_ranger() -> void:
	print("[사냥꾼]")
	var kit := _player.kit
	await _dummies([Vector3(0, 0, 8)])
	await ticks(60)
	check("거리를 지키면 집중", kit.value > 6.0, kit.value)
	kit.value = 60.0
	check("50 이상이면 피해 +15%", is_equal_approx(_player.outgoing_multiplier(), 1.15))
	_player.receive_hit(_incoming(5.0))
	check("맞으면 25 잃음", absf(kit.value - 35.0) < 0.5, kit.value)
	var line := [Vector3(0, 0, 4), Vector3(0, 0, 6), Vector3(0, 0, 8)]
	await _dummies(line)
	kit.value = 50.0
	await _secondary(70)
	check("조준 사격이 셋을 관통", _foes.all(func(f: Enemy) -> bool: return _lost(f) > 0.0))
	await _dummies([Vector3(0, 0, 4)])
	_player.input.aim_point = _player.global_position + Vector3(0, 0, 4)
	await _cast(1, 70)
	check("덫이 묶는다", _foes[0].statuses.is_held())
	_player.crit_chance = 0.0
	var held := _hit(_foes[0], _player.class_data.secondary)
	_foes[0].statuses.held_left = 0.0
	var free := _hit(_foes[0], _player.class_data.secondary)
	check("묶인 적은 조준 사격이 치명타", held > free * 1.4)
	Run.level = 3
	await _dummies([Vector3(0, 0, 5)])
	await _cast(2, 150)
	check("늑대가 문다", get_tree().get_nodes_in_group(&"companions").size() == 1 and _lost(_foes[0]) > 0.0)
	Run.level = 1
	var shoot := func() -> void:
		await _tap_attack(3)
		await ticks(30)
	var a: float = await _measure(shoot, {}, line)
	var b: float = await _measure(shoot, {&"ra_pierce": 2}, line)
	check("관통 화살 %d → %d" % [a, b], b > a * 2.0)
	var spread := [Vector3(0, 0, 5), Vector3(1.8, 0, 5), Vector3(-1.8, 0, 5)]
	a = await _measure(shoot, {}, spread)
	b = await _measure(shoot, {&"ra_multi": 1}, spread)
	check("다중 사격 %d → %d" % [a, b], b > a * 1.3)
	b = await _measure(shoot, {&"ra_tip": 1}, spread)
	var c: float = await _measure(shoot, {&"ra_tip": 1, &"ra_cluster": 1}, spread)
	check("폭발 촉 %d, 확산탄 %d" % [b, c], b > a * 1.2 and c > b)
	var boom := func() -> void: await _cast(0, 70)
	a = await _measure(boom, {}, spread)
	b = await _measure(boom, {&"ra_powder": 2}, spread)
	check("화약 전문가 %d → %d" % [a, b], b > a * 1.3)
	_boons({&"ra_sniper": 1})
	await _dummies([Vector3(0, 0, 9), Vector3(1.5, 0, 3)])
	_player.crit_chance = 0.0
	kit.value = 0.0
	check("저격수: 멀리 있는 적에게 더 아픔", _hit(_foes[0], _player.class_data.combo[0]) > _hit(_foes[1], _player.class_data.combo[0]) * 1.05)
	kit.value = 30.0
	check("저격수: 집중 28로 조준", kit.can_secondary())
	_boons({&"ra_pack": 1, &"ra_alpha": 1})
	await _dummies([Vector3(0, 0, 5)])
	await _cast(2, 30)
	check("무리의 유대 + 우두머리: 레벨 1에 두 마리", get_tree().get_nodes_in_group(&"companions").size() == 2)
	_boons({&"ra_mark": 1})
	await _dummies([Vector3(0, 0, 5)])
	_player.crit_chance = 0.0
	kit.value = 0.0
	var arrow := _player.class_data.combo[0]
	var plain := _hit(_foes[0], arrow)
	_hit(_foes[0], _player.class_data.secondary)
	kit.value = 0.0
	check("사냥 신호: 표식 뒤 더 아픔", _hit(_foes[0], arrow) > plain * 1.02 and kit.get("marked") == _foes[0])


func test_cleric() -> void:
	print("[성직자]")
	var near := [Vector3(0, 0, 1.8)]
	var kit := _player.kit
	await _dummies(near)
	await _tap_attack()
	await ticks(5)
	check("타격마다 신성력 6", kit.value == 6.0, kit.value)
	_player.crit_chance = 0.0
	var swing := _player.class_data.combo[0]
	var holy := _hit(_foes[0], swing)
	_foes[0].data = _foes[0].data.duplicate()
	_foes[0].data.undead = false
	var mortal := _hit(_foes[0], swing)
	check("언데드에게 %.2f배" % (holy / mortal), holy > mortal * 1.05)
	await _dummies([Vector3(0, 0, 2), Vector3(0, 0, -2)])
	kit.value = 40.0
	_player.health = 50.0
	await _secondary()
	check("심판의 고리: 앞뒤 피해 + 회복", _lost(_foes[0]) > 0.0 and _lost(_foes[1]) > 0.0 and _player.health > 55.0)
	await _dummies([Vector3(0, 0, 3), Vector3(0, 0, 5)])
	await _cast(0, 70)
	check("심판의 창 관통", _lost(_foes[0]) > 0.0 and _lost(_foes[1]) > 0.0)
	Run.level = 3
	await _dummies(near)
	_player.health = 50.0
	await _cast(2, 120)
	check("성역: 회복, 받는 피해 -30%, 장판 피해", _player.health > 51.0 and is_equal_approx(kit.taken_multiplier(), 0.7) and _lost(_foes[0]) > 0.0)
	_player.global_position += Vector3(0, 0, -8)
	check("벗어나면 효과 없음", is_equal_approx(kit.taken_multiplier(), 1.0))
	Run.level = 1
	_boons({&"cl_smite": 1})
	await _dummies([Vector3(0, 0, 1.8), Vector3(1.8, 0, 1.0)])
	_foes[1].global_position = _player.global_position + Vector3(2.2, 0, 2.2)
	await ticks(1)
	_hit(_foes[0], _player.class_data.combo.back())
	await ticks(3)
	check("강타의 빛: 옆까지", _lost(_foes[1]) > 0.0)
	_boons({&"cl_wrath": 1})
	await _dummies(near)
	_player.cooldowns[3] = 10.0
	_foes[0].health = 1.0
	_hit(_foes[0], swing)
	check("천벌의 고리: 신성력과 대기시간", kit.value >= 12.0 and _player.cooldowns[3] <= 7.6)
	_player.cooldowns.fill(0.0)
	_boons({&"cl_purge": 2})
	await _dummies(near)
	_player.crit_chance = 0.0
	check("정화: 언데드 피해 추가", _hit(_foes[0], swing) > holy * 1.1)
	_boons({&"cl_veil": 1, &"cl_martyr": 1})
	await _dummies(near)
	kit.value = 40.0
	await _secondary()
	check("빛의 장막 보호막 %d" % _player.shield, _player.shield > _player.max_health * 0.1)
	var before := _foes[0].health
	_player._iframes = 0.0
	_player.receive_hit(_incoming(40.0))
	await ticks(3)
	check("순교자의 방패: 깨지며 폭발", _player.shield == 0.0 and _foes[0].health < before)
	_boons({&"cl_spring": 1, &"cl_mercy": 1, &"cl_brim": 1})
	await _dummies(near)
	_player.health = 50.0
	await ticks(200)
	check("생명의 샘 회복 + 자비의 심판 피해", _player.health > 51.0 and _lost(_foes[0]) > 0.0)
	_player.health = _player.max_health
	_player.heal(20.0)
	check("충만: 넘친 회복이 보호막", _player.shield >= 19.0)
	_boons({&"cl_consecrate": 1})
	Run.level = 3
	await _dummies(near)
	await _cast(2, 40)
	var zone: SkillZone = kit.get("zone")
	check("축성: 성역이 넓어짐", is_instance_valid(zone) and zone._attack.aoe_radius > 4.7)
	Run.level = 1


func test_berserker() -> void:
	print("[광전사]")
	var near := [Vector3(0, 0, 2.0)]
	var kit := _player.kit
	await _dummies(near)
	await _tap_attack()
	await ticks(5)
	check("때리면 분노", kit.value >= 7.0, kit.value)
	var had := kit.value
	_player.receive_hit(_incoming(20.0))
	check("맞으면 분노", kit.value > had + 5.0)
	_player.health = _player.max_health
	kit.value = 100.0
	var mad := kit.damage_multiplier()
	kit.value = 0.0
	check("분노 100이면 피해 +38%", is_equal_approx(mad, 1.38) and is_equal_approx(kit.damage_multiplier(), 1.0))
	_player.health = _player.max_health * 0.25
	check("체력 25%면 피해 +30%", absf(kit.damage_multiplier() - 1.3) < 0.01, kit.damage_multiplier())
	await _dummies([Vector3(0, 0, 2.5), Vector3(0, 0, -2.5)])
	kit.value = 100.0
	await _secondary()
	check("분노 폭발: 주위를 치고 분노를 비움", _lost(_foes[0]) > 0.0 and _lost(_foes[1]) > 0.0 and kit.value == 0.0, kit.value)
	kit.value = 20.0
	check("분노 35 미만이면 못 씀", not kit.can_secondary())
	await _dummies([Vector3(0, 0, 6)])
	_player.input.aim_point = _foes[0].global_position
	await _cast(0, 60)
	check("도약 강타가 멀리 뛴다", _lost(_foes[0]) > 0.0)
	await _dummies(near)
	await _cast(1, 50)
	check("살점 찢기: 출혈 3", _foes[0].statuses.bleed_stacks == 3)
	Run.level = 3
	await _dummies(near)
	await _cast(2, 30)
	check("피의 갈증: 체력 10%를 낸다", absf(_player.health / _player.max_health - 0.9) < 0.02 and _player.haste() > 1.2)
	_player.health = 60.0
	var hew := _player.class_data.combo[0]
	_hit(_foes[0], hew)
	check("흡혈", _player.health > 60.5)
	Run.level = 1
	_boons({&"be_rip": 1, &"be_slaughter": 1})
	await _dummies([Vector3(0, 0, 2), Vector3(2, 0, 2)])
	_hit(_foes[0], hew)
	_hit(_foes[0], hew)
	_foes[0].health = 1.0
	_hit(_foes[0], hew)
	await ticks(1)
	check("찢어진 상처 + 학살: 출혈이 옮겨감", _foes[1].statuses.bleed_stacks >= 2)
	_boons({})
	await _dummies(near)
	_player.crit_chance = 0.0
	_foes[0].statuses.bleed(_player, 5)
	var base := _hit(_foes[0], hew)
	_boons({&"be_frenzy": 1})
	await _dummies(near)
	_player.crit_chance = 0.0
	_foes[0].statuses.bleed(_player, 5)
	check("피의 연타: 5중첩에 +30%", _hit(_foes[0], hew) > base * 1.05)
	_boons({&"be_fury": 1})
	await _dummies(near)
	_hit(_foes[0], hew)
	check("폭주: 분노 획득 +40%", kit.value > 9.5, kit.value)
	kit.value = 100.0
	check("폭주: 최고 단계 공격 속도", _player.haste() > 1.19)
	_boons({&"be_eruption": 1})
	await _dummies([Vector3(0, 0, 5.4)])
	kit.value = 100.0
	await _secondary()
	check("분노 분출: 넓어지고 40 남음", _lost(_foes[0]) > 0.0 and kit.value >= 38.0, kit.value)
	_boons({&"be_undying": 1})
	await _dummies(near)
	kit.value = 50.0
	_player.health = 5.0
	_player.receive_hit(_incoming(200.0))
	check("불굴: 죽지 않고 무적", not _player.is_dead and _player._iframes > 2.0 and kit.value == 0.0)
	_boons({&"be_leech": 3, &"be_bloodshield": 1})
	await _dummies(near)
	_hit(_foes[0], hew)
	check("피의 갑옷: 넘친 흡혈이 보호막", _player.shield > 0.5)
	_boons({&"be_hunger": 1})
	_player.health = _player.max_health * 0.4
	check("굶주림: 흡혈 두 배", is_equal_approx(kit.leech_multiplier(), 2.0))


func _squire_checks() -> void:
	_boons({&"kn_aegis": 1, &"kn_fortress": 1, &"kn_bastion": 1})
	await _dummies([Vector3(0, 0, 5.0)])
	await ticks(5)
	var kit := _player.kit
	var squire: Squire = kit.get("squire")
	check("철벽 수호자: 수습 기사 합류", &"bulwark" in _player.active_builds and is_instance_valid(squire))
	await ticks(150)
	check("수습 기사가 적과 싸운다 (%.0f)" % _lost(_foes[0]), _lost(_foes[0]) > 0.0)
	_foes[0].global_position = squire.global_position + Vector3(1.6, 0, 0)
	check("가까운 적은 수습 기사를 노린다", _foes[0]._pick_target() == squire)
	squire.heal(9999.0)
	var blow := _incoming(40.0)
	var before := squire.health
	squire.receive_hit(blow)
	var bare := before - squire.health
	squire.heal(9999.0)
	_player.global_position = squire.global_position + Vector3(2, 0, 0)
	kit.value = 0.0
	_player.input.guard_held = true
	await ticks(20)
	before = squire.health
	squire.receive_hit(_incoming(40.0))
	check("방패를 들면 동료 피해를 대신 막는다 (%.1f → %.1f)" % [bare, before - squire.health], before - squire.health < bare * 0.3)
	check("대신 막으면 반격력이 쌓인다", kit.value >= 1.0, kit.value)
	_player.input.guard_held = false
	await ticks(10)
	squire.drain(99999.0)
	await ticks(2)
	check("쓰러지면 표적에서 빠진다", squire.is_dead and not squire.is_in_group(&"allies"))
	squire._time = Squire.REVIVE_TIME
	await ticks(80)
	check("다시 일어나 합류한다", not squire.is_dead and squire.state == Squire.State.FOLLOW or squire.state == Squire.State.SWING, squire.state)
	_boons({})
	await ticks(5)
	check("빌드가 풀리면 떠난다", not is_instance_valid(kit.get("squire")))


func test_warlock() -> void:
	print("[흑마법사]")
	var kit := _player.kit
	var near := [Vector3(0, 0, 3)]
	await _dummies(near)
	check("저주가 없으면 거두지 못함", not kit.can_secondary())
	await _tap_attack(2)
	await ticks(20)
	check("기본 공격마다 저주 1겹, 영혼", kit.curses(_foes[0]) == 2 and kit.value > 5.0, [kit.curses(_foes[0]), kit.value])
	check("머리 위 표시", _foes[0].get_children().any(func(n: Node) -> bool: return n is FoeMark))
	await _cast(0, 40)
	check("낙인은 3겹", kit.curses(_foes[0]) == 5, kit.curses(_foes[0]))
	var before := _lost(_foes[0])
	await ticks(60)
	var gnawed := _lost(_foes[0]) - before
	check("저주가 초당 %d 갉음" % gnawed, gnawed > _player.attack_power * 0.25 and gnawed < _player.attack_power * 0.45)
	kit.curse(_foes[0], 9)
	check("6겹까지", kit.curses(_foes[0]) == 6)
	kit.value = 50.0
	_player.health = _player.max_health * 0.5
	var hp := _player.health
	before = _lost(_foes[0])
	await _secondary(30)
	check("수확: 터지고 회복하고 비워짐", _lost(_foes[0]) - before > _player.attack_power * 2.4 and _player.health > hp and kit.curses(_foes[0]) == 0 and kit.value < 40.0, [_lost(_foes[0]) - before, _player.health - hp, kit.value])
	var blow := DamageInfo.new()
	blow.source = _foes[0]
	kit.curse(_foes[0], 4)
	check("저주받은 적의 공격은 약하다", is_equal_approx(kit.soften(100.0, blow), 90.0), kit.soften(100.0, blow))
	var wall := Breakable.create(Node3D.new(), Vector3(1, 1, 1), 4, Color.WHITE)
	_stage.add_child(wall)
	kit.curse(wall, 3)
	wall.drain(50.0, _player)
	check("벽에는 저주가 걸리지 않고 스며드는 피해도 없음", kit.curses(wall) == 0 and not wall.is_dead and wall.health == 4.0)
	wall.queue_free()
	kit.curse(_foes[0], 2)
	await ticks(380)
	check("6초 뒤 저주가 풀림", kit.curses(_foes[0]) == 0)
	await _dummies([Vector3(0, 0, 3), Vector3(2, 0, 3), Vector3(-2, 0, 3), Vector3(0, 0, 6)])
	_player.health = _player.max_health * 0.4
	hp = _player.health
	await _cast(1, 50)
	check("생명 흡수: 셋에게서", _foes.filter(func(f: Enemy) -> bool: return _lost(f) > 0.0).size() == 3 and is_equal_approx(_player.health, hp + _player.max_health * 0.12), [_player.health - hp, _player.max_health * 0.12])
	Run.level = 5
	await _dummies(near)
	hp = _player.health
	await _cast(2, 60)
	check("악마 소환은 체력 8%%", _count(Demon) == 1 and is_equal_approx(hp - _player.health, _player.max_health * 0.08), [_count(Demon), hp - _player.health])
	await ticks(150)
	check("악마가 스스로 공격", _lost(_foes[0]) > _player.attack_power, _lost(_foes[0]))
	await ticks(720)
	check("14초 뒤 떠남", _count(Demon) == 0)
	var doom := func(stacks: int) -> float:
		await _dummies(near)
		_player.crit_chance = 0.0
		_player.input.aim_point = _foes[0].global_position
		await _cast(3, 100)
		kit.curse(_foes[0], stacks)
		kit._tick = -10.0
		var at := _lost(_foes[0])
		await ticks(60)
		kit._tick = 0.0
		return _lost(_foes[0]) - at
	var r: Array = [await doom.call(0), await doom.call(6)]
	check("파멸의 의식: 저주 6겹이면 %d → %d" % r, r[0] > _player.attack_power * 3.0 and r[1] > r[0] * 1.9 and r[1] < r[0] * 2.3)
	# 능력
	var rot := func() -> void:
		kit.curse(_foes[0], 6)
		await ticks(120)
	r = [await _measure(rot, {}, near), await _measure(rot, {&"wl_rot": 2}, near)]
	check("썩은 말 %d → %d" % r, r[1] > r[0] * 1.5)
	_boons({&"wl_burden": 1})
	await _dummies(near)
	kit.curse(_foes[0], 20)
	check("무거운 업: 9겹", kit.curses(_foes[0]) == 9)
	for on in 2:
		_boons({&"wl_plague": 1} if on else {})
		await _dummies([Vector3(0, 0, 3), Vector3(2, 0, 3)])
		kit.curse(_foes[0], 5)
		_foes[0].health = 1.0
		_hit(_foes[0], _player.class_data.combo[0])
		r[on] = kit.curses(_foes[1])
	check("옮는 저주 %d → %d" % r, r[0] == 0 and r[1] == 5)
	_boons({&"wl_twin": 2})
	await _dummies(near)
	await _cast(2, 50)
	check("두 번째 계약: 악마 셋", _count(Demon) == 3, _count(Demon))
	var imp := func() -> void: await _cast(2, 300)
	r = [await _measure(imp, {}, near), await _measure(imp, {&"wl_lord": 1}, near)]
	check("악마의 진명 %d → %d" % r, r[1] > r[0] * 1.25)
	_boons({&"wl_ember": 1})
	await _dummies(near)
	await _cast(2, 200)
	check("지옥불 손톱: 불덩이가 저주", kit.curses(_foes[0]) >= 1, kit.curses(_foes[0]))
	r = [await _measure(_tap_attack.bind(3), {}, near), await _measure(_tap_attack.bind(3), {&"wl_tithe": 1}, near)]
	check("피의 십일조 %d → %d, 체력 소모" % r, r[1] > r[0] * 1.15 and _player.health < _player.max_health)
	for on in 2:
		_boons({&"wl_thirst": 1} if on else {})
		await _dummies(near)
		kit.curse(_foes[0], 6)
		kit.value = 50.0
		_player.health = _player.max_health * 0.4
		hp = _player.health
		await _secondary(30)
		r[on] = _player.health - hp
	check("영혼 갈증 회복 %.1f → %.1f" % r, r[1] > r[0] * 2.0)
	var low := func() -> void:
		_player.health = _player.max_health * 0.3
		await _tap_attack(2)
		await ticks(20)
	r = [await _measure(low, {}, near), await _measure(low, {&"wl_brink": 1}, near)]
	check("벼랑 끝의 힘 %d → %d" % r, r[1] > r[0] * 1.2)
	_boons({&"wl_lich": 1})
	await _dummies(near)
	_player.receive_hit(_incoming(99999.0))
	await ticks(10)
	check("불사의 서약: 살아나고 터짐", not _player.is_dead and _player.health > _player.max_health * 0.4 and _lost(_foes[0]) > _player.attack_power * 3.0, [_player.health, _lost(_foes[0])])
	Run.level = 1


func test_chainer() -> void:
	print("[사슬잡이]")
	var kit := _player.kit
	var near := [Vector3(0, 0, 2)]
	var far := [Vector3(0, 0, 7)]
	await _dummies(near)
	await _tap_attack(2)
	await ticks(10)
	check("칼질마다 장력 7", kit.value == 14.0, kit.value)
	check("장력이 모자라면 던지지 못함", not kit.can_secondary())
	await _dummies(far)
	kit.value = 60.0
	_foes[0].set_physics_process(true)
	await _secondary(12)
	check("갈고리: 맞고 묶임", _lost(_foes[0]) > 0.0 and kit.is_bound(_foes[0]) and kit.value == 40.0 and _count(ChainLine) == 1, [_lost(_foes[0]), kit.value, _count(ChainLine)])
	await ticks(40)
	var gap := _foes[0].global_position.distance_to(_player.global_position)
	check("7m 밖의 적이 %.1fm까지 끌려옴" % gap, gap < 3.0)
	await _dummies([Vector3(0, 0, -5)])
	kit.value = 60.0
	_player.input.aim_point = _player.global_position + Vector3(0, 0, 6)
	await _secondary(30)
	check("뒤쪽 적은 걸리지 않음", _lost(_foes[0]) == 0.0)
	await _dummies(far)
	_foes[0].statuses.resists_control = true
	kit.value = 60.0
	_player.input.aim_point = _foes[0].global_position
	await _secondary(30)
	check("거대한 적에게는 내가 날아감", _player.global_position.distance_to(_foes[0].global_position) < 2.6 and _lost(_foes[0]) > 0.0, _player.global_position.distance_to(_foes[0].global_position))
	Run.level = 5
	await _dummies(near)
	await _cast(0, 70)
	check("사슬 폭풍은 세 번", _lost(_foes[0]) > _player.attack_power * 2.0, _lost(_foes[0]))
	await _dummies([Vector3(0, 0, 4), Vector3(0, 0, 7)])
	await _cast(1, 50)
	check("작살: 꿰뚫고 묶음", _lost(_foes[1]) > 0.0 and kit.is_bound(_foes[0]) and kit.is_bound(_foes[1]))
	await _dummies([Vector3(0, 0, 4)])
	_player.input.aim_point = _foes[0].global_position + Vector3(0.5, 0, 0)
	await _cast(2, 40)
	var first := _lost(_foes[0])
	await ticks(120)
	check("쇠말뚝: 박히고 계속 다침", _count(IronStake) == 1 and first > 0.0 and _lost(_foes[0]) > first + _player.attack_power * 0.4, [first, _lost(_foes[0])])
	_foes[0].global_position = _player.global_position + Vector3(0, 0, 8.2)
	_foes[0].set_physics_process(true)
	var stake: Node3D = _stage.get_children().filter(func(n: Node) -> bool: return n is IronStake)[0]
	_foes[0].statuses.hold(3.0)
	var out := _foes[0].global_position.distance_to(stake.global_position)
	await ticks(40)
	check("멀어지면 도로 당김", _foes[0].global_position.distance_to(stake.global_position) < out - 0.4, [out, _foes[0].global_position.distance_to(stake.global_position)])
	await ticks(200)
	check("5초 뒤 뽑힘", _count(IronStake) == 0)
	await _dummies([Vector3(5, 0, 0), Vector3(-5, 0, 1), Vector3(0, 0, 5)])
	for foe in _foes:
		foe.set_physics_process(true)
	await _cast(3, 80)
	check("처형의 사슬: 모두 끌려와 맞음", _foes.all(func(f: Enemy) -> bool: return _lost(f) > _player.attack_power * 2.0), _foes.map(func(f: Enemy) -> float: return _lost(f)))
	# 끌려오는 사이에 하나가 사라져도 끝까지 내리친다.
	await _dummies([Vector3(3, 0, 0), Vector3(-3, 0, 1), Vector3(0, 0, 3)])
	kit._gallows(_player.class_data.skills[3].attack)
	await ticks(5)
	_foes[0].free()
	await ticks(40)
	check("처형의 사슬: 도중에 적이 사라져도 나머지를 벤다", _lost(_foes[1]) > 0.0 and _lost(_foes[2]) > 0.0)
	_foes.remove_at(0)
	# 능력
	var hook := func() -> void:
		kit.value = 80.0
		_player.input.aim_point = _foes[0].global_position
		await _secondary(50)
	var r: Array = [0.0, 0.0]
	for on in 2:
		_boons({&"ch_lock": 1} if on else {})
		await _dummies(near)
		_player.crit_chance = 0.0
		kit.bind(_foes[0], 1.0)
		# 피해의 무작위 폭을 두 번 모두 같게 한다.
		seed(7)
		r[on] = _hit(_foes[0], _player.class_data.combo[0])
	check("단단한 자물쇠 %d → %d" % r, r[1] > r[0] * 1.15)
	for on in 2:
		_boons({&"ch_link": 1} if on else {})
		await _dummies([Vector3(0, 0, 2), Vector3(3, 0, 3)])
		for foe in _foes:
			kit.bind(foe, 2.0)
		_hit(_foes[0], _player.class_data.combo[0])
		r[on] = _lost(_foes[1])
	check("이어진 고통 %d → %d" % r, r[0] == 0.0 and r[1] > 0.0)
	var held := func() -> void:
		kit.bind(_foes[0], 3.0)
		await hook.call()
	r = [await _measure(held, {}, far), await _measure(held, {&"ch_warden": 1}, far)]
	check("간수의 눈 %d → %d" % r, r[1] > r[0] * 1.3)
	r = [await _measure(hook, {}, far), await _measure(hook, {&"ch_crash": 1}, [Vector3(0, 0, 7), Vector3(0.5, 0, 2)])]
	check("쇠구슬 %d → %d" % r, r[1] > r[0] * 1.5)
	r = [await _measure(hook, {}, [Vector3(0, 0, 10.5)]), await _measure(hook, {&"ch_far": 1}, [Vector3(0, 0, 10.5)])]
	check("긴 사슬: 10.5m %d → %d" % r, r[0] == 0.0 and r[1] > 0.0 and kit.hook_cost() == 15.0)
	var trio := [Vector3(0, 0, 6), Vector3(2.5, 0, 6), Vector3(-2.5, 0, 6)]
	r = [await _measure(hook, {}, trio), await _measure(hook, {&"ch_fork": 1}, trio)]
	check("세 갈래 갈고리 %d → %d" % r, r[1] > r[0] * 2.5)
	_boons({&"ch_mail": 1})
	await _dummies(far)
	await hook.call()
	check("감긴 사슬: 보호막", _player.shield > _player.max_health * 0.03, _player.shield)
	_boons({&"ch_barb": 1})
	await _dummies(near)
	_player.receive_hit(_incoming(20.0))
	await ticks(5)
	check("가시 사슬: 되갚음", _lost(_foes[0]) > _player.attack_power * 0.8, _lost(_foes[0]))
	_boons({&"ch_taut": 2})
	kit.value = 70.0
	check("팽팽한 줄", is_equal_approx(kit.taken_multiplier(), 0.7) and is_equal_approx(kit.haste_bonus(), 0.2))
	_boons({&"ch_abyss": 1})
	await _dummies([Vector3(0, 0, 6), Vector3(-5, 0, 0)])
	kit._abyss = 0.0
	kit.value = kit.maximum
	await ticks(5)
	check("나락의 사슬: 모두 묶고 때림", _foes.all(func(f: Enemy) -> bool: return kit.is_bound(f) and _lost(f) > _player.attack_power * 3.0), _foes.map(func(f: Enemy) -> float: return _lost(f)))
	Run.level = 1
