extends Node
## 만 판 모의: 실제 증강 자료와 게임이 쓰는 규칙(Fate) 그대로, 사람의 버릇 넷으로 뽑아 본다.
## RUNS=판 수, CLASS=직업, SOULS=한 판에 얻는 혼, FIGHTS=싸움 수
## 힘은 등급의 값과 깨어난 시너지의 합으로 어림한 것이다. 실제 세기는 봇 시험이 잰다.

const POWER: Array[float] = [1.0, 1.7, 2.8, 5.0, 9.0]
const HABITS := ["그냥 뽑는다", "운부터 키운다", "늘 건다", "색을 쫓는다", "셈해서 한다"]


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.has_environment(key) else fallback


func _ready() -> void:
	var runs := int(_env("RUNS", "300"))
	var who := StringName(_env("CLASS", "knight"))
	var souls := float(_env("SOULS", "3200"))
	var fights := int(_env("FIGHTS", "19"))
	print("%s  혼 %d  싸움 %d  %d판" % [who, souls, fights, runs])
	for habit in HABITS.size():
		var rows := []
		for i in runs:
			rows.append(_run(habit, who, souls, fights, i * 7919 + habit))
		_report(HABITS[habit], rows)
	get_tree().quit()


func _run(habit: int, who: StringName, total: float, fights: int, run_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed
	var data := Database.player_class(who)
	var fusions := FusionData.of(who)
	var owned := {}
	var souls := 0
	var luck := 0
	var done := 0
	var dry := 0
	var dice := 2
	var out := {"draws": 0, "jackpots": 0, "merges": 0, "bets": 0, "won": 0, "redraws": 0, "first": -1, "sure": 0, "leaps": 0}
	# 뒤로 갈수록 많이 얻는다: 마지막 싸움이 첫 싸움의 두 배 반.
	var share := 0.0
	for i in fights:
		share += 1.0 + 1.5 * i / (fights - 1.0)
	for fight in fights:
		souls += roundi(total * (1.0 + 1.5 * fight / (fights - 1.0)) / share)
		var room := Fate.ROOM + (2 if fight >= fights / 3 else 0) + (2 if fight >= fights * 2 / 3 else 0)
		while true:
			if _wants_luck(habit, luck, done, fight, fights) and luck < Fate.LUCK_MAX:
				if souls < Fate.luck_cost(luck):
					break
				souls -= Fate.luck_cost(luck)
				luck += 1
				continue
			if souls < Fate.draw_cost(done):
				break
			souls -= Fate.draw_cost(done)
			var effects := _effects(owned)
			var cards := Fate.deal(owned, effects, who, rng, luck, dry >= Fate.PITY)
			out.sure += int(dry >= Fate.PITY)
			dry = 0 if cards.any(func(b: BoonData) -> bool: return b.tier >= 3) else dry + 1
			done += 1
			out.draws += 1
			# 두 장이 같은 색이면 남은 한 장을 다시 굴린다.
			var times := 0
			while habit in [3, 4] and not Fate.is_jackpot(cards) and cards.size() == 3:
				var odd := _odd(cards)
				if odd < 0:
					break
				var tier := cards[(odd + 1) % 3].tier
				var price := 0 if dice > 0 else Fate.redraw_cost(Fate.draw_cost(done - 1), times)
				if habit == 4 and price > 0 and (Fate.jackpot_chance(tier, luck) * (POWER[tier] * 2.0) < price / 14.0):
					break
				if price > souls or times >= 4:
					break
				if dice > 0:
					dice -= 1
				else:
					souls -= price
				times += 1
				out.redraws += 1
				var rest: Array[BoonData] = cards.duplicate()
				var next := Fate.roll(Fate.pool(owned, effects, who, rest), owned, Fate.odds(luck), rng)
				if next:
					cards[odd] = next
			if Fate.is_jackpot(cards):
				out.jackpots += 1
				if out.first < 0:
					out.first = done
				for card in cards:
					_take(owned, card)
			elif cards:
				var card := _best(cards, owned, data, fusions)
				while card and card.tier < 4 and (habit == 2 and card.tier < 3 or habit == 4 and card.tier <= 1):
					out.bets += 1
					var next := Fate.gamble(card, owned, effects, who, rng, luck, cards)
					if next == null:
						souls += Fate.shard(card.tier)
						card = null
					else:
						out.won += 1
						card = next
						if habit == 4:
							break
				if card:
					_take(owned, card)
			while Fate.units(owned) > room or habit in [2, 4] and Fate.units(owned) > room - 2:
				var three := Fate.suggest(owned, data.builds, fusions)
				if three.is_empty():
					if Fate.units(owned) <= room:
						break
					var worst: StringName = owned.keys().reduce(func(a: StringName, b: StringName) -> StringName: return a if Database.boon(a).tier <= Database.boon(b).tier else b)
					souls += Fate.WORTH[Database.boon(worst).tier]
					_drop(owned, worst)
					continue
				var was := Database.boon(three[0]).tier
				for id in three:
					_drop(owned, id)
				var made := Fate.forge(three, owned, _effects(owned), who, rng, luck)
				if made:
					_take(owned, made)
					out.leaps += int(made.tier > was + 1)
				out.merges += 1
	out.tiers = [0, 0, 0, 0, 0]
	out.power = 0.0
	for id: StringName in owned:
		var boon := Database.boon(id)
		out.tiers[boon.tier] += owned[id]
		out.power += POWER[boon.tier] * owned[id]
	out.builds = 0
	for build in data.builds:
		out.builds += build.rank(owned)
	out.fusions = fusions.filter(func(f: FusionData) -> bool: return f.is_awake(owned)).size()
	out.power += 3.0 * out.builds + 3.0 * out.fusions
	out.luck = luck
	return out


func _wants_luck(habit: int, luck: int, done: int, fight: int, fights: int) -> bool:
	match habit:
		1: return luck < 6
		4: return luck < 5 and done >= 2 + luck * 2 and fight < fights * 2 / 3
	return luck < done / 6


func _odd(cards: Array[BoonData]) -> int:
	for i in 3:
		if cards[(i + 1) % 3].tier == cards[(i + 2) % 3].tier:
			return i
	return -1


func _effects(owned: Dictionary) -> Dictionary:
	var found := {}
	for id: StringName in owned:
		if Database.boon(id).effect:
			found[Database.boon(id).effect] = 1
	return found


func _take(owned: Dictionary, card: BoonData) -> void:
	owned[card.id] = owned.get(card.id, 0) + 1


func _drop(owned: Dictionary, id: StringName) -> void:
	owned[id] -= 1
	if owned[id] == 0:
		owned.erase(id)


func _best(cards: Array[BoonData], owned: Dictionary, data: ClassData, fusions: Array[FusionData]) -> BoonData:
	var top := cards[0]
	var high := -1.0
	for card in cards:
		var after := owned.duplicate()
		_take(after, card)
		var score := POWER[card.tier]
		for build in data.builds:
			score += (build.rank(after) - build.rank(owned)) * 3.0 + (0.4 if build.count(after) > build.count(owned) else 0.0)
		for fusion in fusions:
			score += 3.0 if fusion.is_awake(after) and not fusion.is_awake(owned) else 0.0
		if score > high:
			high = score
			top = card
	return top


func _report(title: String, rows: Array) -> void:
	var at := func(key: String, part: float) -> float:
		var list := rows.map(func(r: Dictionary) -> float: return r[key])
		list.sort()
		return list[int(part * (list.size() - 1))]
	var mean := func(key: String) -> float: return rows.reduce(func(sum: float, r: Dictionary) -> float: return sum + r[key], 0.0) / rows.size()
	var share := func(ask: Callable) -> int: return roundi(100.0 * rows.filter(ask).size() / rows.size())
	var tiers := [0.0, 0.0, 0.0, 0.0, 0.0]
	for row: Dictionary in rows:
		for t in 5:
			tiers[t] += row.tiers[t] / float(rows.size())
	print("%-10s 힘 %5.1f (하위5%% %4.1f 상위5%% %5.1f 최고 %5.1f) 뽑기 %4.1f 잭팟 %3.1f(없는 판 %d%% 첫 %d번째) 합성 %4.1f 걸기 %4.1f/%4.1f 다시 %3.1f 운 %3.1f 천장 %3.2f 시너지 %3.1f 융합 %3.1f | %s | 신화≥1 %d%% ≥3 %d%%" % [title, at.call("power", 0.5), at.call("power", 0.05), at.call("power", 0.95), at.call("power", 1.0), mean.call("draws"), mean.call("jackpots"), share.call(func(r: Dictionary) -> bool: return r.jackpots == 0), at.call("first", 0.5), mean.call("merges"), mean.call("won"), mean.call("bets"), mean.call("redraws"), mean.call("luck"), mean.call("sure"), mean.call("builds"), mean.call("fusions"), " ".join(tiers.map(func(v: float) -> String: return "%.1f" % v)), share.call(func(r: Dictionary) -> bool: return r.tiers[4] >= 1), share.call(func(r: Dictionary) -> bool: return r.tiers[4] >= 3)])
