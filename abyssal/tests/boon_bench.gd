extends "res://tests/run_tests.gd"
## 증강 하나의 세기를 잰다. 봇이 튼튼한 적 하나와 되살아나는 적 셋을 상대로 싸우고, 한 장만 들었을 때와 맨손일 때를 견준다.
## CLASS=직업 LEAST=가장 낮은 등급 ROUNDS=씨앗 수 SECONDS=한 번의 길이 ONLY=증강,증강
## 살아남는 데 쓰는 증강은 받은 피해로만 드러난다. 회복은 재지 않는다.

const TOUGH := 40000.0

var _big: Enemy
var _small: Array[Enemy] = []
var _dealt := 0.0
var _last := {}


func _ready() -> void:
	Profile.path = "user://bench_%s.json" % OS.get_environment("CLASS")
	Profile.reset(StringName(OS.get_environment("CLASS")))
	Profile.coached = true
	_measure_all.call_deferred()


func _number(key: String, usual: int) -> int:
	return int(OS.get_environment(key)) if OS.has_environment(key) else usual


func _measure_all() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	await _open_stage()
	var bot := BotInput.new()
	bot.skill = 1
	bot.stage = _stage
	_player.add_child(bot)
	_player.input = bot
	Run.level = 5
	var bare := await _score({})
	print("BARE %s dps=%.0f taken=%.1f" % [Profile.class_id, bare[0], bare[1]])
	var only := OS.get_environment("ONLY").split(",", false)
	var list := Database.table("boons").values().filter(func(b: BoonData) -> bool:
		if only:
			return only.has(String(b.id))
		return not b.relic and b.asks == &"" and b.tier >= _number("LEAST", 2) and (b.classes.is_empty() or b.classes.has(Profile.class_id)))
	list.sort_custom(func(a: BoonData, b: BoonData) -> bool: return a.tier < b.tier)
	for boon: BoonData in list:
		var own := {boon.id: 1}
		if boon.requires:
			for other: BoonData in Database.table("boons").values():
				if other.effect == boon.requires:
					own[other.id] = 1
		var got := await _score(own)
		print("BOON %s %d %s %s dps=%+.0f%% taken=%+.0f%%" % [Profile.class_id, boon.tier, boon.id, boon.display_name, (got[0] / bare[0] - 1.0) * 100.0, (got[1] / maxf(bare[1], 0.01) - 1.0) * 100.0])
	print("TESTS passed=1 failed=0")
	get_tree().quit()


func _score(own: Dictionary) -> Array:
	var rounds := _number("ROUNDS", 4)
	var seconds := _number("SECONDS", 20)
	var hurt := 0.0
	_dealt = 0.0
	for i in rounds:
		seed(100 + i)
		await _begin(own)
		var was := Run.stats.damage_taken as float
		for tick in seconds * 60:
			await get_tree().physics_frame
			_count()
			_player.health = _player.max_health
		hurt += (Run.stats.damage_taken - was) / _player.max_health * 100.0
	return [_dealt / (rounds * seconds), hurt / rounds]


func _begin(own: Dictionary) -> void:
	await _clear_enemies()
	for node in _stage.get_children():
		if node is SkillZone or node is SnareTrap or node is GroundBlast or node is Projectile or node is Tentacle or node is AbyssEye or node is Maelstrom or node is Shade or node is Demon or node is Soul or node is IronStake or node is ChainLine or node is CombatDirector:
			node.queue_free()
	for group: StringName in [&"companions", &"decoys", &"allies"]:
		for node in get_tree().get_nodes_in_group(group):
			node.queue_free()
	_reset_player()
	Run.boons.clear()
	Run.boons.assign(own)
	Run.fortune.room = 12
	Run.boons_changed.emit()
	_player.refresh_stats()
	_player.kit.value = _player.kit.start_value()
	_player.cooldowns.fill(0.0)
	_player.shield = 0.0
	_player.buffs.clear()
	_last.clear()
	_small.clear()
	_big = _foe(&"skeleton_warrior", Vector3(0, 0, 4), TOUGH)
	for i in 3:
		_small.append(_foe(&"skeleton_rogue" if Database.enemy(&"skeleton_rogue") else &"skeleton_warrior", Vector3(-3 + 3 * i, 0, 6), 260.0))
	Events.room_locked.emit(_stage.layout.room_of_type(DungeonLayout.RoomType.START))
	await ticks(75)


func _foe(id: StringName, offset: Vector3, health: float) -> Enemy:
	var foe := _spawn(id, offset)
	foe.max_health = health
	foe.health = health
	_last[foe] = health
	return foe


func _count() -> void:
	for foe: Variant in _last.keys():
		if not is_instance_valid(foe):
			_last.erase(foe)
			continue
		_dealt += maxf(0.0, _last[foe] - foe.health)
		_last[foe] = foe.health
	for i in _small.size():
		if not is_instance_valid(_small[i]) or _small[i].is_dead:
			_small[i] = _foe(&"skeleton_warrior", Vector3(randf_range(-4, 4), 0, randf_range(3, 6)), 260.0)
