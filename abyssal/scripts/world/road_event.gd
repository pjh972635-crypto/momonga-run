class_name RoadEvent
extends Node3D
## 길 위의 사건 하나. 습격당한 이를 구하거나, 길 잃은 이를 마을까지 데려가거나, 떠돌이 장수에게서 물건을 산다.
## 탐험을 다녀올 때마다 다른 사람이 다른 길에 선다.

enum State { WAITING, FOLLOWING, DONE }

const TONES: Dictionary[StringName, Color] = {&"save": Color(1.0, 0.55, 0.42), &"lost": Color(0.7, 0.9, 1.0), &"trade": Color(1.0, 0.86, 0.45)}
const SAVE_GOLD := 90
const LOST_SHARDS := 7
const LOST_MASTERY := 50
## 길손의 물건값은 되파는 값의 몇 배인가.
const MARKUP := 5
const STEP := 0.7

var data: WandererData
var stage: HubStage
var key := ""
var index := 0
var state := State.WAITING
var pack: WildPack
var region: RegionData
var tag := {}
var station := {}
## 장수가 펼친 물건.
var goods: Array[Dictionary] = []

var _visual: CharacterVisual
## 데리고 가는 동안 주인공이 밟은 자리. 그 길을 그대로 따라오므로 나무에 걸리지 않는다.
var _steps: Array[Vector3] = []
var _running := false
var _cried := false


static func create(hub: HubStage, who: WandererData, pos: Vector2, at: int) -> RoadEvent:
	var node := RoadEvent.new()
	node.stage = hub
	node.data = who
	node.index = at
	node.key = "road%d" % at
	node.position = WorldPlan.flat(pos)
	node.region = Database.region(WorldPlan.SPILL[WorldPlan.biome_at(pos)])
	# 움직이므로 높이는 스스로 맞춘다.
	node.set_meta(&"grounded", true)
	return node


func _ready() -> void:
	_visual = CharacterVisual.new()
	add_child(_visual)
	data.dress(_visual)
	_visual.rotation.y = PI * 0.25
	_visual.position.y = Ground.height(position)
	tag = stage.tags.add(position + Vector3.UP * 2.6 * data.height, "")
	if data.kind != &"lost":
		var side := Vector3(1.9, 0, -1.5)
		var prop := RegionProps.node("gen_cart" if data.kind == &"save" else "gen_stall_green")
		prop.position = side + Vector3.UP * Ground.height(position + side)
		prop.rotation = Vector3(0, PI * 0.2, 0.16 if data.kind == &"save" else 0.0)
		add_child(prop)
	station = {"title": UiStyle.particle(data.display_name, "과", "와") + " 이야기한다", "pos": position, "reach": 2.6, "kind": &"road", "action": meet}
	if data.kind == &"save":
		pack = WildPack.create(60 + index, WorldPlan.flat(_nest()), region, stage.terrain.data)
		pack.key = key + "pack"
		stage.add_child(pack)
		pack.cleared.connect(_on_saved)
		if pack.is_spent():
			pack.state = WildPack.State.DONE
	elif data.kind == &"trade":
		var rng := RandomNumberGenerator.new()
		rng.seed = Profile.runs * 977 + hash(data.id)
		for i in 3:
			goods.append(ItemFactory.roll(rng, region.luck + 0.15, 1 if i < 2 else 2, region.id))
	if not in_danger():
		stage.stations.append(station)
	_retag()


## 무리가 도사린 자리: 길손에게서 여섯 걸음쯤 떨어진 트인 곳.
func _nest() -> Vector2:
	var here := Vector2(position.x, position.z)
	var best := here
	var wide := -INF
	for i in 12:
		var pos := here + Vector2.from_angle(TAU * i / 12.0) * 6.5
		var open := stage.terrain.data.openness(pos)
		if open > wide:
			wide = open
			best = pos
	return best


func in_danger() -> bool:
	return pack != null and pack.state != WildPack.State.DONE


func title() -> String:
	return "%s %s" % [WandererData.KINDS[data.kind], data.display_name]


func _met() -> bool:
	return Profile.has_seen("met." + data.id)


func _retag() -> void:
	tag.text = data.display_name + ("  도와주시오!" if in_danger() else "" if state == State.FOLLOWING else "  ?")
	tag.color = TONES[data.kind]


func _process(delta: float) -> void:
	var player := stage.player
	var gap := player.global_position.distance_to(global_position)
	visible = gap < Villager.SIGHT
	if state == State.FOLLOWING:
		_follow(delta)
	elif visible:
		_turn(player.global_position if not in_danger() else pack.global_position, delta)
	if in_danger() and pack.state == WildPack.State.AWAKE and gap < 17.0 and not _cried:
		_cried = true
		var words := data.to_lines(data.again if _met() else data.talk)
		stage.ui.hud.subtitles.say(words)
		stage._quiet = maxf(stage._quiet, 12.0)


func _turn(to: Vector3, delta: float) -> void:
	var way := to - global_position
	if way.length() > 0.2:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(way.x, way.z), 1.0 - exp(-6.0 * delta))


## 주인공이 걸은 자리를 따라 걷는다. 길목석으로 건너뛰면 곁에서 다시 나타난다.
func _follow(delta: float) -> void:
	var goal := stage.player.global_position
	if global_position.distance_to(goal) > 22.0:
		_steps.clear()
		global_position = goal + Vector3(-1.6, 0, 1.6)
	if _steps.is_empty() or _steps.back().distance_to(goal) > STEP:
		_steps.append(goal)
	var far := (_steps.size() - 1) * STEP
	var moving := far > (1.6 if _running else 2.8)
	if moving:
		var pace := clampf(far * 1.5, 2.6, 11.0) * delta
		while pace > 0.0 and _steps.size() > 1:
			var way := _steps[0] - global_position
			_turn(_steps[0], delta)
			if way.length() > pace:
				global_position += way.normalized() * pace
				break
			pace -= way.length()
			global_position = _steps.pop_front()
	else:
		_turn(goal, delta)
	if moving != _running:
		_running = moving
		_visual.loop(&"Running_A" if moving else data.idle, 1.15)
	_visual.position.y = Ground.height(global_position)
	tag.pos = global_position + Vector3.UP * 2.6 * data.height
	if stage.is_safe() and global_position.distance_to(goal) < 9.0 and not stage.ui.is_open() and not Router.busy and not stage.fighting():
		_arrive()


## 다가가 말을 건다.
func meet() -> void:
	if state != State.WAITING or in_danger():
		return
	stage.player.face_direction((global_position - stage.player.global_position) * Vector3(1, 0, 1))
	match data.kind:
		&"save":
			_farewell(data.to_lines(data.thanks) + _feeling(), _reward_save)
		&"lost":
			var words := data.to_lines(data.again if _met() else data.talk)
			stage.talk(words, Callable(), [["마을까지 앞장선다", _lead]], data)
		&"trade":
			_open_stall(data.to_lines(data.again if _met() else data.talk) + _feeling())


## 이 일을 처음 겪는 직업의 마음. 한 번 들은 뒤에는 되풀이하지 않는다.
func _feeling() -> Array[Dictionary]:
	var story := StoryData.of(Profile.class_id)
	var scene := "road." + data.kind
	var out: Array[Dictionary] = []
	if story and story.has_scene(scene) and not Profile.has_seen(scene):
		Profile.see(scene)
		out = story.lines(scene)
	return out


func _farewell(lines: Array[Dictionary], reward: Callable) -> void:
	state = State.DONE
	stage.talk(lines, func() -> void:
		Profile.see("met." + data.id)
		Profile.gathered[key] = Profile.runs
		Profile.tally("roads")
		reward.call()
		Profile.save()
		Profile.changed.emit()
		_leave(), [], data)


func _on_saved(_pack: WildPack) -> void:
	stage.stations.append(station)
	_retag()
	stage.ui.hud.show_banner(data.display_name, "무사하다. 다가가 이야기해 보자")


func _reward_save() -> void:
	var gold := int(SAVE_GOLD * (1.0 + 0.45 * (region.order - 1)))
	Profile.gold += gold
	Profile.shards += 3
	Profile.add_mastery(30)
	Sfx.play(&"secret", -3.0)
	Events.toast.emit("%s 구했다   금화 +%d   조각 +3" % [UiStyle.particle(data.display_name, "을", "를"), gold], null, UiStyle.GOLD_BRIGHT)


func _lead() -> void:
	state = State.FOLLOWING
	stage.stations.erase(station)
	stage._near = {}
	_steps = [global_position]
	_retag()
	Events.toast.emit("%s 뒤따른다. 가까운 마을까지 데려가자" % UiStyle.particle(data.display_name, "이", "가"), preload("res://assets/icons/boot-prints.svg"), TONES[&"lost"])


func _arrive() -> void:
	_visual.loop(data.idle)
	var words: Array[Dictionary] = _feeling()
	words.append_array(data.to_lines(data.thanks))
	_farewell(words, func() -> void:
		Profile.shards += LOST_SHARDS
		Profile.add_mastery(LOST_MASTERY)
		Sfx.play(&"secret", -3.0)
		Events.toast.emit("%s 마을에 닿았다   조각 +%d" % [UiStyle.particle(data.display_name, "이", "가"), LOST_SHARDS], null, Color(0.65, 0.85, 1.0)))


static func price(item: Dictionary) -> int:
	return ItemFactory.sell_price(item) * MARKUP + 40


func _open_stall(lines: Array[Dictionary]) -> void:
	Profile.see("met." + data.id)
	var extras: Array[Array] = []
	for item in goods:
		extras.append(["%s   %s   ·   금화 %d" % [ItemFactory.title(item), ItemFactory.summary(item), price(item)], _buy.bind(item), ItemFactory.color(item)])
	stage.talk(lines, Callable(), extras, data)


func _buy(item: Dictionary) -> void:
	if Profile.gold < price(item):
		Events.toast.emit("금화가 모자란다   %d / %d" % [Profile.gold, price(item)], null, UiStyle.BAD)
		return
	if not Profile.add_item(item):
		Events.toast.emit("가방이 가득 찼다", null, UiStyle.BAD)
		return
	Profile.gold -= price(item)
	goods.erase(item)
	Sfx.play(&"pickup", -3.0)
	Events.toast.emit(ItemFactory.title(item), ItemFactory.data(item).icon, ItemFactory.color(item))
	_farewell(data.to_lines(data.thanks), func() -> void: pass)


## 일이 끝난 사람은 제 갈 길을 간다.
func _leave() -> void:
	stage.stations.erase(station)
	stage._near = {}
	stage.tags.tags.erase(tag)
	stage.roads.erase(self)
	if pack:
		pack.queue_free()
	set_process(false)
	var tween := create_tween()
	tween.tween_interval(1.2)
	tween.tween_callback(func() -> void: Vfx.dust(global_position, 8))
	tween.tween_callback(queue_free)
