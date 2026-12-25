extends "res://tests/class_tests.gd"
## 2층 방의 규칙: 계단, 낭떠러지, 뛰어내리기, 고지, 적의 길찾기.
## 실행: REGION=frost godot --headless --fixed-fps 60 res://tests/terrain_tests.tscn

var _layout: DungeonLayout
var _ramp: Vector2i
var _up: Vector3
## 계단 아래, 2층 안쪽, 2층 가장자리와 그 바깥쪽 방향.
var _low: Vector3
var _top: Vector3
var _edge: Vector3
var _out: Vector3


func _ready() -> void:
	OS.set_environment("CLASS", "knight")
	Run.region_id = StringName(OS.get_environment("REGION")) if OS.has_environment("REGION") else &"crypt"
	super()


func _detach() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	await _open_stage()
	_use_stub()
	for room in _stage.find_children("*", "CombatRoom", true, false):
		room.state = CombatRoom.State.CLEARED
		room.set_physics_process(false)
		room.process_mode = Node.PROCESS_MODE_DISABLED
	# 물살 같은 방의 장치가 몸을 밀지 않게 한다.
	for gimmick in _stage.find_children("*", "RoomGimmick", true, false):
		gimmick.process_mode = Node.PROCESS_MODE_DISABLED
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	await ticks(2)
	_find_spot()
	if OS.has_environment("SHOW"):
		print("    계단 ", _ramp, " 가장자리 ", _edge, " 밖 ", _out, " ", _blockers(_edge, _edge + _out * 5.0), " / ", _blockers(_edge + _out * 5.0, _edge))
	await test_climb()
	await test_ledge()
	await test_drop()
	await test_leap()
	await test_reach()
	await test_shove_off()
	await test_chase()
	await test_perched()
	await test_shots()
	await test_lifted_nodes()
	print("%s TERRAIN TESTS passed=%d failed=%d" % [Run.region_id, _passed, _failed])
	get_tree().quit(1 if _failed else 0)


func _find_spot() -> void:
	_layout = _stage.layout
	for ramp in _layout.ramps:
		if not _layout.raised.has(ramp):
			continue
		var way := _layout.ramps[ramp]
		for dir in DungeonLayout.NEIGHBORS:
			var cell := ramp + way
			for step in 3:
				if _layout.raised.has(cell) and not _layout.ramps.has(cell) and _layout.cells.get(cell + dir, -1) == _layout.cells[cell] and not _layout.raised.has(cell + dir) and dir != -way:
					_ramp = ramp
					_up = Vector3(way.x, 0, way.y)
					_low = DungeonLayout.to_world(ramp) - _up * 3.6
					_top = DungeonLayout.to_world(ramp + way)
					_edge = DungeonLayout.to_world(cell)
					_out = Vector3(dir.x, 0, dir.y)
					return
				cell += Vector2i(way.y, way.x)
	check("2층 방을 찾음", false)


func _blockers(from: Vector3, to: Vector3) -> String:
	var query := PhysicsRayQueryParameters3D.create(from + Vector3.UP, to + Vector3.UP, 15)
	query.exclude = [_player.get_rid()]
	var hit := _stage.get_world_3d().direct_space_state.intersect_ray(query)
	return "%s → %s: %s" % [from, to, "없음" if hit.is_empty() else "%s %s" % [hit.collider, hit.position]]


func _put(who: Combatant, at: Vector3) -> void:
	who.global_position = at * Vector3(1, 0, 1)
	who.velocity = Vector3.ZERO
	who._knock = Vector3.ZERO
	who._settle()
	who.reset_physics_interpolation()


func _walk(dir: Vector3, count: int) -> void:
	_player.input.move = dir
	await ticks(count)
	_player.input.move = Vector3.ZERO


func _foe(at: Vector3, id := &"skeleton_warrior") -> Enemy:
	var foe := _spawn(id, Vector3.ZERO)
	_put(foe, at)
	await ticks(70)
	foe.max_health = 5000.0
	foe.health = 5000.0
	foe.defense = 0.0
	_put(foe, at)
	return foe


func test_climb() -> void:
	print("[계단]")
	await _clear_enemies()
	_put(_player, _low)
	await ticks(2)
	var from := _player.lift
	await _walk(_up, 100)
	check("계단으로 한 층 오름 %.2f → %.2f" % [from, _player.lift], absf(_player.lift - from - DungeonLayout.STEP) < 0.05, _player.global_position)
	check("모습도 함께 올라감", absf(_player.visual.global_position.y - _player.lift) < 0.06 and _player.global_position.y == 0.0, _player.visual.global_position.y)
	await _walk(-_up, 150)
	check("다시 내려옴", absf(_player.lift - from) < 0.05, _player.lift)


func test_ledge() -> void:
	print("[낭떠러지]")
	_put(_player, _edge + _out * 4.5)
	await _walk(-_out, 60)
	check("아래에서는 걸어 오를 수 없음", not Ground.is_raised(_player.global_position), _player.global_position)
	check("길찾기는 계단으로 돌아감", not Ground.walkable(_edge + _out * 4.0, _edge) and _path_climbs(_edge + _out * 4.0, _edge))


func _path_climbs(from: Vector3, to: Vector3) -> bool:
	var path := NavigationServer3D.map_get_path(_stage.get_world_3d().navigation_map, from, to, true)
	for i in path.size() - 1:
		if not Ground.walkable(path[i], path[i + 1]):
			return false
	return path.size() > 1 and path[-1].distance_to(to) < 1.0


func test_drop() -> void:
	print("[뛰어내리기]")
	var foe: Enemy = await _foe(_edge + _out * 4.6)
	foe.set_physics_process(false)
	_put(_player, _edge)
	_player.health = _player.max_health
	await ticks(2)
	var high := _player.lift
	await _walk(_out, 24)
	await ticks(25)
	check("위에서는 뛰어내림 %.2f → %.2f" % [high, _player.lift], high - _player.lift > 1.5 and not Ground.is_raised(_player.global_position), _player.global_position)
	check("다치지 않고, 내려찍은 자리의 적이 다침", _player.health == _player.max_health and _lost(foe) > 0.0, [_player.health, _player.max_health, _lost(foe)])


## 도약 기술은 아래에서 2층으로 올라선다.
func test_leap() -> void:
	print("[도약]")
	await _clear_enemies()
	var leap: SkillData
	for data: SkillData in Database.table("skills").values():
		if data.kind == SkillData.Kind.SLAM and data.attack.lunge > 3.0:
			leap = data
			break
	_put(_player, _edge + _out * 3.1)
	_player.face_direction(-_out)
	_player.input.aim_point = _edge - _out * 2.0
	await ticks(2)
	_player._skill = leap
	_player._attack = leap.attack
	_player._lunge = 4.5
	_player._swung = false
	_player._enter(Player.State.ATTACK)
	await ticks(60)
	check("도약 기술로 2층에 뛰어오름 (%s)" % leap.id, Ground.is_raised(_player.global_position) and _player.lift > Ground.height(_edge) - 0.1, _player.global_position)


func test_reach() -> void:
	print("[높이와 공격]")
	await _clear_enemies()
	var foe: Enemy = await _foe(_edge + _out * 2.7)
	foe.set_physics_process(false)
	_put(_player, _edge + _out * 1.3)
	_player.face_direction(_out)
	await ticks(1)
	check("한 층 아래의 적에게 칼이 닿지 않음", MeleeQuery.targets_in_arc(_player, 3.0, 360.0, MeleeQuery.ENEMY).is_empty(), MeleeQuery.targets_in_arc(_player, 3.0, 360.0, MeleeQuery.ENEMY).map(func(c: Combatant) -> String: return "%s 높이 %.1f, 나 %.1f %s" % [c.global_position, Ground.height(c.global_position), Ground.height(_player.global_position), _player.global_position]))
	var info := DamageInfo.new()
	info.amount = 100.0
	_player.prepare_hit(info, foe)
	check("위에서 치면 피해 +15%%, 고지 표시 (%.0f)" % info.amount, info.amount > 114.0 and info.label == "고지")
	info.amount = 100.0
	info.label = ""
	foe.prepare_hit(info, _player)
	check("아래에서 위로는 그대로", is_equal_approx(info.amount, 100.0))


func test_shove_off() -> void:
	print("[떠밀기]")
	await _clear_enemies()
	var foe: Enemy = await _foe(_edge + _out * 0.9)
	_put(_player, _edge - _out * 0.8)
	foe._pause = 99.0
	foe.set_physics_process(true)
	foe.move_with(_out * 5.0, 1.0 / 60.0)
	for i in 20:
		foe.move_with(_out * 4.0, 1.0 / 60.0)
	check("적은 제 발로 떨어지지 않음", Ground.is_raised(foe.global_position), foe.global_position)
	foe.shove(_out * 26.0)
	await ticks(45)
	check("떠밀리면 떨어져 다치고 비틀거림 (%.0f)" % _lost(foe), not Ground.is_raised(foe.global_position) and _lost(foe) >= foe.max_health * 0.11)


func test_chase() -> void:
	print("[추격]")
	await _clear_enemies()
	var foe: Enemy = await _foe(_low - _up * 0.5)
	_put(_player, _top + _up * 0.2)
	_player.max_health = 99999.0
	_player.health = 99999.0
	var reached := false
	for i in 420:
		await ticks(1)
		if Ground.is_raised(foe.global_position) and foe.global_position.distance_to(_player.global_position) < 3.2:
			reached = true
			break
	check("적이 계단으로 2층까지 쫓아옴", reached, foe.global_position)
	await _clear_enemies()
	# 낭떠러지 바로 아래에서 시작해도 돌아온다.
	foe = await _foe(_edge + _out * 3.2)
	_put(_player, _edge + _out * 0.9)
	reached = false
	for i in 600:
		await ticks(1)
		if OS.has_environment("SHOW") and i % 60 == 0:
			print("   ", foe.global_position, " ", Enemy.State.keys()[foe.state], " 목표 ", _player.global_position, " 길 ", foe._path if "_path" in foe else "")
		if Ground.is_raised(foe.global_position) and not _layout.ramps.has(_layout.cell_at(foe.global_position)):
			reached = true
			break
	check("벼랑 아래의 적도 계단을 찾아 돌아옴", reached, foe.global_position)


## 걷지 못하는 적이 2층 끝에 있어도 아래의 플레이어를 두고 멈춰 있지 않는다.
func test_perched() -> void:
	print("[2층의 붙박이 적]")
	await _clear_enemies()
	var worm := _spawn(&"dune_wyrm", Vector3.ZERO)
	await ticks(60)
	worm.global_position = _edge + _out * 1.0
	_put(_player, _edge + _out * 2.9)
	await ticks(2)
	check("한 층 떨어져 있음", Ground.apart(worm.global_position, _player.global_position))
	var acted := false
	for i in 600:
		_player.health = _player.max_health
		await ticks(1)
		acted = acted or worm.state == Enemy.State.WINDUP
	check("닿지 않으면 다른 수를 씀", acted)
	await _clear_enemies()


func test_shots() -> void:
	print("[화살]")
	await _clear_enemies()
	var foe: Enemy = await _foe(_edge)
	foe.set_physics_process(false)
	_put(_player, _edge + _out * 3.3)
	await ticks(1)
	var shot_attack := AttackData.new()
	shot_attack.damage_mult = 1.0
	shot_attack.projectile_speed = 15.0
	shot_attack.projectile_radius = 0.3
	shot_attack.max_range = 12.0
	var shot := Projectile.launch(_player.get_parent(), _player, shot_attack, null, -_out, MeleeQuery.ENEMY)
	shot.make_orb(Color.WHITE)
	var peak := 0.0
	for i in 40:
		await ticks(1)
		if is_instance_valid(shot):
			peak = maxf(peak, shot.get_child(-1).global_position.y)
	check("아래에서 쏜 탄이 2층의 적에게 닿음", _lost(foe) > 0.0)
	check("탄이 땅을 따라 떠오름 %.1f" % (peak - _player.lift), peak - _player.lift > 1.3)


func test_lifted_nodes() -> void:
	print("[놓이는 것]")
	await _clear_enemies()
	HealthOrb.drop(_stage, _top)
	Vfx.explosion(_top, 1.0, Color.WHITE)
	await get_tree().process_frame
	await get_tree().process_frame
	var good := 0
	var goal := Ground.height(_top)
	for node in _stage.get_children():
		if node is HealthOrb:
			good += 1 if node.find_children("*", "VisualInstance3D", true, false).any(func(v: Node3D) -> bool: return v.global_position.y > goal - 0.2) else 0
			check("구슬이 2층 바닥에 놓임", good == 1)
	check("구역의 물건은 제 방의 높이에", _stage.layout.rooms.all(func(r: DungeonLayout.Room) -> bool:
		var chest: Array = _stage.dungeon.chunks[r.id].find_children("*", "TreasureChest", true, false)
		return chest.is_empty() or chest[0].find_children("*", "VisualInstance3D", true, false).any(func(v: Node3D) -> bool: return absf(v.global_position.y - Ground.height(r.center())) < 1.5)))
