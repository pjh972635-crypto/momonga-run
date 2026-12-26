class_name DescentStage
extends EndlessStage
## 이어지는 한 판: 혼을 모아 능력을 뽑으며 세 막을 이어서 내려간다.
## 싸움이 끝나면 보상을 받고, 문이 열리고, 고른 문 너머의 새 무대로 떨어진다.
## 끝의 목소리를 이기면 돌아가거나 끝 아래로 더 내려간다. 거기서 쓰러져도 이긴 판이다.
## 걸음 번호는 wave에 있다 (EndlessStage).

## 시험용
static var first_step := 1
static var forced_destiny := &""
## 참이면 책갈피부터 잇는다.
static var resume := false

const START_REST := 1.6
const ARRIVE_REST := 1.5
const HEAL_STEP := 0.05
const HEAL_LORD := 0.4
## 장비로 앞선 만큼을 이만큼 덜어 낸다. 1이면 장비가 소용없고 0이면 장비가 판을 정한다.
const LEVEL_BY := 0.88
## 둘이 서로 다른 문 앞에 서 있으면 이만큼 뒤에 동전이 정한다.
const COIN := 2.4
## 한 사람만 문 앞에 서 있으면 이만큼 기다렸다가 간다.
const LONE := 9.0
const FLIPS := 9

var doors: Array[FateDoor] = []
## 이번 걸음으로 올 때 고른 문.
var door := {"id": &"draw", "elite": false}
var edge := Vector2.ONE
var won := false
var _begun := false
## 둘이 시작한 판인가. 책갈피를 적지 않는다.
var shared := false
var _page := {}
var _unwritten := false
## 둘이 내려갈 때: 동료가 준비를 마친 걸음, 내가 준비를 알린 걸음, 문 앞에 모인 뜻과 지난 시간
var _friend_step := 0
var _told_step := 0
var _will := []
var _willed := 0.0
var _flipping := false
var _hurt_from := 0.0
## 이 걸음에 홀로 겨루는 그늘
var foil: Foil
## 지금 선 문들 가운데 그늘의 문이 있으면 누구의 그늘인가
var _shade: StringName = &""
## 이 싸움에 끼어드는 운: 내기, 도망치는 상자, 운명의 바퀴
var lucky: LuckyFight


func _build() -> void:
	Run.region_id = Run.DESCENT
	shared = Coop.wants_run()
	Run.daily = "" if shared else Daily.next
	Daily.next = ""
	if Run.daily:
		Profile.lend(Daily.class_of(Run.daily))
	else:
		Profile.take_back()
	_page = Bookmark.read(Run.daily != "") if resume and not shared else {}
	resume = false
	if _page:
		_reopen()
		return
	if shared:
		Run.begin(Coop.plan.seed, Coop.plan)
		if not Coop.hosting:
			# 같은 길이라도 능력과 전리품은 저마다 다르게 나온다.
			Run.rng.seed ^= 0x3a7e
	else:
		Run.begin(Daily.seed_of(Run.daily) if Run.daily else forced_seed)
	if Run.daily == "":
		Angling.unpack()
	wave = first_step - 1
	_spoils = 0.25
	_loot_rng.seed = Run.run_seed ^ (0x6b0f1 if Coop.wants_run() and not Coop.hosting else 0x10075)
	_law_rng.seed = Run.run_seed ^ 0x1a3
	_prepare()
	_theme = plan.theme
	region = _theme
	_place = wave + 1
	layout = _lay_out()
	dungeon.build(layout, Run.run_seed, _theme)


## 적어 둔 걸음부터 잇는다. 문 앞에서 적었으면 이긴 싸움터에, 아니면 다음 싸움터에 선다.
func _reopen() -> void:
	Profile.select_class(_page["class"])
	Bookmark.open(self, _page)
	_spoils = 0.25
	if _page.at_doors:
		plan = DescentPlan.plan_step(wave, Run.run_seed, door.elite, door.id == &"curse")
		Night.bend(plan, Run.run_seed)
	else:
		_prepare()
	_theme = plan.theme
	region = _theme
	_place = wave + int(not _page.at_doors)
	layout = _lay_out()
	dungeon.build(layout, Run.run_seed, _theme)


func _lay_out() -> DungeonLayout:
	return DungeonLayout.arena(hash([Run.run_seed, _place]), _theme, plan.boss)


func _prepare() -> void:
	plan = DescentPlan.plan_step(wave + 1, Run.run_seed, door.elite, door.id == &"curse", shared)
	if door.id == &"shade":
		plan.haunt(door.get("who", Profile.class_id))
	Night.bend(plan, Run.run_seed)


func _bounty() -> float:
	return plan.bounty if plan else 1.0


func _make_room() -> EndlessRoom:
	var made := DescentRoom.new()
	made.edge = edge
	made.plan = plan
	made.stage = self
	return made


func _populate() -> void:
	if shared:
		Coop.enter(self)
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
	if Coop.is_on():
		Coop.tell("edge", [edge])
		Coop.settle()
	Run.boons_changed.connect(func() -> void: _unwritten = true)
	Run.fortune.changed.connect(func() -> void: _unwritten = true)
	lucky = LuckyFight.create(self)
	_haunt()
	if _page:
		_begun = true
		Bookmark.restore_body(self, _page)
		if _page.at_doors:
			_show_doors()


## 가지고 온 장비가 이 직업의 맨몸보다 얼마나 앞서는가. 새 저장본도 오래된 저장본도 같은 판을 겨룬다.
func _measure() -> Vector2:
	if _page:
		# 이 판에서 얻은 능력은 빼고 잰다.
		var kept := [Run.boons.duplicate(), Run.level, Run.pacts.duplicate()]
		Run.boons.clear()
		Run.level = 1
		Run.pacts.clear()
		player.refresh_stats()
		var page := _page
		_page = {}
		var found := _measure()
		_page = page
		Run.boons.assign(kept[0])
		Run.level = kept[1]
		Run.pacts.assign(kept[2])
		player.refresh_stats()
		return found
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
	Events.boss_rose.connect(func(_boss: Boss) -> void: player.parched = true)


func tell(moment: String) -> bool:
	# 빌려 입은 직업의 이야기는 그 직업으로 내려갈 때 듣는다.
	if Run.daily:
		return false
	var story := StoryData.of(Profile.class_id)
	var scene := "%s.%s" % [region.id, moment]
	if story == null or not story.has_scene(scene) or Profile.has_seen("down." + scene) or Profile.has_seen("%s.won" % region.id):
		return false
	Profile.see("down." + scene)
	ui.hud.subtitles.say(story.lines(scene))
	return true


## 익숙해진 길에서 짝과 나누는 말. 땅마다 한 번씩이다.
const CHATS := {&"frost": "snow", &"sunken": "coast", &"ash": "dust", &"grove": "grove", &"void": "void"}

func _chat() -> void:
	var story := StoryData.of(Profile.class_id)
	var scene: String = "walk." + CHATS.get(region.id, "")
	if story and story.has_scene(scene) and not Profile.has_seen(scene):
		Profile.see(scene)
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
	if doors and _unwritten:
		_unwritten = false
		Bookmark.write(self, true)
	if doors and Coop.is_on():
		_gather_will(delta)
	if doors or _falling:
		return
	rest_left -= delta
	if Coop.follows():
		# 싸움은 방을 연 쪽이 시작한다. 준비가 되었다고만 알린다.
		if _told_step <= wave:
			_told_step = wave + 1
			Coop.tell("ready", [wave + 1])
		return
	if rest_left > 0.0 or Coop.is_on() and (_friend_step <= wave or Coop.anyone_choosing()):
		return
	Coop.tell("begin", [wave + 1])
	_begin_wave()


## 판의 첫머리: 운명을 고르고, 첫 장을 공짜로 뽑는다.
func _begin() -> void:
	_begun = true
	if Run.daily:
		var fate := Daily.destiny_of(Run.daily)
		ui.hud.show_banner("오늘의 운명   " + Destiny.TABLE[fate].name, "%s. %s" % [Destiny.TABLE[fate].gain, Destiny.TABLE[fate].cost])
		_take_destiny(fate)
		return
	if forced_destiny == &"none" or Profile.descent_runs() == 0 and Run.more_fates == 0 and forced_destiny == &"":
		# 처음 온 이에게는 본래의 규칙부터 보여 준다.
		Night.settle(Run.fortune)
		Run.fortune.gift(1)
		Bookmark.write(self, false)
		return
	if forced_destiny:
		_take_destiny(forced_destiny)
		return
	var menu := DestinyMenu.new()
	menu.chosen.connect(_take_destiny)
	ui.show_modal(menu)


func _take_destiny(id: StringName) -> void:
	Destiny.apply(id, player)
	Night.settle(Run.fortune)
	Run.fortune.gift(1)
	Vfx.explosion(player.global_position, 1.6, Destiny.TABLE[id].color)
	if Coop.is_on():
		Coop.tell("fate", [String(id)])
	Bookmark.write(self, false)


func _begin_wave() -> void:
	_hurt_from = Run.stats.damage_taken
	super()
	lucky.open(plan, door.get("dare", &""))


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
		if not Coop.is_on():
			return "문 하나를 고르기" if doors.size() > 1 else "문으로 들어가기"
		if _will and _will[0] >= 0 and _will[1] < 0 and Coop.mate_stands():
			return "%s 기다린다 %d" % [UiStyle.particle(Coop.friend_name(), "을", "를"), ceili(LONE - _willed)]
		return "함께 문 하나를 고르기" if doors.size() > 1 else "함께 문으로 들어가기"
	if Coop.is_on() and (Coop.mate.is_choosing or not _begun):
		return "%s 고르는 중" % UiStyle.particle(Coop.friend_name(), "이", "가")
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
	_quiet()
	Run.stats.rooms = wave
	Run.stats.rooms_total = maxi(DescentPlan.LAST, wave)
	# 걸음마다 최대 체력의 몇 %를 잃었는가.
	Run.stats.trail.append(roundi((Run.stats.damage_taken - _hurt_from) * 100.0 / player.max_health))
	Run.fortune.waiting = false
	player.parched = false
	Run.add_gold(10 + wave * 3, "걸음")
	if player.is_dead:
		return
	var dry := Night.has(&"dry")
	player.heal(player.max_health * (HEAL_LORD * (Night.REST_LORD if dry else 1.0) if plan.boss else 0.0 if dry else HEAL_STEP))
	if plan.boss and wave <= DescentPlan.LAST:
		Profile.fell_lord(region.id)
	if wave == DescentPlan.LAST:
		_finish_line()
	else:
		var share := lucky.close()
		if share > 0:
			_grant(door.id, share * (2 if door.elite else 1))
		else:
			Events.toast.emit("내기를 어겨 문의 보상이 없다", Wager.TABLE[door.dare].icon, Wager.LOST)
		if plan.shade and is_instance_valid(foil):
			foil.pass_away()
		if plan.boss:
			ui.hud.show_banner(region.clear_title, "더 깊은 곳으로 가는 문이 열린다")
			if wave > DescentPlan.LAST:
				_add_law()
		else:
			ui.hud.show_banner("정적이 돌아왔다", "문이 열린다" if Profile.has_seen("tip.door") else "문 위에 다음 싸움의 보상이 적혀 있다. 고른 문 앞에 잠깐 선다")
			Profile.see("tip.door")
		_show_doors()
	_unwritten = false
	(func() -> void:
		if is_inside_tree():
			Bookmark.write(self, true)).call_deferred()
	Profile.save()


## 다음으로 가는 문. 끝의 목소리를 이긴 자리에서는 돌아가는 문과 끝 아래의 문이 선다.
func _show_doors() -> void:
	if wave == DescentPlan.LAST:
		_open_doors([{"id": &"home", "elite": false}, {"id": &"deeper", "elite": false}] as Array[Dictionary])
	else:
		_shade = Foil.waits_at(wave + 1, Run.run_seed)
		_open_doors(Doors.offer(wave + 1, Run.run_seed, _shade != &""))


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
		&"shade":
			fate.blessed += Doors.SHADE
			fate.gift(Doors.SHADE)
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
	var hidden := Night.veiled(list, wave + 1, Run.run_seed)
	for i in list.size():
		var one := FateDoor.create(list[i].id, wave + 1, list[i].elite, i == hidden, list[i].get("dare", &""))
		one.pair = shared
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
	if one.dare:
		door.dare = one.dare
	if one.id == &"shade":
		door.who = _shade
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
		if not tell("arrive"):
			_chat()
	Vfx.dust(player.global_position, 14)
	Events.camera_shake.emit(0.4)
	Bookmark.write(self, false)


## 문 너머에 그늘을 세운다.
func _haunt() -> void:
	if is_instance_valid(foil) and not foil.owed:
		foil.queue_free()
	foil = null
	if plan.shade and not (_page and _page.at_doors):
		foil = Foil.stand(self, plan.shade)
		add_child(foil)


func _rebuild() -> void:
	for one in doors:
		one.queue_free()
	doors.clear()
	lucky.clear()
	super()
	arena.room.depth = 1
	_haunt()
	if Coop.is_on():
		# 한 자리에 겹쳐 서지 않게 나란히 세운다.
		var side := Vector3(-0.75, 0, 0.75) if Coop.hosting else Vector3(0.75, 0, -0.75)
		player.global_position += side
		player.reset_physics_interpolation()
		Coop.mate.settle_at(player.global_position - side * 2.0)


# --- 둘이 내려가기 ---

## 장비가 앞서는 만큼은 방을 연 쪽에 맞춘다. 적의 체력과 힘이 그쪽을 따르기 때문이다.
func match_edge(theirs: Vector2) -> void:
	if not Coop.follows():
		return
	player.match_power = clampf(theirs.x / edge.x, 0.05, 20.0)
	Coop.sting = clampf(edge.y / theirs.y, 0.05, 20.0)
	player.refresh_stats()
	if absf(log(player.match_power)) > 0.2:
		Events.toast.emit("장비가 달라 힘을 맞췄다   공격 ×%.1f" % player.match_power, null, Coop.friend_color())


func hear_luck(what: String, args: Array) -> void:
	lucky.hear(what, args)


func friend_ready(step: int) -> void:
	_friend_step = maxi(_friend_step, step)


## 방을 연 쪽이 싸움을 시작했다.
func begin_told(step: int) -> void:
	wave = step - 1
	_begin_wave()


## 두 사람이 어느 문 앞에 서 있는지 본다. 같은 문이면 곧 가고, 다른 문이면 동전이 정한다.
func _gather_will(delta: float) -> void:
	if _flipping or _falling:
		return
	var will := [-1, -1]
	for i in doors.size():
		if doors[i].stands(player):
			will[0] = i
		if Coop.mate_stands() and doors[i].stands(Coop.mate):
			will[1] = i
	if will != _will:
		_will = will
		_willed = 0.0
	var some := maxi(will[0], will[1])
	var agreed: bool = will[0] == will[1] or not Coop.mate_stands()
	var limit := FateDoor.HOLD if agreed else LONE if mini(will[0], will[1]) < 0 else COIN
	_willed = _willed + delta if some >= 0 and not Coop.anyone_choosing() else 0.0
	for i in doors.size():
		doors[i].show_votes(will[0] == i, will[1] == i)
		doors[i].held = clampf(_willed / limit, 0.0, 1.0) * FateDoor.HOLD if i in will else 0.0
	if _willed < limit or Coop.follows():
		return
	var coin := not agreed and mini(will[0], will[1]) >= 0
	var pick: int = will.pick_random() if coin else some
	var other: int = will[0] + will[1] - pick if coin else -1
	Coop.tell("door", [pick, coin, other])
	take_door(pick, coin, other)


## 정해진 문으로 간다. 동전이 정했으면 두 문이 번갈아 빛나다가 하나에서 멈춘다.
func take_door(pick: int, coin: bool, other: int) -> void:
	if pick < 0 or pick >= doors.size() or _falling or _flipping:
		return
	var chosen := doors[pick]
	if coin and other >= 0 and other < doors.size():
		_flipping = true
		ui.hud.show_banner("동전이 정한다", "%s  ·  %s" % [doors[mini(pick, other)].title(), doors[maxi(pick, other)].title()])
		for i in FLIPS:
			# 마지막에 고른 문에서 멈춘다.
			var lit := (FLIPS - 1 - i) % 2 == 0
			doors[pick].held = FateDoor.HOLD if lit else 0.0
			doors[other].held = 0.0 if lit else FateDoor.HOLD
			Sfx.play(&"card_flip", -7.0, 0.04)
			await get_tree().create_timer(0.07 + 0.026 * i, false).timeout
			if not is_inside_tree():
				return
		_flipping = false
		Events.toast.emit("동전이 고른 문:  " + chosen.title(), Doors.TABLE[chosen.id].icon, chosen.tone())
	_will = []
	_willed = 0.0
	_choose(chosen)


## 혼자 남았다. 힘을 되돌리고 이어 간다.
func adopt_all() -> void:
	player.match_power = 1.0
	player.refresh_stats()
	for one in doors:
		one.clear_votes()
	lucky.adopt()
	super()


# --- 끝 ---

## 끝의 목소리를 이겼다. 여기서부터는 어떻게 끝나도 이긴 판이다.
func _finish_line() -> void:
	won = true
	ui.hud.show_banner("끝의 목소리가 잦아든다", "돌아가거나, 더 내려가거나")
	Sfx.play(&"achievement", -2.0)
	Run.fortune.gift(1)
	_show_doors()


func settle() -> void:
	if won:
		super()


## 갈증의 법칙이 계약의 대가를 지우지 않게 한다.
func _add_law() -> void:
	super()
	if Run.destiny == &"pact":
		player.mending *= Destiny.PACT_MEND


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
