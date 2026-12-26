extends Node
## 2인 협동. 두 기기에서 같은 던전을 각자 돌리고, 서로의 소식만 주고받는다.
##
## 누가 무엇을 정하는가:
## - 적의 생각(누구를 노리고, 무엇을 언제 쓰는가), 체력, 죽음, 방의 진행: 방을 연 쪽(lead).
## - 공격이 닿았는가: 맞는 이의 화면. 적의 공격은 두 화면에서 저마다 펼쳐지고 각자 자기만 다친다.
##   그래서 지연이 있어도 눈에 보이는 대로 피할 수 있다.
## - 내 공격이 적에게 준 피해: 때린 이의 화면에서 셈하고 방을 연 쪽이 받아 적는다.
## - 혼, 뽑기, 증강, 전리품, 상자, 사건: 저마다의 것.
##
## 상대의 몸은 Comrade, 방을 연 쪽의 적을 비춘 그림자는 echo가 켜진 Enemy다.

signal changed()
signal joined()
signal left(reason: String)
signal failed(reason: String)
## 곧 함께 던전으로 떠난다.
signal setting_out()

const PROTOCOL := 1
const VERSION := "6.0.1"
## 둘이 싸우면 적이 이만큼 더 버틴다. 공격력은 그대로다.
const TOUGH := 1.7
const SNAP_RATE := 0.05
const FOE_RATE := 0.066
const SILENCE := 15.0
## 야영지에서는 친구에게 번호를 보내느라 오래 자리를 비울 수 있다.
const SILENCE_TOWN := 120.0
const SHAKY := 2.5
const GATHER := 40.0
const LIFT_REACH := 2.0
const LIFT_TIME := 2.5
const LIFT_HEALTH := 0.4
const DAWN_HEALTH := 0.3
const ALONE_RISE := 12.0
const LEAVE_TIME := 12.0
const FOE_STRIDE := 14
const BREAK_REACH := 1.3

## 서로 보낼 수 있는 소식. 여기에 없는 것은 듣지 않는다. 참이면 같은 던전에 있을 때만 뜻이 있다.
const NOTES := {
	"hello": false, "refuse": false, "place": false, "depart": false, "bye": false, "here": false, "ping": false,
	"sheet": false, "me": true, "foes": true, "act": true, "dodge": true, "fell": true, "rise": true, "lost": true,
	"wake": true, "spawn": true, "wave": true, "seal": true, "open": true, "ambush": true, "secret": true, "broke": true,
	"strike": true, "reel": true, "expose": true, "phase": true, "rose": true, "dent": true, "perish": true, "sink": true, "slam": true, "untie": true,
	"hit": true, "clash": true, "drain": true, "shove": true, "mend": true, "ail": true, "leave": true, "gift": true,
	"luck": true, "edge": true, "ready": true, "begin": true, "door": true, "fate": true, "jackpot": true, "share": true,
}

## 두 화면에서 똑같이 벌어지는 일. 듣고 따라 한 것을 다시 알리면 끝없이 메아리친다.
const SAME := ["reel", "expose", "secret", "broke", "phase"]

var link: Link
## 이 기기가 방을 열었는가.
var hosting := false
var code := ""
## 상대가 소개한 것: {class, hero, level}
var friend := {}
## 상대가 있는 곳: hub, dungeon, result
var friend_place := "hub"
## 이번 탐험: {region, difficulty, seed, vows, run}
var plan := {}
var mate: Comrade
## 이번 던전 무대. 무대와 서로 물리지 않게 종류를 적지 않는다.
var stage: Node
var foes: Dictionary[int, Enemy] = {}
## 둘 다 던전에 들어섰는가.
var together := false
## 0보다 크면 지금 일어나는 일을 알리지 않는다.
var hush := 0
## 동료의 타격과 상태이상을 받아 적는 중. 이때만 그림자의 이름으로 상태이상을 걸 수 있다.
var trusted := false
## 둘 가운데 하나가 던전을 떠나 저마다 따로 가는 중.
var _apart := false
## 지금 상대의 소식을 듣고 움직이는 중.
var _hearing := 0
## 던전에 머무는 동안 이어져 있었는가. 결과 화면이 쓴다.
var shared_run := false
## 끊겨서 혼자 남았는가.
var orphaned := false

var _run := 0
var _friend_here := -1
var _sheet := {}
var _early: Array[Array] = []
var _next_id := 1
var _me_wait := 0.0
var _foe_wait := 0.0
var _tick := 0
var _seen := {}
var _hit_count := 0
var _heard_hits := 0
var _pending: Array[Array] = []
var _pulls: Dictionary[int, Vector3] = {}
var _silence := 0.0
var _shaky := false
var _lift := 0.0
var _down_for := 0.0
var _leaving := -1.0
var _i_left := false
var _friend_left := false
## 이어지는 한 판: 비친 적이 나를 때리는 힘에 곱한다. 두 사람의 장비 차이를 메운다.
var sting := 1.0
## 겹잭팟: 이번 걸음에 나와 동료가 터뜨린 잭팟의 색들, 이미 상을 받은 걸음
var _jack := {"mine": [], "theirs": [], "paid": -1}
## 시험에서 다른 통로로 바꿔 끼운다.
var make_link := func() -> Link: return RtcLink.new()


## 인터넷 너머로 잇는가. 시험에서는 같은 컴퓨터 안에서 잇는다.
func uses_internet() -> bool:
	return not has_meta(&"local")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Events.combatant_died.connect(_on_died)
	Events.hit_landed.connect(_on_hit)
	Events.pit_fell.connect(_on_pit)
	Events.room_cleared.connect(func(_room: DungeonLayout.Room) -> void: _dawn())


# --- 지금 어떤 사이인가 ---

func is_linked() -> bool:
	return link != null and link.is_open and not friend.is_empty()


## 둘이 함께 던전에 있는가.
func is_on() -> bool:
	return is_linked() and is_instance_valid(stage) and not _apart


## 적을 움직이는 쪽인가. 혼자면 거짓.
func leads() -> bool:
	return is_on() and hosting


## 방을 연 쪽의 적을 비추기만 하는 쪽인가.
func follows() -> bool:
	return is_on() and not hosting


func mate_stands() -> bool:
	return is_on() and is_instance_valid(mate) and not mate.is_dead


func me() -> Player:
	return stage.player if is_instance_valid(stage) else null


## 살아 있는 모험가들. 적이 노릴 상대를 고를 때 쓴다.
func heroes() -> Array[Combatant]:
	var list: Array[Combatant] = []
	var own := me()
	if own and not own.is_dead:
		list.append(own)
	if mate_stands():
		list.append(mate)
	return list


## 누군가 능력을 고르는 중이면 다음 싸움을 시작하지 않는다.
func anyone_choosing() -> bool:
	return is_on() and (Modal.sheltering() or mate_stands() and mate.is_choosing)


# --- 방 ---

func host() -> void:
	_start(true)
	link.hosted.connect(func(room: String) -> void:
		code = room
		changed.emit())
	link.host()


func join(room: String) -> void:
	_start(false)
	code = room
	link.join(room)


func _start(as_host: bool) -> void:
	quit()
	hosting = as_host
	code = ""
	link = make_link.call()
	add_child(link)
	link.opened.connect(_on_opened)
	link.received.connect(_on_received)
	link.closed.connect(_on_closed)
	link.stepped.connect(changed.emit)


## 방을 나간다.
func quit() -> void:
	if link == null:
		return
	var had := is_linked()
	if had:
		tell("bye", [])
	var old := link
	link = null
	old.shut()
	_forget()
	if had:
		_part("")
	changed.emit()


func _on_opened() -> void:
	_silence = 0.0
	tell("hello", [PROTOCOL, VERSION, _introduce()])
	tell("place", [_place])
	send_sheet()
	changed.emit()


func _introduce() -> Dictionary:
	return {"class": String(Profile.class_id), "level": Profile.mastery_level()}


func _on_closed(reason: String) -> void:
	if link == null:
		return
	link = null
	var had := not friend.is_empty()
	_forget()
	if had:
		_part(reason if reason else "동료가 떠났다")
	else:
		failed.emit(reason)
	changed.emit()


func _forget() -> void:
	friend = {}
	friend_place = "hub"
	_friend_here = -1
	_sheet = {}
	code = ""
	_early.clear()


## 헤어졌다. 던전 안이면 남은 이가 적을 넘겨받아 혼자 이어 간다.
func _part(reason: String) -> void:
	_split(reason)
	left.emit(reason)


## 이번 탐험은 여기서부터 혼자다.
func _split(reason: String) -> void:
	var inside := is_instance_valid(stage) and not _apart and Run.active
	_apart = is_instance_valid(stage)
	if is_instance_valid(mate):
		Vfx.dust(mate.global_position, 16)
		mate.depart()
	mate = null
	together = false
	foes.clear()
	_pending.clear()
	var leaving := _leaving >= 0.0
	_leaving = -1.0
	if reason:
		Events.toast.emit("%s%s" % [reason, ". 혼자 이어 간다" if inside else ""], null, Color(1.0, 0.7, 0.45))
	if not inside:
		return
	orphaned = true
	stage.call(&"adopt_all")
	var own := me()
	if own.is_dead:
		own.rise(LIFT_HEALTH)
	Run.fortune.part(own.effects, own.class_data.id)
	if leaving:
		stage.call(&"_complete")


# --- 말 주고받기 ---

func tell(kind: String, args: Array, sure := true) -> void:
	if link and link.is_open:
		link.send(var_to_bytes([_run, kind, args]), sure)


## 이 화면에서 일어난 일을 알린다. 적을 움직이는 쪽은 동료의 타격으로 벌어진 일도 알리고,
## 비추는 쪽은 시켜서 한 일을 되돌려 보내지 않는다.
func relay(kind: String, args: Array) -> void:
	if hush == 0 and is_on() and (hosting or _hearing == 0):
		tell(kind, args)


func _on_received(bytes: PackedByteArray) -> void:
	_silence = 0.0
	var note: Variant = bytes_to_var(bytes)
	if note is not Array or note.size() != 3 or note[0] is not int or note[1] is not String or note[2] is not Array or not NOTES.has(note[1]):
		return
	_hear(note[0], note[1], note[2])


func _hear(run: int, kind: String, args: Array) -> void:
	if NOTES[kind]:
		if run != _run or friend.is_empty():
			return
		if not is_instance_valid(stage):
			# 아직 던전을 짓는 중이다. 들어선 뒤에 차례대로 듣는다.
			if kind not in ["me", "foes", "clash"] and not plan.is_empty():
				_early.append([kind, args])
			return
		if _apart:
			return
	var same := kind in SAME
	_hearing += 1
	hush += int(same)
	callv(&"_hear_" + kind, args)
	hush -= int(same)
	_hearing -= 1


func _hear_hello(protocol: int, version: String, who: Dictionary) -> void:
	if protocol != PROTOCOL or version != VERSION:
		tell("refuse", ["서로 다른 판이다 (%s, %s). 둘 다 새로고침해 최신판으로 맞추자" % [VERSION, version]])
		_reject.call_deferred("서로 다른 판이다 (%s, %s). 둘 다 새로고침해 최신판으로 맞추자" % [VERSION, version])
		return
	if Database.player_class(StringName(str(who.get("class", "")))) == null:
		return
	friend = who
	Sfx.play(&"boon_open", -3.0)
	Events.toast.emit("%s 이어졌다" % UiStyle.particle(friend_name(), "과", "와"), Database.player_class(StringName(friend.class)).skills[0].icon, friend_color())
	joined.emit()
	changed.emit()


func _hear_refuse(reason: String) -> void:
	_reject.call_deferred(reason)


func _reject(reason: String) -> void:
	if link:
		link.shut(reason)


func _hear_bye() -> void:
	if link:
		link.shut.call_deferred("동료가 떠났다")


func _hear_ping() -> void:
	pass


func _hear_place(where: String) -> void:
	friend_place = where
	if where not in ["dungeon", "result"] and is_on() and together and Run.active:
		_split("동료가 던전을 떠났다")
	changed.emit()


func friend_name() -> String:
	if friend.is_empty():
		return ""
	var story := StoryData.of(StringName(friend.class))
	return story.hero if story else Database.player_class(StringName(friend.class)).display_name


func friend_color() -> Color:
	return Database.player_class(StringName(friend.class)).fx_color if friend else Color.WHITE


# --- 겉모습과 힘 ---

## 내 모습과 능력을 적어 보낸다. 상대는 이것으로 나를 그린다.
func send_sheet(from: Player = null) -> void:
	if link == null or not link.is_open:
		return
	var sheet := {"class": String(Profile.class_id), "worn": Profile.equipped, "looks": Profile.looks_of(Profile.class_id), "level": Run.level if Run.active else 1}
	if from:
		sheet.merge({"effects": from.effects, "ranks": from.skill_ranks, "builds": from.active_builds, "fusions": from.fusions, "attack": from.attack_power, "crit": from.crit_mult, "defense": from.defense, "health": from.max_health, "haste": from.haste(), "speed": from.speed(), "myth": Run.boons.keys().any(func(id: StringName) -> bool: return Database.boon(id).tier == BoonData.Tier.MYTHIC)})
	tell("sheet", [sheet])


func _hear_sheet(sheet: Dictionary) -> void:
	_sheet = sheet
	if friend and Database.player_class(StringName(str(sheet.get("class", "")))):
		friend.class = sheet.class
	if is_instance_valid(mate):
		mate.read_sheet(sheet)


# --- 출발과 도착 ---

## 갈 곳을 정한다. 방을 연 쪽만 부른다. 못 가면 까닭을 돌려준다.
func depart(region: StringName) -> String:
	if not is_linked():
		return "동료가 없다"
	if not hosting:
		return "길은 방을 연 쪽이 고른다"
	if region == Run.ENDLESS:
		return "끝없는 심연은 아직 혼자서만 갈 수 있다"
	if friend_place == "dungeon":
		return "동료가 아직 탐험을 마치지 않았다"
	if friend_place not in ["hub", "result"]:
		return "동료가 아직 야영지에 없다"
	Run.region_id = region
	var vows: Array[StringName] = []
	if Vow.can_swear(region):
		vows = Vow.fitting(region)
	# 깊은 부름은 사람마다 깊이가 달라 함께 걸 수 없다.
	vows.erase(&"call")
	plan = {"region": String(region), "difficulty": Profile.difficulty, "night": Profile.night_now(true), "seed": randi_range(1, 0x7fffffff), "vows": vows}
	tell("depart", [plan, _run + 1])
	_set_out(_run + 1)
	return ""


func _hear_depart(next: Dictionary, run: int) -> void:
	if hosting or Database.region(StringName(str(next.get("region", "")))) == null:
		return
	plan = next
	Run.region_id = StringName(plan.region)
	_set_out(run)


func _set_out(run: int) -> void:
	setting_out.emit()
	_run = run
	friend.erase("fate")
	_early.clear()
	_leave_stage()
	shared_run = true
	orphaned = false
	while Router.busy:
		await get_tree().process_frame
	if is_linked():
		Router.go(Router.DESCENT if StringName(plan.region) == Run.DESCENT else Router.DUNGEON)


func _leave_stage() -> void:
	stage = null
	mate = null
	together = false
	foes.clear()
	_pending.clear()
	_pulls.clear()
	_seen = {}
	_next_id = 1
	_hit_count = 0
	_heard_hits = 0
	_tick = 0
	_leaving = -1.0
	_apart = false
	_i_left = false
	_friend_left = false
	_lift = 0.0
	_down_for = 0.0
	sting = 1.0
	_jack = {"mine": [], "theirs": [], "paid": -1}


## 둘이 가는 던전인가. 던전 무대가 짓기 전에 묻는다.
func wants_run() -> bool:
	return is_linked() and not plan.is_empty() and _run > 0


## 던전을 다 지었다. 상대의 몸을 세우고, 미리 온 소식을 듣는다.
func enter(next: Node) -> void:
	stage = next
	var own := me()
	mate = Comrade.arrive(own, _sheet if _sheet else {"class": friend.class})
	# 한 자리에 겹쳐 서지 않게 나란히 세운다.
	var side := Vector3(-0.75, 0, 0.75) if hosting else Vector3(0.75, 0, -0.75)
	own.global_position += side
	own.reset_physics_interpolation()
	mate.global_position = own.global_position - side * 2.0
	mate._at = mate.global_position
	mate.reset_physics_interpolation()
	own.stats_refreshed.connect(func() -> void: _sheet_due = true)
	tell("here", [_run])
	went("dungeon")
	send_sheet(own)
	_check_together()


## 방과 문이 모두 놓였다. 그동안 온 소식을 차례대로 듣는다.
func settle() -> void:
	var notes := _early
	_early = []
	for note in notes:
		_hear(_run, note[0], note[1])


var _sheet_due := false


func _hear_here(run: int) -> void:
	_friend_here = run
	_check_together()


func _check_together() -> void:
	if is_instance_valid(stage) and _friend_here == _run:
		together = true


## 동료가 도착할 때까지 화면을 가린 채 기다린다. Router가 부른다.
func gather() -> void:
	var waited := 0.0
	while is_on() and not together and waited < GATHER:
		await get_tree().process_frame
		waited += get_process_delta_time()
	if is_on() and not together:
		link.shut("동료가 던전에 들어서지 못했다")


## 던전 무대가 사라질 때.
func exit(old: Node) -> void:
	if stage != old:
		return
	_leave_stage()
	plan = {}


## 다른 곳으로 간다. Router가 부른다. 던전에 들어선 것은 enter가 따로 알린다.
func went(where: String) -> void:
	_place = where
	tell("place", [where])


var _place := "away"


# --- 매 순간 ---

func _process(delta: float) -> void:
	if link == null:
		return
	if link.is_open:
		_watch_silence(delta)
	if is_on() and Run.active:
		_tick_lift(delta)
		_tick_leaving(delta)


func _physics_process(delta: float) -> void:
	if not is_on():
		return
	_me_wait -= delta
	if _me_wait <= 0.0:
		_me_wait = SNAP_RATE
		_send_me()
		if _sheet_due:
			_sheet_due = false
			send_sheet(me())
	_foe_wait -= delta
	if hosting and _foe_wait <= 0.0:
		_foe_wait = FOE_RATE
		_send_foes()


func _watch_silence(delta: float) -> void:
	# 화면이 오래 멈췄다가 깨어나면 그 시간을 한꺼번에 세지 않는다.
	_silence += minf(delta, 0.5)
	_ping -= delta
	if _ping <= 0.0:
		_ping = 1.0
		tell("ping", [], false)
	if _silence > SHAKY and not _shaky and is_on():
		_shaky = true
		Events.toast.emit("동료의 소식이 늦다. 연결을 기다린다", null, Color(1.0, 0.8, 0.45))
	elif _silence < 1.0:
		_shaky = false
	if _silence > (SILENCE if is_on() and Run.active else SILENCE_TOWN) and not Router.busy:
		link.shut("동료의 소식이 끊겼다")


var _ping := 0.0


## 상대의 소식이 늦어지고 있는가.
func is_shaky() -> bool:
	return is_linked() and _shaky


# --- 모험가 ---

func _send_me() -> void:
	var own := me()
	if own == null or link.is_clogged():
		return
	var input := own.input
	var flags := (1 if input.guard_held else 0) | (2 if input.walk_held else 0) | (4 if Modal.sheltering() else 0) | (8 if own.is_dead else 0)
	_tick += 1
	tell("me", [_tick, PackedFloat32Array([own.global_position.x, own.global_position.z, own.facing(), own.state, input.move.x, input.move.z, input.aim_point.x, input.aim_point.z, own.health, own.max_health, own.shield, flags, _lift])], false)


func _hear_me(tick: int, news: PackedFloat32Array) -> void:
	if tick <= _seen.get("me", 0) or news.size() < 13 or not is_instance_valid(mate):
		return
	_seen.me = tick
	mate.follow(news)


## 내가 공격을 시작했다. 상대의 화면에서 내 몸이 같은 동작을 한다.
func show_attack(own: Player, attack: AttackData, skill: SkillData) -> void:
	if not is_on():
		return
	var data := own.class_data
	var kind := 0
	var index := 0
	var base: AttackData = data.secondary
	if skill:
		kind = 2
		index = data.skills.find(skill)
		base = skill.attack
	elif data.combo.has(attack):
		kind = 0
		index = data.combo.find(attack)
		base = attack
	else:
		kind = 1
	tell("act", [kind, index, _changes(attack, base), own.facing(), own.input.aim_point, own.global_position, own.kit.value, own.haste()])


static func _changes(attack: AttackData, base: AttackData) -> Dictionary:
	var list := {}
	if attack == base:
		return list
	for entry in attack.get_property_list():
		if entry.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and entry.type not in [TYPE_OBJECT, TYPE_ARRAY] and attack.get(entry.name) != base.get(entry.name):
			list[entry.name] = attack.get(entry.name)
	return list


func _hear_act(kind: int, index: int, changes: Dictionary, facing: float, aim: Vector3, at: Vector3, power: float, haste: float) -> void:
	if is_instance_valid(mate):
		mate.act(kind, index, changes, facing, aim, at, power, haste)
		if kind == 2 and not mate.is_dead:
			me().pair.on_mate_skill()
			mate.legends.on_skill()


func show_dodge(way: Vector3) -> void:
	if is_on():
		tell("dodge", [way, me().global_position])


func _hear_dodge(way: Vector3, at: Vector3) -> void:
	if is_instance_valid(mate):
		mate.roll(way, at)


# --- 쓰러짐과 일으킴 ---

## 내가 쓰러졌다. 동료가 서 있으면 기다릴 수 있다. 참이면 아직 끝나지 않았다.
func fall() -> bool:
	if not is_on() or not Run.active:
		return false
	if not mate_stands():
		tell("lost", [])
		return false
	_down_for = 0.0
	tell("fell", [])
	Events.region_warning.emit("쓰러졌다", "동료가 곁에 서면 다시 일어난다", 4.0, Color(1.0, 0.5, 0.4))
	return true


func _hear_fell() -> void:
	if not is_instance_valid(mate):
		return
	mate.collapse()
	if me().is_dead:
		# 거의 함께 쓰러졌다. 일으켜 줄 이가 없다.
		tell("lost", [])
		_hear_lost()
		return
	Sfx.play(&"player_death", -6.0)
	Events.toast.emit("%s 쓰러졌다. 곁에 서서 일으키자" % UiStyle.particle(friend_name(), "이", "가"), null, Color(1.0, 0.55, 0.45))


func _hear_lost() -> void:
	if is_instance_valid(mate):
		mate.collapse()
	if Run.active and me().is_dead:
		Events.player_died.emit()


func _hear_rise(ratio: float) -> void:
	var own := me()
	if own and own.is_dead and Run.active:
		own.rise(clampf(ratio, 0.1, 1.0))
		Events.toast.emit("동료가 일으켜 주었다", null, UiStyle.GOOD)


## 일으키는 중이면 0~1. 내가 쓰러졌으면 동료가 나를 일으키는 정도다.
func lifting() -> float:
	if not is_on() or not is_instance_valid(mate):
		return 0.0
	return mate.lifting if me().is_dead else _lift


func _tick_lift(delta: float) -> void:
	var own := me()
	if own == null or not is_instance_valid(mate):
		return
	if own.is_dead:
		_lift = 0.0
		_down_for += delta
		# 싸움이 없는 곳에서 쓰러졌고 동료가 멀면 스스로 일어난다.
		if _down_for > ALONE_RISE and not stage.in_combat and mate.lifting <= 0.0:
			own.rise(DAWN_HEALTH)
		return
	var near := mate.is_dead and (own.global_position - mate.global_position).slide(Vector3.UP).length() < LIFT_REACH
	_lift = clampf(_lift + (delta / LIFT_TIME * own.pair.lift_speed() if near else -delta), 0.0, 1.0)
	if _lift >= 1.0:
		_lift = 0.0
		own.pair.count("lifts")
		tell("rise", [own.pair.lift_health(LIFT_HEALTH)])
		mate.stand()
		Sfx.play(&"heal", -3.0)
		Vfx.explosion(mate.global_position, 1.8, friend_color())


## 방이 정리되면 쓰러진 이도 일어난다.
func _dawn() -> void:
	var own := me()
	if is_on() and own and own.is_dead and Run.active:
		own.rise(DAWN_HEALTH)


# --- 귀환 ---

func _hear_share(amount: float) -> void:
	var own := me()
	if own and not own.is_dead and is_finite(amount):
		own.pair.take_share(amount)


## 귀환의 문에 들었다. 둘 다 들면 바로, 아니면 잠시 뒤에 함께 돌아간다.
func step_out() -> void:
	_i_left = true
	tell("leave", [])
	if _friend_left:
		_leaving = 0.0
	else:
		_leaving = LEAVE_TIME
		Events.region_warning.emit("귀환의 문이 열린다", "동료가 들어서면 바로 돌아간다", LEAVE_TIME, Color(0.6, 0.8, 1.0))


## 이 증강을 친구에게 넘길 수 있는가. 남의 직업 것은 받아도 쓸 수 없다.
func can_gift(boon: BoonData) -> bool:
	return mate_stands() and (boon.classes.is_empty() or boon.classes.has(StringName(friend.class)))


func gift(id: StringName) -> void:
	tell("gift", [String(id)])


## 친구가 한 장을 넘겨주었다. 다음 뽑기에 덤으로 나온다.
func _hear_gift(id: String) -> void:
	var boon: BoonData = Database.table("boons").get(StringName(id))
	if boon == null or boon.relic or boon.classes and not boon.classes.has(Profile.class_id):
		return
	Run.fortune.receive(boon.id)
	Sfx.play(&"pickup", -3.0)
	Events.toast.emit("%s %s 넘겨주었다. 다음 뽑기에 나온다" % [UiStyle.particle(friend_name(), "이", "가"), UiStyle.particle(boon.display_name, "을", "를")], boon.icon, boon.color())


# --- 겹잭팟 ---

## 싸움과 싸움 사이에 둘이 같은 색의 잭팟을 터뜨리면 둘 다 한 번 더 뽑는다.
func on_jackpot(tier: int) -> void:
	if not is_on():
		return
	var step := int(Run.stats.rooms)
	_jack.mine.append([step, tier])
	tell("jackpot", [step, tier])
	_match_jackpots(step)


func _hear_jackpot(step: int, tier: int) -> void:
	_jack.theirs.append([step, tier])
	if me() and me().pair.fx(&"d_echo"):
		me().pair.count("echoes")
		Run.fortune.gift(1)
		Events.toast.emit("겹운:  공짜 뽑기 1", Database.boon(&"d_echo").icon, UiStyle.GOLD_BRIGHT)
	if not _match_jackpots(step) and _jack.paid != step:
		Events.toast.emit("%s %s 잭팟을 터뜨렸다. 같은 색이면 겹잭팟" % [UiStyle.particle(friend_name(), "이", "가"), BoonData.TIER_NAMES[clampi(tier, 0, 4)]], null, BoonData.TIER_COLORS[clampi(tier, 0, 4)])


func _match_jackpots(step: int) -> bool:
	if _jack.paid == step or not Run.active or not _jack.mine.any(func(one: Array) -> bool: return one[0] == step and _jack.theirs.has(one)):
		return false
	_jack.paid = step
	Run.fortune.tally.echoes += 1
	Run.fortune.gift(1)
	Sfx.play(&"jackpot", -2.0)
	Events.region_warning.emit("겹잭팟", "둘 다 공짜로 한 번 더 뽑는다", 2.6, UiStyle.GOLD_BRIGHT)
	return true


func _hear_leave() -> void:
	_friend_left = true
	if _i_left:
		_leaving = 0.0
	else:
		_leaving = LEAVE_TIME
		Events.region_warning.emit("동료가 귀환의 문에 들었다", "%d초 뒤 함께 돌아간다" % int(LEAVE_TIME), LEAVE_TIME, Color(0.6, 0.8, 1.0))


func _tick_leaving(delta: float) -> void:
	if _leaving < 0.0:
		return
	_leaving -= delta
	if _leaving <= 0.0:
		_leaving = -1.0
		var own := me()
		if own.is_dead:
			own.rise(DAWN_HEALTH)
		stage.call(&"_complete")


# --- 적: 방을 연 쪽 ---

func enlist(enemy: Enemy) -> void:
	enemy.net_id = _next_id
	_next_id += 1
	foes[enemy.net_id] = enemy


func announce(enemy: Enemy, room: int, patrolling: bool) -> void:
	tell("spawn", [enemy.net_id, room, String(enemy.data.id), String(enemy.affix), enemy.position, patrolling, enemy.max_health, enemy.attack_power, enemy.stride, enemy.facing()])


func _send_foes() -> void:
	if link.is_clogged():
		return
	var pack := PackedFloat32Array()
	for id: int in foes.keys():
		var enemy: Variant = foes[id]
		if not is_instance_valid(enemy):
			foes.erase(id)
			continue
		if enemy.is_dead:
			continue
		var ills: StatusEffects = enemy.statuses
		pack.append_array([id, enemy.global_position.x, enemy.global_position.z, enemy.facing(), enemy.state, enemy.health, enemy.max_health, ills.chill, ills.burn_left, ills.poison_stacks, ills.corrosion, ills.bleed_stacks, ills.held_left, 1.0 if ills.frozen else 0.0])
	_tick += 1
	tell("foes", [_tick, _heard_hits, pack], false)


func _hear_foes(tick: int, heard: int, pack: PackedFloat32Array) -> void:
	if hosting or tick <= _seen.get("foes", 0) or pack.size() % FOE_STRIDE != 0:
		return
	_seen.foes = tick
	_pending = _pending.filter(func(entry: Array) -> bool: return entry[0] > heard)
	for at in range(0, pack.size(), FOE_STRIDE):
		var enemy := foe(int(pack[at]))
		if enemy == null or enemy.is_dead:
			continue
		var owed := 0.0
		for entry in _pending:
			if entry[1] == enemy.net_id:
				owed += entry[2]
		enemy.mirror(pack.slice(at, at + FOE_STRIDE), owed)


func foe(id: int) -> Enemy:
	var enemy: Variant = foes.get(id)
	return enemy if is_instance_valid(enemy) else null


## 적이 공격을 시작한다. 두 화면이 같은 주사위를 굴리게 한다.
func show_strike(enemy: Enemy, attack: AttackData, target: Combatant) -> void:
	var dice := randi()
	seed(dice)
	var aim := 1 if target is Player and target.echo else 0 if target is Player else 2
	tell("strike", [enemy.net_id, String(attack.id), aim, enemy.global_position, enemy.facing(), dice])


func _hear_strike(id: int, attack_id: String, aim: int, at: Vector3, facing: float, dice: int) -> void:
	var enemy := foe(id)
	if enemy == null or enemy.is_dead or not enemy.echo:
		return
	# 저쪽의 상대는 나고, 저쪽의 그는 내 화면의 동료다.
	var target: Combatant = me() if aim == 1 else mate
	if aim == 2:
		for ally: Combatant in get_tree().get_nodes_in_group(&"decoys") + get_tree().get_nodes_in_group(&"allies"):
			if ally.global_position.distance_to(enemy.global_position) < target.global_position.distance_to(enemy.global_position):
				target = ally
	enemy.strike_as_told(StringName(attack_id), target, at, facing, dice)


func _hear_reel(id: int, seconds: float) -> void:
	var enemy := foe(id)
	if enemy and not enemy.is_dead:
		enemy._stagger(seconds)


func _hear_expose(id: int, seconds: float, won: bool) -> void:
	var boss := foe(id) as Boss
	if boss and not boss.is_dead:
		if won and boss.trial:
			boss.trial.share_win()
		boss.expose(seconds, won)


func _hear_phase(id: int, phase: int, dice: int) -> void:
	var boss := foe(id) as Boss
	if boss and not boss.is_dead and boss.echo:
		boss.phase = phase
		boss.trial_dice = dice
		boss._begin_phase()


func _hear_rose(id: int) -> void:
	var boss := foe(id) as Boss
	if boss and not boss.is_dead and boss.echo:
		boss.health = boss.max_health * Night.RISE
		boss.rise_again()


func _hear_untie(id: int) -> void:
	var boss := foe(id) as Boss
	if boss and boss.trial and me().is_dead:
		boss.trial._close()


func _on_died(who: Combatant, info: DamageInfo) -> void:
	if who is not Enemy or who.net_id < 0 or not leads():
		return
	var killer := 0
	if is_instance_valid(info.source):
		killer = 2 if info.source.echo else 1
	foes.erase(who.net_id)
	tell("perish", [who.net_id, killer, who.was_swallowed(), who.global_position])


func _hear_perish(id: int, killer: int, swallowed: bool, at: Vector3) -> void:
	var enemy := foe(id)
	if enemy == null:
		return
	foes.erase(id)
	enemy.perish(me() if killer == 2 else mate if killer == 1 else null, swallowed, at)


func _on_pit(who: Combatant, at: Vector3) -> void:
	if who is Enemy and who.net_id >= 0 and leads():
		tell("sink", [who.net_id, at])


func _hear_sink(id: int, at: Vector3) -> void:
	var enemy := foe(id)
	if enemy and enemy.echo:
		enemy.sink_as_told(at)


# --- 타격 ---

## 내가 적의 그림자를 때렸다. 셈은 끝났으니 방을 연 쪽이 받아 적는다.
func show_hit(enemy: Enemy, info: DamageInfo, dealt: float) -> void:
	_hit_count += 1
	_pending.append([_hit_count, enemy.net_id, dealt])
	tell("hit", [_hit_count, enemy.net_id, dealt, _pack(info), info.answered])


static func _pack(info: DamageInfo) -> Array:
	return [info.kind, info.direction, info.hit_position, info.knockback, info.poise_damage, info.breaks_armor, info.is_proc, info.is_crit, info.hitstop, info.element, info.status_power, info.label]


func _unpack(pack: Array) -> DamageInfo:
	var info := DamageInfo.new()
	info.source = mate
	info.kind = pack[0]
	info.direction = pack[1]
	info.hit_position = pack[2]
	info.knockback = pack[3]
	info.poise_damage = pack[4]
	info.breaks_armor = pack[5]
	info.is_proc = pack[6]
	info.is_crit = pack[7]
	info.hitstop = pack[8]
	info.element = pack[9]
	info.status_power = pack[10]
	info.label = pack[11]
	return info


func _hear_hit(count: int, id: int, dealt: float, pack: Array, answered: bool) -> void:
	_heard_hits = maxi(_heard_hits, count)
	var enemy := foe(id)
	if enemy == null or not hosting or not is_instance_valid(mate) or pack.size() < 12:
		return
	var info := _unpack(pack)
	info.answered = answered
	trusted = true
	enemy.accept_hit(info, maxf(0.0, dealt))
	trusted = false


## 방을 연 쪽의 타격. 상대 화면에서는 숫자와 불꽃만 튄다.
func _on_hit(info: DamageInfo, target: Combatant, result: int, dealt: float) -> void:
	if not leads() or target is not Enemy or target.net_id < 0 or result != DamageInfo.Result.HIT or info.source != me():
		return
	tell("clash", [target.net_id, dealt, _pack(info)], false)
	if target is Boss and target.trial:
		tell("dent", [target.net_id, dealt, info.poise_damage, info.is_proc])


func _hear_clash(id: int, dealt: float, pack: Array) -> void:
	var enemy := foe(id)
	if enemy == null or enemy.is_dead or pack.size() < 12:
		return
	var info := _unpack(pack)
	enemy.visual.flash()
	enemy.apply_hitstop(info.hitstop)
	Events.hit_landed.emit(info, enemy, DamageInfo.Result.HIT, dealt)


## 시련 동안 동료가 보스에게 준 타격도 함께 센다.
func _hear_dent(id: int, dealt: float, poise: float, proc: bool) -> void:
	var boss := foe(id) as Boss
	if boss and boss.trial:
		var info := DamageInfo.new()
		info.source = mate
		info.poise_damage = poise
		info.is_proc = proc
		boss.trial.on_boss_hit(info, dealt)


func show_drain(enemy: Enemy, amount: float) -> void:
	_hit_count += 1
	_pending.append([_hit_count, enemy.net_id, amount])
	tell("drain", [_hit_count, enemy.net_id, amount])


func _hear_drain(count: int, id: int, amount: float) -> void:
	_heard_hits = maxi(_heard_hits, count)
	var enemy := foe(id)
	if enemy and hosting:
		enemy.accept_drain(maxf(0.0, amount), mate)


func _hear_shove(id: int, force: Vector3) -> void:
	var enemy := foe(id)
	if enemy and hosting:
		enemy.accept_shove(force, mate)


func _hear_mend(id: int, amount: float) -> void:
	var enemy := foe(id)
	if enemy and hosting:
		enemy.heal(maxf(0.0, amount))


## 상태이상을 걸거나 지웠다. 이름은 MirrorStatus가 정해 둔 것만 듣는다.
func _hear_ail(id: int, what: String, args: Array) -> void:
	var enemy := foe(id)
	if enemy == null or enemy.is_dead or not hosting or not MirrorStatus.SHARED.has(what):
		return
	trusted = true
	enemy.statuses.callv(what, ([mate] if MirrorStatus.SHARED[what] else []) + args)
	trusted = false


func _hear_slam(id: int, at: Vector3) -> void:
	var enemy := foe(id)
	if enemy and not enemy.is_dead:
		_aloud(func() -> void: me().augments.slam(enemy, at))


## 상대의 소식으로 시작했지만 결과는 내가 셈하는 일. 되돌려 보내야 한다.
func _aloud(work: Callable) -> void:
	var kept := _hearing
	_hearing = 0
	work.call()
	_hearing = kept


# --- 방의 진행 ---

func _hear_wake(id: int) -> void:
	stage.call(&"wake_room", id)


func _hear_spawn(id: int, room: int, data: String, affix: String, at: Vector3, patrolling: bool, health: float, attack: float, stride: float, facing: float) -> void:
	if hosting:
		return
	var enemy: Enemy = stage.call(&"mirror_enemy", id, room, StringName(data), StringName(affix), at, patrolling, facing)
	if enemy == null:
		return
	enemy.max_health = health
	enemy.health = health
	enemy.attack_power = attack * sting
	enemy.stride = stride
	foes[id] = enemy


func _hear_wave(room: int, wave: int) -> void:
	stage.call(&"mirror_wave", room, wave)


func _hear_seal(room: int, ambushed: bool) -> void:
	stage.call(&"mirror_seal", room, ambushed)


func _hear_open(room: int) -> void:
	stage.call(&"mirror_open", room)


func _hear_ambush() -> void:
	stage.call(&"open_ambush")


# --- 이어지는 한 판 ---

## 상대가 장비로 얼마나 앞서는가 (공격, 몸).
func _hear_edge(theirs: Vector2) -> void:
	stage.call(&"match_edge", theirs)


## 상대가 이 걸음의 싸움을 맞을 준비를 마쳤다.
func _hear_ready(step: int) -> void:
	stage.call(&"friend_ready", step)


func _hear_begin(step: int) -> void:
	if not hosting:
		stage.call(&"begin_told", step)


## 싸움에 끼어드는 운: 내기의 셈, 도망치는 상자, 운명의 바퀴.
func _hear_luck(what: String, args: Array) -> void:
	stage.call(&"hear_luck", what, args)


## 갈 문이 정해졌다. coin이 참이면 서로 다른 문 앞에 서서 동전이 정한 것이다.
func _hear_door(pick: int, coin: bool, other: int) -> void:
	if not hosting:
		stage.call(&"take_door", pick, coin, other)


func _hear_fate(id: String) -> void:
	if Destiny.TABLE.has(StringName(id)):
		friend.fate = id
		Events.toast.emit("%s의 운명:  %s" % [friend_name(), Destiny.TABLE[StringName(id)].name], Destiny.TABLE[StringName(id)].icon, Destiny.TABLE[StringName(id)].color)


func _hear_secret() -> void:
	stage.call(&"mirror_secret")


## 동료가 부순 것과 같은 자리에 있는 것을 함께 부순다.
func _hear_broke(at: Vector3) -> void:
	var best: Breakable = null
	var near := BREAK_REACH
	for thing: Breakable in get_tree().get_nodes_in_group(&"breakables"):
		var gap := (thing.global_position - at).slide(Vector3.UP).length()
		if not thing.is_dead and thing.shared and gap < near:
			near = gap
			best = thing
	if best:
		best.shatter()
