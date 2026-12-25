class_name Fortune
extends RefCounted
## 이번 판의 운: 혼, 뽑기판, 운, 천장, 칸, 맡긴 것. 규칙과 확률은 Fate가 정한다.

signal changed()
## 모은 혼이 다음 뽑기 값에 닿았다.
signal ready_to_draw()
## 한 번 뽑았다. 뽑을 때마다 몸도 한 단계 자란다.
signal drew()
## 여러 장을 한꺼번에 가졌다.
signal hit_jackpot(tier: int)

const DICE := 2
const KEEPS := 3
const ROOM_MAX := 20

var souls := 0
## 값을 치르고 뽑은 횟수. 다음 값이 여기서 나온다.
var paid := 0
## 값 없이 뽑을 수 있는 횟수.
var free := 0
var luck := 0
## 공짜로 한 장을 다시 굴릴 수 있는 주사위.
var dice := DICE
## 전설 없이 지나간 뽑기 수.
var dry := 0
var room := Fate.ROOM
## 남은 맡기기. 둘이면 친구에게 넘기고, 혼자면 다음 판에 다시 나온다.
var keeps := KEEPS
var kept: Array[StringName] = []
## 한 번에 펴는 장 수.
var seats := Fate.CARDS

## 지금 펴 놓은 판. 창을 닫아도 그대로 남는다.
var board: Array[BoonData] = []
## 이 판에 덤으로 놓인 맡긴 장의 수. 언제나 뒤쪽에 있고 색을 맞출 때는 세지 않는다.
var extra := 0
## 이 판에서 값을 치르고 다시 굴린 횟수.
var tries := 0
## 이 판에서 다시 굴린 적이 있는가. (기록용)
var tally := {"draws": 0, "jackpots": 0, "forges": 0, "leaps": 0, "bets": 0, "bets_won": 0, "melts": 0, "redraws": 0, "gave": 0, "got": 0, "best": -1, "echoes": 0}
## 나중에 뽑겠다고 창을 닫았다. 다음 싸움이 끝나면 다시 묻는다.
var waiting := false

# --- 운명이 바꾸는 규칙 (Destiny). 보통 판에서는 아래 값 그대로다 ---

## 뽑을 때마다 오르는 값과, 값 전체의 배율.
var step := Fate.DRAW_STEP
var rate := 1.0
var pity := Fate.PITY
## 몇 개를 합치는가. 0이면 합성이 없다.
var merge := Fate.MERGE
## 걸기 확률에 더하는 몫.
var edge := 0.0
## 이 등급부터 나온다.
var bar := 0
## 나온 장이 이만큼 높은 등급으로 바뀐다.
var lift := 0
var bets := true
var sells_luck := true
var jackpots := true
## 고급 이상은 두 장만 같아도 둘 다 가진다.
var twins := false
## 뒤집지 않고 고른다.
var blind := false
## 판마다 공짜로 다시 굴리는 횟수.
var rolls := 0
## 칸이 늘지 않는다.
var tight := false
## 앞으로 이만큼의 뽑기는 희귀 이상만 나온다.
var blessed := 0
## 갚을 혼. 남아 있으면 들어오는 혼의 절반이 여기로 간다.
var debt := 0

var _told := false
var _rolled := 0
var _floor := 0


func price() -> int:
	return 0 if free > 0 else cost_at(paid)


## done번 뽑은 뒤의 값.
func cost_at(done: int) -> int:
	return Fate.draw_cost(done, step, rate)


## 지금 한 장이 나올 확률(%). 화면에 적는 값이다.
func odds(more_luck := 0) -> PackedFloat32Array:
	return Fate.shown_odds(luck + more_luck, floor_tier(), lift)


## 지금 판(없으면 다음 판)에 나올 수 있는 가장 낮은 등급.
func floor_tier() -> int:
	if board:
		return _floor
	return maxi(bar, BoonData.Tier.RARE) if blessed > 0 else bar


func used() -> int:
	return Fate.units(Run.boons)


func crowded() -> bool:
	return used() > room


## 지금 뽑을 수 있는가. 칸이 넘쳤으면 먼저 비워야 한다.
func can_draw() -> bool:
	return board.is_empty() and not crowded() and (free > 0 or souls >= price())


## 지금 가진 혼으로 이어서 몇 번 뽑을 수 있는가.
func ready_draws() -> int:
	var left := souls
	var count := 0
	while left >= cost_at(paid + count):
		left -= cost_at(paid + count)
		count += 1
	return count + free


## 할 일이 남았는가: 펴 놓은 판이 있거나 뽑을 수 있다.
func calls() -> bool:
	return not board.is_empty() or can_draw() or crowded() and (free > 0 or souls >= price())


func gain(amount: int) -> void:
	if debt > 0 and amount > 1:
		var share := mini(amount / 2, debt)
		debt -= share
		amount -= share
	souls = maxi(0, souls + amount)
	var able := souls >= cost_at(paid)
	if able and not _told:
		_told = true
		ready_to_draw.emit()
	elif not able:
		_told = false
	changed.emit()


func gift(count: int) -> void:
	free += count
	changed.emit()


## 판을 편다. 나올 것이 하나도 없으면 거짓.
func deal(effects: Dictionary, who: StringName) -> bool:
	if not can_draw():
		return false
	if free > 0:
		free -= 1
	else:
		souls -= cost_at(paid)
		paid += 1
	tries = 0
	_rolled = 0
	extra = 0
	_floor = floor_tier()
	board = Fate.deal(Run.boons, effects, who, Run.rng, luck, dry >= pity, seats, _floor, lift)
	blessed = maxi(blessed - 1, 0)
	dry = 0 if board.any(func(b: BoonData) -> bool: return b.tier >= BoonData.Tier.LEGENDARY) else dry + 1
	while kept:
		var old := Database.boon(kept.pop_front())
		if not board.has(old) and Run.boons.get(old.id, 0) < old.max_stacks:
			board.append(old)
			extra += 1
			break
	tally.draws += 1
	for card in board:
		tally.best = maxi(tally.best, card.tier)
	_settle()
	drew.emit()
	return not board.is_empty()


## 맡긴 장을 뺀, 이번에 뽑은 장들.
func fresh() -> Array[BoonData]:
	return board.slice(0, board.size() - extra)


func is_jackpot() -> bool:
	return jackpots and Fate.is_jackpot(fresh())


func redraw_price() -> int:
	return 0 if _rolled < rolls or dice > 0 else Fate.redraw_cost(cost_at(paid), tries)


func can_redraw(index: int) -> bool:
	return index >= 0 and index < board.size() - extra and seats >= Fate.CARDS and not is_jackpot() and souls >= redraw_price()


## 한 장만 다시 굴린다.
func redraw(index: int, effects: Dictionary, who: StringName) -> bool:
	if not can_redraw(index):
		return false
	var next := Fate.roll(Fate.pool(Run.boons, effects, who, board), Run.boons, Fate.odds(luck), Run.rng, _floor)
	if next == null:
		return false
	if lift:
		next = Fate.raised(next, Run.boons, effects, who, Run.rng, lift, board)
	if _rolled < rolls:
		_rolled += 1
	elif dice > 0:
		dice -= 1
	else:
		souls -= redraw_price()
		tries += 1
	board[index] = next
	tally.redraws += 1
	tally.best = maxi(tally.best, next.tier)
	if next.tier >= BoonData.Tier.LEGENDARY:
		dry = 0
	_settle()
	return true


func bet_chance(index: int) -> float:
	return minf(Fate.raise_chance(board[index].tier, luck) + edge, 1.0) if index >= 0 and index < board.size() else 0.0


func can_bet(index: int) -> bool:
	return bets and not blind and index >= 0 and index < board.size() and board[index].tier < BoonData.Tier.MYTHIC


## 마지막 걸기에서 굴린 수. 바퀴의 바늘이 여기에 멈춘다.
var cast := 0.0


## 한 장을 건다. 이기면 그 자리의 장이 한 등급 오르고, 지면 판이 끝나고 부스러기만 남는다.
func bet(index: int, effects: Dictionary, who: StringName) -> bool:
	var card := board[index]
	tally.bets += 1
	cast = Run.rng.randf()
	var next := Fate.gamble(card, Run.boons, effects, who, Run.rng, luck, board, cast, edge)
	if next == null:
		board.clear()
		gain(Fate.shard(card.tier))
		return false
	tally.bets_won += 1
	tally.best = maxi(tally.best, next.tier)
	# 이긴 장만 남는다. 나머지는 거는 순간 사라졌다.
	board = [next]
	extra = 1
	if next.tier >= BoonData.Tier.LEGENDARY:
		dry = 0
	_settle()
	return true


## 한 장을 가진다.
func take(index: int) -> BoonData:
	var card := board[index]
	var also := partners(index)
	board.clear()
	Run.add_boon(card.id)
	for twin in also:
		if Run.boons.get(twin.id, 0) < twin.max_stacks:
			Run.add_boon(twin.id)
	if also:
		tally.jackpots += 1
		hit_jackpot.emit(card.tier)
	_settle()
	return card


## 쌍둥이의 운명: 이 장과 함께 따라오는 같은 색의 장들.
func partners(index: int) -> Array[BoonData]:
	var also: Array[BoonData] = []
	if twins and index < board.size() - extra and board[index].tier > BoonData.Tier.COMMON:
		for i in board.size() - extra:
			if i != index and board[i].tier == board[index].tier:
				also.append(board[i])
	return also


## 다시 굴릴 수 있는 공짜 횟수.
func free_rolls() -> int:
	return maxi(rolls - _rolled, 0) + dice


## 색이 모두 같으면 뽑은 장을 모두 가진다.
func take_all() -> Array[BoonData]:
	var cards := fresh()
	board.clear()
	tally.jackpots += 1
	hit_jackpot.emit(cards[0].tier)
	for card in cards:
		if Run.boons.get(card.id, 0) < card.max_stacks:
			Run.add_boon(card.id)
	_settle()
	return cards


## 이 장을 맡길 수 있는가. 걸어서 이긴 장과 이미 맡겼던 장은 안 된다.
func can_keep(index: int) -> bool:
	return keeps > 0 and not blind and board.size() > 1 and index >= 0 and index < board.size() - extra and not is_jackpot()


## 한 장을 남겨 둔다. 판에서 빠지고, 남은 것에서 고른다.
func keep(index: int) -> BoonData:
	var card := board[index]
	keeps -= 1
	board.remove_at(index)
	_settle()
	return card


func receive(id: StringName) -> void:
	kept.append(id)
	tally.got += 1
	changed.emit()


func luck_price() -> int:
	return Fate.luck_cost(luck)


func can_raise() -> bool:
	return sells_luck and luck < Fate.LUCK_MAX and souls >= luck_price()


func raise_luck() -> void:
	souls -= luck_price()
	luck += 1
	_settle()


## 합칠 수 있는 셋인가: 같은 등급이고 신화가 아니다.
func can_forge(ids: Array[StringName]) -> bool:
	if merge == 0 or ids.size() != merge:
		return false
	var tier := Database.boon(ids[0]).tier
	return tier < BoonData.Tier.MYTHIC and ids.all(func(id: StringName) -> bool: return Database.boon(id).tier == tier and Run.boons.get(id, 0) >= ids.count(id))


func forge(ids: Array[StringName], who: StringName) -> BoonData:
	if not can_forge(ids):
		return null
	for id in ids:
		Run.drop_boon(id)
	var effects := {}
	for id in Run.boons:
		if Database.boon(id).effect:
			effects[Database.boon(id).effect] = 1
	var made := Fate.forge(ids, Run.boons, effects, who, Run.rng, luck)
	tally.forges += 1
	if made:
		tally.leaps += int(made.tier > Database.boon(ids[0]).tier + 1)
		tally.best = maxi(tally.best, made.tier)
		Run.add_boon(made.id)
	_settle()
	return made


func melt(id: StringName) -> int:
	Run.drop_boon(id)
	tally.melts += 1
	var worth := Fate.WORTH[Database.boon(id).tier]
	gain(worth)
	return worth


func widen(by: int) -> void:
	if not tight:
		room = maxi(room, mini(room + by, ROOM_MAX))
	changed.emit()


func _settle() -> void:
	_told = souls >= cost_at(paid)
	changed.emit()
