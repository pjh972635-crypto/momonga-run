class_name EndlessStage
extends DungeonStage
## 끝없는 심연: 쓰러질 때까지 내려간다. 끝나는 층은 없다.
## 한 층은 네 물결과 왕 하나다. 네 물결은 그 지역의 무대에서, 왕은 왕의 자리에서 싸운다.
## 왕을 이기면 심연의 법칙이 하나 늘고, 더 깊은 층의 새 무대로 떨어진다.

const REST := 4.0
const BOSS_REST := 9.0
const HEAL := 0.07
const BOSS_HEAL := 0.35
const STAR_WAIT := 5.0

## 시험용: 이 물결부터 시작한다.
static var first_wave := 1

var wave := 0
var laws: Dictionary[StringName, int] = {}
var rest_left := REST
var arena: EndlessRoom
var plan: WavePlan
var _live: Array[RoomGimmick] = []
var _law_rng := RandomNumberGenerator.new()
var _star_wait := STAR_WAIT
var _theme: RegionData
## 지금 무대가 맡은 물결들: 층마다 둘(물결 무대, 왕의 자리).
var _place := -1
var _falling := false


func _build() -> void:
	Run.region_id = Run.ENDLESS
	Run.begin(forced_seed)
	Angling.unpack()
	region = Run.region()
	wave = first_wave - 1
	_theme = WavePlan.theme_of(wave + 1, Run.run_seed)
	_place = _place_of(wave + 1)
	layout = _lay_out()
	dungeon.build(layout, Run.run_seed, _theme)
	_loot_rng.seed = Run.run_seed ^ 0x10075
	_law_rng.seed = Run.run_seed ^ 0x1a3


## 몇 층인가. 첫 층은 1이다.
static func floor_of(number: int) -> int:
	return (number - 1) / WavePlan.BOSS_EVERY + 1


static func _place_of(number: int) -> int:
	return floor_of(number) * 2 + (1 if WavePlan.is_boss_wave(number) else 0)


## 왕은 넓고 평평한 자리에서, 물결은 시드마다 다른 무대에서 맞는다.
func _lay_out() -> DungeonLayout:
	return DungeonLayout.arena(hash([Run.run_seed, _place]), _theme, WavePlan.is_boss_wave(wave + 1))


func _start_position() -> Vector3:
	return Vector3(0, 0, 3)


func _populate() -> void:
	_open_arena()
	discovered[0] = true
	chunk = 0
	ui.hud.minimap.setup(self)
	_listen()
	Events.room_entered.emit(layout.rooms[0])
	Sfx.music(region.music_ambient)
	ui.hud.show_banner(region.display_name, "최고 기록  물결 %d" % Run.best_before if Run.best_before else region.subtitle)
	_prepare()


func _open_arena() -> void:
	arena = _make_room()
	add_child(arena)
	var idle := EncounterData.new()
	idle.wave_1 = []
	arena.setup(layout, layout.rooms[0], [], idle, player)
	arena.laws = laws
	combat_rooms[0] = arena


func _make_room() -> EndlessRoom:
	return EndlessRoom.new()


func _loot_region() -> StringName:
	return _theme.id


## 다음 물결을 미리 정해 둔다.
func _prepare() -> void:
	plan = WavePlan.build(wave + 1, Run.run_seed, laws.get(&"court", 0))


# --- 더 깊은 곳으로 ---

## 화면이 어두운 사이에 무대를 새로 짓고 그 가운데로 떨어진다.
func _descend() -> void:
	_falling = true
	_place = _place_of(wave + 1)
	_theme = plan.theme
	var throne := WavePlan.is_boss_wave(wave + 1)
	Sfx.play(&"secret", -4.0)
	Vfx.explosion(player.global_position, 2.4, _theme.accent)
	await Router.veil("왕의 자리" if throne else "심연 %d층" % floor_of(wave + 1), _theme.display_name, _rebuild)
	if not is_inside_tree():
		return
	_falling = false
	rest_left = 2.0
	ui.hud.show_banner("왕의 자리" if throne else "심연 %d층" % floor_of(wave + 1), _theme.display_name if throne else _theme.room_name(RoomType.COMBAT))
	Vfx.dust(player.global_position, 14)
	Events.camera_shake.emit(0.5)


func _rebuild() -> void:
	_clear_gimmicks()
	for zone in get_tree().get_nodes_in_group(&"linger"):
		zone.queue_free()
	_gather_drops()
	arena.queue_free()
	var old := dungeon
	remove_child(old)
	old.queue_free()
	layout = _lay_out()
	dungeon = DungeonBuilder.new()
	dungeon.name = "Dungeon"
	add_child(dungeon)
	dungeon.build(layout, hash([Run.run_seed, _place, 1]), _theme)
	dungeon.bake()
	_apply_region()
	Settings.match_brightness($Environment.environment, _theme.web_exposure)
	_apply_quality()
	_open_arena()
	var start := _start_position()
	player.velocity = Vector3.ZERO
	player.global_position = start
	player.reset_physics_interpolation()
	var friends := get_tree().get_nodes_in_group(&"allies") + get_tree().get_nodes_in_group(&"companions")
	for i in friends.size():
		if friends[i] != player:
			friends[i].global_position = start + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / friends.size()) * 1.5
			friends[i].reset_physics_interpolation()
	camera_rig.snap()


## 줍지 못한 것은 챙겨 간다. 가방이 차 있으면 새 무대에 함께 떨어진다.
func _gather_drops() -> void:
	var broken := 0
	for drop: Node3D in get_tree().get_nodes_in_group(&"drops"):
		if drop is ItemDrop:
			if not Run.add_item(drop.item):
				# 가방이 가득 차 못 주운 장비는 끝없이 쌓이므로 조각으로 바꾼다.
				broken += ItemFactory.shard_value(drop.item)
				Profile.tally("dismantled")
		elif drop is LorePage:
			Profile.add_page(drop.data.id)
		drop.queue_free()
	if broken:
		Profile.shards += broken
		Events.toast.emit("가방이 가득 차 장비를 조각 %d개로 바꿨다" % broken, null, UiStyle.GOLD)


func _clear_gimmicks() -> void:
	for old in _live:
		if is_instance_valid(old):
			old.queue_free()
	_live.clear()


func _physics_process(delta: float) -> void:
	super(delta)
	if player.is_dead:
		return
	if in_combat:
		_rain_stars(delta)
		return
	if _falling or Router.busy or ui.is_open() or wants_draw() or not Run.active:
		return
	_wait(delta)


## 싸움과 싸움 사이.
func _wait(delta: float) -> void:
	rest_left -= delta
	if rest_left <= 0.0:
		if _place != _place_of(wave + 1):
			_descend()
		else:
			_begin_wave()


func _begin_wave() -> void:
	wave += 1
	player.safe = false
	_clear_gimmicks()
	for id in plan.gimmicks:
		_live.append(RoomGimmick.create(id, self, arena, layout, player, _law_rng.randi()))
	_herald()
	Sfx.play(&"secret", -6.0)
	arena.start(plan)


func _herald() -> void:
	ui.hud.show_banner("물결 %d" % wave, "왕이 내려온다" if plan.boss else plan.title())


func _rain_stars(delta: float) -> void:
	var power: int = laws.get(&"stars", 0)
	if power == 0:
		return
	_star_wait -= delta
	if _star_wait > 0.0:
		return
	_star_wait = STAR_WAIT / (1.0 + 0.3 * (power - 1))
	var here := player.global_position
	var ahead := here + player.velocity.limit_length(6.0) * 0.6 + Vector3(0.1, 0, 0)
	RoomGimmick.KINDS[&"rift_burst"].line(self, here, ahead, 2 + power, 0.1, 1.05, Color(1.0, 0.8, 0.4))


func destination() -> Vector3:
	return Vector3.INF


func objective() -> String:
	if in_combat:
		var left := arena.enemies_left()
		for group in plan.groups.slice(arena._wave):
			left += group.size()
		return "내려온 왕을 쓰러뜨리기" if WavePlan.is_boss_wave(wave) else "남은 적 %d" % left
	var next := "다음 물결" if _place == _place_of(wave + 1) else "왕의 자리" if WavePlan.is_boss_wave(wave + 1) else "심연 %d층" % floor_of(wave + 1)
	return "%s까지 %d초" % [next, ceili(maxf(rest_left, 0.0))]


# --- 보상과 법칙 ---

func _on_combatant_died(who: Combatant, info: DamageInfo) -> void:
	super(who, info)
	var enemy := who as Enemy
	if enemy and enemy.data.rank < EnemyData.Rank.BOSS and laws.get(&"ruin", 0) > 0 and in_combat:
		var spot := enemy.global_position * Vector3(1, 0, 1)
		RoomGimmick.KINDS[&"rift_burst"].line(self, spot, spot + Vector3.RIGHT, 1, 0.08 + 0.03 * laws[&"ruin"], 0.95, Color(1.0, 0.5, 0.2))


## 다음 싸움이 시작될 때까지는 늦게 피어오른 구름에도 다치지 않는다.
func _shelter() -> void:
	player.safe = true


func _on_room_cleared(_room: DungeonLayout.Room) -> void:
	in_combat = false
	_quiet()
	Run.stats.rooms = wave
	Run.stats.rooms_total = wave
	Run.fortune.waiting = false
	var boss := WavePlan.is_boss_wave(wave)
	Run.add_gold(12 + wave * 3, "물결")
	Run.add_souls(12 + wave * 2)
	if not player.is_dead:
		player.heal(player.max_health * (BOSS_HEAL if boss else HEAL))
	rest_left = BOSS_REST if boss else REST
	if boss:
		_scatter(2, Vector3(0, 0, 1), 0.6 + region.luck + wave * 0.03, 2 if wave < 15 else 3)
		var core := MaterialData.of_region(Run.ENDLESS)
		var cores := 1 + wave / 20
		Run.add_material(core.id, cores)
		Events.toast.emit("%s  +%d" % [core.display_name, cores], core.icon, core.color)
		_add_law()
		Run.fortune.widen(1)
	else:
		ui.hud.show_banner("물결 %d 돌파" % wave, "새로운 기록" if wave > Run.best_before else "")
	Profile.record_endless(wave, int(Run.stats.kills), int(Run.stats.time))
	Profile.save()
	_prepare()


func _add_law() -> void:
	var id := AbyssLaw.pick(laws, _law_rng)
	laws[id] = laws.get(id, 0) + 1
	player.mending = pow(0.6, laws.get(&"thirst", 0))
	var law: Dictionary = AbyssLaw.TABLE[id]
	ui.hud.show_banner("심연의 법칙:  %s" % law.name, law.text)
	Events.toast.emit("바닥이 갈라진다. 더 깊은 곳이 기다린다", null, Color(0.6, 0.85, 1.0))


## 일시정지 창에서 스스로 그만둔다. 끝없는 심연에서는 어떻게 끝나도 모두 가져간다.
func settle() -> void:
	in_combat = false
	set_physics_process(false)
	Sfx.music(region.music_ambient, 1.0)
	_complete()
