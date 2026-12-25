class_name Doors
## 갈림길의 문. 문 위에는 다음 싸움을 이기면 얻을 것이 적혀 있다.
## 무엇이 놓이는지는 시드와 걸음이 정한다. 둘이 함께여도 같은 문을 본다.

const TABLE := {
	&"souls": {"name": "혼의 문", "icon": preload("res://assets/icons/soul.svg"), "color": Color(0.5, 0.76, 1.0), "weight": 1.2},
	&"luck": {"name": "네잎의 문", "icon": preload("res://assets/icons/clover.svg"), "color": Color(0.5, 0.88, 0.55), "weight": 1.0},
	&"draw": {"name": "빈손의 문", "icon": preload("res://assets/icons/magic-palm.svg"), "color": Color(0.95, 0.88, 0.62), "weight": 1.1},
	&"dice": {"name": "주사위의 문", "icon": preload("res://assets/icons/dice.svg"), "color": Color(0.86, 0.88, 0.98), "weight": 0.6},
	&"gear": {"name": "대장간의 문", "icon": preload("res://assets/icons/anvil.svg"), "color": Color(1.0, 0.66, 0.36), "weight": 0.7},
	&"heal": {"name": "샘의 문", "icon": preload("res://assets/icons/heart-plus.svg"), "color": Color(1.0, 0.5, 0.56), "weight": 0.7},
	&"bag": {"name": "주머니의 문", "icon": preload("res://assets/icons/knapsack.svg"), "color": Color(0.55, 0.82, 0.76), "weight": 0.5},
	&"curse": {"name": "저주의 문", "icon": preload("res://assets/icons/horned-skull.svg"), "color": Color(0.78, 0.42, 1.0), "weight": 0.6},
	&"fog": {"name": "안개의 문", "icon": preload("res://assets/icons/uncertainty.svg"), "color": Color(0.66, 0.68, 0.76), "weight": 0.6},
	# 정해진 걸음에만 서는 문. Foil이 정한다.
	&"shade": {"name": "그늘의 문", "icon": preload("res://assets/icons/two-shadows.svg"), "color": Color(0.62, 0.5, 1.0), "weight": 0.0},
	# 고르는 문이 아니라 하나만 서는 문
	&"lord": {"name": "주인의 문", "icon": preload("res://assets/icons/crown.svg"), "color": Color(1.0, 0.72, 0.3), "weight": 0.0},
	&"home": {"name": "돌아가는 문", "icon": preload("res://assets/icons/campfire.svg"), "color": Color(1.0, 0.8, 0.5), "weight": 0.0},
	&"deeper": {"name": "끝 아래의 문", "icon": preload("res://assets/icons/infinity.svg"), "color": Color(1.0, 0.36, 0.34), "weight": 0.0},
}
## 안개 속에 있을 수 있는 것. 언제나 두 배다.
const HIDDEN: Array[StringName] = [&"souls", &"luck", &"draw", &"dice", &"gear"]
## 정예가 지킬 수 있는 문. 이기면 두 배다.
const GUARDED: Array[StringName] = [&"souls", &"luck", &"draw", &"dice", &"gear", &"bag"]
const COUNT := 3
const GUARD_CHANCE := 0.45
## 정예가 없는 갈림길에는 내기가 걸린 문이 이만큼 선다. 둘이 한 갈림길에 함께 서지 않는다.
const DARE_CHANCE := 0.7
const HEAL := 0.45
const ROOM := 2
const DICE := 2
const SHADE := 2


## step번째 걸음으로 가는 문들: [{id, elite}]. 내기가 걸린 문에는 dare가 더 있다.
static func offer(step: int, run_seed: int, shade := false) -> Array[Dictionary]:
	if DescentPlan.is_lord(step):
		return [{"id": &"lord", "elite": false}]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, "doors", step])
	var left := TABLE.keys().filter(func(id: StringName) -> bool: return TABLE[id].weight > 0.0)
	var picked: Array[StringName] = []
	# 주인에게 가기 바로 전에는 언제나 샘이 있다.
	if DescentPlan.place_of(step) == DescentPlan.FIGHTS:
		picked.append(&"heal")
		left.erase(&"heal")
	while picked.size() < COUNT:
		var weights := PackedFloat32Array(left.map(func(id: StringName) -> float: return TABLE[id].weight))
		picked.append(left.pop_at(rng.rand_weighted(weights)))
	var doors: Array[Dictionary] = []
	for id in picked:
		doors.insert(rng.randi_range(0, doors.size()), {"id": id, "elite": false})
	var able := doors.filter(func(d: Dictionary) -> bool: return GUARDED.has(d.id))
	if able:
		var special: Dictionary = able[rng.randi() % able.size()]
		if DescentPlan.place_of(step) > 1 and rng.randf() < GUARD_CHANCE:
			special.elite = true
		elif rng.randf() < DARE_CHANCE:
			special.dare = Wager.pick(rng)
	if shade:
		# 샘과 정예와 내기의 문은 그대로 두고 남은 것 가운데 하나를 대신한다.
		for i in doors.size():
			if doors[i].id != &"heal" and not doors[i].elite and not doors[i].has("dare"):
				doors[i] = {"id": &"shade", "elite": false}
				break
	return doors


## 안개 속의 것.
static func behind(step: int, run_seed: int) -> StringName:
	return HIDDEN[hash([run_seed, "fog", step]) % HIDDEN.size()]


static func souls_at(step: int) -> int:
	return 30 + 12 * step


## 문에 적힌 한 줄. times는 몇 배인가.
static func note(id: StringName, step: int, times := 1) -> String:
	match swap(id):
		&"souls":
			return "혼 +%d" % (souls_at(step) * times)
		&"luck":
			return "운 +%d" % times
		&"draw":
			return "공짜 뽑기 %d번" % times
		&"dice":
			return "주사위 +%d" % (DICE * times)
		&"gear":
			return "희귀 이상 장비 %d개" % times
		&"heal":
			return "체력 %d%% 회복" % roundi(HEAL * 100.0)
		&"bag":
			return "칸 +%d" % (ROOM * times)
		&"curse":
			return "강한 적.  희귀 이상 뽑기"
		&"fog":
			return "알 수 없다.  대신 두 배"
		&"shade":
			return "그늘과 홀로 겨룬다.  희귀 이상 뽑기 %d번" % SHADE
		&"lord":
			return "전설이 한 장 나오는 공짜 뽑기,  칸 +%d" % ROOM
		&"home":
			return "이긴 채로 판을 마친다"
	return "쓰러져도 이긴 판이다"


## 받아도 쓸 데가 없는 것은 혼으로 바뀐다. 문에도 바뀐 채로 적힌다.
static func swap(id: StringName) -> StringName:
	var fate := Run.fortune
	if id == &"luck" and fate.luck >= Fate.LUCK_MAX or id == &"bag" and (fate.tight or fate.room >= fate.top):
		return &"souls"
	return id
