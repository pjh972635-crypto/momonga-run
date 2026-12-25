class_name DescentStage
extends EndlessStage
## 이어지는 한 판: 혼을 모아 능력을 뽑으며 세 막을 이어서 내려간다.
## 싸움이 끝나면 보상을 받고, 문이 열리고, 고른 문 너머의 새 무대로 떨어진다.
## 끝의 목소리를 이기면 돌아가거나 끝 아래로 더 내려간다. 거기서 쓰러져도 이긴 판이다.
## 걸음 번호는 wave에 있다 (EndlessStage).

## 시험용
static var first_step := 1
static var forced_destiny := &""

const START_REST := 1.6
const ARRIVE_REST := 1.5
const HEAL_STEP := 0.05
const HEAL_LORD := 0.4
## 장비로 앞선 만큼을 이만큼 덜어 낸다. 1이면 장비가 소용없고 0이면 장비가 판을 정한다.
const LEVEL_BY := 0.88
const SOULS := 1.0

var doors: Array[FateDoor] = []
## 이번 걸음으로 올 때 고른 문.
var door := {"id": &"draw", "elite": false}
var edge := Vector2.ONE
var won := false
var _begun := false


func _build() -> void:
	Run.region_id = Run.DESCENT
	Run.begin(forced_seed)
	Run.unpack_fare()
	wave = first_step - 1
	_spoils = 0.25
	_loot_rng.seed = Run.run_seed ^ 0x10075
	_law_rng.seed = Run.run_seed ^ 0x1a3
	_prepare()
	_theme = plan.theme
	region = _theme
	_place = wave + 1
	layout = _lay_out()
	dungeon.build(layout, Run.run_seed, _theme)


func _lay_out() -> DungeonLayout:
	return DungeonLayout.arena(hash([Run.run_seed, _place]), _theme, plan.boss)


func _prepare() -> void:
	plan = DescentPlan.plan_step(wave + 1, Run.run_seed, door.elite, door.id == &"curse")


func _make_room() -> EndlessRoom:
	var made := DescentRoom.new()
	made.edge = edge
	made.plan = plan
	return made


func _populate() -> void:
	edge = _measure()
	_open_arena()
	discovered[0] = true
	chunk = 0
	ui.hud.minimap.setup(self)
	_listen()
	_narrate()
	Run.stats.rooms_total = DescentPlan.LAST
	Events.room_entered.emit(layout.rooms[0])
	Sfx.music(_theme.music_ambient)
	rest_left = START_REST
	ui.hud.show_banner("%s   %s" % [DescentPlan.act_name(plan.act), _theme.display_name], _theme.subtitle)


## 가지고 온 장비가 이 직업의 맨몸보다 얼마나 앞서는가. 새 저장본도 오래된 저장본도 같은 판을 겨룬다.
func _measure() -> Vector2:
	var bare := player.class_data
	var hurt := bare.attack_power * (1.0 + bare.crit_chance * (bare.crit_mult - 1.0))
	var strong := player.attack_power * (1.0 + player.crit_chance * (player.crit_mult - 1.0)) * player._haste
	var body := bare.max_health / DamageInfo.mitigate(100.0, bare.defense)
	var tough := player.max_health / DamageInfo.mitigate(100.0, player.defense)
	return Vector2(pow(maxf(strong / hurt, 1.0), LEVEL_BY), pow(maxf(tough / body, 1.0), LEVEL_BY))


## 이야기는 이 판에서 한 번씩만 흐른다. 이미 그 지역을 이야기로 돌파했으면 조용하다.
func _narrate() -> void:
	Events.boss_engaged.connect(func(_boss: Boss) -> void: tell("boss"))
	Events.boss_phase.connect(func(_boss: Boss, _phase: int) -> void: tell("half"))


func tell(moment: String) -> void:
	var story := StoryData.of(Profile.class_id)
	var scene := "%s.%s" % [region.id, moment]
	if story == null or not story.has_scene(scene) or Profile.has_seen("down." + scene) or Profile.has_seen("%s.won" % region.id):
		return
	Profile.see("down." + scene)
	ui.hud.subtitles.say(story.lines(scene))


## 장비는 지금까지 닿아 본 가장 깊은 곳의 것이, 재료와 유물은 지금 있는 곳의 것이 나온다.
func _loot_region() -> StringName:
	return Vow.reward_region().id


func _home() -> StringName:
	return region.id


# --- 싸움과 싸움 사이 ---

func _wait(delta: float) -> void:
	if not _begun:
		_begin()
		return
	if doors or _falling:
		return
	rest_left -= delta
	if rest_left <= 0.0:
		_begin_wave()


## 판의 첫머리: 운명을 고르고, 첫 장을 공짜로 뽑는다.
func _begin() -> void:
	_begun = true
	if forced_destiny == &"none" or Profile.descent_runs() == 0 and forced_destiny == &"":
		# 처음 온 이에게는 본래의 규칙부터 보여 준다.
		Run.fortune.gift(1)
		return
	if forced_destiny:
		_take_destiny(forced_destiny)
		return
	var menu := DestinyMenu.new()
	menu.chosen.connect(_take_destiny)
	ui.show_modal(menu)


func _take_destiny(id: StringName) -> void:
	Destiny.apply(id, player)
	Run.fortune.gift(1)
	Vfx.explosion(player.global_position, 1.6, Destiny.TABLE[id].color)


func _herald() -> void:
	ui.hud.show_banner(plan.title() if plan.boss else "%s   %d / %d" % [DescentPlan.act_name(plan.act), plan.place, DescentPlan.FIGHTS], _theme.display_name if plan.boss else plan.title())


func objective() -> String:
	if in_combat:
		if plan.boss:
			return "%s 쓰러뜨리기" % region.boss_title
		var left := arena.enemies_left()
		for group in plan.groups.slice(arena._wave):
			left += group.size()
		return "남은 적 %d" % left
	if doors:
		return "문 하나를 고르기" if doors.size() > 1 else "문으로 들어가기"
	return "곧 싸움이 시작된다"


## 지도에 찍을 것들. 문도 찍는다.
func landmarks() -> Array:
	var list := super()
	for one in doors:
		list.append([one.global_position, one.tone()])
	return list


# --- 보상과 문 ---

func _on_room_cleared(_room: DungeonLayout.Room) -> void:
	in_combat = false
	Run.stats.rooms = wave
	Run.stats.rooms_total = maxi(DescentPlan.LAST, wave)
	Run.fortune.waiting = false
	Run.add_gold(10 + wave * 3, "걸음")
	if player.is_dead:
		return
	player.heal(player.max_health * (HEAL_LORD if plan.boss else HEAL_STEP))
	if wave == DescentPlan.LAST:
		_finish_line()
	else:
		_grant(door.id, 2 if door.elite else 1)
		if plan.boss:
			ui.hud.show_banner(region.clear_title, "더 깊은 곳으로 가는 문이 열린다")
			if wave > DescentPlan.LAST:
				_add_law()
		else:
			ui.hud.show_banner("정적이 돌아왔다", "문이 열린다")
		_open_doors(Doors.offer(wave + 1, Run.run_seed))
	Profile.save()


## 문에 적혀 있던 것을 준다.
func _grant(id: StringName, times: int) -> void:
	var fate := Run.fortune
	var tone: Color = Doors.TABLE[id].color
	if id == &"fog":
		id = Doors.behind(wave, Run.run_seed)
		times = 2
		Events.toast.emit("안개가 걷힌다:  " + Doors.TABLE[id].name, Doors.TABLE[id].icon, Doors.TABLE[id].color)
	var text := Doors.note(id, wave, times)
	match Doors.swap(id):
		&"souls":
			fate.gain(Doors.souls_at(wave) * times)
		&"luck":
			fate.luck = mini(fate.luck + times, Fate.LUCK_MAX)
			fate.changed.emit()
		&"draw":
			fate.gift(times)
		&"dice":
			fate.dice += Doors.DICE * times
			fate.changed.emit()
		&"gear":
			_scatter(times, player.global_position, 0.5 + _luck(), 2)
		&"heal":
			player.heal(player.max_health * Doors.HEAL)
		&"bag":
			fate.widen(Doors.ROOM * times)
		&"curse":
			fate.blessed += 1
			fate.gift(1)
			text = "희귀 이상만 나오는 공짜 뽑기"
		&"lord":
			fate.dry = maxi(fate.dry, fate.pity)
			fate.gift(1)
			fate.widen(Doors.ROOM)
	Events.toast.emit(text, Doors.TABLE[Doors.swap(id)].icon, tone.lightened(0.2))
	Vfx.explosion(player.global_position, 1.6, tone)


## 무대 가운데에 문을 세운다. 가운데 세 칸은 언제나 비어 있고 평평하다.
func _open_doors(list: Array[Dictionary]) -> void:
	var up := Vector3(-1, 0, -1).normalized()
	var right := Vector3(1, 0, -1).normalized()
	for i in list.size():
		var one := FateDoor.create(list[i].id, wave + 1, list[i].elite)
		var side := i - (list.size() - 1) * 0.5
		one.position = up * (1.9 - absf(side) * 0.55) + right * side * 3.5
		one.entered.connect(_choose.bind(one))
		add_child(one)
		doors.append(one)
	Sfx.play(&"secret", -6.0)


func _choose(one: FateDoor) -> void:
	if _falling or not Run.active:
		return
	for other in doors:
		other.resolve(other == one)
	Sfx.play(&"summon", -2.0)
	if one.id == &"home":
		_complete()
		return
	door = {"id": one.id, "elite": one.elite}
	_prepare()
	_descend()


func _descend() -> void:
	_falling = true
	var fresh := plan.theme != _theme
	_place = wave + 1
	_theme = plan.theme
	region = _theme
	var title := "%s   %s" % [DescentPlan.act_name(plan.act), _theme.display_name]
	await Router.veil(plan.title() if plan.boss else title, _theme.subtitle if plan.boss or fresh else plan.title(), _rebuild)
	if not is_inside_tree():
		return
	_falling = false
	rest_left = ARRIVE_REST
	if fresh:
		Sfx.music(_theme.music_ambient, 1.2)
		ui.hud.show_banner(title, _theme.subtitle)
		tell("arrive")
	Vfx.dust(player.global_position, 14)
	Events.camera_shake.emit(0.4)


func _rebuild() -> void:
	for one in doors:
		one.queue_free()
	doors.clear()
	super()
	arena.room.depth = 1


# --- 끝 ---

## 끝의 목소리를 이겼다. 여기서부터는 어떻게 끝나도 이긴 판이다.
func _finish_line() -> void:
	won = true
	ui.hud.show_banner("끝의 목소리가 잦아든다", "돌아가거나, 더 내려가거나")
	Sfx.play(&"achievement", -2.0)
	Run.fortune.gift(1)
	_open_doors([{"id": &"home", "elite": false}, {"id": &"deeper", "elite": false}] as Array[Dictionary])


func settle() -> void:
	if won:
		super()


func _on_player_died() -> void:
	if not Run.active:
		return
	Sfx.music(&"", 1.0)
	var result := Run.finish(won)
	Engine.time_scale = 0.35
	await get_tree().create_timer(0.9, true, false, true).timeout
	Engine.time_scale = 1.0
	await get_tree().create_timer(0.8).timeout
	ui.open_result(result)
