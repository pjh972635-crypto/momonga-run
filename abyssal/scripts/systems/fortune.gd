class_name Fortune
extends RefCounted
## 이번 판의 운: 혼, 뽑기판, 운, 천장, 칸, 맡긴 것. 규칙과 확률은 Fate가 정한다.

signal changed()
## 모은 혼이 다음 뽑기 값에 닿았다.
signal ready_to_draw()
## 한 번 뽑았다. 뽑을 때마다 몸도 한 단계 자란다.
signal drew()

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
var tally := {"draws": 0, "jackpots": 0, "forges": 0, "leaps": 0, "bets": 0, "bets_won": 0, "melts": 0, "redraws": 0, "gave": 0, "got": 0, "best": -1}
## 나중에 뽑겠다고 창을 닫았다. 다음 싸움이 끝나면 다시 묻는다.
var waiting := false

var _told := false


func price() -> int:
	return 0 if free > 0 else Fate.draw_cost(paid)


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
	while left >= Fate.draw_cost(paid + count):
		left -= Fate.draw_cost(paid + count)
		count += 1
	return count + free


## 할 일이 남았는가: 펴 놓은 판이 있거나 뽑을 수 있다.
func calls() -> bool:
	return not board.is_empty() or can_draw() or crowded() and (free > 0 or souls >= price())


func gain(amount: int) -> void:
	souls = maxi(0, souls + amount)
	var able := souls >= Fate.draw_cost(paid)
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
		souls -= Fate.draw_cost(paid)
		paid += 1
	tries = 0
	extra = 0
	board = Fate.deal(Run.boons, effects, who, Run.rng, luck, dry >= Fate.PITY, seats)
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
	return Fate.is_jackpot(fresh())


func redraw_price() -> int:
	return 0 if dice > 0 else Fate.redraw_cost(paid, tries)


func can_redraw(index: int) -> bool:
	return index >= 0 and index < board.size() - extra and seats >= Fate.CARDS and not is_jackpot() and souls >= redraw_price()


## 한 장만 다시 굴린다.
func redraw(index: int, effects: Dictionary, who: StringName) -> bool:
	if not can_redraw(index):
		return false
	var next := Fate.roll(Fate.pool(Run.boons, effects, who, board), Run.boons, Fate.odds(luck), Run.rng)
	if next == null:
		return false
	if dice > 0:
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
	return Fate.raise_chance(board[index].tier, luck) if index >= 0 and index < board.size() else 0.0


## 마지막 걸기에서 굴린 수. 바퀴의 바늘이 여기에 멈춘다.
var cast := 0.0


## 한 장을 건다. 이기면 그 자리의 장이 한 등급 오르고, 지면 판이 끝나고 부스러기만 남는다.
func bet(index: int, effects: Dictionary, who: StringName) -> bool:
	var card := board[index]
	tally.bets += 1
	cast = Run.rng.randf()
	var next := Fate.gamble(card, Run.boons, effects, who, Run.rng, luck, board, cast)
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
	board.clear()
	Run.add_boon(card.id)
	_settle()
	return card


## 색이 모두 같으면 뽑은 장을 모두 가진다.
func take_all() -> Array[BoonData]:
	var cards := fresh()
	board.clear()
	tally.jackpots += 1
	for card in cards:
		if Run.boons.get(card.id, 0) < card.max_stacks:
			Run.add_boon(card.id)
	_settle()
	return cards


## 이 장을 맡길 수 있는가. 걸어서 이긴 장과 이미 맡겼던 장은 안 된다.
func can_keep(index: int) -> bool:
	return keeps > 0 and board.size() > 1 and index >= 0 and index < board.size() - extra and not is_jackpot()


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
	return luck < Fate.LUCK_MAX and souls >= luck_price()


func raise_luck() -> void:
	souls -= luck_price()
	luck += 1
	_settle()


## 합칠 수 있는 셋인가: 같은 등급이고 신화가 아니다.
func can_forge(ids: Array[StringName]) -> bool:
	if ids.size() != Fate.MERGE:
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
	room = mini(room + by, ROOM_MAX)
	changed.emit()


func _settle() -> void:
	_told = souls >= Fate.draw_cost(paid)
	changed.emit()
