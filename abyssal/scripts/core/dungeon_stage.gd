class_name DungeonStage
extends Stage
## 잊힌 지하묘지 한 층의 탐험 진행.

## 테스트용 고정 시드. 0이면 무작위.
static var forced_seed := 0

const XP_ORB_COLOR := Color(0.55, 0.8, 1.0)
const RoomType := DungeonLayout.RoomType

var combat_rooms: Dictionary[int, CombatRoom] = {}
var discovered: Dictionary[int, bool] = {}
var cleared: Dictionary[int, bool] = {}
var chunk := -1
var in_combat := false

var _loot_rng := RandomNumberGenerator.new()


func _build() -> void:
	Run.begin(forced_seed)
	layout = DungeonLayout.generate(Run.run_seed)
	dungeon.build(layout, Run.run_seed)
	dungeon.hide_all()
	_loot_rng.seed = Run.run_seed ^ 0x10075


func _start_position() -> Vector3:
	return layout.room_of_type(RoomType.START).center()


func _populate() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Run.run_seed ^ 0xe4c0
	var used: Array[StringName] = []
	for room in layout.rooms:
		var holder := dungeon.chunks[room.id]
		if room.locks():
			var kind := "boss" if room.type == RoomType.BOSS else "elite" if room.type == RoomType.ELITE else "combat"
			var encounter := EncounterData.pick(kind, room.depth, rng, used)
			used.append(encounter.id)
			var combat := CombatRoom.new()
			add_child(combat)
			combat.setup(layout, room, dungeon.gates[room.id], encounter, player)
			combat_rooms[room.id] = combat
		elif room.type == RoomType.TREASURE:
			var chest := TreasureChest.new()
			chest.position = room.center()
			chest.rotation.y = PI * 0.25
			chest.opened.connect(_on_chest_opened.bind(room))
			holder.add_child(chest)
		elif room.type == RoomType.REST:
			var shrine := RestShrine.new()
			shrine.position = room.center()
			holder.add_child(shrine)
	Run.stats.rooms_total = combat_rooms.size()
	ui.hud.minimap.setup(self)
	Events.room_locked.connect(func(_room: DungeonLayout.Room) -> void: in_combat = true)
	Events.room_cleared.connect(_on_room_cleared)
	Events.combatant_died.connect(_on_combatant_died)
	Events.player_died.connect(_on_player_died)
	Events.boss_engaged.connect(func(boss: Boss) -> void: camera_rig.look_at_event(boss, Boss.INTRO_TIME - 0.5))
	Run.leveled_up.connect(_on_leveled_up)
	Run.loot_gained.connect(_on_loot)
	Sfx.music(&"music_ambient")
	ui.hud.show_banner("잊힌 지하묘지", "ZONE 01")
	_enter_chunk(layout.chunk_at(player.global_position))


func _physics_process(_delta: float) -> void:
	var current := layout.chunk_at(player.global_position)
	if current >= 0 and current != chunk:
		_enter_chunk(current)
	if Run.pending_choices > 0 and not in_combat and not player.is_dead and not player.is_busy() and not ui.is_open() and not Router.busy:
		ui.open_level_up()


func _process(_delta: float) -> void:
	dungeon.reveal_enemies(player.global_position)


func _enter_chunk(id: int) -> void:
	chunk = id
	for shown in layout.revealed_by(id):
		if dungeon.reveal(shown):
			discovered[shown] = true
			if combat_rooms.has(shown):
				combat_rooms[shown].awaken()
	if id < DungeonLayout.CORRIDOR:
		Events.room_entered.emit(layout.rooms[id])


# --- 보상 ---

func _on_combatant_died(who: Combatant, _info: DamageInfo) -> void:
	var enemy := who as Enemy
	if enemy == null:
		return
	Profile.record_kill(enemy.data.id)
	Run.add_xp(enemy.data.xp)
	Run.add_gold(roundi(enemy.data.gold * _loot_rng.randf_range(0.8, 1.25)))
	if _loot_rng.randf() < enemy.data.item_chance:
		_scatter(enemy.data.item_count, enemy.global_position, 0.1 * layout.rooms.size(), enemy.data.min_item_rarity)


func _on_chest_opened(pos: Vector3, room: DungeonLayout.Room) -> void:
	Run.add_gold(_loot_rng.randi_range(25, 45) + room.depth * 5)
	cleared[room.id] = true
	_scatter(2, pos, 0.25 + room.depth * 0.08, 1)


func _scatter(count: int, pos: Vector3, luck: float, minimum: int) -> void:
	var start := _loot_rng.randf() * TAU
	for i in count:
		var item := ItemFactory.roll(_loot_rng, luck, minimum)
		var to := pos + Vector3.FORWARD.rotated(Vector3.UP, start + TAU * i / count) * 2.0
		if not MeleeQuery.has_line_of_sight(get_world_3d(), pos, to) or layout.chunk_at(to) != layout.chunk_at(pos):
			to = pos
		# 소품이나 벽 속에 떨어지면 주울 수 없으므로 걸을 수 있는 바닥으로 옮긴다.
		to = NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, to)
		ItemDrop.drop(self, item, pos * Vector3(1, 0, 1), to * Vector3(1, 0, 1))


func _on_loot(item: Dictionary) -> void:
	Events.toast.emit("%s  %s" % [ItemFactory.RARITY_NAMES[item.rarity], ItemFactory.title(item)], ItemFactory.data(item).icon, ItemFactory.color(item))


func _on_leveled_up(level: int) -> void:
	Sfx.play(&"level_up", -2.0)
	Vfx.explosion(player.global_position, 1.5, XP_ORB_COLOR)
	ui.hud.show_banner("레벨 %d" % level, "전투가 끝나면 능력을 고를 수 있다" if in_combat else "")


# --- 진행 ---

func _on_room_cleared(room: DungeonLayout.Room) -> void:
	in_combat = false
	cleared[room.id] = true
	Run.stats.rooms += 1
	Profile.save()
	if room.type != RoomType.BOSS:
		ui.hud.show_banner("정적이 돌아왔다", "막혔던 길이 열렸다")
		return
	ui.hud.show_banner("왕이 다시 잠들었다", "귀환의 문이 열렸다")
	var portal := ExitPortal.new()
	portal.position = room.center()
	portal.on_enter = _complete
	add_child(portal)
	portal.activate()


func _complete() -> void:
	if player.is_dead:
		return
	player.play_victory()
	Events.run_completed.emit()
	var result := Run.finish(true)
	await get_tree().create_timer(1.6).timeout
	ui.open_result(result)


func _on_player_died() -> void:
	Sfx.music(&"", 1.0)
	var result := Run.finish(false)
	Engine.time_scale = 0.35
	await get_tree().create_timer(0.9, true, false, true).timeout
	Engine.time_scale = 1.0
	await get_tree().create_timer(0.8).timeout
	ui.open_result(result)
