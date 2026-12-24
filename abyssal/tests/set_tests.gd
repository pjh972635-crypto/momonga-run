extends "res://tests/run_tests.gd"
## 장비 세트 검증: 부위 세기, 능력치, 고유 효과 일곱 가지, 겉모습.
## 실행: godot --headless --fixed-fps 60 res://tests/set_tests.tscn


func _ready() -> void:
	seed(5)
	Profile.path = "user://test_sets.json"
	Profile.reset(&"knight")
	_detach.call_deferred()


func _detach() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	await _open_stage()
	_use_stub()
	for room: CombatRoom in _stage.combat_rooms.values():
		room.state = CombatRoom.State.CLEARED
	await test_table()
	await test_count()
	await test_powers()
	await test_shapes()
	print("SET TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


func _dress(id: StringName, pieces := 4) -> void:
	Profile.equipped.clear()
	var parts: Dictionary = Database.table("sets")[id].armor()
	for slot: String in parts.keys().slice(0, pieces):
		Profile.equipped[slot] = ItemFactory.create(parts[slot].id, 0, Run.rng)
	_player.refresh_stats()
	_player.health = _player.max_health
	_player.sets.wait = 0.0
	_player.sets.left = 0.0
	_player.sets.stacks = 0


func _foe(offset := Vector3(0, 0, 2)) -> Enemy:
	await _clear_enemies()
	_reset_player()
	var foe := _spawn(&"skeleton_warrior", offset)
	await ticks(70)
	foe.set_physics_process(false)
	foe.max_health = 9000.0
	foe.health = 9000.0
	foe.global_position = _player.global_position + offset
	return foe


func _deal(foe: Enemy, amount := 100.0) -> float:
	var before := foe.health
	var info := DamageInfo.new()
	info.amount = amount
	info.source = _player
	info.direction = Vector3.BACK
	foe.receive_hit(info)
	return before - foe.health


func test_table() -> void:
	print("[세트 자료]")
	for kit in SetData.ordered():
		var parts := kit.armor()
		check("%s: 네 부위와 설명" % kit.display_name, parts.size() == 4 and kit.icon != null and kit.two and kit.four and kit.text(2) and kit.text(4), parts.keys())
		for stat: StringName in kit.two.keys() + kit.four.keys():
			check("%s: %s" % [kit.id, stat], Stats.INFO.has(stat))
	for item: ItemData in Database.table("items").values():
		if item.slot in PlayerLook.SLOT_PARTS or (item.region and item.slot != "relic"):
			check("%s의 세트" % item.id, SetData.of_base(item) != null)
		elif item.slot == "relic":
			check("%s는 세트가 아님" % item.id, SetData.of_base(item) == null)


func test_count() -> void:
	print("[부위 세기]")
	_dress(&"frost", 1)
	check("한 부위는 효과가 없다", SetData.mods_of(Profile.equipped).is_empty() and not _player.sets.active)
	_dress(&"frost", 2)
	var kit: SetData = Database.table("sets")[&"frost"]
	check("두 부위 능력치", SetData.mods_of(Profile.equipped) == Dictionary(kit.two) and not _player.sets.active, SetData.mods_of(Profile.equipped))
	_dress(&"frost", 3)
	var bare := _player.defense
	Profile.equipped["weapon"] = ItemFactory.create(&"frost_knight", 0, Run.rng)
	_player.refresh_stats()
	check("지역 무기도 부위로 센다", _player.sets.active == &"frost" and _player.defense >= bare, _player.sets.active)
	Profile.equipped.erase("weapon")
	_player.refresh_stats()
	check("벗으면 꺼진다", not _player.sets.active)


func test_powers() -> void:
	print("[고유 효과]")
	var sets := _player.sets
	var foe := await _foe()
	_dress(&"crypt")
	var plain := sets.damage_multiplier()
	for i in 7:
		sets._on_death(foe, _hit_by_player())
	check("묘지: 처치가 다섯 번까지 쌓인다", is_equal_approx(plain, 1.0) and is_equal_approx(sets.damage_multiplier(), 1.15) and sets.status().size() == 4, sets.damage_multiplier())
	await ticks(int(SetEffects.CRYPT_TIME * 60.0) + 5)
	check("묘지: 시간이 지나면 사라진다", sets.stacks == 0)

	foe = await _foe()
	_dress(&"frost")
	var hurt := DamageInfo.new()
	hurt.amount = 5.0
	hurt.source = foe
	hurt.direction = Vector3.BACK
	_player.receive_hit(hurt)
	await ticks(4)
	check("만년빙: 맞으면 둘레가 언다", foe.statuses.is_held() or foe.statuses.chill > 0.5, foe.statuses.chill)

	foe = await _foe()
	_dress(&"sunken")
	_player.health = _player.max_health * 0.5
	var before := foe.health
	var low := _player.health
	_player.dodged.emit(_player.global_position)
	await ticks(4)
	check("궁정: 회피하면 물결과 회복", foe.health < before and _player.health > low, [foe.health, _player.health - low])

	foe = await _foe()
	_dress(&"void")
	var dull := sets.damage_multiplier()
	_player.dodged.emit(_player.global_position)
	check("경계: 회피한 뒤 강해진다", dull == 1.0 and is_equal_approx(sets.damage_multiplier(), 1.15))
	await ticks(int(SetEffects.VOID_TIME * 60.0) + 5)
	check("경계: 곧 돌아온다", sets.damage_multiplier() == 1.0)

	foe = await _foe()
	_dress(&"ash")
	var cold := sets.against(foe)
	for i in 5:
		_deal(foe, 1.0)
	check("병기: 다섯 번째에 불붙고 더 아프다", cold == 1.0 and foe.statuses.is_burning() and sets.against(foe) > 1.1, sets.against(foe))

	await _foe()
	_dress(&"grove")
	_player.health = _player.max_health * 0.3
	await ticks(int(SetEffects.GROVE_TIME * 60.0) + 10)
	var share := _player.health / _player.max_health
	check("숲: 위험하면 되살아난다", share > 0.56 and share < 0.75, share)
	_player.health = _player.max_health * 0.3
	await ticks(60)
	check("숲: 곧바로 다시 오지 않는다", _player.health < _player.max_health * 0.4, _player.health / _player.max_health)

	foe = await _foe()
	_dress(&"origin")
	for i in 3:
		sets.on_skill()
	before = foe.health
	var dealt := _deal(foe, 10.0)
	await ticks(4)
	check("첫 별: 세 번째 스킬 뒤 별이 떨어진다", sets.stacks == 0 and before - foe.health > dealt * 2.0, [dealt, before - foe.health])
	Profile.equipped.clear()
	_player.refresh_stats()


func _hit_by_player() -> DamageInfo:
	var info := DamageInfo.new()
	info.source = _player
	return info


## 세트, 부위, 단계마다 모양이 있고 서로 다르며, 등급이 오르면 장식이 는다.
func test_shapes() -> void:
	print("[겉모습]")
	var seen := {}
	for kit: String in SetProps.TONES:
		for part: String in ["chest", "hips", "shoulder", "arm", "leg", "sigil"]:
			var sizes: Array[int] = []
			for rarity in [0, 2, 4]:
				var mesh := SetProps.mesh(SetProps.piece(kit, part, rarity))
				sizes.append(mesh.surface_get_array_len(0) if mesh.get_surface_count() else 0)
			seen["%s%s%s" % [part, sizes, SetProps.mesh(SetProps.piece(kit, part, 0)).get_aabb()]] = true
			check("%s %s" % [kit, part], sizes[0] > 20 and sizes[2] >= sizes[0] and sizes[2] < 12000, sizes)
	check("같은 모양이 없다", seen.size() == SetProps.TONES.size() * 6, seen.size())
	for data in ClassMenu.ordered():
		var visual := CharacterVisual.new()
		_stage.add_child(visual)
		visual.dress(data, null)
		var look := PlayerLook.new(visual, data)
		var worn := {}
		var parts: Dictionary = Database.table("sets")[&"origin"].armor()
		for slot: String in parts:
			worn[slot] = {"base": String(parts[slot].id), "rarity": 5}
		look.refresh(worn, {})
		check("%s: 네 부위가 모두 보인다" % data.display_name, look._worn.size() >= 9, look._worn.size())
		visual.queue_free()
	await ticks(2)
