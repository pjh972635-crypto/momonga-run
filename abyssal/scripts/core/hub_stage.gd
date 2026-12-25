class_name HubStage
extends Stage
## 거점이자 심연 위의 세계. 마을과 마을, 던전 입구 사이를 걸어 다닌다.
## 시설, 사람, 던전의 문 앞에서 상호작용 키를 누른다.

## 짝과 나누는 말 사이의 간격(초)
const CHAT_GAP := 25.0
const REACH := 2.4
const STRIDE := 1.35
const ZOOM := 1.25
const DISCOVERY_GOLD := 30
## 모닥불 이야기마다, 그 직업으로 돌파해야 하는 지역의 수
const CAMP_AFTER: Array[int] = [0, 2, 5]
const MUSIC := {&"snow": &"music_frost", &"coast": &"music_sunken", &"void": &"music_void", &"ash": &"music_ash", &"dust": &"music_ash", &"grove": &"music_grove", &"star": &"music_origin", &"ink": &"music_ink"}
## 명소 둘레에는 가까운 던전의 재료가 난다.
const NEAR := {&"frozen_lake": &"frost", &"cape": &"sunken", &"wreck": &"ash", &"star_hill": &"origin", &"three_stones": &"crypt", &"spring": &"grove"}

## 다가가면 쓸 수 있는 것들: {title, pos, reach, kind, action}. 앞의 다섯은 늘 길드의 시설이다.
var stations: Array[Dictionary] = []
var villagers: Array[Villager] = []
var terrain: WorldTerrain
var bar: HBoxContainer
var tags := NameTags.new()
var life: WorldLife
var growth: WorldGrowth
## 다음 말까지의 고요와, 방금 끝난 싸움에 대해 할 말
var _quiet := 6.0
var _after_fight := ""
var packs: Array[WildPack] = []
## 길 위의 사건들.
var roads: Array[RoadEvent] = []
## 밤의 군주와, 그가 차지한 공터의 본래 무리
var lord: WildPack
var _seat: WildPack
## 지난날의 그늘. 발자취를 모두 되짚어야 나타난다.
var foil: Foil
## 마을에 열린 균열
var siege: Siege
## 세계 곳곳에 머무는 다른 주인공들과, 지금 함께 걷는 이
var spots: Array[FellowSpot] = []
var nooks: Dictionary[StringName, Vector2] = {}
var fellow: Fellow
var homestead: Homestead
## 지금 직업의 탈것. 첫 던전을 돌파하기 전에는 없다.
var steed: Steed

var _near: Dictionary = {}
var _here: StringName = &"guild"
var _biome: StringName
var _sky := {}
var _tick := 0.0
var _firm := Vector3.INF
## 지금 되짚을 발자취 (StoryData.next_trail)
var step := {}
var _fire_tags: Array[Dictionary] = []


func _build() -> void:
	terrain = WorldTerrain.new()
	layout = terrain.layout
	dungeon.region = Database.region(&"crypt")
	Ground.use(layout, self)
	terrain.set_meta(&"grounded", true)
	add_child(terrain)
	growth = WorldGrowth.create(self)
	add_child(growth)
	life = WorldLife.create(self)
	add_child(life)
	for id in WorldPlan.POOLS:
		add_child(WorldPool.create(self, id))


## 세계에는 쫓아오는 적이 없어 길찾기 지도가 필요 없다.
func _bake() -> void:
	pass


func _start_position() -> Vector3:
	if Profile.world_at.is_finite() and terrain.data.openness(Profile.world_at) > 0.5:
		return WorldPlan.flat(Profile.world_at)
	return Vector3(2.0, 0, 4.5)


func _apply_region() -> void:
	$Environment.environment = $Environment.environment.duplicate()
	_here = nearest()
	_blend_sky(1.0)


func _populate() -> void:
	player.stride = STRIDE
	camera_rig.zoom = ZOOM
	if Profile.bag.size() >= Profile.BAG_SIZE - 6:
		_warn_full_bag.call_deferred()
	tags.who = player
	ui.hud.add_child(tags)
	_guild()
	_gates()
	_people()
	_finds()
	_wilds()
	_roads()
	_fires()
	_heroes()
	homestead = Homestead.create(self)
	add_child(homestead)
	gather_fellows()
	_trail()
	_siege()
	if Steed.is_near():
		steed = Steed.create(self)
		add_child(steed)
		player.steed = steed if Steed.is_tame() else null
	_quick_bar()
	ui.hud.show_world(self)
	_music()
	Events.discovered.connect(func(_id: StringName) -> void: _refresh_people())
	Events.player_died.connect(_on_fallen)
	growth.announce()
	Coop.setting_out.connect(_remember)
	Coop.changed.connect(_mark_coop)
	_mark_coop()
	_answer_invite.call_deferred()
	if not _tell_tale():
		ui.hud.show_banner(whereabouts(), "돌아온 것을 환영한다" if Profile.runs else WorldPlan.PLACES[_here].note)


# --- 놓기 ---

func _guild() -> void:
	var portal := ExitPortal.new()
	portal.position = Vector3(8.6, 0, 1.2)
	add_child(portal)
	portal.set_physics_process(false)
	portal.activate()
	_add_station("심연의 지도", portal.position, _open_regions, 3.0)
	_add_station("대장간", _front(&"guild", "forge", 2.6), func() -> void: ui.show_modal(SmithMenu.new()))
	_add_station("도감", _front(&"guild", "book_stand", 2.0), func() -> void: ui.show_modal(CodexMenu.new()))
	_add_station("거울", _front(&"guild", "mirror", 1.4), func() -> void: ui.open_inventory(4))
	_add_station("직업의 제단", _front(&"guild", "altar", 2.0), _open_classes)


## 조각의 앞(+Z)으로 조금 나온 자리.
func _front(place: StringName, piece: String, out: float) -> Vector3:
	var turn := 0.0
	for item: Array in WorldSites.SITES[place]:
		if item[0] == piece:
			turn = deg_to_rad(item[3])
			break
	return terrain.spot(place, piece) + Vector3(0, 0, out).rotated(Vector3.UP, turn)


func _gates() -> void:
	for id in WorldPlan.PLACES:
		var place := WorldPlan.PLACES[id]
		if place.kind == WorldPlan.Kind.DUNGEON:
			var region := Database.region(place.region)
			var pos := terrain.spot(id, "gate_" + String(id)) + Vector3(0, 0, 0.0 if id == &"pit" else 3.4)
			var portal := ExitPortal.new()
			portal.position = pos
			add_child(portal)
			portal.set_physics_process(false)
			if region.is_open():
				portal.activate()
			_add_station(region.display_name, pos + Vector3(0, 0, 4.6 if id == &"pit" else 0.4), _open_regions.bind(place.region), 3.0, 4.4)
		elif place.kind == WorldPlan.Kind.SIGHT:
			_add_station(place.name + " 살펴보기", WorldPlan.flat(place.pos), _look.bind(id), 2.2)
		_add_station("길목석", terrain.spot(id, "waystone") + Vector3(0, 0, 0.6), _open_map, 1.9, 3.2)


func _people() -> void:
	for npc: NpcData in Database.table("npcs").values():
		if npc.after and Profile.region_clears.get(String(npc.after), 0) == 0:
			continue
		var villager := Villager.create(npc)
		villager.position = WorldPlan.center(npc.place) + WorldPlan.flat(npc.offset)
		villager.position.y = 0.0
		add_child(villager)
		villagers.append(villager)
		villager.tag = tags.add(villager.position + Vector3.UP * 2.7, npc.display_name)
		villager.refresh()
		stations.append({"title": UiStyle.particle(npc.display_name, "과", "와") + " 이야기한다", "pos": villager.position, "reach": 2.5, "kind": &"npc", "action": _talk.bind(villager)})


func _finds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	for id in WorldPlan.PLACES:
		var goods := MaterialData.of_region(WorldPlan.PLACES[id].get("region", NEAR.get(id, &"")))
		if goods == null or goods.region == Run.ENDLESS:
			continue
		for i in 2:
			var pos := Vector2.ZERO
			for attempt in 40:
				var angle := rng.randf() * TAU
				pos = WorldPlan.PLACES[id].pos + Vector2.from_angle(angle) * (WorldPlan.PLACES[id].radius + rng.randf_range(-3.0, 9.0))
				if terrain.data.openness(pos) > 1.6 and terrain.is_clear(pos, 1.2):
					break
			var key := "%s%d" % [id, i]
			if terrain.data.openness(pos) <= 1.6 or (Profile.gathered.has(key) and Profile.gathered[key] >= Profile.runs):
				continue
			var node := WorldFind.create(goods)
			node.position = WorldPlan.flat(pos)
			add_child(node)
			stations.append({"title": goods.display_name + " 거두기", "pos": node.position, "reach": 1.9, "kind": &"find", "action": _gather.bind(node, key)})


## 길과 길 사이, 마을에서 떨어진 곳에 무리가 산다.
func _wilds() -> void:
	for spot: Array in WorldPlan.wild_spots():
		var pack := WildPack.create(packs.size(), WorldPlan.flat(spot[0]), Database.region(spot[1]), terrain.data)
		packs.append(pack)
		pack.cleared.connect(_on_pack_cleared)
		add_child(pack)


## 길 위의 사건: 구할 이, 데려다줄 이, 장수가 한 사람씩 선다. 탐험을 다녀오면 다른 사람이 다른 길에 온다.
func _roads() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Profile.runs * 131 + 17
	var spots := WorldPlan.road_spots().filter(func(p: Vector2) -> bool:
		return Database.region(WorldPlan.SPILL[WorldPlan.biome_at(p)]).is_open() and terrain.data.openness(p) > 1.2 and terrain.is_clear(p, 1.6))
	var index := 0
	for kind: StringName in WandererData.KINDS:
		var people := WandererData.of_kind(kind)
		var who: WandererData = people[(Profile.runs + index) % people.size()]
		index += 1
		if spots.is_empty() or Profile.gathered.get("road%d" % index, -1) >= Profile.runs:
			continue
		# 첫 사건은 등불마을에서 가까운 길에 둔다.
		spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length_squared() < b.length_squared())
		var pick: Vector2 = spots.pop_at(rng.randi() % (mini(4, spots.size()) if index == 1 else spots.size()))
		var event := RoadEvent.create(self, who, pick, index)
		roads.append(event)
		add_child(event)
		if event.pack:
			event.pack.cleared.connect(_on_pack_cleared)


## 밤이 깊으면 이름난 것이 공터 하나를 차지한다. 해가 뜨거나 쓰러뜨리면 물러가고, 다음 탐험까지 돌아오지 않는다.
func _watch_night() -> void:
	var night := DayTime.is_night(Profile.hour)
	if lord:
		if lord.state == WildPack.State.DONE or (not night and lord.state == WildPack.State.ASLEEP):
			lord.queue_free()
			lord = null
			_seat.hidden = false
			_seat = null
		return
	if not night or Profile.gathered.get("night_lord", -1) >= Profile.runs or fighting():
		return
	# 갈 수 있는 지역의 공터 가운데, 지금 곁에 있지 않은 곳.
	var open := packs.filter(func(p: WildPack) -> bool: return p.region.is_open() and p.state != WildPack.State.AWAKE and p.position.distance_to(player.global_position) > WildPack.REST)
	if open.is_empty():
		return
	_seat = open[(Profile.runs * 7 + 3) % open.size()]
	_seat.hidden = true
	lord = WildPack.create(0, _seat.position, _seat.region, terrain.data)
	lord.crown(Profile.runs)
	lord.cleared.connect(_on_lord_fallen)
	lord.roused.connect(func(pack: WildPack) -> void: ui.hud.show_banner(pack.title(), WildPack.LORD_WORDS[pack.region.id]))
	add_child(lord)
	Events.toast.emit("밤의 군주  %s   %s 근처" % [lord.title(), WorldPlan.PLACES[near_place(lord.position)].name], preload("res://assets/icons/horned-skull.svg"), WildPack.LORD_TONE)


func _on_lord_fallen(pack: WildPack) -> void:
	Profile.record_kill(pack.foes[0].id)
	var gold := pack.foes[0].gold * 8
	Profile.gold += gold
	Profile.shards += 12
	Profile.add_mastery(60)
	Profile.tally("lords")
	_after_fight = "won"
	_quiet = 3.5
	var goods := MaterialData.of_region(pack.region.id)
	Profile.add_material(goods.id, 3)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var item := ItemFactory.roll(rng, pack.region.luck, 2, pack.region.id)
	if Run.add_item(item):
		Events.toast.emit(ItemFactory.title(item), ItemFactory.data(item).icon, ItemFactory.color(item))
	Sfx.play(&"secret", -1.0)
	ui.hud.show_banner(pack.title(), "밤의 군주를 쓰러뜨렸다")
	Events.toast.emit("금화 +%d   조각 +12   %s 3개" % [gold, goods.display_name], null, UiStyle.GOLD_BRIGHT)
	Profile.save()


## 걷다가 문득 나누는 말. 싸우거나 창이 열렸거나 다른 말이 흐르는 동안에는 기다린다.
func _chat() -> void:
	_quiet -= 0.2
	if _quiet > 0.0 or fighting() or player.is_dead or ui.is_open() or Router.busy or ui.hud.subtitles.is_talking() or not Profile.has_seen("world"):
		return
	var story := StoryData.of(Profile.class_id)
	for moment in _moments():
		var scene := "walk." + moment
		if not Profile.has_seen(scene) and story.has_scene(scene):
			Profile.see(scene)
			ui.hud.subtitles.say(story.lines(scene))
			_quiet = CHAT_GAP
			_after_fight = ""
			return


func _moments() -> PackedStringArray:
	var out: PackedStringArray = []
	if _after_fight:
		out.append(_after_fight)
	if lord and lord.position.distance_to(player.global_position) < 24.0:
		out.append("lord")
	if DayTime.is_night(Profile.hour):
		out.append("night")
	elif Profile.hour < 9.0 and Profile.has_seen("walk.night"):
		out.append("dawn")
	var land := String(WorldPlan.biome_at(Vector2(player.global_position.x, player.global_position.z)))
	out.append("dust" if land == "ash" else land)
	return out


## 모닥불 곁에서는 쉬어 갈 수 있고, 짝과 못다 한 이야기를 나눈다.
func _fires() -> void:
	for id in WorldPlan.PLACES:
		for item: Array in WorldSites.SITES[id]:
			if item[0] == "campfire":
				var pos := terrain.spot(id, "campfire")
				stations.append({"title": "모닥불에서 쉬기", "pos": pos, "reach": 2.3, "kind": &"fire", "action": _sit.bind(pos)})
				_fire_tags.append(tags.add(pos + Vector3.UP * 1.7, "모닥불"))
	_mark_fires()


## 되살아난 마을 가운데 하나에 균열이 열린다. 탐험을 다녀올 때마다 한 번.
func _siege() -> void:
	var towns := Siege.villages()
	if towns.is_empty() or Profile.runs < 2 or Profile.gathered.get("siege", -1) >= Profile.runs:
		return
	var from := RegionData.ordered().filter(func(r: RegionData) -> bool: return r.id != Run.ENDLESS and WorldGrowth.has(r.id))
	var where: StringName = towns[Profile.runs % towns.size()]
	siege = Siege.open_at(self, where, _arena(where), from.back())
	siege.cleared.connect(_on_siege_won)
	add_child(siege)
	Events.toast.emit("%s에 균열이 열렸다" % WorldPlan.PLACES[where].name, preload("res://assets/icons/vortex.svg"), Siege.TONE)


## 마을을 지켜 낸 보답: 금화와 조각, 재료, 그리고 그 마을의 채비 하나.
func _on_siege_won(pack: WildPack) -> void:
	siege.shut()
	var gold := 0
	for foe in pack.foes:
		Profile.record_kill(foe.id)
		gold += foe.gold * 3
	Profile.gold += gold
	Profile.shards += 8
	Profile.add_mastery(50)
	Profile.tally("sieges")
	var goods := MaterialData.of_region(pack.region.id)
	Profile.add_material(goods.id, 2)
	var where := siege.place
	siege = null
	Sfx.play(&"secret", -1.0)
	ui.hud.show_banner(WorldPlan.PLACES[where].name, "마을을 지켜 냈다")
	Events.toast.emit("금화 +%d   조각 +8   %s 2개" % [gold, goods.display_name], goods.icon, UiStyle.GOLD_BRIGHT)
	if Profile.fare == "":
		for fare: FareData in Database.table("fares").values():
			var giver: NpcData = Database.table("npcs").get(fare.giver)
			if giver and giver.place == where and WorldGrowth.has(giver.after):
				Profile.fare = String(fare.id)
				Events.toast.emit("%s %s 그냥 쥐여 주었다   %s" % [UiStyle.particle(giver.display_name, "이", "가"), UiStyle.particle(fare.display_name, "을", "를"), fare.note], fare.icon, UiStyle.GOLD_BRIGHT)
				break
	var words: Array = Siege.THANKS[where]
	var lines: Array[Dictionary] = [{"kind": StoryData.SAY, "who": words[0], "text": words[1], "color": Color(0.75, 0.9, 0.7)}]
	var story := StoryData.of(Profile.class_id)
	if not Profile.has_seen("walk.saved") and story and story.has_scene("walk.saved"):
		Profile.see("walk.saved")
		lines.append_array(story.lines("walk.saved"))
	ui.hud.subtitles.say(lines)
	_quiet = 14.0
	Profile.save()
	await get_tree().create_timer(1.4).timeout
	if is_instance_valid(pack):
		pack.queue_free()


## 이름의 뜰: 지난날을 보낸 직업마다 석상이 선다.
func _heroes() -> void:
	for id: StringName in HeroStatue.ORDER:
		var statue := HeroStatue.create(id, HeroStatue.ORDER.find(id))
		add_child(statue)
		stations.append({"title": statue.title(), "pos": statue.front(), "reach": 1.5, "kind": &"statue", "action": func() -> void: talk(statue.words(), Callable())})


## 다른 주인공들을 제자리에 세운다. 함께 걷는 이는 곁에 따라온다.
func gather_fellows() -> void:
	var with := FellowData.chosen()
	if with:
		_nook(FellowData.of(with))
	for spot in spots.duplicate():
		if spot.fellow.id == with:
			spots.erase(spot)
			spot.leave()
	if fellow and fellow.data.id != with:
		remove_child(fellow)
		fellow.queue_free()
		fellow = null
	if with and fellow == null:
		fellow = Fellow.join(player, with, ui.hud.subtitles)
	var here := Homestead.guests()
	for spot in spots.duplicate():
		if here.has(spot.fellow.id) != spot.visiting:
			spots.erase(spot)
			spot.leave()
	for who in FellowData.all():
		if who.is_around() and who.id != with and not spots.any(func(s: FellowSpot) -> bool: return s.fellow == who):
			var at := _nook(who)
			var visiting := here.has(who.id)
			var spot := FellowSpot.stand(self, who, Homestead.seat(here.find(who.id)) if visiting else at)
			spot.visiting = visiting
			spots.append(spot)
			villagers.append(spot)
			add_child(spot)


## 그 사람의 살림이 놓인 자리. 함께 떠난 뒤에도 살림은 남는다.
func _nook(who: FellowData) -> Vector2:
	if not nooks.has(who.id):
		var at := _free_spot(who.place, 2.3)
		nooks[who.id] = at
		var home := RegionProps.outdoor("gen_nook_" + who.id)
		home.position = WorldPlan.flat(at) + Vector3(-1.75, 0, 0.75)
		home.rotation.y = PI * 0.25
		add_child(home)
		var body := StaticBody3D.new()
		body.collision_layer = MeleeQuery.WORLD
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2.6, 2.0, 1.1)
		shape.shape = box
		shape.position.y = 1.0
		body.add_child(shape)
		home.add_child(body)
	return nooks[who.id]


func _part() -> void:
	var words := fellow.data.lines("wait")
	FellowData.part()
	Profile.save()
	gather_fellows()
	ui.hud.subtitles.say(words)


## 직업마다의 발자취. 돌파한 지역이 늘면 세계 어딘가에 하나씩 드러난다.
func _trail() -> void:
	var story := StoryData.of(Profile.class_id)
	step = story.next_trail() if story else {}
	if step.is_empty():
		_foil(story)
		return
	var pos := WorldPlan.flat(_free_spot(step.place))
	var mark := TrailMark.create(story.partner_icon, story.partner_color)
	mark.position = pos
	add_child(mark)
	var tag := tags.add(pos + Vector3.UP * 2.5, step.title, story.partner_color.lightened(0.3))
	stations.append({"title": step.title, "pos": pos, "reach": 2.3, "kind": &"trail", "action": _walk_trail.bind(mark, tag)})


## 발자취를 모두 되짚은 이 앞에 그날의 자기가 선다.
func _foil(story: StoryData) -> void:
	step = story.next_foil() if story else {}
	if step.is_empty() or foil:
		return
	foil = Foil.summon(self, story, _arena(step.place))
	foil.cleared.connect(_on_foil_won)
	add_child(foil)


## 겨루기 좋은 자리: 그곳에서 숲과 물건으로부터 가장 멀리 트인 데.
func _arena(place: StringName) -> Vector2:
	var home: Dictionary = WorldPlan.PLACES[place]
	var best := _free_spot(place)
	var wide := 0.0
	for ring: float in [0.25, 0.4, 0.55]:
		for i in 16:
			var pos: Vector2 = home.pos + Vector2.from_angle(TAU * i / 16.0) * home.radius * ring
			if stations.any(func(s: Dictionary) -> bool: return Vector2(s.pos.x, s.pos.z).distance_to(pos) < s.reach + 1.2):
				continue
			var gap := 1.5
			while gap < 6.0 and terrain.is_clear(pos, gap):
				gap += 0.5
			# 카메라와의 사이에 큰 것이 있으면 싸움이 가려진다.
			var open := minf(terrain.data.openness(pos), gap) - (0.0 if terrain.is_clear(pos + Vector2(2.6, 2.6), 1.6) else 2.0)
			if gap > 1.5 and open > wide:
				wide = open
				best = pos
	return best


func _on_foil_won(_pack: WildPack) -> void:
	var story := StoryData.of(Profile.class_id)
	var name_ := foil.title()
	Sfx.play(&"secret", -1.0)
	await get_tree().create_timer(1.6).timeout
	if not is_inside_tree() or player.is_dead:
		return
	talk(story.lines("foil.won"), func() -> void:
		Profile.see("foil.won")
		Profile.shards += 30
		Profile.add_mastery(150)
		Profile.tally("foils")
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var item := ItemFactory.roll(rng, Database.region(&"grove").luck, 3, &"grove")
		if Run.add_item(item):
			Events.toast.emit(ItemFactory.title(item), ItemFactory.data(item).icon, ItemFactory.color(item))
		Profile.save()
		player.refresh_stats()
		tags.tags.erase(foil.tag)
		foil.queue_free()
		foil = null
		step = {}
		_quiet = 6.0
		ui.hud.show_banner(name_, "지난날을 보내 주었다")
		Events.toast.emit("%s의 공격과 체력 +%d%%   조각 +30" % [story.hero, roundi(StoryData.FOIL_POWER * 100.0)], story.partner_icon, story.partner_color), [], foil.guest)


## 시설과 사람에게 가리지 않는 빈 자리.
func _free_spot(place: StringName, wide := 1.5) -> Vector2:
	var home: Dictionary = WorldPlan.PLACES[place]
	for ring: float in [0.42, 0.58, 0.72, 0.28, 0.86]:
		for i in 12:
			var pos: Vector2 = home.pos + Vector2.from_angle(TAU * i / 12.0 + 0.6) * home.radius * ring
			if terrain.data.openness(pos) > wide and terrain.is_clear(pos, wide) and not stations.any(func(s: Dictionary) -> bool: return Vector2(s.pos.x, s.pos.z).distance_to(pos) < s.reach + 1.6):
				return pos
	return home.pos


func _walk_trail(mark: TrailMark, tag: Dictionary) -> void:
	var story := StoryData.of(Profile.class_id)
	var done := step
	talk(story.lines(done.scene), func() -> void:
		Profile.see(done.scene)
		Profile.shards += 8
		Profile.add_mastery(60)
		Profile.save()
		player.refresh_stats()
		mark.take()
		tags.tags.erase(tag)
		stations = stations.filter(func(s: Dictionary) -> bool: return s.kind != &"trail")
		_near = {}
		step = {}
		Sfx.play(&"secret", -3.0)
		ui.hud.show_banner(done.title, "발자취를 되짚었다")
		Events.toast.emit("%s의 공격과 체력 +%d%%   조각 +8" % [story.hero, roundi(StoryData.TRAIL_POWER * 100.0)], story.partner_icon, story.partner_color)
		_trail())


func _mark_fires() -> void:
	for tag in _fire_tags:
		tag.text = "모닥불  !" if _camp_tale() else "모닥불"
		tag.color = Color(1.0, 0.86, 0.5) if _camp_tale() else Color(1.0, 0.9, 0.7)


## 아직 나누지 않은 모닥불 이야기. 지역을 돌파할수록 깊은 이야기를 꺼낸다.
func _camp_tale() -> String:
	var story := StoryData.of(Profile.class_id)
	var won := StoryData.won()
	for i in CAMP_AFTER.size():
		var scene := "camp.%d" % (i + 1)
		if story and story.has_scene(scene) and not Profile.has_seen(scene):
			return scene if won >= CAMP_AFTER[i] else ""
	return ""


func _sit(pos: Vector3) -> void:
	player.face_direction((pos - player.global_position) * Vector3(1, 0, 1))
	var scene := _camp_tale()
	var lines: Array[Dictionary] = []
	if scene:
		lines = StoryData.of(Profile.class_id).lines(scene)
		Profile.see(scene)
		Profile.save()
		_mark_fires()
	else:
		lines.append({"kind": StoryData.TELL, "who": "", "text": "불꽃이 낮게 탄다. 손끝에 온기가 돌아온다.", "color": UiStyle.TEXT_DIM})
	var extras: Array[Array] = []
	if not Profile.hour >= DayTime.MORNING or Profile.hour > 10.0:
		extras.append(["아침까지 쉰다", _rest_until.bind(DayTime.MORNING)])
	if not DayTime.is_night(Profile.hour):
		extras.append(["밤까지 쉰다   ·   밤의 무리는 사납지만 더 많이 떨군다", _rest_until.bind(21.5)])
	if fellow:
		extras.append(["%s 여기서 헤어진다" % UiStyle.particle(fellow.title(), "과", "와"), _part])
	talk(lines, Callable(), extras)


func _rest_until(hour: float) -> void:
	Router.veil("아침이 밝았다" if hour < 12.0 else "밤이 내렸다", whereabouts(), func() -> void:
		Profile.hour = hour
		player.heal(player.max_health)
		player.statuses.cleanse()
		_blend_sky(1.0)
		Profile.save())


func _add_station(title: String, pos: Vector3, action: Callable, label_height := 3.0, reach := REACH) -> void:
	stations.append({"title": title, "pos": pos, "reach": reach, "kind": &"place", "action": action})
	tags.add(pos + Vector3.UP * label_height, title)


## 걸어가지 않고도 시설을 바로 여는 줄.
func _quick_bar() -> void:
	bar = HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 10)
	ui.hud.add_child(bar)
	for entry: Array in [["심연으로", _descend], ["지도", _open_map], ["대장간", stations[1].action], ["도감", stations[2].action], ["모험가", ui.open_inventory], ["직업", _open_classes], ["함께", open_coop]]:
		var chip := UiStyle.chip(entry[0], func() -> void:
			if not ui.is_open() and not Router.busy:
				entry[1].call(), 96)
		chip.focus_mode = Control.FOCUS_NONE
		if bar.get_child_count() == 0:
			UiStyle.primary(chip)
		bar.add_child(chip)
	_badge()
	Profile.changed.connect(_badge)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	bar.position.x -= Hud.TOUCH_MAP.x + 180 if Controls.touch else Hud.MAP_SIZE.x + 36


## 동료와 이어져 있으면 단추에 그 이름이 뜬다.
func _mark_coop() -> void:
	var chip: Button = bar.get_child(bar.get_child_count() - 1)
	chip.text = Coop.friend_name() if Coop.is_linked() else "대기 중" if Coop.link else "함께"
	chip.add_theme_color_override(&"font_color", Coop.friend_color().lightened(0.3) if Coop.is_linked() else UiStyle.GOOD if Coop.link else UiStyle.TEXT)


## 초대 링크로 들어왔으면 마을에 닿자마자 그 방으로 이어 준다.
func _answer_invite() -> void:
	var room := CoopMenu.take_invite()
	if not room or Coop.link:
		return
	while Router.busy or ui.is_open():
		await get_tree().process_frame
		if not is_inside_tree():
			return
	open_coop(room)


## 받을 의뢰 보상이 있으면 도감 단추에 수를 적는다.
func _badge() -> void:
	var count := AchievementData.waiting()
	var chip: Button = bar.get_child(3)
	chip.text = "도감  %d" % count if count else "도감"
	chip.add_theme_color_override(&"font_color", UiStyle.GOOD if count else UiStyle.TEXT)


# --- 열기 ---

## 이어지는 한 판을 시작한다.
func _descend() -> void:
	_remember()
	if Coop.is_linked():
		var why := Coop.depart(Run.DESCENT)
		if why:
			Events.toast.emit(why, null, Color(1.0, 0.7, 0.45))
		return
	if Bookmark.exists():
		var menu := ResumeMenu.new()
		menu.resumed.connect(_go_down.bind(true))
		menu.renewed.connect(_go_down.bind(false))
		ui.show_modal(menu)
		return
	_go_down(false)


func _go_down(resume: bool) -> void:
	DescentStage.resume = resume
	Run.region_id = Run.DESCENT
	Router.go(Router.DESCENT)


func _open_regions(at: StringName = &"") -> void:
	var menu := RegionMenu.new()
	menu.only = at
	menu.chosen.connect(func(id: StringName) -> void:
		_remember()
		if Coop.is_linked():
			var why := Coop.depart(id)
			if why:
				Events.toast.emit(why, null, Color(1.0, 0.7, 0.45))
			return
		Run.region_id = id
		Router.go(Router.ENDLESS if id == Run.ENDLESS else Router.DUNGEON))
	ui.show_modal(menu)


## 친구와 방을 만들거나 들어가는 창.
func open_coop(invite := "") -> void:
	var menu := CoopMenu.new()
	menu.invite = invite
	menu.pick_region.connect(_open_regions)
	ui.show_modal(menu)


func _open_classes() -> void:
	var menu := ClassMenu.new()
	menu.confirm_text = "이 직업으로 바꾼다"
	menu.chosen.connect(func(id: StringName) -> void:
		if id != Profile.class_id:
			_remember()
			Profile.select_class(id)
			# 처음 고른 직업은 저마다의 이야기에서 시작한다.
			Router.go(Router.HUB if Profile.has_seen("prologue") or not StoryData.of(id) else Router.PROLOGUE))
	ui.show_modal(menu)


func _open_map() -> void:
	var menu := WorldMapMenu.new()
	menu.stage = self
	menu.travel.connect(travel)
	ui.show_modal(menu)


## 길목석에서 길목석으로.
func travel(id: StringName) -> void:
	if not Profile.found.has(String(id)):
		return
	if fighting():
		Events.toast.emit("싸우는 중에는 길목석이 답하지 않는다", null, Color(1.0, 0.7, 0.4))
		return
	Router.veil(Homestead.name_of(id), Homestead.note_of(id), func() -> void:
		player.global_position = terrain.spot(id, "waystone") + Vector3(0.4, 0, 1.9)
		player.reset_physics_interpolation()
		camera_rig.snap()
		_here = id
		_blend_sky(1.0)
		_music())


func _talk(villager: Villager) -> void:
	villager.face(player.global_position)
	player.face_direction((villager.global_position - player.global_position) * Vector3(1, 0, 1))
	if _answer(villager):
		return
	var lines := villager.next_lines()
	Profile.save()
	var extras: Array[Array] = []
	var request := RequestData.offered(villager.data.id)
	if request:
		extras.append(["부탁을 듣는다:  " + request.display_name, _offer.bind(villager, request)])
	var service := villager.data.service
	if service == &"fare":
		for fare in FareData.of_giver(villager.data.id):
			extras.append([fare.offer(), _take_fare.bind(fare, villager), Color.WHITE if fare.can_take() else UiStyle.TEXT_DIM])
	elif service:
		var doors: Dictionary[StringName, Callable] = {&"smith": stations[1].action, &"codex": stations[2].action, &"regions": _open_regions, &"classes": _open_classes, &"map": _open_map, &"looks": stations[3].action}
		extras.append([villager.data.service_text, doors[service]])
	talk(lines, func() -> void:
		villager.rest()
		villager.refresh(), extras, villager.data)


## 채비는 하나만 들고 갈 수 있다. 다음 탐험이 시작될 때 쓰인다.
func _take_fare(fare: FareData, villager: Villager) -> void:
	villager.rest()
	villager.refresh()
	if not fare.can_take():
		Events.toast.emit("금화가 모자라다" if Profile.gold < fare.gold else "이미 챙겼다", null, UiStyle.TEXT_DIM)
		return
	Profile.gold -= fare.gold
	Profile.fare = String(fare.id)
	Profile.save()
	Sfx.play(&"secret", -5.0)
	Events.toast.emit("다음 탐험의 채비: %s   %s" % [fare.display_name, fare.note], fare.icon, UiStyle.GOLD_BRIGHT)


## 맡은 부탁과 얽힌 사람이면 그 이야기부터 한다.
func _answer(villager: Villager) -> bool:
	var who := villager.data
	for request in RequestData.active():
		if request.giver == who.id and request.is_ready():
			request.finish()
			talk(who.to_lines(request.done), func() -> void:
				Sfx.play(&"secret", -3.0)
				ui.hud.show_banner(request.display_name, "부탁을 들어주었다")
				Events.toast.emit("금화 +%d   조각 +%d" % [request.gold, request.shards], preload("res://assets/icons/star-medal.svg"), UiStyle.GOLD_BRIGHT)
				villager.rest()
				_refresh_people(), [], who)
			return true
		if request.kind == "meet" and request.target == who.id and request.advance():
			talk(who.to_lines(request.there), func() -> void:
				villager.rest()
				_told(request), [], who)
			return true
	return false


func _offer(villager: Villager, request: RequestData) -> void:
	var take := ["맡는다   ·   " + request.task(), func() -> void:
		request.accept()
		Sfx.play(&"ui_click", -4.0)
		Events.toast.emit("부탁을 맡았다: " + request.display_name, preload("res://assets/icons/hanging-sign.svg"), Color(0.6, 0.88, 1.0))
		_refresh_people()]
	talk(villager.data.to_lines(request.ask), villager.rest, [take], villager.data)


## 부탁이 한 걸음 나아갔음을 알린다.
func _told(request: RequestData) -> void:
	Events.toast.emit("%s   %s" % [request.display_name, request.task()], preload("res://assets/icons/hanging-sign.svg"), UiStyle.GOOD if request.is_ready() else Color(0.6, 0.88, 1.0))
	_refresh_people()


## 대화 창을 연다.
func talk(lines: Array[Dictionary], done := Callable(), extras: Array[Array] = [], guest: NpcData = null) -> void:
	var menu := TalkMenu.new()
	menu.lines = lines
	menu.extras = extras
	menu.guest = guest
	if done.is_valid():
		menu.finished.connect(done)
	ui.show_modal(menu)


func _look(id: StringName) -> void:
	var lines: Array[Dictionary] = []
	for text: String in WorldPlan.TALES[id]:
		lines.append({"kind": StoryData.TELL, "who": "", "text": text, "color": UiStyle.TEXT_DIM})
	var story := StoryData.of(Profile.class_id)
	if story and story.has_scene("sight." + id):
		lines.append_array(story.lines("sight." + id))
	var fresh := not Profile.has_seen("sight." + id)
	Profile.see("sight." + id)
	if fresh:
		Profile.shards += 3
		Profile.save()
	talk(lines, func() -> void:
		if fresh:
			Events.toast.emit("조각 3개를 주웠다", null, Color(0.65, 0.85, 1.0)))


func _gather(node: WorldFind, key: String) -> void:
	Profile.gathered[key] = Profile.runs
	Profile.add_material(node.data.id, 1)
	Profile.save()
	stations = stations.filter(func(s: Dictionary) -> bool: return s.kind != &"find" or s.pos != node.position)
	Events.toast.emit("%s 1개를 거두었다" % node.data.display_name, node.data.icon, node.data.color)
	Sfx.play(&"pickup", -4.0)
	node.take()
	for request in RequestData.active():
		if request.kind == "gather" and request.target == node.data.region:
			_told(request)


# --- 이야기 ---

## 던전을 돌파하고 돌아왔으면 그 뒤의 이야기를 들려준다. 들려줄 것이 없으면 false.
func _tell_tale() -> bool:
	var story := StoryData.of(Profile.class_id)
	if story == null:
		return false
	for region in RegionData.ordered():
		var scene := "%s.after" % region.id
		if Profile.has_seen("%s.won" % region.id) and not Profile.has_seen(scene) and story.has_scene(scene):
			var lines := story.lines(scene)
			if region.id == &"ink":
				lines.append_array(story.lines("ending.light" if Profile.mind() >= 0 else "ending.dark"))
			_tell_later(lines, scene)
			return true
	if Profile.has_seen("prologue") and not Profile.has_seen("world") and story.has_scene("world"):
		_tell_later(story.lines("world"), "world")
		return true
	return false


func _tell_later(lines: Array[Dictionary], scene: String) -> void:
	while Router.busy:
		await get_tree().process_frame
	if not is_inside_tree() or ui.is_open():
		return
	Profile.see(scene)
	talk(lines, Profile.save)


# --- 어디에 있는가 ---

func nearest() -> StringName:
	return near_place(player.global_position)


func near_place(pos: Vector3) -> StringName:
	var here := Vector2(pos.x, pos.z)
	var best := INF
	var out: StringName = &"guild"
	for id in WorldPlan.PLACES:
		var gap: float = here.distance_to(WorldPlan.PLACES[id].pos) - WorldPlan.PLACES[id].radius
		if gap < best:
			best = gap
			out = id
	return out


func _inside(id: StringName) -> bool:
	return WorldPlan.PLACES[id].pos.distance_to(Vector2(player.global_position.x, player.global_position.z)) < WorldPlan.PLACES[id].radius + 2.0


func whereabouts() -> String:
	if _inside(_here):
		return Homestead.name_of(_here)
	var near := nearest()
	return Homestead.name_of(near) + " 근처" if Profile.found.has(String(near)) else "낯선 길"


func _next_region() -> RegionData:
	for region in RegionData.ordered():
		if region.is_open() and Profile.region_clears.get(String(region.id), 0) == 0:
			return region
	return null


## 다음에 가야 할 던전의 자리.
func destination() -> StringName:
	var region := _next_region()
	return WorldPlan.gate_of(region.id if region else Run.ENDLESS)


func objective() -> String:
	var region := _next_region()
	if region == null:
		return "끝없는 심연으로, 또는 어디든"
	var gate := WorldPlan.gate_of(region.id)
	return "%s 들어가기" % UiStyle.toward(region.display_name) if Profile.found.has(String(gate)) else "금빛 표식을 따라 %s 찾기" % UiStyle.particle(region.display_name, "을", "를")


func _arrive(id: StringName) -> void:
	_here = id
	for request in RequestData.active():
		if request.kind == "visit" and request.target == id and request.advance():
			ui.hud.subtitles.say(request.giver_data().to_lines(request.there))
			_told(request)
	if Profile.discover(id):
		Profile.gold += DISCOVERY_GOLD
		Profile.save()
		Profile.changed.emit()
		Sfx.play(&"secret", -3.0)
		ui.hud.show_banner(WorldPlan.PLACES[id].name, WorldPlan.PLACES[id].note)
		Events.toast.emit("새로운 곳을 찾았다   금화 +%d" % DISCOVERY_GOLD, WorldMinimap.icon_of(id), WorldMinimap.tone_of(id))
		Events.discovered.emit(id)
	if id == Homestead.PLACE:
		homestead.arrive()


func _refresh_people() -> void:
	for villager in villagers:
		villager.refresh()


func _remember() -> void:
	Profile.world_at = Vector2(player.global_position.x, player.global_position.z)


# --- 들판의 싸움 ---

## 등불이 켜진 마을 안인가. 몬스터가 들어오지 못하고, 스킬도 쓰지 않는다.
func is_safe() -> bool:
	if siege and siege.state == WildPack.State.AWAKE:
		return false
	for id in WorldPlan.PLACES:
		if WorldPlan.PLACES[id].kind == WorldPlan.Kind.VILLAGE and _inside(id):
			return true
	return false


func fighting() -> bool:
	return _rivals().any(func(p: WildPack) -> bool: return p.engaged())


## 들판의 무리와 밤의 군주.
func _rivals() -> Array[WildPack]:
	var out := packs.duplicate()
	if lord:
		out.append(lord)
	if foil:
		out.append(foil)
	if siege:
		out.append(siege)
	for event in roads:
		if event.pack:
			out.append(event.pack)
	return out


func _on_pack_cleared(pack: WildPack) -> void:
	var gold := 0
	for foe in pack.foes:
		Profile.record_kill(foe.id)
		gold += foe.gold * 2
	if pack.fierce:
		gold = int(gold * 1.5)
	Profile.gold += gold
	Profile.add_mastery((24 if pack.strong else 12) + (6 if pack.fierce else 0))
	Profile.tally("wilds")
	var goods := MaterialData.of_region(pack.region.id)
	var amount := (2 if pack.strong else 1) + int(pack.fierce)
	Profile.add_material(goods.id, amount)
	Sfx.play(&"secret", -5.0)
	Events.toast.emit(("밤의 무리를 흩었다" if pack.fierce else "무리를 흩었다") + "   금화 +%d" % gold, null, UiStyle.GOLD_BRIGHT)
	Events.toast.emit("%s %d개" % [goods.display_name, amount], goods.icon, goods.color)
	if pack.strong:
		var rng := RandomNumberGenerator.new()
		var item := ItemFactory.roll(rng, pack.region.luck, 1, pack.region.id)
		if Run.add_item(item):
			Events.toast.emit(ItemFactory.title(item), ItemFactory.data(item).icon, ItemFactory.color(item))
	for request in RequestData.active():
		if (request.kind == "hunt" and request.target == pack.region.id):
			request.advance()
			_told(request)
		elif request.kind == "gather" and request.target == pack.region.id:
			_told(request)
	Profile.save()
	Profile.changed.emit()


## 들판에서 쓰러지면 가장 가까운 마을의 등불 아래에서 깨어난다. 잃는 것은 없다.
func _on_fallen() -> void:
	Sfx.music(&"", 1.0)
	Engine.time_scale = 0.35
	await get_tree().create_timer(0.9, true, false, true).timeout
	Engine.time_scale = 1.0
	await get_tree().create_timer(0.8).timeout
	if not is_inside_tree():
		return
	var home := &"guild"
	var best := INF
	for id in WorldPlan.PLACES:
		var gap: float = WorldPlan.PLACES[id].pos.distance_to(Vector2(player.global_position.x, player.global_position.z))
		if WorldPlan.PLACES[id].kind == WorldPlan.Kind.VILLAGE and Profile.found.has(String(id)) and gap < best:
			best = gap
			home = id
	for pack in _rivals():
		if pack.state == WildPack.State.AWAKE:
			pack.sleep()
	player.revive()
	_after_fight = "fallen"
	_quiet = 3.0
	travel(home)
	Events.toast.emit("누군가 등불 아래로 업어다 주었다", null, Color(1.0, 0.86, 0.6))


# --- 하늘 ---

## 가까운 땅들의 하늘을 섞는다. speed가 1이면 바로 바뀐다.
func _blend_sky(speed: float) -> void:
	var here := Vector2(player.global_position.x, player.global_position.z)
	var goal := {}
	var total := 0.0
	var best := 0.0
	var ruling: StringName = &"meadow"
	for id in WorldPlan.PLACES:
		var place := WorldPlan.PLACES[id]
		var gap: float = maxf(here.distance_to(place.pos) - place.radius, 0.0)
		var pull := 1.0 / pow(gap + 4.0, 4.0)
		var sky: Dictionary = WorldPlan.SKIES[place.biome]
		total += pull
		if pull > best:
			best = pull
			ruling = place.biome
		for key: String in sky:
			if key != "weather":
				goal[key] = goal[key] + sky[key] * pull if goal.has(key) else sky[key] * pull
	for key: String in goal:
		goal[key] /= total
		_sky[key] = goal[key] if speed >= 1.0 or not _sky.has(key) else lerp(_sky[key], goal[key], speed)
	var environment: Environment = $Environment.environment
	var day := DayTime.at(Profile.hour)
	environment.background_color = Color(_sky.back * day.air, 1.0)
	environment.ambient_light_color = Color(_sky.ambient * day.ambient, 1.0)
	environment.ambient_light_energy = _sky.energy * day.fill
	environment.fog_light_color = Color(_sky.fog * day.air, 1.0)
	environment.fog_density = _sky.density
	$Moon.light_color = Color(_sky.moon * day.sun, 1.0)
	$Moon.light_energy = _sky.sun * day.power
	$Moon.rotation_degrees = Vector3(day.pitch, day.yaw, 0)
	terrain.dark = DayTime.dark(Profile.hour)
	if ruling != _biome:
		_biome = ruling
		set_weather(WorldPlan.SKIES[ruling].weather)


func _music() -> void:
	if fighting():
		Sfx.music(near_region().music_combat, 0.6)
		return
	Sfx.music(MUSIC.get(_biome, &"music_ambient"))


## 싸우고 있는 무리의 지역.
func near_region() -> RegionData:
	for pack in _rivals():
		if pack.engaged():
			return pack.region
	return dungeon.region


func _physics_process(delta: float) -> void:
	_near = {}
	var best := INF
	var busy := fighting()
	for station in stations if not busy else []:
		var gap := player.global_position.distance_to(station.pos)
		var inside: bool = gap < station.reach
		gap += station.get("yields", 0.0)
		if inside and gap < best:
			best = gap
			_near = station
	ui.hud.prompt = (_near.title if Controls.touch else "[%s]  %s" % [Controls.key_text(&"skill_2"), _near.title]) if _near and not ui.is_open() else ""
	# 상호작용 키와 스킬 키가 같으므로, 곁에 무언가 있으면 스킬을 쉬게 한다.
	var safe := is_safe()
	player.skills_enabled = not safe and _near.is_empty()
	for pack in _rivals():
		pack.tick(delta, player, safe)
	if not busy and not player.is_dead and player.health < player.max_health:
		player.heal(player.max_health * (0.12 if safe else 0.03) * delta)
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.2
	DayTime.pass_time(0.2)
	_keep_on_land()
	_watch_night()
	_chat()
	_blend_sky(0.12)
	_music()
	var place := nearest()
	if _inside(place) and place != _here and not Router.busy:
		_arrive(place)
	elif not _inside(_here):
		_here = place if Profile.found.has(String(place)) and _inside(place) else _here
	for villager in villagers:
		var shown := villager.position.distance_to(player.global_position) < Villager.SIGHT
		if villager.visible != shown:
			villager.visible = shown
			villager.process_mode = Node.PROCESS_MODE_INHERIT if shown else Node.PROCESS_MODE_DISABLED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"map") and not ui.is_open() and not Router.busy:
		get_viewport().set_input_as_handled()
		_open_map()
		return
	if event.is_action_pressed(&"mount") and steed and not ui.is_open() and not Router.busy:
		get_viewport().set_input_as_handled()
		steed.whistle()
		return
	if event.is_action_pressed(&"skill_2") and _near and not ui.is_open() and not Router.busy:
		get_viewport().set_input_as_handled()
		Sfx.play(&"ui_click", -8.0)
		if steed and _near.kind != &"find":
			steed.dismount()
		_near.action.call()


## 세게 튕겨 숲이나 바다 너머로 넘어가면 마지막으로 딛은 자리로 돌아온다.
func _keep_on_land() -> void:
	var open := terrain.data.openness(Vector2(player.global_position.x, player.global_position.z))
	if open > 0.4:
		_firm = player.global_position
	elif open < -1.0 and _firm.is_finite() and not Router.busy:
		player.warp_to(_firm)


## 가방이 거의 차면 다음 탐험에서 장비를 못 줍는다. 떠나기 전에 알린다.
func _warn_full_bag() -> void:
	await get_tree().create_timer(1.2).timeout
	Events.toast.emit("가방 %d / %d  모험가 창의 일괄 정리로 비워라" % [Profile.bag.size(), Profile.BAG_SIZE], null, Color(1.0, 0.7, 0.4))
