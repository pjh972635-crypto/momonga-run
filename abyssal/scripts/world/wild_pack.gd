class_name WildPack
extends Node3D
## 땅 위로 스며 나온 몬스터 한 무리. 가까이 가면 나타나 제자리를 서성이고, 마을 등불 안으로는 들어오지 못한다.
## 한 번 흩으면 다음 탐험을 다녀올 때까지 비어 있다.

signal cleared(pack: WildPack)

enum State { ASLEEP, AWAKE, DONE }

const WAKE := 34.0
const REST := 46.0
## 능력을 고르지 못한 맨몸으로 싸우므로 던전보다 무르다.
const HEALTH := 0.75
const HEALTH_STEP := 0.32
const ATTACK := 0.6
const ATTACK_STEP := 0.14
const NIGHT := 1.2

var key := ""
var region: RegionData
var foes: Array[EnemyData] = []
var strong := false
## 밤에 깨어난 무리는 사납고, 그만큼 많이 떨군다.
var fierce := false
var state := State.ASLEEP
var members: Array[Enemy] = []

var _director: CombatDirector
var _waiting: Array[EnemyData] = []
var _pause := 0.0
var _fallen := 0
var _ground: WorldData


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


func is_spent() -> bool:
	return Profile.gathered.get(key, -1) >= Profile.runs


func engaged() -> bool:
	return state == State.AWAKE and members.any(func(e: Enemy) -> bool: return e.state not in [Enemy.State.PATROL, Enemy.State.SPAWN])


func tick(delta: float, player: Player, safe: bool) -> void:
	var gap := player.global_position.distance_to(global_position)
	match state:
		State.ASLEEP:
			if gap < WAKE and not safe and not is_spent() and not player.is_dead:
				state = State.AWAKE
				_fallen = 0
				fierce = DayTime.is_night(Profile.hour)
				_director = CombatDirector.new()
				add_child(_director)
				_waiting = foes.duplicate()
				_pause = 0.0
		State.AWAKE:
			_pause -= delta
			if _waiting and _pause <= 0.0:
				# 모델을 한꺼번에 세우면 화면이 멈칫한다.
				_pause = 0.12
				_place(_waiting.pop_front())
			for enemy in members:
				_bring_back(enemy)
			if gap > REST or (safe and engaged()) or player.is_dead:
				sleep()


func _place(data: EnemyData) -> void:
	var enemy: Enemy = CombatRoom.ENEMY_SCENE.instantiate()
	enemy.setup(data, _director)
	# 던전의 배율은 능력을 쌓은 사람에게 맞춘 것이라 쓰지 않는다.
	var rage := NIGHT if fierce else 1.0
	enemy.empower((HEALTH + HEALTH_STEP * (region.order - 1)) * rage, (ATTACK + ATTACK_STEP * (region.order - 1)) * rage)
	var angle := TAU * members.size() / foes.size()
	enemy.position = global_position + Vector3(2.6, 0, 0).rotated(Vector3.UP, angle)
	var beat: Array[Vector3] = []
	for i in 5:
		beat.append(global_position + Vector3(3.6, 0, 0).rotated(Vector3.UP, TAU * i / 5.0))
	enemy.start_patrolling(beat)
	members.append(enemy)
	get_parent().add_child(enemy)


## 세게 밀려 숲 너머로 넘어간 이는 공터로 되돌린다. 닿지 못하는 적이 남으면 싸움이 끝나지 않는다.
func _bring_back(enemy: Enemy) -> void:
	var at := enemy.global_position
	if _ground.openness(Vector2(at.x, at.z)) > -0.4:
		return
	enemy.global_position = at.move_toward(global_position * Vector3(1, 0, 1), 2.4)
	enemy.reset_physics_interpolation()
	Vfx.dust(enemy.global_position, 6)


## 흩어지지 않은 무리는 땅으로 스며들었다가 다시 돌아온다.
func sleep() -> void:
	for enemy in members:
		if is_instance_valid(enemy):
			Vfx.dust(enemy.global_position, 8)
			enemy.queue_free()
	members.clear()
	_waiting.clear()
	if _director:
		_director.queue_free()
		_director = null
	state = State.ASLEEP


func _ready() -> void:
	Events.combatant_died.connect(_on_died)


func _on_died(who: Combatant, _info: DamageInfo) -> void:
	if who is not Enemy or not members.has(who):
		return
	# 쓰러진 이는 곧 사라지므로 명단에서 뺀다.
	members.erase(who)
	_fallen += 1
	if _fallen < foes.size() or state != State.AWAKE:
		return
	state = State.DONE
	members.clear()
	Profile.gathered[key] = Profile.runs
	cleared.emit(self)
