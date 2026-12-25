class_name Wager
extends RefCounted
## 문에 걸린 내기. 다음 싸움에서 조건을 지키면 문의 보상이 두 배, 어기면 없다.
## 고르는 사람이 스스로 거는 것이라 창을 새로 띄우지 않는다. 조건은 문에 적혀 있다.

const COLOR := Color(1.0, 0.8, 0.4)
const LOST := Color(0.62, 0.6, 0.66)
const TABLE := {
	&"clean": {"name": "무사히", "icon": preload("res://assets/icons/templar-shield.svg")},
	&"swift": {"name": "서둘러", "icon": preload("res://assets/icons/hourglass.svg")},
	&"sweep": {"name": "한꺼번에", "icon": preload("res://assets/icons/scythe.svg")},
}
const ORDER: Array[StringName] = [&"clean", &"swift", &"sweep"]
## 이만큼까지는 맞아도 된다. 둘이면 둘이 맞은 것을 합쳐 센다.
const HITS := 1
const HITS_PAIR := 3
## 서둘러: 싸움 하나의 밑 시간과 적 하나마다 더해 주는 시간. 막이 깊을수록 적이 오래 버틴다.
## 봇이 넷 가운데 셋을 지키는 만큼이다. 언제나 지키면 내기가 아니라 공짜 두 배다.
const BASE := 6.0
const EACH: Array[float] = [2.0, 1.9, 1.9]
## 한꺼번에: 이 시간 안에 막마다 이만큼을 쓰러뜨린다.
const MANY: Array[int] = [3, 3, 4]
const WINDOW := 2.0

enum State { OPEN, KEPT, BROKEN }

var id: StringName
var state := State.OPEN
## 서둘러의 남은 시간
var left := 0.0
## 지금까지 맞은 횟수, 또는 한꺼번에 쓰러뜨린 가장 많은 수
var count := 0
## 맞아도 되는 횟수, 또는 한꺼번에 쓰러뜨려야 하는 수
var goal := HITS
var _falls: PackedFloat32Array = []
var _clock := 0.0


static func pick(rng: RandomNumberGenerator) -> StringName:
	return ORDER[rng.randi() % ORDER.size()]


static func open(which: StringName, plan: DescentPlan, pair := false) -> Wager:
	var made := Wager.new()
	made.id = which
	made.left = seconds(plan)
	made.goal = HITS_PAIR if pair else HITS
	if which == &"sweep":
		made.goal = _many(plan)
	return made


## 서둘러의 시간. 오는 적의 수로 정한다.
static func seconds(plan: DescentPlan) -> float:
	var many := 0
	for group in plan.groups:
		many += group.size()
	return roundf(BASE + many * EACH[mini(plan.act, EACH.size() - 1)])


## 문에 적는 한 줄.
static func rule(which: StringName, plan: DescentPlan, pair := false) -> String:
	match which:
		&"clean":
			return "%d번 넘게 맞지 않는다" % HITS_PAIR if pair else "두 번 맞지 않는다"
		&"swift":
			return "%d초 안에 끝낸다" % roundi(seconds(plan))
	return "%d초 안에 %d마리를 쓰러뜨린다" % [roundi(WINDOW), _many(plan)]


static func _many(plan: DescentPlan) -> int:
	return MANY[mini(plan.act, MANY.size() - 1)]


func tick(delta: float) -> void:
	_clock += delta
	if id != &"swift" or state != State.OPEN:
		return
	left = maxf(0.0, left - delta)
	if left <= 0.0:
		state = State.BROKEN


## 누군가 맞았다.
func hurt() -> void:
	if id != &"clean" or state != State.OPEN:
		return
	count += 1
	if count > goal:
		state = State.BROKEN


## 적 하나가 쓰러졌다.
func fell() -> void:
	if id != &"sweep" or state != State.OPEN:
		return
	_falls.append(_clock)
	var near := 0
	for at in _falls:
		near += int(_clock - at <= WINDOW)
	count = maxi(count, near)
	if count >= goal:
		state = State.KEPT


## 싸움이 끝났다. 어기지 않았으면 지킨 것이다.
func settle() -> bool:
	if state == State.OPEN:
		state = State.BROKEN if id == &"sweep" else State.KEPT
	return state == State.KEPT


## 화면에 띄우는 지금의 셈.
func progress() -> String:
	if state == State.BROKEN:
		return "깨졌다"
	if state == State.KEPT:
		return "지켰다"
	match id:
		&"swift":
			return "%d초" % ceili(left)
	return "%d / %d" % [count, goal]


## 협동에서 방을 연 쪽이 알려 온 그대로 맞춘다.
func mirror(what: int, many: int) -> void:
	state = clampi(what, 0, State.BROKEN) as State
	count = many
