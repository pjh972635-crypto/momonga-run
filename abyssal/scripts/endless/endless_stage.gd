class_name EndlessStage
extends DungeonStage
## 끝없는 심연: 무대 하나에서 물결을 끝없이 버틴다.
## 다섯 물결마다 왕이 내려오고, 이기면 심연의 법칙이 하나 늘며 잠깐 귀환의 문이 열린다.

const SIZE := Vector2i(9, 9)
const REST := 4.0
const BOSS_REST := 18.0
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
var portal: ExitPortal

var _live: Array[RoomGimmick] = []
var _law_rng := RandomNumberGenerator.new()
var _star_wait := STAR_WAIT
var _theme: RegionData


func _build() -> void:
	Run.region_id = Run.ENDLESS
	Run.begin(forced_seed)
	region = Run.region()
	layout = DungeonLayout.single_room(RoomType.COMBAT, SIZE)
	for spot: Vector2i in [Vector2i(-3, -2), Vector2i(3, 2), Vector2i(2, -3), Vector2i(-2, 3)]:
		layout.rooms[0].pillars.append(spot)
	dungeon.build(layout, Run.run_seed, region)
	_loot_rng.seed = Run.run_seed ^ 0x10075
	_law_rng.seed = Run.run_seed ^ 0x1a3
	wave = first_wave - 1


func _start_position() -> Vector3:
	return Vector3(0, 0, 3)


func _populate() -> void:
	arena = EndlessRoom.new()
	add_child(arena)
	var idle := EncounterData.new()
	idle.wave_1 = []
	arena.setup(layout, layout.rooms[0], [], idle, player)
	arena.laws = laws
	combat_rooms[0] = arena
	discovered[0] = true
	chunk = 0
	ui.hud.minimap.setup(self)
	_listen()
	Events.room_entered.emit(layout.rooms[0])
	Sfx.music(region.music_ambient)
	ui.hud.show_banner(region.display_name, "최고 기록  물결 %d" % Run.best_before if Run.best_before else region.subtitle)
	_prepare()


func _loot_region() -> StringName:
	return _theme.id


## 다음 물결을 미리 정해 두고, 무대의 빛을 그 지역의 것으로 물들인다.
func _prepare() -> void:
	plan = WavePlan.build(wave + 1, Run.run_seed, laws.get(&"court", 0))
	if _theme == null or plan.theme != _theme:
		_theme = plan.theme
		_repaint()


func _repaint() -> void:
	var environment: Environment = $Environment.environment
	var tween := create_tween().set_parallel()
	var into := func(own: Color, theirs: Color) -> Color: return own.lerp(theirs, 0.62)
	tween.tween_property(environment, "ambient_light_color", into.call(region.ambient_color, _theme.ambient_color), 1.6)
	tween.tween_property(environment, "fog_light_color", into.call(region.fog_color, _theme.fog_color), 1.6)
	tween.tween_property(environment, "background_color", into.call(region.background, _theme.background), 1.6)
	tween.tween_property($Moon, "light_color", into.call(region.moon_color, _theme.moon_color), 1.6)
	dungeon.repaint(_theme if _theme.glow != RegionData.Glow.NONE else region, into.call(region.tint, _theme.tint))
	set_weather(_theme.weather if _theme.weather != RegionData.Weather.NONE else region.weather)


func _physics_process(delta: float) -> void:
	super(delta)
	if player.is_dead:
		return
	if in_combat:
		_rain_stars(delta)
		return
	if Router.busy or ui.is_open() or Run.pending_choices > 0 or not Run.active:
		return
	rest_left -= delta
	if rest_left <= 0.0:
		_begin_wave()


func _begin_wave() -> void:
	wave += 1
	if is_instance_valid(portal):
		portal.queue_free()
	for old in _live:
		if is_instance_valid(old):
			old.queue_free()
	_live.clear()
	for id in plan.gimmicks:
		_live.append(RoomGimmick.create(id, self, arena, layout, player, _law_rng.randi()))
	var boss := WavePlan.is_boss_wave(wave)
	ui.hud.show_banner("물결 %d" % wave, "왕이 내려온다" if boss else _theme.display_name)
	Sfx.play(&"secret", -6.0)
	arena.start(plan)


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
	return portal.global_position if is_instance_valid(portal) else Vector3.INF


func objective() -> String:
	if in_combat:
		var left := arena.enemies_left()
		for group in plan.groups.slice(arena._wave):
			left += group.size()
		return "내려온 왕을 쓰러뜨리기" if WavePlan.is_boss_wave(wave) else "남은 적 %d" % left
	return "다음 물결까지 %d초" % ceili(maxf(rest_left, 0.0))


# --- 보상과 법칙 ---

func _on_combatant_died(who: Combatant, info: DamageInfo) -> void:
	super(who, info)
	var enemy := who as Enemy
	if enemy and enemy.data.rank < EnemyData.Rank.BOSS and laws.get(&"ruin", 0) > 0 and in_combat:
		var spot := enemy.global_position * Vector3(1, 0, 1)
		RoomGimmick.KINDS[&"rift_burst"].line(self, spot, spot + Vector3.RIGHT, 1, 0.08 + 0.03 * laws[&"ruin"], 0.95, Color(1.0, 0.5, 0.2))


func _on_room_cleared(_room: DungeonLayout.Room) -> void:
	in_combat = false
	Run.stats.rooms = wave
	Run.stats.rooms_total = wave
	var boss := WavePlan.is_boss_wave(wave)
	Run.add_gold(12 + wave * 3, "물결")
	Run.add_xp(12 + wave * 2)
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
		_open_portal()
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
	Events.toast.emit("귀환의 문이 잠시 열렸다. 지금 나가면 모두 가져간다", null, Color(0.6, 0.85, 1.0))


## 서 있던 자리에 문이 겹치지 않게 무대 가장자리에 연다.
func _open_portal() -> void:
	portal = ExitPortal.new()
	portal.position = DungeonLayout.to_world(Vector2i(0, -3 if player.global_position.z > -4.0 else 3))
	portal.on_enter = _complete
	add_child(portal)
	portal.activate()
