class_name Homestead
extends Node3D
## 나의 터: 등불마을 서쪽 빈터의 집. 첫 던전을 돌파하면 짐을 풀 수 있다.
## 살림은 지금 직업의 것이고, 놓은 시설과 전리품은 모든 직업이 함께 쓴다.

const PLACE := &"home"
const ICON := preload("res://assets/icons/lantern-flame.svg")
const TONE := Color(1.0, 0.8, 0.52)
## 시설: 이름, 하는 일, 금화, 재료(지역)와 개수, 자리(터의 한가운데에서), 각도, 조각, 부딪히는 크기
const WORKS: Dictionary[StringName, Dictionary] = {
	&"hearth": {"name": "화덕", "note": "탐험을 다녀올 때마다 집밥을 거저 싸 간다", "gold": 300, "goods": &"crypt", "count": 3, "at": Vector2(-4.4, 0.4), "turn": 45.0, "piece": "home_hearth", "solid": Vector3(2.0, 2, 1.3)},
	&"dummy": {"name": "허수아비", "note": "때린 만큼 초당 피해를 알려 준다. 기술과 무기를 시험한다", "gold": 500, "goods": &"frost", "count": 3, "at": Vector2(3.4, -1.6), "turn": 45.0, "piece": "", "solid": Vector3.ZERO},
	&"garden": {"name": "텃밭", "note": "탐험을 다녀올 때마다 돌파한 지역의 재료 둘을 골라 거둔다", "gold": 900, "goods": &"sunken", "count": 3, "at": Vector2(-5.2, 5.0), "turn": 25.0, "piece": "garden", "solid": Vector3.ZERO},
	&"table": {"name": "손님상", "note": "만난 주인공들이 번갈아 찾아와 선물을 두고 간다", "gold": 1400, "goods": &"void", "count": 3, "at": Vector2(0.2, 3.4), "turn": 20.0, "piece": "home_table", "solid": Vector3(2.0, 2, 1.0)},
}
const MEAL := &"home_meal"
const SEATS := 2
const GIFT := 4

var stage: HubStage
var straw: StrawMan
var _tags := {}
var _built := {}


static func create(hub: HubStage) -> Homestead:
	var node := Homestead.new()
	node.name = "Homestead"
	node.stage = hub
	return node


# --- 상태 ---

## 짐을 풀 수 있는가: 어느 직업으로든 던전 하나를 돌파했다.
static func is_open() -> bool:
	return RegionData.ordered().any(func(r: RegionData) -> bool: return WorldGrowth.has(r.id))


static func is_settled() -> bool:
	return Profile.has_seen("home.first")


static func has(work: StringName) -> bool:
	return Profile.home.has(String(work))


static func trophies() -> Array[StringName]:
	var out: Array[StringName] = []
	for region in RegionData.ordered():
		if region.id != Run.ENDLESS and WorldGrowth.has(region.id):
			out.append(region.id)
	return out


## 지도와 이름표에 적을 이름. 짐을 푼 뒤에는 그 직업이 붙인 이름이다.
static func name_of(place: StringName) -> String:
	if place == PLACE and is_settled():
		return StoryData.of(Profile.class_id).home
	return WorldPlan.PLACES[place].name


static func note_of(place: StringName) -> String:
	if place == PLACE and is_settled():
		return "%s의 집" % StoryData.of(Profile.class_id).hero
	return WorldPlan.PLACES[place].note


## 이야기 책의 갈피.
static func chapter() -> Array:
	var out: Array = [["home.first", "짐을 푼 날"]]
	for work in WORKS:
		out.append(["home." + work, WORKS[work].name])
	for region in RegionData.ordered():
		if region.id != Run.ENDLESS:
			out.append(["home." + region.id, region.display_name + "의 전리품"])
	out.append(["home.full", "진열대가 다 찬 밤"])
	return out


## 이번에 집에 와 있는 동행들. 탐험을 다녀올 때마다 바뀐다.
static func guests() -> Array[StringName]:
	var out: Array[StringName] = []
	if not has(&"table") or not is_settled():
		return out
	var friends := FellowData.all().filter(func(f: FellowData) -> bool: return f.is_around() and f.has_met() and f.id != FellowData.chosen())
	for i in mini(SEATS, friends.size()):
		out.append(friends[(Profile.runs + i) % friends.size()].id)
	return out


## 손님이 앉는 자리.
static func seat(index: int) -> Vector2:
	return WorldPlan.PLACES[PLACE].pos + WORKS[&"table"].at + [Vector2(-1.7, 1.0), Vector2(1.9, -1.1)][index]


# --- 놓기 ---

func _ready() -> void:
	set_meta(&"grounded", true)
	for work in WORKS:
		_place(work)
	_nook()
	_shelf()
	if is_open() and not is_settled():
		Events.toast.emit("등불마을 서쪽 빈터에 짐을 풀 집이 났다", ICON, TONE)


func _spot(at: Vector2) -> Vector3:
	return WorldPlan.flat(WorldPlan.PLACES[PLACE].pos + at)


func _show(piece: String, at: Vector2, turn: float, solid := Vector3.ZERO) -> Node3D:
	var node := RegionProps.outdoor("gen_" + piece)
	node.position = _spot(at)
	node.position.y = Ground.height(node.position)
	node.rotation.y = deg_to_rad(turn)
	node.visibility_range_end = WorldGrowth.FAR
	add_child(node)
	if solid != Vector3.ZERO:
		var body := StaticBody3D.new()
		body.collision_layer = MeleeQuery.WORLD
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = solid
		shape.shape = box
		body.add_child(shape)
		body.position = Vector3(0, 1.0 - node.position.y, 0)
		node.add_child(body)
	return node


func _place(work: StringName) -> void:
	var plan := WORKS[work]
	if _built.has(work):
		_built[work].queue_free()
		_built.erase(work)
	var pos := _spot(plan.at)
	var ready_ := has(work)
	if not ready_:
		_built[work] = _show("home_plot", plan.at, plan.turn)
	elif work == &"dummy":
		straw = StrawMan.stand(pos)
		straw.tag = stage.tags.add(pos + Vector3.UP * 2.7, "")
		stage.add_child(straw)
	else:
		_built[work] = _show(plan.piece, plan.at, plan.turn, plan.solid)
		if work == &"hearth":
			stage.terrain._light(pos + Vector3(0.6, 1.0, 0.6), Color(1.0, 0.66, 0.36), 2.0, 6.5)
	if not _tags.has(work):
		_tags[work] = stage.tags.add(pos + Vector3.UP * 2.0, "")
	stage.stations = stage.stations.filter(func(s: Dictionary) -> bool: return s.get("work", &"") != work)
	if not (ready_ and work == &"dummy"):
		stage.stations.append({"title": _verb(work), "pos": pos, "reach": 2.5, "kind": &"home", "work": work, "action": use.bind(work)})
	refresh()


func _verb(work: StringName) -> String:
	if not is_open():
		return "빈 자리 살펴보기"
	if not has(work):
		return UiStyle.particle(WORKS[work].name, "을", "를") + " 놓을 자리"
	return {&"hearth": "집밥 짓기", &"garden": "텃밭 돌보기", &"table": "손님상 살피기"}.get(work, "")


func refresh() -> void:
	for work in _tags:
		var tag: Dictionary = _tags[work]
		var news := has(work) and _is_ready(work)
		tag.text = "" if has(work) and work == &"dummy" else ((WORKS[work].name + ("  !" if news else "")) if has(work) else ("빈 자리" if is_open() else ""))
		tag.color = Color(1.0, 0.86, 0.5) if news else (TONE if has(work) else Color(0.8, 0.78, 0.72))


## 이번에 아직 쓰지 않은 시설인가.
func _is_ready(work: StringName) -> bool:
	match work:
		&"hearth": return Profile.gathered.get("home_meal", -1) < Profile.runs and Profile.fare == ""
		&"garden": return Profile.gathered.get("home_garden", -1) < Profile.runs
	return false


## 지금 직업의 살림. 짐을 푼 뒤에 놓인다.
func _nook() -> void:
	if is_settled() and not _built.has(&"nook"):
		_built[&"nook"] = _show("nook_" + Profile.class_id, Vector2(-7.0, -2.6), 50.0, Vector3(2.6, 2, 1.1))


## 진열대 여덟. 돌파한 지역의 전리품이 오른다.
func _shelf() -> void:
	if not is_open():
		return
	var index := 0
	for region in RegionData.ordered():
		if region.id == Run.ENDLESS:
			continue
		var turn := deg_to_rad(8.0 + index * 13.0)
		var at := Vector2.from_angle(turn) * 7.6
		index += 1
		_show("trophy_stand", at, 0.0, Vector3(0.8, 2, 0.8))
		var won := WorldGrowth.has(region.id)
		if won:
			_show("trophy_" + region.id, at, 45.0).scale = Vector3(1.4, 1.0, 1.4)
		var pos := _spot(at) - WorldPlan.flat(Vector2.from_angle(turn)) * 0.9
		stage.stations.append({"title": region.display_name + "의 전리품" if won else "빈 진열대", "pos": pos, "reach": 1.15, "kind": &"home", "action": admire.bind(region, won)})


# --- 말과 쓰임 ---

func _tell(text: String) -> Dictionary:
	return {"kind": StoryData.TELL, "who": "", "text": text, "color": UiStyle.TEXT_DIM}


func _lines(scene: String) -> Array[Dictionary]:
	return StoryData.of(Profile.class_id).lines("home." + scene)


## 걸어 들어왔을 때. 처음이면 짐을 풀고, 진열대가 다 찼으면 그 밤의 이야기를 한다.
func arrive() -> void:
	var scene := ""
	if is_open() and not is_settled():
		scene = "first"
	elif is_settled() and trophies().size() == 8 and not Profile.has_seen("home.full"):
		scene = "full"
	if scene == "" or stage.ui.is_open():
		return
	Profile.see("home." + scene)
	if scene == "first":
		_nook()
		Events.discovered.emit(PLACE)
	else:
		Profile.shards += 20
	Profile.save()
	stage.talk(_lines(scene), func() -> void:
		Sfx.play(&"secret", -3.0)
		stage.ui.hud.show_banner(name_of(PLACE), "짐을 풀었다" if scene == "first" else "진열대가 다 찼다   조각 +20"))


func admire(region: RegionData, won: bool) -> void:
	if not won:
		stage.talk([_tell("먼지 없는 빈 진열대다. %s 돌파하면 가져온 것을 여기 둘 수 있다." % UiStyle.particle(region.display_name, "을", "를"))] as Array[Dictionary])
		return
	Profile.see("home." + region.id)
	stage.talk(_lines(region.id))


func can_build(work: StringName) -> bool:
	var plan := WORKS[work]
	return is_open() and Profile.gold >= plan.gold and Profile.materials.get(String(MaterialData.of_region(plan.goods).id), 0) >= plan.count


func use(work: StringName) -> void:
	var plan := WORKS[work]
	if not is_open():
		stage.talk([_tell("주인을 기다리는 집이다. 던전 하나를 돌파하고 오면 이곳에 짐을 풀 수 있다.")] as Array[Dictionary])
		return
	if not has(work):
		var goods := MaterialData.of_region(plan.goods)
		var price := "금화 %d / %d   ·   %s %d / %d" % [Profile.gold, plan.gold, goods.display_name, Profile.materials.get(String(goods.id), 0), plan.count]
		stage.talk([_tell("%s 놓을 만한 자리다. %s." % [UiStyle.particle(plan.name, "을", "를"), plan.note]), _tell(price)] as Array[Dictionary], Callable(),
			[["%s 놓는다   ·   %s" % [UiStyle.particle(plan.name, "을", "를"), price], build.bind(work), Color.WHITE if can_build(work) else UiStyle.TEXT_DIM]] as Array[Array])
		return
	match work:
		&"hearth": _cook()
		&"garden": _reap()
		&"table":
			var here := guests()
			var words := "빈 의자가 넷. 이 집에서 만난 사람들이 탐험을 다녀올 때마다 번갈아 찾아온다."
			if here:
				words = "오늘의 손님: " + ", ".join(here.map(func(id: StringName) -> String: return StoryData.of(id).hero))
			stage.talk([_tell(words)] as Array[Dictionary])


func build(work: StringName) -> void:
	var plan := WORKS[work]
	if not can_build(work):
		Events.toast.emit("금화나 재료가 모자라다", null, UiStyle.TEXT_DIM)
		return
	var goods := String(MaterialData.of_region(plan.goods).id)
	Profile.gold -= plan.gold
	Profile.materials[goods] -= plan.count
	Profile.home[String(work)] = 1
	Profile.see("home." + work)
	Profile.tally("home_works")
	Profile.save()
	Profile.changed.emit()
	_place(work)
	if work == &"table":
		stage.gather_fellows()
	Vfx.dust(_spot(plan.at), 16)
	Sfx.play(&"secret", -2.0)
	stage.ui.hud.show_banner(plan.name, plan.note)
	stage.ui.hud.subtitles.say(_lines(work))


func _cook() -> void:
	if Profile.gathered.get("home_meal", -1) >= Profile.runs:
		stage.talk([_tell("솥은 비었다. 탐험을 다녀오면 다시 지을 수 있다.")] as Array[Dictionary])
		return
	var meal: FareData = Database.table("fares")[MEAL]
	stage.talk([_tell("김이 오른다. 다음 탐험에 싸 갈 수 있다. %s." % meal.note)] as Array[Dictionary], Callable(), [["%s 싼다%s" % [UiStyle.particle(meal.display_name, "을", "를"), "   ·   챙겨 둔 채비 대신" if Profile.fare else ""], func() -> void:
		Profile.fare = String(meal.id)
		Profile.gathered["home_meal"] = Profile.runs
		Profile.save()
		refresh()
		Sfx.play(&"secret", -5.0)
		Events.toast.emit("다음 탐험의 채비: %s   %s" % [meal.display_name, meal.note], meal.icon, UiStyle.GOLD_BRIGHT)]] as Array[Array])


func _reap() -> void:
	if Profile.gathered.get("home_garden", -1) >= Profile.runs:
		stage.talk([_tell("새싹만 돋아 있다. 탐험을 다녀오면 다시 거둘 수 있다.")] as Array[Dictionary])
		return
	var picks: Array[Array] = []
	for region in trophies():
		var goods := MaterialData.of_region(region)
		picks.append(["%s 둘을 거둔다   ·   지금 %d" % [goods.display_name, Profile.materials.get(String(goods.id), 0)], _harvest.bind(goods), goods.color.lightened(0.3)])
	stage.talk([_tell("이랑마다 다른 것이 돋았다. 하나만 고르면 나머지는 거름이 된다.")] as Array[Dictionary], Callable(), picks)


func _harvest(goods: MaterialData) -> void:
	Profile.gathered["home_garden"] = Profile.runs
	Profile.add_material(goods.id, 2)
	Profile.save()
	refresh()
	Sfx.play(&"pickup", -4.0)
	Events.toast.emit("%s 2개를 거두었다" % goods.display_name, goods.icon, goods.color)
