class_name DungeonLayout
extends RefCounted
## 방 그래프와 셀 격자로 표현한 던전 한 층. 셀 하나는 4m x 4m.
## 방은 큰 격자(PITCH 간격)의 교차점에 놓이고 통로는 항상 중심선을 따라 곧게 이어지므로
## 겹침이나 막힌 통로가 구조적으로 생기지 않는다. validate()가 이를 다시 검사한다.

const CELL := 4.0
const PITCH := 10
const NEIGHBORS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
const CORRIDOR := 1000
## 한 층의 높이. 계단 한 칸이 이만큼 오른다.
const STEP := 1.9

enum RoomType { START, COMBAT, ELITE, TREASURE, REST, BOSS, HUB, EVENT, SECRET }
enum EdgeKind { WALL, DOORWAY, GATE, SEAL }

const TYPE_NAMES := {
	RoomType.START: "입구", RoomType.COMBAT: "묘실", RoomType.ELITE: "묘지기의 방", RoomType.TREASURE: "부장품 창고",
	RoomType.REST: "꺼지지 않는 촛불", RoomType.BOSS: "왕의 묘", RoomType.HUB: "모험가 길드",
	RoomType.EVENT: "낯선 기척", RoomType.SECRET: "숨겨진 방",
}


class Room:
	var id := 0
	var type := RoomType.COMBAT
	var macro := Vector2i.ZERO
	var rect := Rect2i()
	## 시작방에서 몇 번째 방인가. 난이도와 보상에 쓴다.
	var depth := 0
	## 여러 막으로 된 던전에서 몇 번째 막인가.
	var stage := 0
	var links: Array[int] = []
	var pillars: Array[Vector2i] = []
	## 네모에서 잘려 나가 바닥이 없는 칸. 방의 윤곽을 만든다.
	var cut: Array[Vector2i] = []

	func has(cell: Vector2i) -> bool:
		return rect.has_point(cell) and not cut.has(cell)

	func center() -> Vector3:
		return DungeonLayout.to_world(macro * DungeonLayout.PITCH)

	func locks() -> bool:
		return type in [RoomType.COMBAT, RoomType.ELITE, RoomType.BOSS]


class Edge:
	var cell: Vector2i
	var dir: Vector2i
	var kind: EdgeKind
	## 이 벽이 속한 구역(방 id 또는 CORRIDOR + n).
	var chunk := 0
	## 카메라 쪽(남/동) 벽이면 낮게 잘라 보여준다.
	var faces_camera: bool

	func position() -> Vector3:
		return Vector3(cell.x + dir.x * 0.5, 0, cell.y + dir.y * 0.5) * CELL

	## 벽 모델의 +Z가 방 안쪽을 보게 하는 각도.
	func angle() -> float:
		return atan2(-dir.x, -dir.y)


## 배치 규칙을 정하는 지역.
var _region: RegionData
var rooms: Array[Room] = []
## 직업 이야기의 첫 무대. 보스방이 없다.
var tale := false
## 셀 -> 구역 id
var cells: Dictionary[Vector2i, int] = {}
var corridors: Array[Vector2i] = []
var edges: Array[Edge] = []
## 숨겨진 방으로 가는 통로. 봉인을 풀기 전에는 보이지 않는다.
var secret_corridor := -1
var secret_open := false
## 셀 -> 몇 층인가. 계단 칸은 낮은 쪽의 층이다.
var levels: Dictionary[Vector2i, int] = {}
## 계단 칸 -> 올라가는 방향
var ramps: Dictionary[Vector2i, Vector2i] = {}
## 방 안의 2층과 그리로 오르는 계단.
var raised: Dictionary[Vector2i, bool] = {}
## 입을 벌린 구덩이. cells에는 없다. 칸 -> 방 id
var pits: Dictionary[Vector2i, int] = {}
var pit_areas: Array[Rect2i] = []


static func to_world(cell: Vector2i) -> Vector3:
	return Vector3(cell.x, 0, cell.y) * CELL


# --- 생성 ---

## 시드가 같으면 항상 같은 던전이 나온다.
## 지역을 주지 않으면 첫 지역의 규칙을 쓴다.
static func generate(layout_seed: int, region: RegionData = null) -> DungeonLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = layout_seed
	while true:
		var layout := DungeonLayout.new()
		layout._region = region if region else Database.region(&"crypt")
		if layout._try_generate(rng) and layout.validate().is_empty():
			return layout
	return null


## 야영지처럼 방 하나짜리 배치.
static func single_room(type: RoomType, size: Vector2i) -> DungeonLayout:
	var layout := DungeonLayout.new()
	layout._add_room(type, Vector2i.ZERO, size, 0)
	layout._stamp()
	return layout


## 야영지: 심연의 입을 뒤쪽에 품은 한 칸의 절벽. 네 귀퉁이는 깎여 있다.
static func camp() -> DungeonLayout:
	var layout := DungeonLayout.new()
	var room := layout._add_room(RoomType.HUB, Vector2i.ZERO, Vector2i.ONE * 7, 0)
	room.cut.assign([Vector2i(3, -3), Vector2i(-3, 3)])
	var mouth := Rect2i(-2, -2, 3, 3)
	layout.pit_areas.append(mouth)
	for y in mouth.size.y:
		for x in mouth.size.x:
			var cell := mouth.position + Vector2i(x, y)
			layout.pits[cell] = room.id
			room.cut.append(cell)
	layout._stamp()
	for cell: Vector2i in layout.cells.keys() + layout.pits.keys():
		layout.levels[cell] = 0
	return layout


## 직업 이야기의 첫 무대: 살펴볼 것이 있는 방, 첫 싸움, 마지막 싸움.
static func story(story_seed: int, place: RegionData) -> DungeonLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = story_seed
	while true:
		var layout := DungeonLayout.new()
		layout._region = place
		layout.tale = true
		var start := layout._add_room(RoomType.START, Vector2i.ZERO, Vector2i(5, 5), 0)
		var first := layout._add_room(RoomType.COMBAT, Vector2i(0, -1), Vector2i(6, 6), 0)
		var last := layout._add_room(RoomType.COMBAT, Vector2i(-1, -1), Vector2i(7, 7), 0)
		layout._link(start, first)
		layout._link(first, last)
		if layout._finish(rng) and layout.validate().is_empty():
			return layout
	return null


## 끝없는 심연의 무대. throne이면 왕을 위한 평평한 자리. 방 하나지만 윤곽, 기둥, 높이가 시드마다 다르다. 가운데 3x3칸은 늘 비어 있는 낮은 바닥이다.
static func arena(arena_seed: int, place: RegionData, throne := false) -> DungeonLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = arena_seed
	while true:
		var layout := DungeonLayout.new()
		layout._region = place
		var room := layout._add_room(RoomType.BOSS if throne else RoomType.COMBAT, Vector2i.ZERO, Vector2i(9, 9) if throne else Vector2i(rng.randi_range(8, 9), rng.randi_range(8, 9)), 0)
		layout._cut_shape(room, rng)
		# 가운데 3x3칸은 비워 두고 그 바깥에 뚫는다.
		layout._open_pits(room, arena_seed, 2)
		var spots: Array = [] if throne else ARENA_PILLARS[rng.randi() % ARENA_PILLARS.size()]
		for spot: Vector2i in spots:
			if room.has(spot) and not layout._beside_cut(room, spot):
				room.pillars.append(spot)
		layout._stamp()
		for cell in layout.cells:
			layout.levels[cell] = 0
		for cell in layout.pits:
			layout.levels[cell] = 0
		if not throne and rng.randf() < 0.75:
			layout._raise_terrace(room, rng, ["north", "west", "corner", "twin", "ell"])
		if layout.validate().is_empty():
			return layout
	return null


const ARENA_PILLARS := [
	[Vector2i(-3, -2), Vector2i(3, 2), Vector2i(2, -3), Vector2i(-2, 3)],
	[Vector2i(-2, -2), Vector2i(2, -2), Vector2i(-2, 2), Vector2i(2, 2)],
	[Vector2i(-3, 0), Vector2i(3, 0), Vector2i(0, -3), Vector2i(0, 3)],
	[Vector2i(-3, -1), Vector2i(-2, 2), Vector2i(2, -2), Vector2i(3, 1), Vector2i(1, 3)],
	[],
]


func _try_generate(rng: RandomNumberGenerator) -> bool:
	var count := _region.combat_rooms
	# 필수 경로: 입구 - (전투 - 엘리트 - 휴식) x 막 - 보스
	var path: Array[RoomType] = [RoomType.START]
	var acts: Array[int] = [0]
	for act in _region.stages:
		for i in rng.randi_range(count.x, count.y):
			path.append(RoomType.COMBAT)
		path.append_array([RoomType.ELITE, RoomType.REST])
		while acts.size() < path.size():
			acts.append(act)
	path.append(RoomType.BOSS)
	acts.append(_region.stages - 1)
	var macro := Vector2i.ZERO
	var previous: Room = null
	for i in path.size():
		var room := _add_room(path[i], macro, _room_size(path[i], rng), i)
		room.stage = acts[i]
		if previous:
			_link(previous, room)
		previous = room
		if i < path.size() - 1:
			var free := _free_neighbors(macro)
			if free.is_empty():
				return false
			macro = free[rng.randi() % free.size()]
	# 갈림길: 보물방 하나는 전투방 뒤에, 하나는 다른 전투방 옆에
	var combats := rooms.filter(func(r: Room) -> bool: return r.type == RoomType.COMBAT)
	var first: Room = combats[rng.randi() % combats.size()]
	if not _branch(first, [RoomType.TREASURE], rng):
		return false
	combats.erase(first)
	if not _branch(combats[rng.randi() % combats.size()], [RoomType.COMBAT, RoomType.TREASURE], rng):
		return false
	# 사건방은 아무 전투방 옆에, 숨겨진 방은 막다른 곳 어디에나 붙는다.
	combats = rooms.filter(func(r: Room) -> bool: return r.type == RoomType.COMBAT and not _free_neighbors(r.macro).is_empty())
	if combats.is_empty() or not _branch(combats[rng.randi() % combats.size()], [RoomType.EVENT], rng):
		return false
	var hosts := rooms.filter(func(r: Room) -> bool: return r.type in [RoomType.COMBAT, RoomType.TREASURE, RoomType.EVENT] and not _free_neighbors(r.macro).is_empty())
	if hosts.is_empty() or not _branch(hosts[rng.randi() % hosts.size()], [RoomType.SECRET], rng):
		return false
	return _finish(rng)


func _finish(rng: RandomNumberGenerator) -> bool:
	for room in rooms:
		if room.type in [RoomType.COMBAT, RoomType.ELITE, RoomType.BOSS]:
			_cut_shape(room, rng)
		_open_pits(room, rooms.size())
		_place_pillars(room, rng)
	_stamp()
	_set_levels(rng)
	for room in rooms:
		_raise_terrace(room, rng)
	return true


# --- 윤곽 ---

## 네모난 방의 귀퉁이를 잘라 윤곽을 만든다. 문을 잇는 가운데 줄은 언제나 남는다.
func _cut_shape(room: Room, rng: RandomNumberGenerator) -> void:
	var weights: PackedFloat32Array = []
	var names := _region.shapes.keys()
	for key: String in names:
		weights.append(_region.shapes[key])
	var shape: String = names[rng.rand_weighted(weights)]
	if room.type == RoomType.BOSS and shape != "box":
		# 왕의 방은 시련을 위해 넓게 남긴다.
		shape = "octagon"
	var turn := rng.randi() % 4
	const QUARTERS: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1)]
	var lost: Array[Vector2i] = []
	match shape:
		"octagon", "cross": lost = QUARTERS
		"ell": lost = [QUARTERS[turn]]
		"zed": lost = [QUARTERS[turn], QUARTERS[(turn + 2) % 4]]
		"tee": lost = [QUARTERS[turn], QUARTERS[(turn + 1) % 4]]
	var middle := room.macro * PITCH
	var keep := 2 if mini(room.rect.size.x, room.rect.size.y) < 8 else 3
	var low := room.rect.position - middle
	var high := room.rect.end - Vector2i.ONE - middle
	for quarter in lost:
		for y in room.rect.size.y:
			for x in room.rect.size.x:
				var at := low + Vector2i(x, y)
				if at.x * quarter.x <= 0 or at.y * quarter.y <= 0:
					continue
				var far := at.abs()
				var end := Vector2i(high.x if quarter.x > 0 else -low.x, high.y if quarter.y > 0 else -low.y)
				var gone := far == end if shape == "octagon" else far.x >= keep and far.y >= keep
				if gone and mini(far.x, far.y) >= 2:
					room.cut.append(middle + at)


# --- 구덩이 ---

const PIT_STYLES: Array[String] = ["one", "one", "pair", "pair", "side", "four"]

## 방의 네 구역 가운데 몇 곳을 뚫는다. 문을 잇는 가운데 줄과 벽을 따라 도는 길은 언제나 남는다.
func _open_pits(room: Room, salt: int, near := 1) -> void:
	if tale or room.type not in [RoomType.COMBAT, RoomType.ELITE]:
		return
	# 다른 배치의 주사위를 건드리지 않는다.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([room.id, room.macro, room.rect, room.cut, salt])
	if rng.randf() >= _region.pit_chance:
		return
	var style := PIT_STYLES[rng.randi() % PIT_STYLES.size()]
	var turn := rng.randi() % 4
	const QUARTERS: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1)]
	var picks: Array[int] = [turn]
	match style:
		"pair": picks = [turn, (turn + 2) % 4]
		"side": picks = [turn, (turn + 1) % 4]
		"four": picks = [0, 1, 2, 3]
	var middle := room.macro * PITCH
	var most := 1 if style == "four" else 2
	var found: Array[Rect2i] = []
	for pick in picks:
		for attempt in 10:
			var size := Vector2i(rng.randi_range(1, most), rng.randi_range(1, most))
			var gap := Vector2i(rng.randi_range(near, near + 2 - size.x), rng.randi_range(near, near + 2 - size.y))
			var way := QUARTERS[pick]
			var from := middle + gap * way
			var to := middle + (gap + size - Vector2i.ONE) * way
			var area := Rect2i(from.min(to), (to - from).abs() + Vector2i.ONE)
			if _solid(room, area.grow(1)):
				found.append(area)
				break
	for area in found:
		pit_areas.append(area)
		for y in area.size.y:
			for x in area.size.x:
				var cell := area.position + Vector2i(x, y)
				pits[cell] = room.id
				room.cut.append(cell)


func _solid(room: Room, area: Rect2i) -> bool:
	for y in area.size.y:
		for x in area.size.x:
			if not room.has(area.position + Vector2i(x, y)):
				return false
	return true


## 여덟 이웃 가운데 구덩이가 있는가.
func by_pit(cell: Vector2i) -> bool:
	for x in range(-1, 2):
		for y in range(-1, 2):
			if pits.has(cell + Vector2i(x, y)):
				return true
	return false


func _beside_cut(room: Room, cell: Vector2i) -> bool:
	for x in range(-1, 2):
		for y in range(-1, 2):
			if not room.has(cell + Vector2i(x, y)):
				return true
	return false


## 벽 둘이 만나는 구석 칸. 부딪히는 소품이 놓인다.
func is_corner(cell: Vector2i) -> bool:
	var closed := func(dir: Vector2i) -> bool: return not cells.has(cell + dir) and not pits.has(cell + dir)
	return (closed.call(Vector2i.LEFT) or closed.call(Vector2i.RIGHT)) and (closed.call(Vector2i.UP) or closed.call(Vector2i.DOWN))


# --- 높낮이 ---

## 방마다 층을 정하고, 층이 다른 방 사이의 통로에 계단을 놓는다.
func _set_levels(rng: RandomNumberGenerator) -> void:
	var floors := {rooms[0].id: 0}
	for i in corridors.size():
		var from := rooms[corridors[i].x]
		var to := rooms[corridors[i].y]
		var a := from.macro * PITCH
		var b := to.macro * PITCH
		var way := (b - a).sign()
		var lane: Array[Vector2i] = []
		var cell := a
		while cell != b:
			if cells[cell] == CORRIDOR + i:
				lane.append(cell)
			cell += way
		var change := 0
		if to.type != RoomType.SECRET and lane.size() >= 1 and rng.randf() < _region.climb_chance:
			change = _region.climb if _region.climb != 0 else [-1, 1][rng.randi() % 2]
		floors[to.id] = floors[from.id] + change
		var middle := lane.size() / 2
		for k in lane.size():
			levels[lane[k]] = floors[from.id] if k < middle else floors[to.id]
		if change != 0:
			levels[lane[middle]] = mini(floors[from.id], floors[to.id])
			ramps[lane[middle]] = way * change
	for room in rooms:
		for cell in cells_of(room, true):
			levels[cell] = floors[room.id]
	for cell in pits:
		levels[cell] = floors[pits[cell]]


## 전투방 안에 계단으로 오르는 2층을 만든다. 길이 막히는 모양은 버리고 다른 모양을 써 본다.
func _raise_terrace(room: Room, rng: RandomNumberGenerator, only: Array = []) -> void:
	if room.type not in [RoomType.COMBAT, RoomType.ELITE] or mini(room.rect.size.x, room.rect.size.y) < 5 or (only.is_empty() and rng.randf() > _region.terrace_chance):
		return
	var styles := only if only else _region.terrace_styles.keys()
	for attempt in 14:
		var weights: PackedFloat32Array = []
		for key: String in styles:
			weights.append(1.0 if only else _region.terrace_styles[key])
		var top := _terrace_cells(room, styles[rng.rand_weighted(weights)], rng)
		var before := [levels.duplicate(), ramps.duplicate(), raised.duplicate(), room.pillars.duplicate()]
		if _apply_terrace(room, top, rng):
			return
		levels.assign(before[0])
		ramps.assign(before[1])
		raised.assign(before[2])
		room.pillars.assign(before[3])


## 카메라에서 먼 북쪽과 서쪽에만 올린다. 앞쪽에 올리면 뒤의 싸움을 가린다.
func _terrace_cells(room: Room, style: String, rng: RandomNumberGenerator) -> Array[Vector2i]:
	var from := room.rect.position
	var size := room.rect.size
	var box := Rect2i()
	match style:
		"north": box = Rect2i(from, Vector2i(size.x, rng.randi_range(1, 2 if size.y >= 7 else 1)))
		"west": box = Rect2i(from, Vector2i(rng.randi_range(1, 2 if size.x >= 7 else 1), size.y))
		"corner": box = Rect2i(from, Vector2i(rng.randi_range(2, 3), rng.randi_range(2, 3)))
		"gallery": box = Rect2i(from + Vector2i(size.x / 2 + 1, 0), Vector2i(size.x - size.x / 2 - 1, rng.randi_range(1, 2)))
		"island": box = Rect2i(from + Vector2i(rng.randi_range(1, 2), rng.randi_range(1, 2)), Vector2i(2, 2))
		"ell": box = Rect2i(from, Vector2i(size.x, 1))
		"ridge": box = Rect2i(from + Vector2i(1, size.y / 2 - 1), Vector2i(size.x - 2, 1))
		"twin": box = Rect2i(from, Vector2i(2, 2))
	var found: Array[Vector2i] = []
	for cell in cells_of(room, true):
		if box.has_point(cell) or (style == "ell" and cell.x == from.x) or (style == "twin" and Rect2i(from + Vector2i(size.x - 2, 0), Vector2i(2, 2)).has_point(cell)):
			found.append(cell)
	return found


func _apply_terrace(room: Room, top: Array[Vector2i], rng: RandomNumberGenerator) -> bool:
	# 구덩이 곁에 단을 올리면 그 사이로 지나다닐 수 없다.
	if top.is_empty() or top.any(by_pit):
		return false
	var base := levels[top[0]]
	for cell in top:
		levels[cell] = base + 1
		raised[cell] = true
	# 계단은 2층에서 낮은 바닥으로 내민다. 양옆은 낮은 바닥이거나 벽이어야 한다.
	var spots: Array = []
	for cell in top:
		for dir in NEIGHBORS:
			var ramp := cell - dir
			var foot := ramp - dir
			var side := Vector2i(dir.y, dir.x)
			if room.has(ramp) and not raised.has(ramp) and room.has(foot) and not raised.has(foot) and not raised.has(ramp + side) and not raised.has(ramp - side) and not by_pit(ramp):
				spots.append([ramp, dir])
	if spots.is_empty():
		return false
	for i in 2 if top.size() >= 4 and rng.randf() < 0.65 else 1 if top.size() < 8 else 2:
		if spots.is_empty():
			break
		var spot: Array = spots.pop_at(rng.randi() % spots.size())
		ramps[spot[0]] = spot[1]
		raised[spot[0]] = true
		# 두 계단은 떨어뜨려 놓는다.
		spots = spots.filter(func(s: Array) -> bool: return (Vector2(s[0]) - Vector2(spot[0])).length() > 1.5)
	# 기둥과 낭떠러지 사이가 좁으면 지나갈 수 없다.
	room.pillars.assign(room.pillars.filter(func(p: Vector2i) -> bool: return not raised.has(p) and not near_ledge(p)))
	return _doors_clear(room) and validate().is_empty()


## 여덟 이웃 가운데 층이 다르거나 계단인 칸이 있는가.
func near_ledge(cell: Vector2i) -> bool:
	if by_pit(cell):
		return true
	for x in range(-1, 2):
		for y in range(-1, 2):
			var other := cell + Vector2i(x, y)
			if cells.get(other, -1) == cells.get(cell, -1) and (raised.has(other) != raised.has(cell) or (ramps.has(other) and raised.has(other))):
				return true
	return false


## 문 앞 칸은 모두 낮은 바닥이어야 한다.
func _doors_clear(room: Room) -> bool:
	for cell in cells_of(room, true):
		if not raised.has(cell):
			continue
		for dir in NEIGHBORS:
			if cells.get(cell + dir, room.id) != room.id:
				return false
	return true


## 이 칸의 dir 쪽 가장자리가 몇 층 높이인가. 계단의 옆면은 어디와도 이어지지 않는다.
func _edge_level(cell: Vector2i, dir: Vector2i) -> int:
	if not ramps.has(cell):
		return levels.get(cell, 0)
	var up := ramps[cell]
	return levels[cell] + 1 if dir == up else levels[cell] if dir == -up else -999


## 옆 칸으로 걸어갈 수 있는가. 낭떠러지면 아니다.
func passable(cell: Vector2i, dir: Vector2i) -> bool:
	if pits.has(cell) or pits.has(cell + dir):
		return false
	if not ramps.has(cell) and not ramps.has(cell + dir):
		return levels.get(cell, 0) == levels.get(cell + dir, 0)
	var here := _edge_level(cell, dir)
	return here != -999 and here == _edge_level(cell + dir, -dir)


func cell_at(pos: Vector3) -> Vector2i:
	return Vector2i(roundi(pos.x / CELL), roundi(pos.z / CELL))


## 셀 바닥의 높이. 계단은 낮은 쪽이다.
func base_of(cell: Vector2i) -> float:
	return levels.get(cell, 0) * STEP


## 그 자리 바닥의 높이.
func height_at(pos: Vector3) -> float:
	var cell := cell_at(pos)
	var ground: float = levels.get(cell, 0) * STEP
	if ramps.has(cell):
		var up := ramps[cell]
		ground += clampf(((pos.x / CELL - cell.x) * up.x + (pos.z / CELL - cell.y) * up.y) + 0.5, 0.0, 1.0) * STEP
	return ground


func _branch(from: Room, types: Array, rng: RandomNumberGenerator) -> bool:
	var current := from
	for type: RoomType in types:
		var free := _free_neighbors(current.macro)
		if free.is_empty():
			return false
		var room := _add_room(type, free[rng.randi() % free.size()], _room_size(type, rng), current.depth + 1)
		room.stage = current.stage
		_link(current, room)
		current = room
	return true


func _add_room(type: RoomType, macro: Vector2i, size: Vector2i, depth: int) -> Room:
	var room := Room.new()
	room.id = rooms.size()
	room.type = type
	room.macro = macro
	room.depth = depth
	room.rect = Rect2i(macro * PITCH - size / 2, size)
	rooms.append(room)
	return room


func _room_size(type: RoomType, rng: RandomNumberGenerator) -> Vector2i:
	match type:
		RoomType.COMBAT: return Vector2i(rng.randi_range(_region.combat_size_min.x, _region.combat_size_max.x), rng.randi_range(_region.combat_size_min.y, _region.combat_size_max.y))
		RoomType.ELITE: return Vector2i(6, 6)
		RoomType.BOSS: return Vector2i(7, 7)
	return Vector2i(3, 3)


func _free_neighbors(macro: Vector2i) -> Array[Vector2i]:
	var free: Array[Vector2i] = []
	for dir in NEIGHBORS:
		if not rooms.any(func(r: Room) -> bool: return r.macro == macro + dir):
			free.append(macro + dir)
	return free


func _link(a: Room, b: Room) -> void:
	a.links.append(b.id)
	b.links.append(a.id)
	corridors.append(Vector2i(a.id, b.id))


## 문과 이어지는 중심선을 피해서 기둥을 놓는다. 배치 모양은 지역이 정한다.
func _place_pillars(room: Room, rng: RandomNumberGenerator) -> void:
	if room.type not in [RoomType.COMBAT, RoomType.ELITE]:
		return
	var style: String = "four"
	if room.type == RoomType.COMBAT:
		var names := _region.pillar_styles.keys()
		var weights: PackedFloat32Array = []
		for key: String in names:
			weights.append(_region.pillar_styles[key])
		style = names[rng.rand_weighted(weights)]
	var half := room.rect.size / 2
	var spots: Array[Vector2i] = []
	match style:
		"four":
			var reach := Vector2i(2 if room.rect.size.x >= 6 and rng.randf() < 0.6 else 1, 1)
			spots = [reach * Vector2i(-1, -1), reach * Vector2i(1, -1), reach * Vector2i(-1, 1), reach]
		"diagonal":
			spots = [Vector2i(-1, -1), Vector2i(1, 1), Vector2i(2, -1), Vector2i(-2, 1)]
		"rows":
			for x in range(-half.x + 1, half.x, 1):
				if x != 0 and absi(x) % 2 == 1:
					spots.append_array([Vector2i(x, -1), Vector2i(x, 1)])
		"scatter":
			for i in rng.randi_range(2, 4):
				var x := rng.randi_range(1, maxi(1, half.x - 1)) * (1 if rng.randf() < 0.5 else -1)
				var y := rng.randi_range(1, maxi(1, half.y - 1)) * (1 if rng.randf() < 0.5 else -1)
				spots.append(Vector2i(x, y))
	for spot in spots:
		var cell := room.macro * PITCH + spot
		if room.has(cell) and not room.pillars.has(cell) and not (room.cut and _beside_cut(room, cell)):
			room.pillars.append(cell)


func _stamp() -> void:
	for room in rooms:
		for y in room.rect.size.y:
			for x in room.rect.size.x:
				var cell := room.rect.position + Vector2i(x, y)
				if not room.cut.has(cell):
					cells[cell] = room.id
	for i in corridors.size():
		if rooms[corridors[i].y].type == RoomType.SECRET:
			secret_corridor = CORRIDOR + i
		var a := rooms[corridors[i].x].macro * PITCH
		var b := rooms[corridors[i].y].macro * PITCH
		var step := (b - a).sign()
		var cell := a
		while cell != b:
			if not cells.has(cell):
				cells[cell] = CORRIDOR + i
			cell += step
	for cell in cells:
		for dir in NEIGHBORS:
			var other := cell + dir
			if pits.has(other):
				continue
			if not cells.has(other):
				_add_edge(cell, dir, EdgeKind.WALL)
			elif cells[other] >= CORRIDOR and cells[cell] < CORRIDOR:
				var room := rooms[cells[cell]]
				var kind := EdgeKind.GATE if room.locks() else EdgeKind.DOORWAY
				# 봉인은 숨겨진 방이 아니라 그 옆방 쪽 문에 있다.
				if cells[other] == secret_corridor and room.type != RoomType.SECRET:
					kind = EdgeKind.SEAL
				_add_edge(cell, dir, kind)


func _add_edge(cell: Vector2i, dir: Vector2i, kind: EdgeKind) -> void:
	var edge := Edge.new()
	edge.cell = cell
	edge.dir = dir
	edge.kind = kind
	edge.chunk = cells[cell]
	edge.faces_camera = dir == Vector2i.DOWN or dir == Vector2i.RIGHT
	edges.append(edge)


# --- 조회 ---

func seal_edge() -> Edge:
	for edge in edges:
		if edge.kind == EdgeKind.SEAL:
			return edge
	return null


func room_of_type(type: RoomType) -> Room:
	for room in rooms:
		if room.type == type:
			return room
	return null


func cells_of(room: Room, with_pillars := false) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y in room.rect.size.y:
		for x in room.rect.size.x:
			var cell := room.rect.position + Vector2i(x, y)
			if not room.cut.has(cell) and (with_pillars or not room.pillars.has(cell)):
				found.append(cell)
	return found


## 해당 위치의 구역 id. 빈 공간이면 -1.
func chunk_at(pos: Vector3) -> int:
	return cells.get(Vector2i(roundi(pos.x / CELL), roundi(pos.z / CELL)), -1)


## 이 구역에 들어섰을 때 함께 보여야 할 구역들.
func revealed_by(chunk: int) -> Array[int]:
	var shown: Array[int] = [chunk]
	if chunk >= CORRIDOR:
		var pair := corridors[chunk - CORRIDOR]
		shown.append_array([pair.x, pair.y])
	else:
		for i in corridors.size():
			if (corridors[i].x == chunk or corridors[i].y == chunk) and (secret_open or CORRIDOR + i != secret_corridor):
				shown.append(CORRIDOR + i)
	return shown


## 문제가 없으면 빈 배열.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = []
	var start := room_of_type(RoomType.START)
	var boss := room_of_type(RoomType.BOSS)
	if rooms.size() == 1:
		start = rooms[0]
	elif start == null or (boss == null and not tale):
		problems.append("입구 또는 보스방이 없음")
		return problems
	for i in rooms.size():
		for j in range(i + 1, rooms.size()):
			if rooms[i].rect.grow(1).intersects(rooms[j].rect):
				problems.append("방 겹침: %d-%d" % [i, j])
	# 실제 셀을 따라 걸어서 모든 칸에 닿는지 본다. 기둥 칸은 막힌 것으로 친다.
	var blocked := {}
	for room in rooms:
		for pillar in room.pillars:
			blocked[pillar] = true
	var seen := {start.macro * PITCH: true}
	var queue: Array[Vector2i] = [start.macro * PITCH]
	while queue:
		var cell: Vector2i = queue.pop_back()
		for dir in NEIGHBORS:
			var other := cell + dir
			if not cells.has(other) or seen.has(other) or blocked.has(other) or not passable(cell, dir):
				continue
			# 방과 다른 구역은 통로를 통해서만 이어져야 한다.
			if cells[other] != cells[cell] and cells[other] < CORRIDOR and cells[cell] < CORRIDOR:
				problems.append("벽 없이 맞닿은 방: %s" % other)
			seen[other] = true
			queue.append(other)
	for cell in cells:
		if not seen.has(cell) and not blocked.has(cell):
			problems.append("도달할 수 없는 칸: %s" % cell)
	return problems
