class_name PrologueStage
extends DungeonStage
## 직업마다 다른 곳에서 시작하는 첫 이야기. 조작을 익히고, 왜 내려가는지를 겪는다.
## 탐험으로 세지 않으며, 쓰러지면 처음부터 다시 선다.

const REWARD_GOLD := 100
const REWARD_SHARDS := 3
const FOE_HEALTH := 52.0
const FOE_ATTACK := 8.0
const LAST_HEALTH := 96.0

## name·note: 이름과 설명, base: 빌려 쓰는 지역, tweak: 바꿀 빛과 색,
## props: 입구방의 물건 [조각, x, z, 각도, 충돌 반경], look: 살펴볼 것의 자리, waves: 싸움마다의 적
const SETS: Dictionary[StringName, Dictionary] = {
	&"knight": {
		"name": "아르덴 성채", "note": "무너진 성문 앞", "base": &"crypt",
		"tweak": {"tint": Color(0.7, 0.69, 0.66), "ambient_color": Color(0.6, 0.62, 0.7), "ambient_energy": 0.55, "moon_energy": 1.0, "wall_decor": {"banner_red": 1.0, "banner_patternA_red": 1.0}},
		"props": [["gen_broken_gate", 5.6, -7.6, 0, 0.0], ["gen_broken_gate", -6.6, 1.2, 65, 0.0], ["sword_shield_broken", 3.4, 3.8, 40, 0.0], ["sword_shield_broken", -3.6, -5.4, 110, 0.0], ["rubble_large", 8.0, -4.6, 0, 1.4], ["rubble_half", -7.0, -6.6, 90, 1.0], ["gen_campfire", 3.2, -3.0, 0, 0.6]],
		"look": Vector2(-4.6, 4.8), "waves": [[[&"skeleton_minion", &"skeleton_minion"]], [[&"skeleton_minion", &"skeleton_minion"], [&"skeleton_warrior"]]],
	},
	&"mage": {
		"name": "불탄 마탑의 서고", "note": "재가 아직 따뜻한 곳", "base": &"crypt",
		"tweak": {"tint": Color(0.62, 0.54, 0.5), "light_color": Color(1.0, 0.6, 0.36), "ambient_color": Color(0.62, 0.55, 0.56), "ambient_energy": 0.5, "weather": RegionData.Weather.ASH, "wall_decor": {}, "corner_props": {"gen_bookcase_burnt": 1.2}, "scatter": {"gen_book_pile": 0.1}},
		"props": [["gen_bookcase_burnt", -6.6, -7.6, 0, 1.2], ["gen_bookcase", -3.4, -7.8, 0, 1.2], ["gen_bookcase_burnt", 4.0, -7.8, 0, 1.2], ["gen_bookcase", 7.2, -7.6, 0, 1.2], ["gen_bookcase_burnt", -7.8, -3.4, 90, 1.2], ["gen_book_pile", 4.4, -3.6, 0, 0.6], ["gen_book_pile", -4.0, -3.8, 80, 0.6], ["gen_book_pile", 5.8, 5.0, 30, 0.6], ["table_medium_broken", 5.6, 1.4, 20, 1.2], ["candle_triple", -6.6, 1.6, 0, 0.4]],
		"look": Vector2(-4.4, 4.4), "waves": [[[&"skeleton_minion", &"skeleton_minion"]], [[&"skeleton_minion", &"skeleton_minion"], [&"skeleton_mage"]]],
	},
	&"rogue": {
		"name": "왕도의 지하 수로", "note": "물소리보다 조용히", "base": &"sunken",
		"tweak": {"tint": Color(0.5, 0.56, 0.52), "corner_props": {"barrel_large": 0.9, "crates_stacked": 1.1, "trunk_large_A": 0.8}, "scatter": {"rubble_half": 0.02}, "weather": RegionData.Weather.NONE, "wall_decor": {}, "lamp": "torch_mounted", "light_color": Color(1.0, 0.76, 0.46), "ambient_energy": 0.5},
		"props": [["crates_stacked", -6.8, -6.4, 0, 1.4], ["barrel_large", -4.4, -7.4, 0, 0.9], ["barrel_small_stack", 6.8, -6.8, 0, 1.0], ["trunk_large_A", 6.6, 3.4, -80, 0.9], ["gen_cell_bars", 3.6, -8.2, 0, 1.3], ["gen_valve", -7.4, 1.2, 90, 0.9], ["keg", 4.2, 5.8, 0, 0.8]],
		"look": Vector2(-4.4, 4.6), "waves": [[[&"skeleton_minion", &"skeleton_minion"]], [[&"skeleton_minion", &"skeleton_archer"], [&"skeleton_minion", &"skeleton_minion"]]],
	},
	&"ranger": {
		"name": "눈숲의 빈터", "note": "하이레 마을이 있던 자리", "base": &"frost",
		"tweak": {"walls": {"gen_edge_snow": 1.0}, "doorway": "gen_edge_way", "corner_pillar": "gen_boulder_snow", "floors": {"gen_ground_snow": 1.0}, "corridor_floor": "gen_ground_snow", "lamp": "gen_lamp_post", "under_piece": "", "corner_props": {"gen_pine_snow": 1.1, "gen_snow_pile": 0.6}, "scatter": {"gen_tuft_snow": 0.18, "gen_snow_drift": 0.05}, "ambient_energy": 0.6, "wall_decor": {}},
		"props": [["gen_pine_snow", -7.4, -7.0, 0, 1.0], ["gen_pine_snow", -4.6, -8.2, 60, 1.0], ["gen_pine_snow", 5.0, -7.6, 130, 1.0], ["gen_pine_snow", 8.0, -5.4, 20, 1.0], ["gen_pine_snow", -8.2, -2.4, 200, 1.0], ["gen_tent", 5.6, -1.6, -50, 1.6], ["gen_campfire", 3.0, 2.4, 0, 0.6], ["gen_fence", -5.4, 0.8, 30, 0.9], ["gen_boulder_snow", 6.8, 5.4, 0, 1.2]],
		"look": Vector2(-4.4, 4.6), "waves": [[[&"frost_wolf", &"frost_wolf"]], [[&"frost_wolf", &"frost_wraith"], [&"frost_knight"]]],
	},
	&"cleric": {
		"name": "잠긴 성당", "note": "종이 울리지 않은 곳", "base": &"sunken",
		"tweak": {"tint": Color(0.68, 0.7, 0.72), "corner_props": {"gen_pew": 1.2}, "scatter": {}, "wall_decor": {}, "lamp": "torch_mounted", "light_color": Color(1.0, 0.86, 0.6), "ambient_energy": 0.58, "ambient_color": Color(0.6, 0.7, 0.76)},
		"props": [["gen_church_bell", 5.4, -5.6, -20, 1.2], ["gen_pew", -5.0, -2.6, 0, 1.2], ["gen_pew", -5.0, -5.0, 0, 1.2], ["gen_pew", -5.6, -7.6, 8, 1.2], ["gen_pew", 5.6, 0.6, -14, 1.2], ["candle_triple", 2.8, -7.6, 0, 0.4], ["candle_triple", -2.4, -8.2, 0, 0.4], ["gen_sunken_statue", 7.4, 5.4, -40, 1.0]],
		"look": Vector2(-4.6, 4.6), "waves": [[[&"skeleton_minion", &"skeleton_minion"]], [[&"skeleton_minion", &"skeleton_minion"], [&"drowned_wraith", &"skeleton_minion"]]],
	},
	&"berserker": {
		"name": "재의 투기장", "note": "백한 번째 판이 끝난 자리", "base": &"ash",
		"tweak": {"corner_props": {"gen_ash_people": 1.6}, "scatter": {"gen_cinder_rocks": 0.04}, "ambient_energy": 0.6},
		"props": [["gen_ash_people", -5.2, -8.0, 0, 0.0], ["gen_ash_people", 5.2, -8.0, 0, 0.0], ["gen_ash_people", -8.2, -3.6, 90, 0.0], ["gen_ash_people", -8.2, 3.8, 90, 0.0], ["gen_ash_people", 8.2, -3.6, -90, 0.0], ["sword_shield_broken", 3.6, -3.4, 50, 0.0], ["sword_shield_broken", -3.4, -4.4, 160, 0.0], ["gen_sun_banner", 5.0, -5.0, 0, 0.6]],
		"look": Vector2(-4.0, 4.6), "waves": [[[&"ash_revenant", &"ash_revenant"]], [[&"ash_revenant", &"ash_revenant"], [&"skeleton_warrior", &"ash_revenant"]]],
	},
	&"abyssal": {
		"name": "해안의 등대", "note": "사흘째 노래가 끊긴 밤", "base": &"sunken",
		"tweak": {"walls": {"gen_edge_shore": 1.0}, "doorway": "gen_edge_way", "corner_pillar": "gen_boulder", "floors": {"gen_ground_sand": 1.0}, "corridor_floor": "gen_ground_sand", "lamp": "gen_lamp_post", "under_piece": "", "corner_props": {"gen_coral": 0.7, "gen_boulder": 1.2}, "scatter": {"gen_sea_grass": 0.12, "gen_tuft_dry": 0.12}, "wall_decor": {}, "ambient_energy": 0.66, "tint": Color(0.72, 0.72, 0.66)},
		"props": [["gen_lighthouse", 6.4, -7.4, -20, 2.4], ["gen_boat", -6.4, -3.6, 70, 1.6], ["gen_net_rack", -4.6, -7.6, 0, 1.0], ["gen_wind_pine", -8.0, 2.6, 0, 0.7], ["gen_coral_tube", 4.6, 3.8, 0, 0.7], ["gen_boulder", 7.2, 5.4, 50, 1.2], ["gen_flowers_blue", 3.2, -2.6, 0, 0.0]],
		"look": Vector2(-4.4, 4.8), "waves": [[[&"drowned_wraith", &"drowned_wraith"]], [[&"drowned_wraith", &"coral_soldier"], [&"drowned_wraith", &"drowned_wraith"]]],
	},
	&"shade": {
		"name": "그믐 묘역", "note": "비석마다 그림자가 없다", "base": &"void",
		"tweak": {"tint": Color(0.62, 0.6, 0.72), "moon_energy": 1.1, "moon_color": Color(0.9, 0.88, 1.0), "ambient_color": Color(0.68, 0.66, 0.74), "light_color": Color(0.92, 0.86, 0.98), "walls": {"gen_edge_graves": 1.0}, "doorway": "gen_edge_way", "corner_pillar": "gen_boulder_dark", "floors": {"gen_ground_grave": 1.0}, "corridor_floor": "gen_ground_grave", "lamp": "gen_lamp_post", "under_piece": "", "corner_props": {"gen_grave": 0.6, "gen_dead_tree": 0.7}, "scatter": {"gen_grave_broken": 0.05, "gen_tuft_void": 0.16}, "ambient_energy": 0.85},
		"props": [["gen_open_grave", -5.4, -5.0, 0, 1.0], ["gen_grave", -7.6, -7.2, 0, 0.6], ["gen_grave_cross", -3.2, -7.8, 0, 0.6], ["gen_grave", 3.4, -7.6, 0, 0.6], ["gen_grave_broken", 6.0, -7.2, 0, 0.6], ["gen_grave", 7.6, -3.6, -30, 0.6], ["gen_grave_cross", 5.2, 2.6, -20, 0.6], ["gen_dead_tree", 7.4, 5.8, 0, 0.6], ["gen_lamp_post", 3.0, -3.4, 0, 0.4]],
		"look": Vector2(-4.4, 4.4), "waves": [[[&"skeleton_minion", &"skeleton_minion"]], [[&"skeleton_warrior", &"skeleton_minion"], [&"skeleton_warrior"]]],
	},
	&"warlock": {
		"name": "화형대의 약초밭", "note": "타다 만 장작 사이로 싹이 돋았다", "base": &"grove",
		"tweak": {"walls": {"gen_edge_field": 1.0}, "doorway": "gen_edge_way", "corner_pillar": "gen_bush", "floors": {"gen_ground_soil": 1.0}, "corridor_floor": "gen_ground_soil", "lamp": "gen_lamp_post", "under_piece": "", "corner_props": {"gen_hay": 1.1, "gen_dead_tree": 0.7}, "scatter": {"gen_tuft": 0.3, "gen_flowers": 0.08, "gen_flowers_red": 0.05}, "ambient_energy": 0.62},
		"props": [["gen_pyre", 5.0, -5.4, 0, 1.4], ["gen_garden", -5.4, -5.0, 0, 0.0], ["gen_garden", -5.4, -0.6, 0, 0.0], ["gen_garden", 5.8, 1.6, 0, 0.0], ["gen_fence", -7.8, -7.8, 0, 0.9], ["gen_cart", -4.0, -8.4, 80, 1.4], ["gen_hay", 7.6, 5.4, 0, 1.1], ["gen_signpost", 2.8, -7.4, 0, 0.4]],
		"look": Vector2(-4.4, 4.8), "waves": [[[&"skeleton_minion", &"skeleton_minion"]], [[&"skeleton_minion", &"spore_walker"], [&"skeleton_minion", &"spore_walker"]]],
	},
	&"chainer": {
		"name": "폐광 감옥", "note": "여섯 칸은 비었고 일곱째는 팽팽하다", "base": &"crypt",
		"tweak": {"tint": Color(0.52, 0.53, 0.58), "wall_decor": {}, "corner_props": {"barrel_large": 0.9, "crates_stacked": 1.1, "gen_chain_post": 0.8}, "ambient_color": Color(0.58, 0.62, 0.72), "ambient_energy": 0.46},
		"props": [["gen_cell_bars", -6.6, -7.6, 0, 1.6], ["gen_cell_bars", -3.4, -7.6, 0, 1.6], ["gen_cell_bars", 3.4, -7.6, 0, 1.6], ["gen_cell_bars", 6.6, -7.6, 0, 1.6], ["gen_cell_bars", -8.0, -4.0, 90, 1.6], ["gen_chain_post", 4.4, -2.8, 200, 0.7], ["table_medium", 6.0, 3.6, 0, 1.3], ["barrel_small_stack", -7.2, 0.8, 0, 1.0]],
		"look": Vector2(-4.4, 4.6), "waves": [[[&"skeleton_minion", &"skeleton_minion"]], [[&"skeleton_minion", &"skeleton_minion"], [&"skeleton_warrior"]]],
	},
}

## 살펴볼 것이 있는 자리.
var memento: Vector3
var _seen_memento := false
var _set: Dictionary
var _story: StoryData
var _last_room: DungeonLayout.Room
var _speaking := false
var _gem: Node3D


func _build() -> void:
	Run.region_id = &"crypt"
	Run.begin(forced_seed)
	Run.tale = true
	_set = SETS[Profile.class_id]
	_story = StoryData.of(Profile.class_id)
	Run.region_id = _set.base
	region = Database.region(_set.base).duplicate()
	region.display_name = _set.name
	region.subtitle = _set.note
	region.boss_title = _set.name
	region.climb_chance = 0.7
	region.terrace_chance = 0.0
	region.stages = 1
	region.stage_names = [] as Array[String]
	region.stage_lights = [] as Array[Color]
	region.room_names = {DungeonLayout.RoomType.START: _set.note, DungeonLayout.RoomType.COMBAT: "낯선 기척"} as Dictionary[DungeonLayout.RoomType, String]
	for key: String in _set.tweak:
		var value: Variant = _set.tweak[key]
		if value is Dictionary:
			var table: Dictionary[String, float] = {}
			table.assign(value)
			value = table
		region.set(key, value)
	layout = DungeonLayout.story(Run.run_seed, region)
	_last_room = layout.rooms[2]
	dungeon.build(layout, Run.run_seed, region)
	dungeon.furnish(0, _set.props)
	dungeon.brighten(1.45)
	dungeon.hide_all()
	_loot_rng.seed = Run.run_seed ^ 0x10075


func _start_position() -> Vector3:
	return Vector3(0, 0, 4.0)


func _populate() -> void:
	for i in 2:
		var room := layout.rooms[i + 1]
		var plan := EncounterData.new()
		plan.id = &"prologue"
		plan.kind = "combat"
		plan.region = region.id
		for wave in _set.waves[i].size():
			var group: Array[EnemyData] = []
			for id: StringName in _set.waves[i][wave]:
				group.append(Database.table("enemies")[id])
			plan.set("wave_%d" % (wave + 1), group)
		var combat := TaleRoom.new()
		combat.last = i == 1
		add_child(combat)
		combat.setup(layout, room, dungeon.gates[room.id], plan, player)
		combat_rooms[room.id] = combat
	_place_memento()
	Run.stats.rooms_total = 2
	ui.hud.minimap.setup(self)
	_listen()
	Sfx.music(region.music_ambient)
	_enter_chunk(layout.chunk_at(player.global_position))
	Events.room_locked.connect(func(room: DungeonLayout.Room) -> void:
		if room.id == 1:
			ui.hud.subtitles.say(_story.lines("prologue.fight")))
	_begin_tale()


func _place_memento() -> void:
	memento = Vector3(_set.look.x, 0, _set.look.y)
	_gem = RegionProps.node("gen_memento")
	_gem.position = memento
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.82, 0.5)
	light.light_energy = 1.4
	light.omni_range = 4.5
	light.position.y = 1.2
	_gem.add_child(light)
	dungeon.chunks[0].add_child(_gem)


## 첫 대화가 끝나면 조작을 익힌다.
func _begin_tale() -> void:
	_speaking = true
	while Router.busy:
		await get_tree().process_frame
	# 자세를 잡기 전에 멈추면 팔을 벌린 채로 굳는다.
	await get_tree().create_timer(0.35, false).timeout
	_talk("prologue.open", func() -> void:
		_speaking = false
		ui.hud.show_banner(region.display_name, region.subtitle)
		var guide := _story.lines("prologue.guide")
		if Profile.coached:
			ui.hud.subtitles.say(guide)
			return
		ui.hud.coach = Coach.start(self)
		ui.hud.subtitles.say([guide[0]] as Array[Dictionary])
		ui.hud.coach.stepped.connect(func(id: StringName) -> void:
			if id == &"attack":
				ui.hud.subtitles.say([guide[1]] as Array[Dictionary])))


func _talk(scene: String, done := Callable()) -> void:
	ui.hud.subtitles.stop()
	var menu := TalkMenu.new()
	menu.lines = _story.lines(scene)
	if done.is_valid():
		menu.finished.connect(done)
	ui.show_modal(menu)


func _physics_process(delta: float) -> void:
	super(delta)
	if _seen_memento or _speaking or ui.is_open() or Router.busy or in_combat or player.is_dead:
		return
	if player.global_position.distance_to(memento) < 1.8:
		_seen_memento = true
		Profile.shards += REWARD_SHARDS
		create_tween().tween_property(_gem, "scale", Vector3(1, 0.4, 1), 0.4)
		_talk("prologue.look", func() -> void: Events.toast.emit("조각 %d개를 얻었다" % REWARD_SHARDS, null, Color(0.65, 0.85, 1.0)))


func objective() -> String:
	if in_combat:
		return "적을 모두 처치하기"
	if way_out:
		return "심연이 연 문으로 들어가기"
	return "주변을 살피고 길을 나서기" if cleared.is_empty() else "더 안쪽으로"


func destination() -> Vector3:
	if in_combat:
		return Vector3.INF
	if way_out:
		return way_out.global_position
	if not _seen_memento and cleared.is_empty():
		return memento
	return layout.rooms[1 if not cleared.has(1) else 2].center()


func _on_combatant_died(who: Combatant, _info: DamageInfo) -> void:
	if who is Enemy:
		Profile.record_kill(who.data.id)


func _on_room_cleared(room: DungeonLayout.Room) -> void:
	in_combat = false
	cleared[room.id] = true
	Run.stats.rooms += 1
	player.heal(player.max_health * 0.5)
	if room != _last_room:
		_scatter(1, room.center(), 0.0, 1)
		ui.hud.show_banner("정적이 돌아왔다", "막혔던 길이 열렸다")
		return
	_speaking = true
	await get_tree().create_timer(1.4, false).timeout
	while ui.is_open() or Router.busy:
		await get_tree().process_frame
	_talk("prologue.end", _open_way)


func _open_way() -> void:
	_speaking = false
	var portal := ExitPortal.new()
	portal.position = _last_room.center()
	portal.on_enter = _complete
	add_child(portal)
	portal.activate()
	way_out = portal
	ui.hud.show_banner("심연이 문을 열었다", "빛 속으로 걸어 들어가자")


func _complete() -> void:
	if player.is_dead or not Run.active:
		return
	player.play_victory()
	Profile.gold += REWARD_GOLD
	Events.toast.emit("금화 +%d" % REWARD_GOLD, null, Color(1.0, 0.85, 0.5))
	await get_tree().create_timer(1.1).timeout
	leave()


## 이야기를 마치거나 건너뛰고 세계로 나간다.
func leave() -> void:
	if not Run.active:
		return
	Profile.see("prologue")
	Run.finish(true)
	Run.region_id = &"crypt"
	Profile.world_at = Vector2.INF
	Profile.save()
	Router.go(Router.HUB)


## 아직 이야기의 시작이다. 잃는 것 없이 다시 선다.
func _on_player_died() -> void:
	Engine.time_scale = 0.35
	await get_tree().create_timer(0.9, true, false, true).timeout
	Engine.time_scale = 1.0
	ui.hud.show_banner("아직 끝나지 않았다", "숨을 고르고 다시 일어선다")
	await get_tree().create_timer(1.6).timeout
	Run.finish(false)
	Router.go(Router.PROLOGUE)


## 첫 싸움의 적은 어느 지역에서 왔든 같은 만큼 약하다.
class TaleRoom:
	extends CombatRoom
	var last := false

	func _empower(enemy: Enemy) -> void:
		var place := Run.region()
		var tough := LAST_HEALTH if last and enemy.data.max_health > 80.0 else FOE_HEALTH
		enemy.empower(tough / (enemy.data.max_health * place.enemy_health), FOE_ATTACK / (enemy.data.attack_power * place.enemy_attack))
