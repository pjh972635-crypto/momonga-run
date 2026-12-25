class_name Fortune
extends RefCounted
## 이번 판의 운: 혼, 뽑기판, 운, 천장, 칸, 맡긴 것. 규칙과 확률은 Fate가 정한다.

signal changed()
## 모은 혼이 다음 뽑기 값에 닿았다.
signal ready_to_draw()
## 한 번 뽑았다. 뽑을 때마다 몸도 한 단계 자란다.
signal drew()
## 동료가 떠나 펴 놓은 장이 바뀌었다.
signal parted()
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
## 한 장을 다시 굴릴 수 있는 주사위.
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
## 이 판에서 다시 굴린 적이 있는가. (기록용)
var tally := {"draws": 0, "jackpots": 0, "forges": 0, "leaps": 0, "bets": 0, "bets_won": 0, "melts": 0, "redraws": 0, "gave": 0, "got": 0, "best": -1, "echoes": 0, "free": 0, "gained": 0, "moment": "", "moment_tier": -1}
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
## 칸은 여기까지만 늘어난다.
var top := ROOM_MAX
## 앞으로 이만큼의 뽑기는 희귀 이상만 나온다.
var blessed := 0
## 이번 판의 덱에 없는 증강 (Deck). 뽑기, 걸기, 합성 어디에서도 나오지 않는다.
var absent: Dictionary[StringName, bool] = {}
## 갚을 혼. 남아 있으면 들어오는 혼의 절반이 여기로 간다.
var debt := 0

# --- 증강이 바꾸는 규칙 ---

## 이어서 이긴 걸기의 수.
var streak := 0
## 마지막 걸기에서 졌지만 그물이 장을 붙잡았다.
var netted := false
## 마지막으로 가질 때 따라온 장, 마지막 합성에서 남은 재료. 없으면 빈 이름
var mimicked: StringName = &""
var spared: StringName = &""

var _told := false
var _rolled := 0
var _floor := 0


## 가진 증강의 수. 운을 다루는 증강은 몸이 아니라 여기서 묻는다.
func has(id: StringName) -> int:
	return Run.boons.get(id, 0)


## 가진 증강과 운명 시너지가 주는, 뽑기판의 능력치 합.
func sum(stat: StringName) -> float:
	var luck_line := ClassData.LUCK
	var total: float = luck_line.rank(Run.boons) * luck_line.bonus.get(stat, 0.0)
	for id in Run.boons:
		total += worth(Database.boon(id)).get(stat, 0.0) * Run.boons[id]
	return total


## 이 증강이 지금 주는 능력치. 거꾸로 된 왕관을 쓰면 일반 증강이 세 배가 된다.
func worth(boon: BoonData) -> Dictionary[StringName, float]:
	if boon.tier > BoonData.Tier.COMMON or boon.mods.is_empty() or not has(&"f_upside"):
		return boon.mods
	var more := boon.mods.duplicate()
	for stat in more:
		more[stat] *= Fate.UPSIDE
	return more


## 이 판에 그 규칙이 살아 있는가. 쓸모없는 증강이 나오지 않게 뽑기 전에 묻는다.
func grants(rule: StringName) -> bool:
	match rule:
		&"bets": return bets and not blind
		&"jackpots": return twins or jackpots and seats >= Fate.CARDS
		&"merge": return merge > 0
		&"dice": return seats >= Fate.CARDS and Run.destiny != &"gambler"
		&"pair": return Coop.is_on()
	return true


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
	tally.gained += maxi(amount, 0)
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
		tally.free += 1
	else:
		souls -= cost_at(paid)
		paid += 1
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


func can_redraw(index: int) -> bool:
	return index >= 0 and index < board.size() - extra and seats >= Fate.CARDS and not is_jackpot() and free_rolls() > 0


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
	else:
		dice -= 1
	board[index] = next
	tally.redraws += 1
	tally.best = maxi(tally.best, next.tier)
	if next.tier >= BoonData.Tier.LEGENDARY:
		dry = 0
	_settle()
	return true


func bet_chance(index: int) -> float:
	return raise_chance(board[index].tier) if index >= 0 and index < board.size() else 0.0


## 이 등급의 장을 걸었을 때 이길 확률. 화면에 적는 값이고 그대로 쓰인다.
func raise_chance(tier: int) -> float:
	if tier >= BoonData.Tier.MYTHIC:
		return 0.0
	var chance := Fate.raise_chance(tier, luck) + edge + sum(&"bet")
	return minf(chance * Fate.WHEEL, Fate.WHEEL_TOP) if has(&"f_wheel") else minf(chance, 1.0)


func leap_chance() -> float:
	return minf(Fate.leap_chance(luck) + sum(&"leap"), 1.0)


## 걸다가 깨졌을 때 남는 혼.
func shard(tier: int) -> int:
	return Fate.shard(tier) * (Fate.HOPE if has(&"f_hope") else 1)


func can_bet(index: int) -> bool:
	return bets and not blind and index >= 0 and index < board.size() and board[index].tier < BoonData.Tier.MYTHIC


## 이번 판의 한 장면. 등급이 더 높은 일이 있으면 바뀐다. 같은 등급이면 나중 것이 남는다.
func _remember(tier: int, text: String) -> void:
	if tier >= tally.moment_tier:
		tally.moment_tier = tier
		tally.moment = text


## 마지막 걸기에서 굴린 수. 바퀴의 바늘이 여기에 멈춘다.
var cast := 0.0


## 한 장을 건다. 이기면 그 자리의 장이 한 등급 오르고, 지면 판이 끝나고 부스러기만 남는다.
func bet(index: int, effects: Dictionary, who: StringName) -> bool:
	var card := board[index]
	tally.bets += 1
	var bet_chance_was := raise_chance(card.tier)
	cast = Run.rng.randf()
	netted = false
	var next := Fate.gamble(card, Run.boons, effects, who, Run.rng, luck, board, cast, raise_chance(card.tier) - Fate.raise_chance(card.tier, luck))
	if next == null:
		streak = 0
		if has(&"f_net") and Run.rng.randf() < Fate.NET:
			# 그물: 건 장만 남고 나머지는 사라진다.
			netted = true
			board = [card]
			extra = 1
			_settle()
			return false
		board.clear()
		gain(shard(card.tier))
		return false
	streak += 1
	tally.bets_won += 1
	_remember(next.tier, "%s 걸어 %s 얻었다  (%d%%)" % [UiStyle.particle(card.display_name, "을", "를"), UiStyle.particle(next.display_name, "을", "를"), roundi(bet_chance_was * 100.0)])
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
	_mimic(index, also)
	board.clear()
	Run.add_boon(card.id)
	for twin in also:
		if Run.boons.get(twin.id, 0) < twin.max_stacks:
			Run.add_boon(twin.id)
	if also:
		_burst(card.tier)
	_settle()
	return card


## 흉내쟁이: 남은 장 가운데 가장 좋은 것이 다음 뽑기에 따라온다.
func _mimic(index: int, also: Array[BoonData]) -> void:
	mimicked = &""
	if not has(&"f_mirror") or Run.rng.randf() >= Fate.MIMIC:
		return
	var best: BoonData = null
	for i in board.size() - extra:
		if i != index and not also.has(board[i]) and (best == null or board[i].tier > best.tier):
			best = board[i]
	if best:
		mimicked = best.id
		kept.append(best.id)


## 여러 장을 한꺼번에 가졌다.
func _burst(tier: int) -> void:
	tally.jackpots += 1
	_remember(tier, "%s 잭팟" % BoonData.TIER_NAMES[tier])
	if has(&"f_double"):
		free += 1
	hit_jackpot.emit(tier)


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
	_burst(cards[0].tier)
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
	var made := Fate.forge(ids, Run.boons, effects, who, Run.rng, luck, sum(&"leap"))
	tally.forges += 1
	spared = &""
	if has(&"f_recycle") and Run.rng.randf() < Fate.SPARE:
		spared = ids[Run.rng.randi() % ids.size()]
		Run.add_boon(spared)
	if made:
		if made.tier > Database.boon(ids[0]).tier + 1:
			tally.leaps += 1
			_remember(made.tier, "합성이 두 등급을 뛰어 %s 되었다" % UiStyle.particle(made.display_name, "이", "가"))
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


## 살아 있는 카드: 가장 낮은 등급의 증강 하나가 한 등급 위의 것으로 자란다. [옛것, 새것], 자랄 것이 없으면 빈 목록.
func ripen(effects: Dictionary, who: StringName) -> Array[BoonData]:
	var young: Array[BoonData] = []
	for id in Run.boons:
		var boon := Database.boon(id)
		if boon.tier < BoonData.Tier.MYTHIC and (young.is_empty() or boon.tier <= young[0].tier):
			if young and boon.tier < young[0].tier:
				young.clear()
			young.append(boon)
	if young.is_empty():
		return []
	var old := young[Run.rng.randi() % young.size()]
	var left := Run.boons.duplicate()
	left[old.id] -= 1
	if left[old.id] == 0:
		left.erase(old.id)
	var next := Fate.raised(old, left, effects, who, Run.rng, 1)
	if next == old:
		return []
	Run.drop_boon(old.id)
	Run.add_boon(next.id)
	tally.best = maxi(tally.best, next.tier)
	_settle()
	return [old, next]


## 동료가 떠났다. 둘일 때만 뜻이 있는 증강은 같은 등급의 다른 것으로 바꿔 준다. 바꾼 장수를 돌려준다.
func part(effects: Dictionary, who: StringName) -> int:
	var swapped := 0
	for id: StringName in Run.boons.keys():
		if Database.boon(id).asks != &"pair":
			continue
		var count: int = Run.boons[id]
		Run.boons.erase(id)
		for i in count:
			var other := _instead(id, effects, who)
			if other:
				Run.boons[other.id] = Run.boons.get(other.id, 0) + 1
			swapped += 1
	for i in kept.size():
		if Database.boon(kept[i]).asks == &"pair":
			kept[i] = _instead(kept[i], effects, who).id
			swapped += 1
	for i in board.size():
		if board[i].asks == &"pair":
			board[i] = _instead(board[i].id, effects, who)
			swapped += 1
	if swapped:
		Run.boons_changed.emit()
		Events.toast.emit("둘이서 쓰던 증강 %d장이 다른 증강으로 바뀌었다" % swapped, preload("res://assets/icons/two-shadows.svg"), UiStyle.GOLD_BRIGHT)
		parted.emit()
		_settle()
	return swapped


func _instead(id: StringName, effects: Dictionary, who: StringName) -> BoonData:
	var tier := Database.boon(id).tier
	while tier >= 0:
		var list := Fate.pool(Run.boons, effects, who, board).filter(func(b: BoonData) -> bool: return b.tier == tier and b.asks != &"pair")
		if list:
			return list[Run.rng.randi() % list.size()]
		tier -= 1
	return Database.boon(&"might")


func widen(by: int) -> void:
	if not tight:
		room = maxi(room, mini(room + by, top))
	changed.emit()


func _settle() -> void:
	_told = souls >= cost_at(paid)
	changed.emit()
