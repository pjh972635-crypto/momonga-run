class_name Siege
extends WildPack
## 마을 습격: 되살아난 마을 한가운데에 균열이 벌어진다. 다가가 손을 대면 세 물결이 쏟아지고, 모두 막아 내면 닫힌다.
## 탐험을 다녀올 때마다 다른 마을에 한 번씩 열린다.

const TONE := Color(0.78, 0.5, 1.0)
const WAVES := 3
const BREATH := 2.4
## 마을을 걸고 싸우는 만큼 들판의 무리보다 사납다.
const FURY := 1.3
const NAMES: Array[String] = ["첫 물결", "둘째 물결", "마지막 물결"]
## 싸움을 지켜보는 마을 사람들의 외침: [누구, 말]
const CRIES: Dictionary[StringName, Array] = {
	&"guild": [["하론", "등불 뒤로 물러서게! 저 사람한테 자리를 내줘!"], ["마야", "내가 벼린 날이야! 부러지면 새로 해 줄 테니 마음껏 휘둘러!"], ["리코", "등불은 내가 지킬게요! 하나도 안 꺼뜨려요!"]],
	&"frost_village": [["오딜", "아이들은 모두 집 안에 있네. 뒤는 걱정 말게!"], ["스벤", "왼쪽 눈더미는 피해. 거기 내 덫이 있어."]],
	&"harbour": [["바르가", "물가로 몰아! 저것들은 헤엄을 못 쳐!"], ["소냐", "그물은 다시 깁으면 돼. 사람은 못 깁고!"]],
	&"ash_inn": [["카심", "이기면 방값은 평생 공짜야! 약속하지!"], ["타히르", "나는 한 번 도망쳤소. 오늘은 여기 서서 보겠소."]],
	&"moss": [["도라", "온실 쪽은 막아 주게! 씨앗이 이제 막 텄어!"], ["마리", "순무밭 밟는 놈부터 혼내 줘요!"]],
}
const THANKS: Dictionary[StringName, Array] = {
	&"guild": ["하론", "등불이 하나도 꺼지지 않았네. 자네 덕일세."], &"frost_village": ["오딜", "오늘 밤은 모두 제집에서 자겠구먼."], &"harbour": ["소냐", "배도 그물도 사람도 다 있어. 더 바랄 게 없지."],
	&"ash_inn": ["카심", "자, 약속대로 방은 공짜야. 밥도. 아니, 술은 빼고."], &"moss": ["도라", "뿌리 하나 다치지 않았어. 숲이 자네를 기억할 걸세."],
}

var stage: HubStage
var place: StringName
var wave := -1
var tag := {}
var station := {}
var _rift := MeshInstance3D.new()
var _light := OmniLight3D.new()
var _cried := 0


static func villages() -> Array[StringName]:
	var out: Array[StringName] = []
	for region in WorldSites.GROWTH:
		var where: StringName = WorldSites.GROWTH[region].place
		if WorldGrowth.has(region) and WorldPlan.PLACES[where].kind == WorldPlan.Kind.VILLAGE and not where in out:
			out.append(where)
	return out


static func open_at(hub: HubStage, where: StringName, spot: Vector2, from: RegionData) -> Siege:
	var node := Siege.new()
	node.stage = hub
	node.place = where
	node.key = "siege"
	node.hidden = true
	node.region = from
	node._ground = hub.terrain.data
	node.position = WorldPlan.flat(spot)
	node.set_meta(&"grounded", true)
	for i in WAVES:
		node.foes.append_array(node._squad(i))
	return node


## 물결마다 넷, 마지막에는 정예 하나와 셋.
func _squad(index: int) -> Array[EnemyData]:
	var rng := RandomNumberGenerator.new()
	rng.seed = Profile.runs * 53 + index * 7 + 1
	var pool: Array = Database.table("enemies").values().filter(func(e: EnemyData) -> bool: return e.region == region.id and e.move_speed > 0.5 and not e.splits)
	pool.sort_custom(func(a: EnemyData, b: EnemyData) -> bool: return a.id < b.id)
	var common := pool.filter(func(e: EnemyData) -> bool: return e.rank == EnemyData.Rank.NORMAL)
	var chiefs := pool.filter(func(e: EnemyData) -> bool: return e.rank == EnemyData.Rank.ELITE)
	var out: Array[EnemyData] = []
	if index == WAVES - 1 and chiefs:
		out.append(chiefs[rng.randi() % chiefs.size()])
	var shooters := 0
	while out.size() < 4:
		var pick: EnemyData = common[rng.randi() % common.size()]
		if pick.ranged and shooters >= index and common.any(func(e: EnemyData) -> bool: return not e.ranged):
			continue
		shooters += int(pick.ranged)
		out.append(pick)
	return out


func title() -> String:
	return WorldPlan.PLACES[place].name + "의 균열"


func _ready() -> void:
	super()
	var high := Ground.height(position)
	var quad := QuadMesh.new()
	quad.size = Vector2(2.6, 3.8)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/rift.gdshader")
	material.set_shader_parameter(&"tone", TONE)
	material.set_shader_parameter(&"open", 0.55)
	_rift.mesh = quad
	_rift.material_override = material
	_rift.position.y = high + 2.0
	_rift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 세로축으로 돌려 그리므로 넉넉한 상자를 준다.
	_rift.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
	add_child(_rift)
	_light.light_color = TONE
	_light.light_energy = 2.4
	_light.omni_range = 8.0
	_light.position.y = high + 1.8
	add_child(_light)
	tag = stage.tags.add(position + Vector3.UP * 4.2, "균열", TONE.lightened(0.35))
	station = {"title": "균열을 막아선다", "pos": position, "reach": 2.8, "kind": &"siege", "action": begin}
	stage.stations.append(station)


func begin() -> void:
	stage.stations.erase(station)
	stage._near = {}
	tag.text = ""
	hidden = false
	_open(1.0)
	Sfx.play(&"roar", -4.0)
	Events.camera_shake.emit(0.45)
	Vfx.explosion(global_position, 2.6, TONE)
	var story := StoryData.of(Profile.class_id)
	if not Profile.has_seen("walk.siege") and story and story.has_scene("walk.siege"):
		Profile.see("walk.siege")
		stage.ui.hud.subtitles.say(story.lines("walk.siege"))
	stage._quiet = maxf(stage._quiet, 14.0)


func _open(to: float, time := 0.5) -> void:
	var from: float = _rift.material_override.get_shader_parameter(&"open")
	create_tween().tween_method(func(v: float) -> void: _rift.material_override.set_shader_parameter(&"open", v), from, to, time).set_trans(Tween.TRANS_BACK)


## 물결 사이의 고요도 싸움이다. 등불 아래에서도 멈추지 않는다.
func engaged() -> bool:
	return state == State.AWAKE


func tick(delta: float, player: Player, _safe: bool) -> void:
	var slept := state == State.ASLEEP
	super(delta, player, false)
	if state != State.AWAKE:
		return
	if slept:
		_waiting.clear()
		wave = -1
	if members.is_empty() and _waiting.is_empty() and _fallen == (wave + 1) * 4 and wave < WAVES - 1:
		wave += 1
		_pause = 0.6 if wave == 0 else BREATH
		_waiting = foes.slice(wave * 4, wave * 4 + 4)
		stage.ui.hud.show_banner(NAMES[wave], title())
		if wave > 0:
			Vfx.explosion(global_position, 3.0, TONE)
			Events.camera_shake.emit(0.3)
		_cry()


func _cry() -> void:
	if wave == 0 or stage.ui.hud.subtitles.is_talking():
		return
	var words: Array = CRIES[place][(Profile.runs + _cried) % CRIES[place].size()]
	_cried += 1
	stage.ui.hud.subtitles.say([{"kind": StoryData.SAY, "who": words[0], "text": words[1], "color": Color(0.75, 0.9, 0.7)}] as Array[Dictionary])


## 균열 둘레에서 솟아 곧장 덤빈다.
func _place(data: EnemyData) -> void:
	var enemy: Enemy = CombatRoom.ENEMY_SCENE.instantiate()
	enemy.setup(data, _director)
	enemy.empower((HEALTH + HEALTH_STEP * (region.order - 1)) * FURY, (ATTACK + ATTACK_STEP * (region.order - 1)) * FURY)
	enemy.position = _landing(members.size())
	members.append(enemy)
	get_parent().add_child(enemy)
	Vfx.explosion(enemy.position, 1.1, TONE)


func _landing(index: int) -> Vector3:
	for i in 8:
		var pos := global_position * Vector3(1, 0, 1) + Vector3(2.4, 0, 0).rotated(Vector3.UP, TAU * (index / 4.0 + i / 8.0))
		if _ground.openness(Vector2(pos.x, pos.z)) > 0.8 and stage.terrain.is_clear(Vector2(pos.x, pos.z), 0.7):
			return pos
	return global_position * Vector3(1, 0, 1)


func sleep() -> void:
	super()
	hidden = true
	wave = -1
	_open(0.55)
	tag.text = "균열"
	if not stage.stations.has(station):
		stage.stations.append(station)


## 균열이 닫히며 사라진다.
func shut() -> void:
	tag.text = ""
	_open(0.0, 0.7)
	create_tween().tween_property(_light, "light_energy", 0.0, 0.9)
	Vfx.explosion(global_position, 3.4, TONE)
	Sfx.play(&"warp", -2.0)
	Events.camera_shake.emit(0.5)
