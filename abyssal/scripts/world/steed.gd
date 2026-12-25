class_name Steed
extends Node3D
## 직업마다 하나뿐인 탈것. 첫 던전을 돌파하면 세계 어딘가에 나타난다.
## 걸어서 다가가 길들이고, 부르면 달려오고, 타면 두 배 가까이 빠르다. 싸움이 붙으면 뛰어내려 땅을 친다.

enum State { WILD, BOLT, AWAY, COMING, RIDDEN, WAITING }

## 이름, 길들이기 전에 보이는 이름, 처음 있는 곳, 그림
const TABLE: Dictionary[StringName, Dictionary] = {
	&"knight": {"name": "빗장", "wild": "늙은 군마", "place": &"three_stones", "icon": preload("res://assets/icons/horse-head.svg"), "tone": Color(0.62, 0.76, 1.0)},
	&"mage": {"name": "각주", "wild": "종이 사슴", "place": &"star_hill", "icon": preload("res://assets/icons/stag-head.svg"), "tone": Color(0.8, 0.75, 1.0)},
	&"ranger": {"name": "첫눈", "wild": "흰 늑대", "place": &"frozen_lake", "icon": preload("res://assets/icons/wolf-head.svg"), "tone": Color(0.78, 0.92, 1.0)},
	&"rogue": {"name": "외상", "wild": "검은 표범", "place": &"harbour", "icon": preload("res://assets/icons/paw-print.svg"), "tone": Color(0.85, 0.7, 1.0)},
	&"berserker": {"name": "백셋", "wild": "투기장 황소", "place": &"ash_inn", "icon": preload("res://assets/icons/charging-bull.svg"), "tone": Color(1.0, 0.68, 0.5)},
	&"cleric": {"name": "저녁종", "wild": "종 단 산양", "place": &"spring", "icon": preload("res://assets/icons/goat.svg"), "tone": Color(1.0, 0.9, 0.62)},
	&"abyssal": {"name": "너울", "wild": "하늘 가오리", "place": &"cape", "icon": preload("res://assets/icons/manta-ray.svg"), "tone": Color(0.5, 0.92, 0.9)},
	&"shade": {"name": "그믐", "wild": "그림자 말", "place": &"crypt", "icon": preload("res://assets/icons/horse-head.svg"), "tone": Color(0.78, 0.72, 0.95)},
	&"warlock": {"name": "할부", "wild": "재 멧돼지", "place": &"moss", "icon": preload("res://assets/icons/boar.svg"), "tone": Color(1.0, 0.72, 0.45)},
	&"chainer": {"name": "모범수", "wild": "쇠 코뿔소", "place": &"wreck", "icon": preload("res://assets/icons/rhinoceros-horn.svg"), "tone": Color(0.85, 0.88, 0.92)},
}
const COME_SPEED := 17.0
## 이 안에서 뛰면 놀란다.
const EARSHOT := 11.0
const TOUCH := 2.6
const STARTLE := 0.75
const CALM := 0.35
## 이만큼 달아나고 나면 지쳐서 더 도망치지 않는다.
const TIRED := 3
const REMOUNT := 1.2
## 앉은 몸의 엉덩이 높이
const HIPS := 0.5
const SIZE := 1.14
const LOST := 45.0

var id: StringName
var info: Dictionary
var state := State.WILD
var stage: HubStage
var body: SteedBody
## 얼마나 놀랐는가. 1이면 달아난다.
var wary := 0.0
var bolts := 0
var tag := {}
var station := {}

var _spots: Array[Vector2] = []
var _goal := Vector3.ZERO
var _pace := 0.0
var _wait := 0.0
var _clock := 0.0
var _ridden := 0.0
var _last := Vector3.ZERO
var _turn := 0.0
var _hello := false
var _shade: MeshInstance3D


static func create(hub: HubStage) -> Steed:
	var node := Steed.new()
	node.name = "Steed"
	node.stage = hub
	node.id = Profile.class_id
	node.info = TABLE[node.id]
	node.set_meta(&"grounded", true)
	return node


# --- 상태 ---

static func is_near(class_id: StringName = Profile.class_id) -> bool:
	return StoryData.won(class_id) > 0


static func is_tame(class_id: StringName = Profile.class_id) -> bool:
	return Profile.has_seen("steed.tame", class_id)


static func tamed() -> int:
	return TABLE.keys().filter(func(who: StringName) -> bool: return is_tame(who)).size()


static func chapter(who: StringName) -> Array:
	return [["steed.meet", TABLE[who].wild], ["steed.tame", TABLE[who].name], ["steed.ride", "처음 달린 날"], ["steed.pet", "쉬는 참에"]]


func _ready() -> void:
	body = SteedBody.create(id)
	body.stepped.connect(_on_step)
	add_child(body)
	body.scale = Vector3.ONE * SIZE
	_shade = Vfx.contact(self, 0.8)
	tag = stage.tags.add(Vector3.ZERO, info.wild, info.tone)
	station = {"title": "", "pos": Vector3.ZERO, "reach": TOUCH, "kind": &"steed", "action": _touch}
	stage.stations.append(station)
	if is_tame():
		_settle(_beside(4.0))
		return
	_spots = [_first()]
	_settle(WorldPlan.flat(_spots[0]))
	_find_haunts.call_deferred()
	Events.toast.emit("%s에 낯선 발자국이 있다고 한다" % WorldPlan.PLACES[info.place].name, info.icon, info.tone)


## 처음 서 있는 자리. 몬스터 무리의 영역은 피한다.
func _first() -> Vector2:
	var home: Dictionary = WorldPlan.PLACES[info.place]
	var best := stage._free_spot(info.place, 1.6)
	var far := _peace(best)
	for ring: float in [0.45, 0.6, 0.75]:
		for turn in 16:
			var pos: Vector2 = home.pos + Vector2.from_angle(TAU * turn / 16.0) * home.radius * ring
			if _peace(pos) > far + 1.0 and _is_free(pos):
				far = _peace(pos)
				best = pos
	return best


## 가장 가까운 무리까지의 거리. 넉넉히 멀면 모두 같다.
func _peace(pos: Vector2) -> float:
	var near := 24.0
	for pack in stage.packs:
		near = minf(near, Vector2(pack.position.x, pack.position.z).distance_to(pos))
	return near


func _is_free(pos: Vector2) -> bool:
	return stage.terrain.data.openness(pos) > 1.1 and stage.terrain.is_clear(pos, 0.8) and not stage.stations.any(func(s: Dictionary) -> bool: return s != station and Vector2(s.pos.x, s.pos.z).distance_to(pos) < s.reach + TOUCH)


## 달아나며 옮겨 다닐 자리들. 서로 되도록 멀고, 막힌 데 없이 이어진 곳을 고른다.
func _find_haunts() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var home: Dictionary = WorldPlan.PLACES[info.place]
	for i in 2:
		var best := _spots[0]
		var far := 0.0
		for ring: float in [0.3, 0.45, 0.6, 0.75, 0.9, 1.1, 1.3]:
			for turn in 24:
				var pos: Vector2 = home.pos + Vector2.from_angle(TAU * turn / 24.0) * home.radius * ring
				var gap: float = _spots.map(func(o: Vector2) -> float: return o.distance_to(pos)).min()
				if gap > far and _peace(pos) > minf(16.0, _peace(_spots[0]) - 2.0) and _is_free(pos) and _spots.all(func(o: Vector2) -> bool: return _open(o, pos)):
					far = gap
					best = pos
		# 너무 가까운 자리는 달아난 것 같지 않다.
		if far >= 4.0:
			_spots.append(best)


func _open(a: Vector2, b: Vector2) -> bool:
	for i in 9:
		var pos := a.lerp(b, i / 8.0)
		if stage.terrain.data.openness(pos) < 0.7 or not stage.terrain.is_clear(pos, 0.5):
			return false
	for villager in stage.villagers:
		var at := Vector2(villager.position.x, villager.position.z)
		if Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) < 1.4:
			return false
	return MeleeQuery.has_line_of_sight(get_world_3d(), WorldPlan.flat(a), WorldPlan.flat(b))


## 플레이어 곁의 빈자리.
func _beside(gap: float) -> Vector3:
	var at := Vector2(stage.player.global_position.x, stage.player.global_position.z)
	for i in 16:
		var pos := at + Vector2.from_angle(TAU * i / 16.0 + 2.2) * gap
		if stage.terrain.data.openness(pos) > 1.0 and stage.terrain.is_clear(pos, 0.9):
			return WorldPlan.flat(pos)
	return WorldPlan.flat(at)


func _settle(pos: Vector3) -> void:
	state = State.WAITING if is_tame() else State.WILD
	position = Ground.lifted(pos * Vector3(1, 0, 1))
	rotation.y = randf() * TAU
	reset_physics_interpolation()


func is_ridden() -> bool:
	return state == State.RIDDEN


# --- 매 순간 ---

func _physics_process(delta: float) -> void:
	_clock += delta
	_wait = maxf(0.0, _wait - delta)
	var player := stage.player
	var gap := ((player.global_position - position) * Vector3(1, 0, 1)).length()
	match state:
		State.WILD: _watch(player, gap, delta)
		State.BOLT, State.COMING: _run(player, delta)
		State.RIDDEN: _carry(player, delta)
		State.WAITING:
			_ease(delta)
			if gap > LOST and not player.is_dead:
				state = State.AWAY
	visible = state != State.AWAY and gap < LOST
	body.process_mode = Node.PROCESS_MODE_INHERIT if visible else Node.PROCESS_MODE_DISABLED
	_shade.visible = not is_ridden()
	_mark(gap)


func _ease(delta: float) -> void:
	_pace = move_toward(_pace, 0.0, delta * 3.0)
	body.gait = _pace
	body.bank = lerpf(body.bank, 0.0, 1.0 - exp(-6.0 * delta))
	body.rear = move_toward(body.rear, 0.0, delta * 2.4)
	# 풀을 뜯다가 이따금 고개를 든다.
	body.graze = move_toward(body.graze, 1.0 if fmod(_clock, 9.0) < 6.0 and wary < 0.2 and body.rear <= 0.0 else 0.0, delta * 1.4)


## 길들기 전: 빠른 걸음에 귀를 세우고, 가만히 있으면 마음을 놓는다.
func _watch(player: Player, gap: float, delta: float) -> void:
	_ease(delta)
	if stage.fighting():
		wary = 0.0
		return
	if not _hello and gap < EARSHOT + 2.0 and _is_quiet():
		_hello = true
		if not Profile.has_seen("steed.meet"):
			_meet()
			return
	var haste := (player.velocity * Vector3(1, 0, 1)).length()
	var loud := haste > player.speed() * 0.62 or player.is_busy()
	if gap < EARSHOT and loud:
		wary = minf(1.0, wary + STARTLE * delta * remap(clampf(gap, 3.0, EARSHOT), 3.0, EARSHOT, 1.6, 0.7))
	else:
		wary = maxf(0.0, wary - CALM * delta * (1.0 if gap > 3.0 or haste < 0.3 else 0.5))
	if gap < EARSHOT:
		_face(player.global_position - position, 2.2 * delta)
	if wary >= 1.0:
		if bolts >= TIRED:
			wary = 0.92
			return
		_bolt()


## 싸움도, 대화도, 곁에 다른 볼일도 없는가.
func _is_quiet() -> bool:
	if stage.fighting() or (stage.foil and stage.foil.state == WildPack.State.AWAKE):
		return false
	return not stage.ui.is_open() and not Router.busy and not stage.player.is_dead and stage._near.get("kind", &"") not in [&"trail", &"foil"]


## 짐승 쪽을 먼저 비추고 나서 이야기한다.
func _meet() -> void:
	stage.camera_rig.look_at_event(self, 1.6)
	await get_tree().create_timer(0.8, false).timeout
	if not _is_quiet():
		# 다른 일이 먼저다. 끝난 뒤에 다시 만난다.
		_hello = false
		return
	Profile.see("steed.meet")
	stage.talk(StoryData.of(id).lines("steed.meet"), func() -> void:
		Events.toast.emit("스틱을 살짝 밀어 살금살금 다가가라" if Controls.touch else "%s를 누른 채 살금살금 다가가라" % Controls.key_text(&"walk"), info.icon, info.tone))


func _bolt() -> void:
	bolts += 1
	state = State.BOLT
	_goal = WorldPlan.flat(_spots[bolts % _spots.size()])
	body.rear = 1.0
	Sfx.play(&"snort", -5.0)
	var left := TIRED - bolts
	Events.toast.emit("놀라 달아났다. %s" % ("이제 지쳐 보인다" if left == 0 else "더 천천히 다가가라"), info.icon, info.tone)


## 달아나거나 달려온다.
func _run(player: Player, delta: float) -> void:
	if state == State.COMING:
		_goal = player.global_position * Vector3(1, 0, 1)
	body.graze = 0.0
	body.rear = move_toward(body.rear, 0.0, delta * 2.6)
	var way := (_goal - position) * Vector3(1, 0, 1)
	_pace = move_toward(_pace, 1.0, delta * 3.0)
	body.gait = _pace
	_face(way, 9.0 * delta)
	position = Ground.lifted((position + way.limit_length(COME_SPEED * _pace * delta)) * Vector3(1, 0, 1))
	if way.length() > (1.9 if state == State.COMING else 0.6):
		return
	if state == State.BOLT:
		state = State.WILD
		wary = 0.25
		return
	state = State.WAITING
	if can_mount():
		mount()
	else:
		Sfx.play(&"snort", -10.0)


## 타는 동안에는 타는 이가 움직이고, 짐승은 그 아래에서 달린다.
func _carry(player: Player, delta: float) -> void:
	var flat := player.velocity * Vector3(1, 0, 1)
	var fast := flat.length() / (player.speed() * Player.RIDE_SPEED)
	_pace = lerpf(_pace, clampf(fast, 0.0, 1.0), 1.0 - exp(-7.0 * delta))
	body.gait = _pace if _pace > 0.03 else 0.0
	body.graze = 0.0
	body.rear = move_toward(body.rear, 0.0, delta * 2.0)
	var facing := player.visual.rotation.y
	var turn := angle_difference(_turn, facing) / maxf(delta, 0.001)
	_turn = facing
	body.bank = lerpf(body.bank, clampf(turn * 0.3, -1.0, 1.0) * _pace, 1.0 - exp(-7.0 * delta))
	var from := position
	position = Ground.lifted(player.global_position * Vector3(1, 0, 1))
	rotation.y = facing
	var moved := ((position - from) * Vector3(1, 0, 1)).length()
	if moved > 4.0:
		reset_physics_interpolation()
	else:
		_ridden += moved
	if _ridden >= 50.0:
		Profile.tally("ridden", 50)
		_ridden -= 50.0
		if not Profile.has_seen("steed.ride") and not stage.ui.hud.subtitles.is_talking():
			Profile.see("steed.ride")
			stage.ui.hud.subtitles.say(StoryData.of(id).lines("steed.ride"))
	var seat := body.seat() * SIZE
	player.visual.position = Vector3(0, player.lift + seat.y - _hips(player), 0) + Vector3(0, 0, seat.z).rotated(Vector3.UP, facing)
	stage.camera_rig.zoom = lerpf(stage.camera_rig.zoom, HubStage.ZOOM + 0.28 * _pace, 1.0 - exp(-1.8 * delta))


## 앉은 자세에서 엉덩이가 발밑보다 얼마나 높은가.
static func _hips(player: Player) -> float:
	return HIPS * player.visual.scale.y


func _face(way: Vector3, step: float) -> void:
	if way.length() > 0.2:
		var before := rotation.y
		rotation.y = rotate_toward(rotation.y, atan2(way.x, way.z), step)
		body.bank = lerpf(body.bank, clampf(angle_difference(before, rotation.y) * 8.0, -1.0, 1.0) * _pace, 0.2)


func _on_step() -> void:
	if not visible or _pace < 0.12:
		return
	var foot: String = body.plan.foot
	var near := 0.0 if is_ridden() else position.distance_to(stage.player.global_position)
	if near > 24.0:
		return
	var soft := foot in ["paw", "smoke"]
	Sfx.play(&"swing" if foot == "" else &"step" if soft else &"hoof", (-24.0 if foot == "" else -17.0 if soft else -13.0) - near * 0.6, 0.12)
	if _pace > 0.55 and foot != "":
		Vfx.dust((position - Vector3(sin(rotation.y), 0, cos(rotation.y)) * 0.5) * Vector3(1, 0, 1), 3)


## 이름표와 손을 뻗을 자리.
func _mark(gap: float) -> void:
	var shown := visible and state in [State.WILD, State.WAITING]
	tag.pos = position * Vector3(1, 0, 1) + Vector3.UP * (body.plan.hip + 1.75) if shown else Vector3.INF
	tag.text = info.name if is_tame() else info.wild
	tag.color = Color(1.0, 0.45, 0.35) if state == State.WILD and wary > 0.6 else info.tone
	tag.gauge = wary if state == State.WILD and gap < EARSHOT + 3.0 else -1.0
	station.pos = position * Vector3(1, 0, 1) if shown and _wait <= 0.0 else Vector3.INF
	# 길들이러 온 참에는 먼저 손이 가고, 길든 뒤에는 어디든 곁에 서므로 다른 볼일에 양보한다.
	station.yields = 100.0 if is_tame() else -100.0
	station.title = "%s 쓰다듬기" % info.name if is_tame() else "손을 내민다"


# --- 만지고, 부르고, 타기 ---

func _touch() -> void:
	var player := stage.player
	player.face_direction((position - player.global_position) * Vector3(1, 0, 1))
	var story := StoryData.of(id)
	if not is_tame():
		if wary > 0.6:
			wary = 1.0 if bolts < TIRED else 0.7
			return
		stage.talk(story.lines("steed.tame"), _tame)
		return
	body.graze = 0.0
	Sfx.play(&"snort", -9.0)
	_heart()
	if not Profile.has_seen("steed.pet"):
		Profile.see("steed.pet")
		stage.ui.hud.subtitles.say(story.lines("steed.pet"))
		Profile.save()


func _tame() -> void:
	if is_tame():
		return
	Profile.see("steed.tame")
	Profile.save()
	state = State.WAITING
	wary = 0.0
	Sfx.play(&"achievement", -6.0)
	Sfx.play(&"snort", -5.0)
	Vfx.explosion(position * Vector3(1, 0, 1), 2.2, info.tone)
	_heart()
	stage.player.steed = self
	stage.ui.hud.show_banner(info.name, "%s 부르면 어디서든 달려온다" % ("발굽 버튼으로" if Controls.touch else "%s 키로" % Controls.key_text(&"mount")))


## 머리 위로 떠오르는 하트 하나.
func _heart() -> void:
	var face := Sprite3D.new()
	face.texture = preload("res://assets/icons/hearts.svg")
	face.modulate = Color(1.0, 0.6, 0.62)
	face.pixel_size = 0.7 / face.texture.get_width()
	face.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	face.no_depth_test = true
	face.position.y = body.plan.hip + 1.1
	add_child(face)
	var tween := face.create_tween().set_parallel()
	tween.tween_property(face, ^"position:y", face.position.y + 0.9, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(face, ^"modulate:a", 0.0, 0.5).set_delay(0.6)
	tween.chain().tween_callback(face.queue_free)


func can_mount() -> bool:
	var player := stage.player
	return is_tame() and state == State.WAITING and not player.is_dead and not player.is_busy() and not stage.fighting() and not stage.ui.is_open() and not Router.busy


## 부르기, 타기, 내리기를 단추 하나로 한다.
func whistle() -> void:
	if not is_tame() or stage.player.is_dead or _wait > 0.0:
		return
	if is_ridden():
		dismount()
		return
	if state == State.COMING:
		return
	if stage.fighting():
		Events.toast.emit("싸우는 중에는 %s 다가오지 못한다" % UiStyle.particle(info.name, "이", "가"), info.icon, Color(1.0, 0.7, 0.4))
		return
	var gap := ((stage.player.global_position - position) * Vector3(1, 0, 1)).length()
	if state == State.WAITING and gap < 3.4:
		mount()
		return
	Sfx.play(&"whistle", -7.0)
	if state == State.AWAY or gap > 22.0:
		position = Ground.lifted(_approach())
		reset_physics_interpolation()
	state = State.COMING


## 달려올 길: 가장 트인 쪽에서 화면 밖부터 들어온다.
func _approach() -> Vector3:
	var at := Vector2(stage.player.global_position.x, stage.player.global_position.z)
	var best := at
	var widest := -INF
	for i in 16:
		var way := Vector2.from_angle(TAU * i / 16.0)
		var room := INF
		for step in range(2, 19, 2):
			var pos := at + way * step
			room = minf(room, stage.terrain.data.openness(pos))
			if not stage.terrain.is_clear(pos, 0.5):
				room = minf(room, 0.2)
		if room > widest:
			widest = room
			best = at + way * 18.0
	return WorldPlan.flat(best)


func mount() -> void:
	if not can_mount():
		return
	var player := stage.player
	state = State.RIDDEN
	_wait = 0.25
	_turn = player.visual.rotation.y
	player.steed = self
	player.visual.stow(true)
	player.visual.pulse(0.12)
	Vfx.dust(position * Vector3(1, 0, 1), 8)
	Sfx.play(&"dodge", -10.0)
	body.rear = 0.35


## 조용히 내린다. 탄 이는 그 자리에, 짐승은 곁에 남는다.
func dismount() -> void:
	if not is_ridden():
		return
	var player := stage.player
	state = State.WAITING
	_wait = REMOUNT
	player.visual.position = Vector3(0, player.lift, 0)
	player.visual.stow(false)
	player.visual.pulse(-0.12)
	stage.camera_rig.zoom = HubStage.ZOOM
	var side := Vector3(1.3, 0, 0).rotated(Vector3.UP, rotation.y)
	for way: Vector3 in [side, -side]:
		var pos := player.global_position + way
		if stage.terrain.data.openness(Vector2(pos.x, pos.z)) > 0.8 and stage.terrain.is_clear(Vector2(pos.x, pos.z), 0.6):
			position = Ground.lifted(pos * Vector3(1, 0, 1))
			break
	reset_physics_interpolation()


## 다른 행동에 들어가면 뛰어내린다. 공격이면 떨어지는 힘으로 땅을 친다.
func leap(next: Player.State) -> void:
	var player := stage.player
	var fast := _pace
	dismount()
	if next in [Player.State.ATTACK, Player.State.DODGE] and fast > 0.5 and not stage.is_safe():
		player.boon_effects.blast.call_deferred(player.global_position, 3.0, 1.3, info.tone, AttackData.Element.NONE, 0.0, 45.0)
		Events.camera_shake.emit(0.25)
	elif next == Player.State.HURT:
		Sfx.play(&"snort", -4.0)
		body.rear = 1.0
