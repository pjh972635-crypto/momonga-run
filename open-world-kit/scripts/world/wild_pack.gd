class_name WildPack
extends Node3D
## 땅 위로 스며 나온 몬스터 한 무리. 가까이 가면 나타나 제자리를 서성이고, 마을 등불 안으로는 들어오지 못한다.
## 한 번 흩으면 다음 탐험을 다녀올 때까지 비어 있다.

signal roused(pack: WildPack)
signal cleared(pack: WildPack)

enum State { ASLEEP, AWAKE, DONE }

const WAKE := 34.0
## 군주는 빛기둥이 보이는 데까지 다가가야 일어난다.
const LORD_WAKE := 9.0
const REST := 46.0
## 능력을 고르지 못한 맨몸으로 싸우므로 던전보다 무르다.
const HEALTH := 0.75
const HEALTH_STEP := 0.32
const ATTACK := 0.6
const ATTACK_STEP := 0.14
const NIGHT := 1.2
## 가려진 채 이만큼 멈춰 있으면 자리를 옮긴다.
const SEEP := 1.6
## 밤의 군주: 밤마다 한 공터를 차지하는 이름난 정예. 반쯤 무너지면 밤을 불러들인다.
const LORDS: Dictionary[StringName, String] = {
	&"crypt": "등불을 삼킨 자", &"frost": "이름을 얼리는 자", &"sunken": "밀물의 장례꾼", &"void": "별을 세는 눈",
	&"ash": "꺼지지 않는 화부", &"grove": "잠들지 않는 뿌리", &"origin": "첫 밤의 아이", &"ink": "번져 나온 그림자",
}
## 몸집과 수식어가 달라도 싸움의 길이가 비슷하도록 체력의 크기를 정해 둔다.
const LORD_HEALTH := 1900.0
const LORD_ATTACK := 1.0
const LORD_WORDS: Dictionary[StringName, String] = {
	&"crypt": "불을 꺼라. 죽은 것들이 눈부셔한다.", &"frost": "네 이름을 다오. 겨울이 길다.",
	&"sunken": "관은 이미 짜 두었다. 네 키에 맞추어.", &"void": "하나 모자란 별이 너였구나.",
	&"ash": "장작이 제 발로 걸어왔군.", &"grove": "뿌리는 자지 않는다. 너도 자지 못한다.",
	&"origin": "나는 처음으로 어두웠던 밤이다.", &"ink": "그림 밖의 밤은 이런 색이었나.",
}
## 군주는 다른 정예보다 크다.
const LORD_SIZE := 1.22
const LORD_TONE := Color(0.72, 0.5, 1.0)

var key := ""
var region: RegionData
var foes: Array[EnemyData] = []
var strong := false
## 밤에 깨어난 무리는 사납고, 그만큼 많이 떨군다.
var fierce := false
var lord := false
## 밤의 군주에게 자리를 내준 무리는 나타나지 않는다.
var hidden := false
var _called := false
## 군주가 앉은 자리에서 솟는 빛. 싸움이 시작되면 사라진다.
var _beacon: TrailMark
var _total := 0
var _mood: StringName = &""
var state := State.ASLEEP
var members: Array[Enemy] = []

var _director: CombatDirector
var _waiting: Array[EnemyData] = []
var _pause := 0.0
var _fallen := 0
var _ground: WorldData
var _seen := {}
var _stuck := {}


static func create(index: int, home: Vector3, place: RegionData, ground: WorldData) -> WildPack:
	var pack := WildPack.new()
	pack._ground = ground
	pack.key = "wild%d" % index
	pack.position = home
	pack.region = place
	var rng := RandomNumberGenerator.new()
	rng.seed = 7000 + index * 31
	var pool: Array = Database.table("enemies").values().filter(func(e: EnemyData) -> bool: return e.region == place.id)
	var common: Array = pool.filter(func(e: EnemyData) -> bool: return e.rank == EnemyData.Rank.NORMAL and e.move_speed > 0.5 and not e.splits)
	common.sort_custom(func(a: EnemyData, b: EnemyData) -> bool: return a.id < b.id)
	pack.strong = index % 5 == 4
	if pack.strong:
		var chiefs: Array = pool.filter(func(e: EnemyData) -> bool: return e.rank == EnemyData.Rank.ELITE)
		chiefs.sort_custom(func(a: EnemyData, b: EnemyData) -> bool: return a.id < b.id)
		pack.foes.append(chiefs[index % chiefs.size()])
	var shooters := 0
	while pack.foes.size() < (3 if pack.strong else 4):
		var pick: EnemyData = common[rng.randi() % common.size()]
		if pick.ranged and shooters >= 1:
			continue
		shooters += int(pick.ranged)
		pack.foes.append(pick)
	return pack


## 이 공터를 밤의 군주에게 내준다. night가 같으면 같은 군주가 온다.
func crown(night: int) -> void:
	lord = true
	key = "night_lord"
	var rng := RandomNumberGenerator.new()
	rng.seed = 311 + night * 97
	var chiefs := Database.table("enemies").values().filter(func(e: EnemyData) -> bool: return e.region == region.id and e.rank == EnemyData.Rank.ELITE and e.move_speed > 0.5)
	chiefs.sort_custom(func(a: EnemyData, b: EnemyData) -> bool: return a.id < b.id)
	foes = [chiefs[rng.randi() % chiefs.size()]]
	_beacon = TrailMark.create(preload("res://assets/icons/horned-skull.svg"), LORD_TONE, 2.6)
	add_child(_beacon)
	_mood = EliteAffix.TABLE.keys()[rng.randi() % EliteAffix.TABLE.size()]


func title() -> String:
	return LORDS[region.id] if lord else region.display_name


func is_spent() -> bool:
	return Profile.gathered.get(key, -1) >= Profile.runs


func engaged() -> bool:
	return state == State.AWAKE and members.any(func(e: Enemy) -> bool: return e.state not in [Enemy.State.PATROL, Enemy.State.SPAWN])


func tick(delta: float, player: Player, safe: bool) -> void:
	var gap := player.global_position.distance_to(global_position)
	match state:
		State.ASLEEP:
			if gap < (LORD_WAKE if lord else WAKE) and not hidden and not safe and not is_spent() and not player.is_dead:
				state = State.AWAKE
				if lord:
					_beacon.hide()
					roused.emit(self)
					Sfx.play(&"cold_wind", -2.0)
				_fallen = 0
				fierce = DayTime.is_night(Profile.hour)
				_director = CombatDirector.new()
				add_child(_director)
				_waiting = foes.duplicate()
				_total = foes.size()
				_called = false
				_pause = 0.0
		State.AWAKE:
			_pause -= delta
			if _waiting and _pause <= 0.0:
				# 모델을 한꺼번에 세우면 화면이 멈칫한다.
				_pause = 0.12
				_place(_waiting.pop_front())
			for enemy in members:
				_bring_back(enemy)
			_seep(delta, player)
			if lord and not _called and members and members[0].health < members[0].max_health * 0.5:
				_call_night()
			if gap > REST or (safe and engaged()) or player.is_dead:
				sleep()


func _place(data: EnemyData) -> void:
	var enemy: Enemy = CombatRoom.ENEMY_SCENE.instantiate()
	enemy.setup(data, _director)
	# 던전의 배율은 능력을 쌓은 사람에게 맞춘 것이라 쓰지 않는다.
	var rage := NIGHT if fierce else 1.0
	if lord and data == foes[0]:
		enemy.affix = _mood
		enemy.epithet = title()
		enemy.stature = LORD_SIZE
		enemy.empower(LORD_HEALTH / data.max_health / enemy.affix_data().health, LORD_ATTACK)
	enemy.empower((HEALTH + HEALTH_STEP * (region.order - 1)) * rage, (ATTACK + ATTACK_STEP * (region.order - 1)) * rage)
	var angle := TAU * members.size() / foes.size()
	enemy.position = global_position + Vector3(2.6, 0, 0).rotated(Vector3.UP, angle)
	var beat: Array[Vector3] = []
	for i in 5:
		beat.append(global_position + Vector3(3.6, 0, 0).rotated(Vector3.UP, TAU * i / 5.0))
	enemy.start_patrolling(beat)
	members.append(enemy)
	get_parent().add_child(enemy)


## 밤을 불러들인다: 고리 둘이 퍼지고 그 지역의 것들이 둘 스며 나온다.
func _call_night() -> void:
	_called = true
	var chief := members[0]
	for i in 2:
		RingWave.launch(get_parent(), chief.global_position, 11.0, 6.5, LORD_TONE, 0.7 + i * 1.1, null, chief, 0.12)
	Vfx.explosion(chief.global_position, 3.0, LORD_TONE)
	Sfx.play(&"roar", -2.0)
	Events.camera_shake.emit(0.5)
	Events.toast.emit("%s 밤을 불러들인다" % UiStyle.particle(title(), "이", "가"), null, LORD_TONE)
	var pool := Database.table("enemies").values().filter(func(e: EnemyData) -> bool: return e.region == region.id and e.rank == EnemyData.Rank.NORMAL and e.move_speed > 0.5 and not e.splits and not e.ranged)
	pool.sort_custom(func(a: EnemyData, b: EnemyData) -> bool: return a.id < b.id)
	for i in 2:
		_waiting.append(pool[i % pool.size()])
	_total += 2


## 세게 밀려 숲 너머로 넘어간 이는 공터로 되돌린다. 닿지 못하는 적이 남으면 싸움이 끝나지 않는다.
func _bring_back(enemy: Enemy) -> void:
	var at := enemy.global_position
	if _ground.openness(Vector2(at.x, at.z)) > -0.4:
		return
	enemy.global_position = at.move_toward(global_position * Vector3(1, 0, 1), 2.4)
	enemy.reset_physics_interpolation()
	Vfx.dust(enemy.global_position, 6)


## 바위나 배 뒤에 걸려 선 이는 땅으로 스며들었다가 나를 볼 수 있는 자리에서 솟는다.
func _seep(delta: float, player: Player) -> void:
	for enemy in members:
		var at := enemy.global_position
		if enemy.state != Enemy.State.ENGAGE or enemy.data.move_speed <= 0.5 or at.distance_to(_seen.get(enemy, Vector3.INF)) > 0.35 or MeleeQuery.has_line_of_sight(get_world_3d(), at, player.global_position):
			_seen[enemy] = at
			_stuck[enemy] = 0.0
			continue
		_stuck[enemy] += delta
		if _stuck[enemy] < SEEP:
			continue
		_stuck[enemy] = 0.0
		for i in 16:
			var spot := player.global_position * Vector3(1, 0, 1) + Vector3(3.6 + i % 2, 0, 0).rotated(Vector3.UP, TAU * i / 16.0)
			if _ground.openness(Vector2(spot.x, spot.z)) > 1.0 and get_parent().terrain.is_clear(Vector2(spot.x, spot.z), 0.9) and MeleeQuery.has_line_of_sight(get_world_3d(), spot, player.global_position):
				Vfx.dust(at, 10)
				enemy.global_position = spot
				enemy.reset_physics_interpolation()
				enemy.face_direction(player.global_position - spot)
				Vfx.dust(spot, 10)
				break


## 흩어지지 않은 무리는 땅으로 스며들었다가 다시 돌아온다.
func sleep() -> void:
	for enemy in members:
		if is_instance_valid(enemy):
			Vfx.dust(enemy.global_position, 8)
			enemy.queue_free()
	members.clear()
	_seen.clear()
	_stuck.clear()
	_waiting.clear()
	if _director:
		_director.queue_free()
		_director = null
	state = State.ASLEEP
	if lord:
		_beacon.show()


func _ready() -> void:
	Events.combatant_died.connect(_on_died)


func _on_died(who: Combatant, _info: DamageInfo) -> void:
	if who is not Enemy or not members.has(who):
		return
	# 쓰러진 이는 곧 사라지므로 명단에서 뺀다.
	members.erase(who)
	_seen.erase(who)
	_stuck.erase(who)
	_fallen += 1
	if _fallen < _total or state != State.AWAKE:
		return
	state = State.DONE
	members.clear()
	Profile.gathered[key] = Profile.runs
	cleared.emit(self)
