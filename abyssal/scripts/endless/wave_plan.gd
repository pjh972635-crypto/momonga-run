class_name WavePlan
extends RefCounted
## 물결 하나의 계획. 시드와 번호만으로 정해지므로 시험할 수 있다.

const BOSS_EVERY := 5
const TWIN_FROM := 15
const TRIPLE_FROM := 40
const KIND_FROM := 4
const GROUP_MAX := 6
const GIMMICK_FROM: Array[int] = [2, 8, 16]
const COST := {EnemyData.Rank.NORMAL: 1.0, EnemyData.Rank.ENHANCED: 1.6, EnemyData.Rank.ELITE: 3.2, EnemyData.Rank.MINIBOSS: 4.0}

## 물결의 성격. 층마다 다른 싸움이 하나씩 섞인다.
enum Kind { HORDE, SWARM, HUNT, STORM, SNIPERS }
const TITLES := {Kind.HORDE: "", Kind.SWARM: "떼  ·  약하지만 끝이 없다", Kind.HUNT: "사냥꾼들  ·  정예만 온다", Kind.STORM: "뒤틀린 땅  ·  환경이 겹쳐진다", Kind.SNIPERS: "저격수들  ·  사방에서 쏜다"}

var number := 1
## 왕이 내려오는 싸움인가.
var boss := false
var kind := Kind.HORDE
## 이 물결의 분위기를 정하는 지역.
var theme: RegionData
## 차례로 나타나는 무리들.
var groups: Array[Array] = []
var gimmicks: Array[StringName] = []
var health := 1.0
var attack := 1.0
var affix_chance := 0.0


static func is_boss_wave(wave: int) -> bool:
	return wave % BOSS_EVERY == 0


## 한 물결마다 체력 12%, 공격력 6%씩 더해지고, 열한 번째부터는 곱으로 늘어난다.
static func health_at(wave: int) -> float:
	return (1.0 + 0.12 * (wave - 1)) * pow(1.07, maxi(0, wave - 10))


static func attack_at(wave: int) -> float:
	return (1.0 + 0.06 * (wave - 1)) * pow(1.04, maxi(0, wave - 10))


static func build(wave: int, run_seed: int, elites := 0) -> WavePlan:
	var plan := WavePlan.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, wave])
	plan.number = wave
	plan.boss = is_boss_wave(wave)
	plan.theme = theme_of(wave, run_seed)
	plan.health = health_at(wave)
	plan.attack = attack_at(wave)
	plan.affix_chance = clampf(0.03 * (wave - 2), 0.0, 0.55)
	if wave >= KIND_FROM and not is_boss_wave(wave) and rng.randf() < 0.45:
		plan.kind = rng.randi_range(1, Kind.size() - 1) as Kind
	if is_boss_wave(wave):
		plan._add_bosses(rng, run_seed)
	else:
		plan._add_hordes(rng, elites)
	plan._add_gimmicks(rng)
	return plan


## 다섯 물결마다 지역이 바뀐다. 일곱 지역을 다 돌면 다른 순서로 다시 돈다.
static func theme_of(wave: int, run_seed: int) -> RegionData:
	var layer := (wave - 1) / BOSS_EVERY
	var regions := RegionData.ordered()
	return regions[_order(regions.size(), hash([run_seed, layer / regions.size()]))[layer % regions.size()]]


static func _order(count: int, order_seed: int) -> Array[int]:
	var rng := RandomNumberGenerator.new()
	rng.seed = order_seed
	var list: Array[int] = []
	for i in count:
		list.insert(rng.randi_range(0, i), i)
	return list


static func monsters(place: StringName, low: int, high: int) -> Array[EnemyData]:
	var list: Array[EnemyData] = []
	for enemy: EnemyData in Database.table("enemies").values():
		if enemy.rank >= low and enemy.rank <= high and (not place or enemy.region == place):
			list.append(enemy)
	list.sort_custom(func(a: EnemyData, b: EnemyData) -> bool: return a.id < b.id)
	return list


func title() -> String:
	return TITLES[kind] if kind != Kind.HORDE else theme.display_name


func _add_hordes(rng: RandomNumberGenerator, elites: int) -> void:
	var budget := minf(4.0 + number * 0.5, 17.0)
	var local := monsters(theme.id, EnemyData.Rank.NORMAL, EnemyData.Rank.ENHANCED)
	var anyone := monsters(&"", EnemyData.Rank.NORMAL, EnemyData.Rank.ENHANCED)
	var picked: Array[EnemyData] = []
	match kind:
		Kind.SWARM:
			var light := func(e: EnemyData) -> bool: return e.rank == EnemyData.Rank.NORMAL
			local = local.filter(light)
			anyone = anyone.filter(light)
			budget *= 1.5
			health *= 0.6
		Kind.SNIPERS:
			var shooter := func(e: EnemyData) -> bool: return e.retreat_distance > 0.0
			anyone = anyone.filter(shooter)
			if local.any(shooter):
				local = local.filter(shooter)
			budget *= 0.8
		Kind.HUNT:
			elites += 2 + number / 15
			budget *= 0.55
	if number % BOSS_EVERY == 3:
		elites += 1
	for i in elites:
		var from := monsters(theme.id if i == 0 else &"", EnemyData.Rank.ELITE, EnemyData.Rank.MINIBOSS)
		var elite := from[rng.randi() % from.size()]
		picked.append(elite)
		budget -= COST[elite.rank] * 0.6
	while budget > 0.4:
		var pool := local if rng.randf() < 0.65 else anyone
		var next := pool[rng.randi() % pool.size()]
		picked.append(next)
		budget -= COST[next.rank]
	# 정예는 뒤 무리에 섞는다.
	var count := ceili(picked.size() / float(GROUP_MAX)) if number < 4 else maxi(2, ceili(picked.size() / float(GROUP_MAX)))
	for i in count:
		groups.append([])
	picked.reverse()
	for i in picked.size():
		groups[i * count / picked.size()].append(picked[i])


func _add_bosses(rng: RandomNumberGenerator, run_seed: int) -> void:
	var bosses := monsters(&"", EnemyData.Rank.BOSS, EnemyData.Rank.FINAL_BOSS)
	var turn := number / BOSS_EVERY - 1
	var order := _order(bosses.size(), hash([run_seed, "boss", turn / bosses.size()]))
	var first := bosses[order[turn % bosses.size()]]
	var group := [mix(first, bosses, rng, mini(1 + turn, 4))]
	if number >= TWIN_FROM:
		var third := bosses[order[(turn + 5) % bosses.size()]]
		var second := bosses[order[(turn + 3) % bosses.size()]]
		group.append(mix(second, bosses, rng, mini(turn, 4)))
		# 둘이 함께 나오면 하나씩은 조금 약하다.
		health *= 0.68
		if number >= TRIPLE_FROM and number % 10 == 0:
			group.append(mix(third, bosses, rng, 2))
			health *= 0.72
	groups.append(group)


## 다른 왕의 공격을 빌려 온 왕. 자기 몸의 동작으로 남의 장판과 탄막을 부른다.
static func mix(boss: EnemyData, bosses: Array[EnemyData], rng: RandomNumberGenerator, count: int) -> EnemyData:
	var mixed: EnemyData = boss.duplicate()
	mixed.attacks = boss.attacks.duplicate()
	var gesture := boss.attacks[0]
	for own in boss.attacks:
		if own.kind != AttackData.Kind.MELEE:
			gesture = own
	var options: Array[AttackData] = []
	for other in bosses:
		if other.id == boss.id:
			continue
		for attack_data in other.attacks:
			if attack_data.kind in [AttackData.Kind.PROJECTILE, AttackData.Kind.GROUND_AOE] and attack_data.special in BORROWED:
				options.append(attack_data)
	for i in mini(count, options.size()):
		var taken: AttackData = options.pop_at(rng.randi() % options.size())
		var copy: AttackData = taken.duplicate()
		copy.id = StringName("%s_borrowed" % taken.id)
		copy.anim = gesture.anim
		copy.anim_hit_time = gesture.anim_hit_time
		copy.anim_end_time = gesture.anim_end_time
		copy.follow_up = null
		copy.min_phase = 0
		copy.cooldown = maxf(copy.cooldown, 9.0)
		mixed.attacks.append(copy)
	return mixed


## 몸을 가리지 않는 특수 효과만 빌린다.
const BORROWED: Array[StringName] = [&"", &"icicles", &"vents", &"lava_lines", &"thorn_lines", &"rift_lines", &"fire_rings", &"spiral", &"echo", &"clouds", &"elements", &"solar_flare", &"deep_freeze", &"collapse", &"whirlpool", &"lanes", &"cross", &"in_out", &"shades", &"checker", &"noose", &"serpents", &"return"]


func _add_gimmicks(rng: RandomNumberGenerator) -> void:
	var options: Array[StringName] = []
	for index in maxi(theme.stages, 1):
		for id: StringName in theme.gimmicks_of(index):
			if not options.has(id):
				options.append(id)
	var others := RoomGimmick.KINDS.keys()
	for from in GIMMICK_FROM:
		# 왕과 싸울 때는 하나를 비운다.
		if number < from + (6 if is_boss_wave(number) else 0) and not (kind == Kind.STORM and gimmicks.size() < 2):
			break
		var pool: Array = options if gimmicks.is_empty() and options else others
		var pick: StringName = pool[rng.randi() % pool.size()]
		if not gimmicks.has(pick):
			gimmicks.append(pick)
