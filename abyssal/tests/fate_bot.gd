class_name FateBot
## 뽑기판 앞의 자동 플레이. 사람이 누르는 것과 같은 단추만 누른다. 부를 때마다 한 번씩 누른다.
## 버릇: 색 둘이 맞으면 한 번쯤 쫓고, 낮은 등급은 한 번 걸고, 뽑기 넷마다 운을 하나 키운다.


static func step(menu: DrawMenu) -> void:
	var fate := Run.fortune
	if menu.betting:
		return
	if menu._dealing:
		menu.hurry()
	elif menu.page == DrawMenu.Page.FORGE:
		_forge(menu, fate)
	elif menu.cards:
		_choose(menu, fate)
	elif fate.crowded():
		menu.open_forge()
	elif fate.can_raise() and fate.luck < fate.paid / 4:
		menu.raise_luck()
	elif fate.can_draw():
		menu.draw()
	else:
		menu.close()


static func _choose(menu: DrawMenu, fate: Fortune) -> void:
	if fate.is_jackpot():
		menu.take_all()
		return
	if menu.picked >= 0:
		if fate.can_bet(menu.picked) and fate.board[menu.picked].tier == BoonData.Tier.COMMON and fate.extra < fate.board.size():
			menu.bet()
		else:
			menu.take()
		return
	if fate.blind:
		menu.pick(0)
		return
	var odd := _odd(fate) if fate.jackpots else -1
	if odd >= 0 and (fate.free_rolls() > 0 or fate.tries < 1) and fate.can_redraw(odd):
		menu.pick(odd)
		menu.redraw()
		return
	var top := best(fate.board, menu._class_data)
	# 둘째로 좋은 장이 아까우면 맡긴다. 둘이면 친구에게 넘긴다.
	var second := -1
	for i in fate.board.size():
		if i != top and fate.can_keep(i) and fate.board[i].tier >= (BoonData.Tier.UNCOMMON if Coop.can_gift(fate.board[i]) else BoonData.Tier.RARE) and (second < 0 or fate.board[i].tier > fate.board[second].tier):
			second = i
	if second >= 0:
		menu.pick(second)
		menu.keep()
		return
	menu.pick(top)


static func _forge(menu: DrawMenu, fate: Fortune) -> void:
	if not fate.crowded():
		menu.close_forge()
	elif fate.can_forge(menu.chosen):
		menu.forge()
	else:
		if fate.merge:
			menu.suggest()
		menu.chosen = menu.chosen if fate.merge else ([] as Array[StringName])
		if menu.chosen.is_empty():
			var low: StringName = Run.boons.keys().reduce(func(a: StringName, b: StringName) -> StringName: return a if Database.boon(a).tier <= Database.boon(b).tier else b)
			menu.toggle(low)
			menu.melt()


## 두 장이 같은 색일 때 남은 한 장의 자리.
static func _odd(fate: Fortune) -> int:
	var fresh := fate.fresh()
	if fresh.size() < 3:
		return -1
	for i in 3:
		if fresh[(i + 1) % 3].tier == fresh[(i + 2) % 3].tier:
			return i
	return -1


## 등급이 높은 것, 그리고 모으던 시너지를 잇는 것.
static func best(cards: Array[BoonData], data: ClassData) -> int:
	var top := 0
	var high := -1.0
	for i in cards.size():
		var after := Run.boons.duplicate()
		after[cards[i].id] = after.get(cards[i].id, 0) + 1
		var score := cards[i].tier * 1.4
		for build in data.lines():
			score += (build.rank(after) - build.rank(Run.boons)) * 2.0 + (0.7 if build.count(after) > build.count(Run.boons) else 0.0)
		for fusion in FusionData.of(data.id):
			score += 2.0 if fusion.is_awake(after) and not fusion.is_awake(Run.boons) else 0.0
		if score > high:
			high = score
			top = i
	return top
