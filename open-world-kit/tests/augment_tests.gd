extends "res://tests/class_tests.gd"
## 능력 등급, 확정 레벨, 다시 뽑기, 융합 시너지, 새 능력의 실제 효과.
## 실행: CLASS=mage godot --headless --fixed-fps 60 res://tests/augment_tests.tscn

const NEAR := [Vector3(0, 0, 1.7)]
const RING := [Vector3(0, 0, 1.7), Vector3(1.8, 0, 0.6), Vector3(-1.8, 0, 0.6)]


func _detach() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	if Profile.class_id == &"knight":
		test_tiers()
		test_growth()
	await _open_stage()
	_use_stub()
	await test_fusion_rules()
	await call(StringName("fuse_" + _player.class_data.id))
	if Profile.class_id == &"knight":
		await test_generic()
		await test_menu()
	print("%s AUGMENT TESTS passed=%d failed=%d" % [OS.get_environment("CLASS"), _passed, _failed])
	get_tree().quit(1 if _failed else 0)


func test_tiers() -> void:
	print("[등급]")
	var all := Database.table("boons").values().filter(func(b: BoonData) -> bool: return not b.relic)
	var counts := [0, 0, 0, 0, 0]
	for boon: BoonData in all:
		counts[boon.tier] += 1
	check("다섯 등급이 모두 있음 %s" % str(counts), counts.min() >= 10)
	check("일반은 모두 단순 능력치", all.all(func(b: BoonData) -> bool: return b.tier != BoonData.Tier.COMMON or (not b.effect and not b.skill)))
	check("전설과 신화는 모두 특수 효과", all.all(func(b: BoonData) -> bool: return b.tier < BoonData.Tier.LEGENDARY or b.effect != &""))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var share := func(level: int, dry := 0) -> float:
		var high := 0
		for i in 400:
			for boon in BoonData.offer({}, {}, &"knight", rng, 3, level, BoonData.Tier.COMMON, dry):
				high += 1 if boon.tier >= BoonData.Tier.LEGENDARY else 0
		return high / 1200.0
	var early: float = share.call(2)
	var late: float = share.call(22)
	check("전설 이상: 2레벨 %.1f%% → 22레벨 %.1f%%" % [early * 100, late * 100], early < 0.08 and late > 0.13 and late < 0.4)
	var unlucky: float = share.call(6, 6)
	var normal: float = share.call(6, 0)
	check("오래 못 보면 더 잘 나옴 %.1f%% → %.1f%%" % [normal * 100, unlucky * 100], unlucky > normal * 1.7)
	for level: int in [5, 10, 15, 20, 25, 30]:
		var least := BoonData.promised(level)
		var kept := true
		for id: StringName in Database.table("classes"):
			for i in 60:
				kept = kept and BoonData.offer({}, {}, id, rng, 3, level, least).all(func(b: BoonData) -> bool: return b.tier >= least)
		check("%d레벨은 셋 다 %s 이상" % [level, BoonData.TIER_NAMES[least]], kept and least >= BoonData.Tier.RARE)
	check("약속 없는 레벨", BoonData.promised(4) == BoonData.Tier.COMMON and BoonData.promised(0) == BoonData.Tier.COMMON and BoonData.promised(21) == BoonData.Tier.COMMON)
	# 신화를 다 가졌으면 그 아래 등급으로 채운다.
	var owned := {}
	for boon: BoonData in all:
		if boon.tier == BoonData.Tier.MYTHIC:
			owned[boon.id] = 1
	check("신화가 모자라면 전설로", BoonData.offer(owned, {}, &"knight", rng, 3, 20, BoonData.Tier.MYTHIC).all(func(b: BoonData) -> bool: return b.tier == BoonData.Tier.LEGENDARY))


func test_growth() -> void:
	print("[성장]")
	Run.begin(5)
	Run.add_xp(400)
	check("한꺼번에 여러 레벨", Run.level > 4 and Run.choice_levels.size() == Run.pending_choices, Run.level)
	var seen: Array[int] = []
	while Run.pending_choices:
		seen.append(Run.choice_level())
		Run.finish_choice()
	check("밀린 선택도 저마다의 레벨 %s" % str(seen), seen == range(2, Run.level + 1) and Run.choice_levels.is_empty())
	Run.pending_choices += 1
	check("사건으로 얻은 선택은 레벨 약속이 없음", Run.choice_level() == 0)
	Run.finish_choice()
	check("선택 끝", Run.pending_choices == 0)
	Run.active = false


## 이 융합을 깨우는 실제 능력 묶음.
func _recipe(fusion: FusionData) -> Dictionary:
	var picks := {}
	for build: BuildData in [fusion.first, fusion.second]:
		for boon: BoonData in Database.table("boons").values():
			if build.count(picks) >= FusionData.NEED:
				break
			if boon.tags.has(build.id) and not boon.relic and not boon.requires and (boon.classes.is_empty() or boon.classes.has(fusion.class_id)):
				picks[boon.id] = mini(boon.max_stacks, FusionData.NEED)
	return picks


func test_fusion_rules() -> void:
	print("[융합 시너지]")
	var fusions := FusionData.of(_player.class_data.id)
	check("직업 시너지 여섯", _player.class_data.builds.size() + fusions.size() >= 6)
	for fusion in fusions:
		var picks := _recipe(fusion)
		_boons(picks)
		check("%s: %s로 깨어남" % [fusion.display_name, fusion.recipe()], _player.fusions.has(fusion.id), picks)
		var half := {}
		for id: StringName in picks:
			if Database.boon(id).tags.has(fusion.first.id) and not Database.boon(id).tags.has(fusion.second.id):
				half[id] = 1
		_boons(half)
		check("  모자라면 잠듦", not _player.fusions.has(fusion.id))
	var build: BuildData = _player.class_data.builds[0]
	var many := {}
	for boon: BoonData in Database.table("boons").values():
		if boon.tags.has(build.id) and not boon.relic and boon.mods.is_empty() and build.count(many) < 6:
			many[boon.id] = 1
	_boons(many)
	var key: StringName = build.bonus.keys()[0]
	check("%s 극의: 보너스 두 배" % build.display_name, build.rank(Run.boons) == 2 and _player.stat(key) >= build.bonus[key] * 2.0 - 0.001)
	_boons({})
	await ticks(1)


## 융합 하나만 켜고 끈 차이. 능력은 갖지 않아 다른 효과가 섞이지 않는다.
func _fused(id: StringName, spots: Array, action: Callable) -> Array[float]:
	var result: Array[float] = []
	for on in 2:
		_boons({})
		await _dummies(spots)
		_player.crit_chance = 0.0
		if on:
			_player.fusions.append(id)
		await action.call()
		var total := 0.0
		for foe in _foes:
			total += _lost(foe)
		result.append(total)
	return result


func _guard_hit(amount: float) -> void:
	_player.input.guard_held = true
	await ticks(30)
	_player.receive_hit(_incoming(amount))
	_player.input.guard_held = false
	await ticks(20)


func _dodge_through() -> void:
	_player.input.dodge_pressed = true
	await ticks(1)
	_player.input.dodge_pressed = false
	await ticks(2)
	_player.receive_hit(_incoming(20.0))


func fuse_knight() -> void:
	var r := await _fused(&"kn_mirror", RING, func() -> void: await _guard_hit(12.0))
	check("가시 성벽: 막으면 되돌림 %d → %d" % r, r[0] == 0.0 and r[1] > 10.0)
	r = await _fused(&"kn_lance", [Vector3(0, 0, 7)], func() -> void:
		_player.kit.value = 3.0
		_player.input.guard_held = true
		await ticks(2)
		_player.input.attack_pressed = true
		await ticks(1)
		_player.input.attack_pressed = false
		_player.input.guard_held = false
		await ticks(60))
	check("폭풍 반격: 먼 적까지 검기 %d → %d" % r, r[0] == 0.0 and r[1] > 10.0)
	_boons({})
	await _dummies([Vector3(0, 0, 3)])
	_player.fusions.append(&"kn_ram")
	await _cast(0, 40)
	check("공성추: 멎게 하고 보호막", _foes[0].statuses.is_held() and _player.shield > 0.0, _player.shield)
	r = [await _measure(func() -> void: await _hold_guard(), {}, RING), await _measure(func() -> void: await _hold_guard(), {&"kn_avatar": 1}, RING)]
	check("성벽의 화신: 방패를 들면 내리찍음 %d → %d" % r, r[0] == 0.0 and r[1] > 30.0)


func _hold_guard() -> void:
	_player.input.guard_held = true
	await ticks(110)
	_player.input.guard_held = false
	await ticks(10)


func _element(foe: Enemy, element: AttackData.Element, power := 0.0) -> void:
	_player.boon_effects.strike(foe, 1.0, element, power)


func fuse_mage() -> void:
	var r := await _fused(&"mg_steam", RING, func() -> void:
		_foes[0].statuses.add_chill(0.6)
		_hit_with(_foes[0], AttackData.Element.FIRE)
		await ticks(5))
	check("증기 폭발: 융해가 번짐 %d → %d" % r, r[1] > r[0] * 1.3)
	_boons({})
	await _dummies(NEAR)
	_player.fusions.append(&"mg_plasma")
	_hit_with(_foes[0], AttackData.Element.LIGHTNING)
	check("뇌화: 번개가 불태움", _foes[0].statuses.is_burning())
	r = await _fused(&"mg_super", NEAR, func() -> void:
		_foes[0].statuses.add_chill(0.3)
		_hit_with(_foes[0], AttackData.Element.LIGHTNING))
	check("초전도: 냉기에 번개 %d → %d" % r, r[1] > r[0] * 1.35)
	r = [await _measure(func() -> void: await _cast(0, 80), {}, RING), await _measure(func() -> void: await _cast(0, 80), {&"mg_trinity": 1}, RING)]
	check("삼원소의 왕관 %d → %d" % r, r[1] > r[0] + _player.attack_power * 3.0)


func _hit_with(foe: Enemy, element: AttackData.Element) -> void:
	var attack: AttackData = _player.class_data.combo[0].duplicate()
	attack.element = element
	attack.status_power = 0.0
	foe.receive_hit(DamageInfo.from_attack(attack, _player, foe.global_position))


func fuse_abyssal() -> void:
	var far := [Vector3(0, 0, 3.4), Vector3(2.4, 0, 3.4)]
	var lash := func() -> void:
		_player.input.aim_point = _foes[0].global_position
		await _cast(0, 220)
	_boons({})
	await _dummies([Vector3(0, 0, 4)])
	_player.fusions.append(&"ab_kraken")
	_player.kit.value = 0.0
	var arm := Tentacle.plant(_player, _player.class_data.skills[0].attack, _player.global_position + Vector3(2.6, 0, 4), 8.0)
	_foes[0].set_physics_process(true)
	_foes[0].statuses.held_left = 9.0
	var gap := _foes[0].global_position.distance_to(arm.global_position)
	await ticks(120)
	var closer := _foes[0].global_position.distance_to(arm.global_position)
	check("크라켄: 끌려오고 심도가 쌓임 %.1fm → %.1fm" % [gap, closer], closer < gap - 0.6 and _player.kit.value > 0.0)
	var r := await _fused(&"ab_argus", [Vector3(0, 0, 3.4)], lash)
	check("눈 달린 팔 %d → %d" % r, r[1] > r[0] * 1.25 and _player.kit.is_gazed(_foes[0]))
	r = await _fused(&"ab_verdict", far, func() -> void:
		_player.kit.value = 50.0
		_player.input.aim_point = _foes[0].global_position
		await _secondary(40))
	check("심해의 심판 %d → %d" % r, r[1] > r[0] * 1.5 and _player.kit.is_gazed(_foes[1]))
	var full := func() -> void:
		_player.kit._idle = 0.0
		_player.kit._leviathan = 0.0
		_player.kit.value = _player.kit.maximum
		await ticks(30)
	r = [await _measure(full, {}, far), await _measure(full, {&"ab_leviathan": 1}, far)]
	check("레비아탄: 심도가 차면 솟구침 %d → %d" % r, r[0] == 0.0 and r[1] > _player.attack_power * 8.0)


func fuse_shade() -> void:
	var swap := func() -> void:
		_player.kit.shades.assign([Shade.rise(_player, _player.global_position + Vector3(0, 0, 9), 8.0, true)])
		await ticks(1)
		await _secondary(30)
	var r := await _fused(&"sh_night", [Vector3(0.6, 0, 4.5)], swap)
	check("밤을 가르는 선 %d → %d" % r, r[0] == 0.0 and r[1] > _player.attack_power)
	for on in 2:
		_boons({})
		await _dummies([Vector3(0, 0, 6)])
		if on:
			_player.fusions.append(&"sh_parasite")
		_player.health = _player.max_health * 0.4
		var hp := _player.health
		_player.kit.shades.assign([Shade.rise(_player, _player.global_position + Vector3(0, 0, 4.6), 8.0, true)])
		await _tap_attack(3)
		await ticks(40)
		r[on] = _player.health - hp
	check("기생하는 그림자: 회복 %.1f → %.1f" % r, r[0] <= 0.01 and r[1] > 0.5)
	r = await _fused(&"sh_dread", NEAR, func() -> void:
		_player.add_shield(60.0)
		await _tap_attack(3)
		await ticks(10))
	check("삼켜진 달 %d → %d" % r, r[1] > r[0] * 1.1)
	var full := func() -> void:
		_player.kit._legion = 0.0
		_player.kit.value = _player.kit.maximum
		await ticks(5)
		await _tap_attack(3)
		await ticks(30)
	r = [await _measure(full, {}, NEAR), await _measure(full, {&"sh_legion": 1}, NEAR)]
	check("그림자 군단 %d → %d" % r, r[1] > r[0] * 1.6)


func fuse_rogue() -> void:
	_boons({})
	await _dummies(NEAR)
	_player.fusions.append(&"rg_vein")
	_player.crit_chance = 1.0
	_hit(_foes[0], _player.class_data.combo[0], true)
	check("급소 절개: 치명타가 출혈", _foes[0].statuses.bleed_stacks >= 2, _foes[0].statuses.bleed_stacks)
	var r := await _fused(&"rg_ambush", [Vector3(0, 0, 5)], func() -> void:
		await _dodge_through()
		await ticks(30)
		_hit(_foes[0], _player.class_data.combo[0]))
	check("그림자 처형 %d → %d" % r, r[1] > r[0] * 2.0)
	r = await _fused(&"rg_mist", RING, func() -> void:
		_player.input.dodge_pressed = true
		await ticks(1)
		_player.input.dodge_pressed = false
		await ticks(5))
	check("피안개: 회피한 자리가 터짐 %d → %d" % r, r[0] == 0.0 and r[1] > 10.0 and _foes[0].statuses.bleed_stacks >= 2)
	var stab := func() -> void:
		_player.kit.value = 5.0
		await _secondary()
	var spots := [Vector3(0, 0, 1.6), Vector3(4, 0, -2), Vector3(-4, 0, -2)]
	r = [await _measure(stab, {}, spots), await _measure(stab, {&"rg_thousand": 1}, spots)]
	check("천 개의 그림자 %d → %d" % r, r[1] > r[0] + _player.attack_power * 5.0)


func fuse_ranger() -> void:
	var shoot := func() -> void:
		await _tap_attack(3)
		await ticks(30)
	var line := [Vector3(0, 0, 4), Vector3(1.1, 0, 4.4)]
	var r := await _fused(&"ra_sear", line, shoot)
	check("작열 관통 %d → %d" % r, r[1] > r[0] * 1.15)
	r = await _fused(&"ra_hunt", [Vector3(0, 0, 5)], func() -> void:
		_player.kit.value = 50.0
		await _secondary(70))
	check("합동 사냥 %d → %d" % r, r[1] > r[0] + _player.attack_power * 0.6 and _foes[0].statuses.bleed_stacks > 0)
	Run.level = 3
	r = await _fused(&"ra_hound", [Vector3(0, 0, 4), Vector3(1.2, 0, 4)], func() -> void: await _cast(2, 150))
	check("화염 사냥개 %d → %d" % r, r[1] > r[0] * 1.2)
	Run.level = 1
	var around := [Vector3(0, 0, 4), Vector3(0, 0, -4), Vector3(4, 0, 0), Vector3(-4, 0, 0)]
	var six := func() -> void:
		_player.kit._shots = 0
		await _tap_attack(6)
		await ticks(40)
	r = [await _measure(six, {}, around), await _measure(six, {&"ra_storm": 1}, around)]
	check("별의 화살비: 등 뒤까지 %d → %d" % r, r[1] > r[0] and _foes.all(func(f: Enemy) -> bool: return _lost(f) > 0.0))


func fuse_cleric() -> void:
	var place := func() -> void:
		_player.input.aim_point = _player.global_position
		await _cast(_index(&"sanctuary"), 200)
	Run.level = 3
	var r := await _fused(&"cl_pillar", RING, place)
	Run.level = 1
	check("천벌의 성역 %d → %d" % r, r[1] > r[0] * 1.2)
	_boons({})
	await _dummies(NEAR)
	_player.fusions.append(&"cl_atone")
	_player.health = _player.max_health * 0.5
	var before := _player.health
	for i in 5:
		_hit_with(_foes[0], AttackData.Element.HOLY)
	check("속죄: 신성 피해로 회복 %.1f" % (_player.health - before), _player.health > before)
	_boons({})
	await _dummies([Vector3(0, 0, 9)])
	_player.fusions.append(&"cl_ever")
	_player.add_shield(50.0)
	_player.health = _player.max_health * 0.5
	before = _player.health
	var boosted: float = _player.kit.damage_multiplier()
	await ticks(70)
	check("영원의 빛: 보호막 중 피해와 회복", is_equal_approx(boosted, 1.18) and _player.health > before + _player.max_health * 0.008)
	r = [await _measure(func() -> void: await ticks(320), {}, RING), await _measure(func() -> void: await ticks(320), {&"cl_angel": 1}, RING)]
	check("내려온 천사 %d → %d" % r, r[0] == 0.0 and r[1] > _player.attack_power * 3.0)


func fuse_berserker() -> void:
	_boons({})
	await _dummies(NEAR)
	_player.fusions.append(&"be_carnage")
	_player.kit.value = _player.kit.maximum
	_player.health = _player.max_health * 0.5
	var before := _player.health
	_hit_with(_foes[0], AttackData.Element.NONE)
	check("피의 광란: 격노 중 회복", _player.health > before, _player.health - before)
	var r := await _fused(&"be_butcher", RING, func() -> void:
		_player.kit.value = 50.0
		_foes[0].statuses.bleed(_player, 5)
		await _secondary(60))
	check("도륙: 출혈을 터뜨림 %d → %d" % r, r[1] > r[0] * 1.15)
	_boons({})
	await _dummies(NEAR, 4.0)
	_player.fusions.append(&"be_thirst")
	_player.health = _player.max_health * 0.5
	before = _player.health
	var power: float = _player.kit.damage_multiplier()
	_foes[0].statuses.bleed(_player, 1)
	_hit_with(_foes[0], AttackData.Element.NONE)
	check("피의 갈증: 처치하면 회복과 힘", _player.health >= before + _player.max_health * 0.04 and _player.kit.damage_multiplier() > power + 0.15)
	_boons({&"be_titan": 1})
	await _dummies(NEAR)
	_player.kit.value = _player.kit.maximum
	await ticks(40)
	check("붉은 거신: 커지고 단단해짐", _player.kit.is_titan() and _player.visual.scale.x > 1.25 and is_equal_approx(_player.kit.taken_multiplier(), 0.7), _player.visual.scale.x)
	await ticks(500)
	check("  끝나면 본래 크기", not _player.kit.is_titan() and absf(_player.visual.scale.x - 1.0) < 0.02, _player.visual.scale.x)


# --- 공용 능력 ---

func _swing(boons: Dictionary, prepare := Callable(), spots := NEAR) -> float:
	_boons(boons)
	await _dummies(spots)
	_player.crit_chance = 0.0
	if prepare.is_valid():
		prepare.call()
	return _hit(_foes[0], _player.class_data.combo[0])


func test_generic() -> void:
	print("[공용 능력]")
	var low := func() -> void: _foes[0].health = 1000.0
	var ratio := func(id: StringName, prepare: Callable, spots: Array) -> float:
		var bare: float = await _swing({}, prepare, spots)
		return await _swing({id: 1}, prepare, spots) / bare
	var times: float = await ratio.call(&"r_execute", low, NEAR)
	check("마무리 일격 ×%.2f" % times, absf(times - 1.4) < 0.25)
	times = await ratio.call(&"r_opener", Callable(), NEAR)
	check("기선 제압 ×%.2f" % times, absf(times - 1.4) < 0.25)
	times = await ratio.call(&"r_opener", low, NEAR)
	check("  다친 적에게는 없음 ×%.2f" % times, absf(times - 1.0) < 0.2)
	_boons({&"r_giant": 1, &"r_crowd": 1, &"l_glass": 1})
	await _dummies(RING)
	await ticks(15)
	check("거인 사냥꾼: 일반 적에게는 없음", is_equal_approx(_player.augments.against(_foes[0]), 1.0))
	_foes[0].data = _foes[0].data.duplicate()
	_foes[0].data.rank = EnemyData.Rank.BOSS
	check("  보스에게 +18%", is_equal_approx(_player.augments.against(_foes[0]), 1.18))
	check("난전의 대가 3명 + 유리 대포", is_equal_approx(_player.augments.damage_multiplier(), 1.0 + 0.18 + 0.45), _player.augments.damage_multiplier())
	check("유리 대포: 받는 피해 +25%", is_equal_approx(_player.augments.taken_multiplier(), 1.25))
	_boons({&"r_thorns": 1})
	await _dummies(RING)
	_player.receive_hit(_incoming(5.0))
	await ticks(3)
	check("가시 갑옷", _foes.all(func(f: Enemy) -> bool: return _lost(f) > 0.0))
	_boons({&"r_shove": 1})
	check("떠미는 손: 미는 힘 +60%", is_equal_approx(_player.augments.shoving(), 1.6))
	await _dummies(NEAR)
	var before := _foes[0].health
	_foes[0]._pushed_by = _player
	_foes[0]._on_slam(_foes[0].global_position)
	check("  벽에 부딪히면 더 다침", _foes[0].health < before)
	before = _foes[0].health
	_foes[0]._on_slam(_foes[0].global_position)
	check("  잇달아 다치지는 않음", is_equal_approx(_foes[0].health, before))
	_boons({&"r_venom": 1, &"r_frost": 1})
	await _dummies(NEAR)
	_hit(_foes[0], _player.class_data.combo[0])
	check("맹독", _foes[0].statuses.poison_stacks == 1)
	_hit(_foes[0], _player.class_data.skills[0].attack)
	check("서릿발", _foes[0].statuses.chill > 0.2, _foes[0].statuses.chill)
	var hurt: float = Run.stats.damage_taken
	_player.statuses.poison(_foes[0], 3)
	await ticks(120)
	check("독에 다친 것도 받은 피해에 적힘 %.1f" % (Run.stats.damage_taken - hurt), Run.stats.damage_taken > hurt)
	_boons({&"r_shell": 1})
	await _dummies(NEAR)
	Events.room_locked.emit(_stage.layout.rooms[0] if "layout" in _stage else null)
	check("전투 준비: 보호막 %d" % _player.shield, _player.shield > _player.max_health * 0.1)
	_boons({&"r_tempo": 1, &"l_reaper": 1, &"m_abyss": 1})
	await _dummies(RING, 3.0)
	_player.augments.souls = 12
	for foe in _foes.duplicate():
		_hit(foe, _player.class_data.combo[0])
	check("수확자 3회, 화신이 깨어남", _player.augments.reaped == 3 and _player.augments.is_avatar(), _player.augments.damage_multiplier())
	check("  피해 +75%, 속도 +50%", is_equal_approx(_player.augments.damage_multiplier(), 1.75) and is_equal_approx(_player.augments.haste_bonus(), 0.5))
	_boons({&"l_second": 1})
	await _dummies(NEAR)
	_player.health = _player.max_health * 0.3
	await ticks(2)
	check("두 번째 심장", _player.health > _player.max_health * 0.6)
	_player.health = _player.max_health * 0.3
	await ticks(2)
	check("  곧바로 다시 뛰지 않음", _player.health < _player.max_health * 0.4)
	_boons({&"l_echo": 1})
	await _dummies([Vector3(0, 0, 8)])
	var echoes := 0
	for i in 200:
		_player.cooldowns[0] = 5.0
		_player.augments.on_skill(0)
		echoes += 1 if _player.cooldowns[0] == 0.0 else 0
	check("메아리 %d/200" % echoes, echoes > 35 and echoes < 85)
	_boons({&"l_ninth": 1})
	await _dummies(RING)
	for i in 8:
		_hit(_foes[0], _player.class_data.combo[0])
	await ticks(2)
	var quiet := _lost(_foes[1])
	_hit(_foes[0], _player.class_data.combo[0])
	await ticks(3)
	check("아홉 번째 파동", quiet == 0.0 and _lost(_foes[1]) > _player.attack_power)
	_boons({&"m_storm": 1})
	await _dummies([Vector3(0, 0, 5), Vector3(3, 0, 5), Vector3(-3, 0, 5)])
	await ticks(130)
	check("폭풍의 눈", _foes.all(func(f: Enemy) -> bool: return _lost(f) > 0.0))
	_boons({&"m_void": 1})
	await _dummies([Vector3(0, 0, 2), Vector3(0, 0, 4)])
	for i in 8:
		_hit(_foes[0], _player.class_data.combo[0], true)
	await ticks(35)
	check("특이점: 둘째 적도 터짐 %d" % _lost(_foes[1]), _lost(_foes[1]) > _player.attack_power * 1.5)
	_boons({&"m_time": 1})
	await _dummies([Vector3(0, 0, 6)])
	await _dodge_through()
	check("멈춘 시간", _foes[0].statuses.is_held())
	_boons({&"m_phoenix": 1})
	await _dummies([Vector3(0, 0, 3)])
	_player.receive_hit(_incoming(99999.0))
	await ticks(3)
	check("불사조: 되살아나 불길", not _player.is_dead and _player.health >= _player.max_health * 0.55 and _lost(_foes[0]) > _player.attack_power, _player.health)
	check("  한 번뿐", not _player.augments.cheat_death())
	var aura: SynergyAura = _player.find_children("*", "SynergyAura", true, false)[0]
	check("신화를 얻으면 발밑에 별", aura.visible)
	_boons({})
	check("능력이 없으면 고리도 없음", not aura.visible)


func test_menu() -> void:
	print("[선택 창]")
	await _clear_enemies()
	_boons({})
	Run.pending_choices = 0
	Run.choice_levels.clear()
	Run.rerolls = Run.REROLLS
	Run.level = 1
	Run.xp = 0
	while Run.level < 5:
		Run.add_xp(10)
	Run.pending_choices = 1
	_stage.ui.open_level_up()
	var menu: LevelUpMenu = _stage.ui.modal
	check("5레벨 창은 모두 희귀 이상", menu.choices.size() == 3 and menu.choices.all(func(b: BoonData) -> bool: return b.tier >= BoonData.Tier.RARE))
	var first := menu.choices.map(func(b: BoonData) -> StringName: return b.id)
	var changed := false
	for i in 2:
		menu.reroll_button.pressed.emit()
		changed = changed or first != menu.choices.map(func(b: BoonData) -> StringName: return b.id)
	check("다시 뽑으면 바뀌고, 약속은 지킴", changed and menu.choices.all(func(b: BoonData) -> bool: return b.tier >= BoonData.Tier.RARE))
	var kept := menu.choices.duplicate()
	menu.reroll()
	check("두 번을 다 쓰면 잠김", Run.rerolls == 0 and menu.reroll_button.disabled and kept == menu.choices)
	var id := menu.choices[1].id
	menu.choose(1)
	check("고른 능력을 얻음", Run.boons.get(id, 0) == 1 and Run.pending_choices == 0 and Run.choice_levels.is_empty())
	await get_tree().process_frame
	check("창이 닫히고 게임이 이어짐", not get_tree().paused)


func fuse_warlock() -> void:
	var kit := _player.kit
	var r: Array[float] = [0.0, 0.0]
	for on in 2:
		_boons({})
		await _dummies([Vector3(0, 0, 3), Vector3(3, 0, 5)])
		if on:
			_player.fusions.append(&"wl_legion")
		kit.curse(_foes[0], 3)
		_foes[0].health = 1.0
		_hit(_foes[0], _player.class_data.combo[0])
		await ticks(120)
		r[on] = _lost(_foes[1])
	check("떠도는 원혼 %d → %d" % r, r[0] == 0.0 and r[1] > _player.attack_power)
	r = await _fused(&"wl_debt", NEAR, func() -> void:
		_player.health = _player.max_health * 0.2
		kit.value = 50.0
		kit._tick = -10.0
		kit.curse(_foes[0], 6)
		await _secondary(30)
		kit._tick = 0.0)
	check("핏빛 수확 %d → %d" % r, r[1] > r[0] * 1.5)
	Run.level = 5
	for on in 2:
		_boons({})
		await _dummies(NEAR)
		if on:
			_player.fusions.append(&"wl_sacrifice")
		await _cast(2, 30)
		_player.health = _player.max_health * 0.4
		var hp := _player.health
		await ticks(260)
		r[on] = _player.health - hp
	check("산 제물: 회복 %.1f → %.1f" % r, r[0] <= 0.01 and r[1] > 1.0)
	var was := _lost(_foes[0])
	kit.demons[0].global_position = _foes[0].global_position
	kit.demons[0]._wait = 9.0
	kit.demons[0].leave()
	await ticks(5)
	check("산 제물: 떠날 때 터짐", _lost(_foes[0]) - was > _player.attack_power * 1.8, _lost(_foes[0]) - was)
	Run.level = 1


func fuse_chainer() -> void:
	var kit := _player.kit
	var hook := func() -> void:
		kit.value = 60.0
		_player.input.aim_point = _foes[0].global_position
		await _secondary(50)
	var r := await _fused(&"ch_reel", [Vector3(0, 0, 5)], func() -> void:
		kit.bind(_foes[0], 3.0)
		await hook.call())
	check("되감는 처형 %d → %d" % r, r[1] > r[0] * 2.5)
	for on in 2:
		_boons({})
		await _dummies([Vector3(0, 0, 3), Vector3(2, 0, 3), Vector3(-2, 0, 3)])
		if on:
			_player.fusions.append(&"ch_jail")
		for foe in _foes:
			kit.bind(foe, 2.0)
		r[on] = kit.taken_multiplier()
	check("움직이는 감옥 %.2f → %.2f" % r, r[0] == 1.0 and is_equal_approx(r[1], 0.76))
	r = await _fused(&"ch_wreck", [Vector3(0, 0, 6), Vector3(0.8, 0, 2)], func() -> void:
		_player.add_shield(50.0)
		await hook.call())
	check("철구 %d → %d" % r, r[1] > r[0] + _player.attack_power * 1.5)
