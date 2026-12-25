class_name Night
## 밤. 끝의 목소리를 이길 때마다 다음 밤이 열리고, 밤마다 하나씩 무언가가 더 깨어난다.
## 앞선 밤의 것이 모두 겹친다. 셋에 하나는 숫자가 아니라 규칙을 바꾼다.

const MAX := 15
## 첫째 밤보다도 얕은 두 칸 가운데 아래쪽. 적이 덜 아프고 빨리 쓰러진다. 이겨도 밤은 열리지 않는다.
const STORY := -1
## 한 겹마다 체력(x)과 공격(y)이 이만큼 는다. 오래 걸리는 것보다 아픈 쪽으로 무거워진다.
const HARDER := Vector2(0.1, 0.14)
const COST := 3
const TWISTED := 0.15
const SWIFT := 1.12
const REST_LORD := 0.5
const LORD := Vector2(1.15, 1.12)
const POCKET := 2
const POCKET_TOP := 17
const RISE := 0.5
## 깊은 곳의 힘은 이 걸음부터 든다. 셋째 막의 첫 걸음이다. 카드가 다 모인 손도 다시 버거워지는 곳이다.
const DEEP_FROM := 2 * DescentPlan.PACE + 1
const DEEP := Vector2(1.35, 1.3)
## 밤 하나마다 금화가 이만큼 더 들어온다.
const GOLD := 0.05

const ORDER: Array[String] = ["첫째", "둘째", "셋째", "넷째", "다섯째", "여섯째", "일곱째", "여덟째", "아홉째", "열째", "열한째", "열두째", "열셋째", "열넷째", "열다섯째"]
## 차례가 곧 밤이다. rule이면 규칙을 바꾸는 것.
const TABLE: Array[Dictionary] = [
	{"id": &"tough", "name": "단단한 껍질", "text": "적의 체력 +10%"},
	{"id": &"sharp", "name": "날 선 발톱", "text": "적의 공격 +14%"},
	{"id": &"dear", "name": "비싼 카드", "text": "뽑기 값이 한 번에 3혼씩 더 오른다", "rule": true},
	{"id": &"twisted", "name": "뒤틀린 것들", "text": "변이한 적이 더 자주 나온다"},
	{"id": &"swift", "name": "재빠른 발", "text": "적이 12% 빠르게 다가온다"},
	{"id": &"dry", "name": "마른 샘", "text": "저절로 낫지 않는다. 주인을 이기면 절반만 낫는다", "rule": true},
	{"id": &"tough", "name": "더 단단한 껍질", "text": "적의 체력 +10%"},
	{"id": &"swarm", "name": "늘어난 무리", "text": "무리마다 적이 하나 더 온다. 혼은 늘지 않는다"},
	{"id": &"veil", "name": "가려진 문", "text": "갈림길마다 문 하나는 무엇이 걸렸는지 보이지 않는다", "rule": true},
	{"id": &"lord", "name": "주인의 분노", "text": "주인들이 15% 더 단단하고 12% 더 아프다"},
	{"id": &"sharp", "name": "더 날 선 발톱", "text": "적의 공격 +14%"},
	{"id": &"pocket", "name": "작은 주머니", "text": "칸이 둘 적고, 17칸까지만 늘어난다", "rule": true},
	{"id": &"fierce", "name": "사나운 무리", "text": "한꺼번에 덤비는 적이 하나 더 많다"},
	{"id": &"deep", "name": "깊은 곳의 힘", "text": "셋째 막부터 적의 체력 +35%, 공격 +30%"},
	{"id": &"rise", "name": "두 번째 숨", "text": "끝의 목소리가 쓰러졌다가 체력 절반으로 다시 일어선다", "rule": true},
]


## 이번 판의 밤에 이 조건이 몇 번 들어 있는가.
static func count(id: StringName, night := Run.night) -> int:
	return TABLE.slice(0, clampi(night, 0, MAX)).filter(func(one: Dictionary) -> bool: return one.id == id).size()


static func has(id: StringName, night := Run.night) -> bool:
	return count(id, night) > 0


static func is_rule(night: int) -> bool:
	return night >= 1 and night <= MAX and TABLE[night - 1].has("rule")


static func title(night: int) -> String:
	return "이야기" if night < 0 else "본래의 심연" if night == 0 else ORDER[night - 1] + " 밤"


## 적의 체력(x)과 공격(y)에 곱하는 배율.
static func might(boss: bool, night := Run.night, step := 1) -> Vector2:
	var out := Vector2.ONE + HARDER * Vector2(count(&"tough", night), count(&"sharp", night))
	if step >= DEEP_FROM and has(&"deep", night):
		out *= DEEP
	return out * LORD if boss and has(&"lord", night) else out


## 걸음의 얼개를 밤에 맞춰 고친다. 시드가 같으면 늘 같다.
static func bend(plan: DescentPlan, run_seed: int, night := Run.night) -> void:
	if plan.boss or plan.shade:
		return
	if has(&"twisted", night):
		plan.affix_chance += TWISTED
	if has(&"swarm", night):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([run_seed, "swarm", plan.number])
		var owed := _souls(plan)
		for group in plan.groups:
			var common := group.filter(func(e: EnemyData) -> bool: return e.rank < EnemyData.Rank.ELITE)
			if common:
				group.append(common[rng.randi() % common.size()])
		plan.bounty = owed / maxf(_souls(plan), 1.0)


## 이 걸음의 적이 모두 지닌 혼.
static func _souls(plan: DescentPlan) -> float:
	return plan.groups.reduce(func(sum: float, group: Array) -> float: return sum + group.reduce(func(part: float, e: EnemyData) -> float: return part + e.xp, 0.0), 0.0)


## 운명을 고른 뒤에 뽑기의 규칙을 고친다.
static func settle(fate: Fortune, night := Run.night) -> void:
	if has(&"dear", night):
		fate.step += COST
	if has(&"pocket", night):
		fate.top = POCKET_TOP
		if not fate.tight:
			fate.room = mini(fate.room - POCKET, POCKET_TOP)
	fate.changed.emit()


## 가려진 문의 자리. 없으면 -1. 둘이 함께여도 같은 문이 가려진다.
static func veiled(doors: Array[Dictionary], step: int, run_seed: int, night := Run.night) -> int:
	if not has(&"veil", night) or doors.size() < 2 or step > DescentPlan.LAST:
		return -1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, "veil", step])
	var able := range(doors.size()).filter(func(i: int) -> bool: return doors[i].id not in [&"heal", &"fog", &"shade", &"home", &"deeper"])
	return able[rng.randi() % able.size()] if able else -1
