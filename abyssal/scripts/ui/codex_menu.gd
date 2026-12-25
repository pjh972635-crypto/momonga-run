class_name CodexMenu
extends TabMenu
## 도감: 의뢰, 패첩, 이야기, 지역, 몬스터, 장비 세트, 유물, 기록 조각, 최근 탐험.

const UNKNOWN := preload("res://assets/icons/uncertainty.svg")
const RANKS := {EnemyData.Rank.ELITE: "정예", EnemyData.Rank.MINIBOSS: "중간 보스", EnemyData.Rank.BOSS: "지역 보스", EnemyData.Rank.FINAL_BOSS: "최종 보스"}
const GROUP_ICONS := {"fate": preload("res://assets/icons/clover.svg"), "journey": preload("res://assets/icons/boot-prints.svg"), "battle": preload("res://assets/icons/crossed-swords.svg"), "collect": preload("res://assets/icons/gems.svg"), "region": preload("res://assets/icons/magic-gate.svg"), "endless": preload("res://assets/icons/infinity.svg")}
## 이만큼 잡으면 몬스터의 자세한 정보가 열린다.
const STUDY := 10
const SIDE := 330.0

## 보고 있던 지역과 의뢰 갈래는 창을 닫아도 남는다.
static var place := &"crypt"
static var group := "fate"
static var chapter := "prologue"
static var kit := &"crypt"
## 보고 있던 카드 묶음과 카드. 묶음이 비어 있으면 지금 직업의 것
static var bundle := &""
static var picked := ""
const DESTINY := &"destiny"


func _init() -> void:
	super()
	title = "도감"


func _tabs() -> Array:
	var ready_count := AchievementData.waiting()
	return [["의뢰" + (" (%d)" % ready_count if ready_count else ""), _quests], ["패첩", _cards], ["이야기", _story], ["지역", _regions], ["몬스터", _enemies], ["장비 세트", _sets], ["유물", _relics], ["기록 조각", _pages], ["탐험 기록", _history]]


## 왼쪽 목록에서 하나를 고르고 오른쪽에서 자세히 보는 틀. 오른쪽 칸을 돌려준다.
func _side_list(entries: Array, accent := UiStyle.GOLD_DIM, tall := 74.0) -> VBoxContainer:
	var row := columns(18)
	var side := UiStyle.card(row, Vector2(SIDE, 0))
	side.get_parent().size_flags_horizontal = Control.SIZE_FILL
	side.add_theme_constant_override(&"separation", 8)
	# 다 들어가지 않으면 목록만 따로 굴린다. 고른 줄이 언제나 보인다.
	var view: ScrollContainer
	if entries.size() * (tall + 8.0) > BODY.y - 40.0:
		side = UiStyle.scroll(side, Vector2(SIDE - 26, BODY.y - 40.0))
		side.add_theme_constant_override(&"separation", 8)
		view = side.get_parent()
	for one: Dictionary in entries:
		var button := UiStyle.chip("", func() -> void:
			one.pick.call()
			refresh.call_deferred(), SIDE - 40)
		button.custom_minimum_size.y = tall
		UiStyle.select(button, one.on)
		if view and one.on:
			_show_line.call_deferred(view, button)
		side.add_child(button)
		var line := UiStyle.row(button, 12)
		# 줄이 많으면 낮은 칸에 한 줄로 적는다.
		var slim := tall < 60.0
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7 if slim else 12)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(UiStyle.icon(one.icon, 34 if slim else 42, one.color))
		var names := UiStyle.column(line, 0, 2)
		names.alignment = BoxContainer.ALIGNMENT_CENTER
		names.mouse_filter = Control.MOUSE_FILTER_IGNORE
		names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		names.add_child(UiStyle.text(one.name, UiStyle.GOLD_BRIGHT if one.on else UiStyle.TEXT, 19, UiStyle.HEAD_FONT))
		var note := UiStyle.text(one.note + (" " if slim else ""), UiStyle.GOOD if one.get("hot", false) else UiStyle.TEXT_DIM, 15)
		if slim:
			note.autowrap_mode = TextServer.AUTOWRAP_OFF
			note.size_flags_horizontal = Control.SIZE_SHRINK_END
		(line if slim else names).add_child(note)
	return UiStyle.card(row, Vector2(BODY.x - SIDE - 18, 0), accent)


## 크기가 잡힌 다음에 고른 줄까지 굴린다.
func _show_line(view: ScrollContainer, line: Control) -> void:
	await get_tree().process_frame
	if is_instance_valid(view) and is_instance_valid(line):
		view.ensure_control_visible(line)


func _region_list(note: Callable) -> VBoxContainer:
	var entries := []
	for region in RegionData.ordered():
		var open := region.is_open()
		entries.append({"name": region.display_name if open else "???", "icon": region.icon if open else UNKNOWN, "color": region.accent if open else UiStyle.TEXT_DIM, "on": region.id == place,
			"note": note.call(region) if open else "아직 닫혀 있다", "pick": func() -> void: place = region.id})
	return _side_list(entries, _here().accent.darkened(0.4))


func _here() -> RegionData:
	return Database.region(place)


func _quests(_host: Control) -> void:
	var entries := []
	for key: String in AchievementData.GROUPS:
		var mine := AchievementData.all().filter(func(a: AchievementData) -> bool: return a.group == key)
		var done := mine.filter(func(a: AchievementData) -> bool: return a.is_claimed()).size()
		var ready_count := mine.filter(func(a: AchievementData) -> bool: return a.is_done() and not a.is_claimed()).size()
		entries.append({"name": AchievementData.GROUPS[key], "icon": GROUP_ICONS[key], "color": UiStyle.GOLD, "on": key == group, "hot": ready_count > 0,
			"note": "받을 보상 %d" % ready_count if ready_count else "%d / %d 완료" % [done, mine.size()], "pick": func() -> void: group = key})
	var box := _side_list(entries)
	var head := UiStyle.row(box, 16)
	head.add_child(UiStyle.heading(AchievementData.GROUPS[group]))
	var waiting := AchievementData.all().filter(func(a: AchievementData) -> bool: return a.is_done() and not a.is_claimed())
	var all := UiStyle.chip("모두 받기  %d" % waiting.size(), func() -> void:
		for goal: AchievementData in waiting:
			Profile.claim(goal)
		Sfx.play(&"upgrade", -3.0)
		_buttons[0].text = _tabs()[0][0]
		refresh.call_deferred(), 200)
	all.name = "ClaimAll"
	all.disabled = waiting.is_empty()
	if waiting:
		UiStyle.primary(all)
	head.add_child(all)
	var goals := AchievementData.all().filter(func(a: AchievementData) -> bool: return a.group == group)
	# 받을 보상, 진행 중, 끝난 것 순서로 보여준다.
	var rank := func(a: AchievementData) -> int: return 2 if a.is_claimed() else 0 if a.is_done() else 1
	goals.sort_custom(func(a: AchievementData, b: AchievementData) -> bool: return rank.call(a) < rank.call(b) if rank.call(a) != rank.call(b) else a.order < b.order)
	var grid := _grid(box, 640)
	for goal: AchievementData in goals:
		_quest(UiStyle.column(grid, 590), goal)


## 두 줄로 늘어놓는 굴림 목록.
func _grid(box: Control, height: float) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 36)
	grid.add_theme_constant_override(&"v_separation", 20)
	UiStyle.scroll(box, Vector2(BODY.x - SIDE - 58, height)).add_child(grid)
	return grid


func _quest(list: Control, goal: AchievementData) -> void:
	var claimed := goal.is_claimed()
	var ready_now := goal.is_done() and not claimed
	var box := entry(list, GROUP_ICONS[goal.group], UiStyle.GOLD if goal.is_done() else UiStyle.TEXT_DIM, goal.display_name, "완료" if claimed else "", goal.condition(), 46)
	if claimed:
		box.get_parent().modulate = Color(1, 1, 1, 0.5)
		return
	var line := UiStyle.row(box, 7)
	line.add_child(UiStyle.bar(goal.current(), goal.goal_amount, UiStyle.GOLD, Vector2(200, 9)))
	line.add_child(UiStyle.label("%d/%d" % [mini(goal.current(), goal.goal_amount), goal.goal_amount], UiStyle.BODY_FONT, 16, UiStyle.TEXT_DIM))
	line.add_child(UiStyle.label(goal.reward_text(), UiStyle.BODY_FONT, 16, Color(0.6, 0.85, 1.0)))
	if ready_now:
		box.add_child(UiStyle.chip("보상 받기", func() -> void:
			if Profile.claim(goal):
				Sfx.play(&"upgrade", -3.0)
				_buttons[0].text = _tabs()[0][0]
				refresh.call_deferred(), 180))


## 카드를 모아 보는 쪽. 왼쪽에서 묶음을, 가운데에서 카드를 고르고, 오른쪽에서 크게 본다.
func _cards(_host: Control) -> void:
	if bundle == &"":
		bundle = Profile.class_id
	var entries := []
	var add := func(id: StringName, text: String, icon: Texture2D, color: Color) -> void:
		var pack := CardBook.of(id)
		var have := CardBook.found(pack)
		entries.append({"name": text, "icon": icon, "color": color, "on": id == bundle, "hot": have == pack.size(), "note": "%d / %d" % [have, pack.size()], "pick": func() -> void:
			bundle = id
			picked = ""})
	for data in ClassMenu.ordered():
		add.call(data.id, data.display_name, data.builds[0].icon, data.power_color.lightened(0.15))
	entries.append({"name": "운명", "icon": preload("res://assets/icons/dice.svg"), "color": Color(0.9, 0.92, 1.0), "on": bundle == DESTINY, "hot": Unlocks.fates().size() == Destiny.TABLE.size(), "note": "%d / %d" % [Unlocks.fates().size(), Destiny.TABLE.size()], "pick": func() -> void:
		bundle = DESTINY
		picked = ""})
	add.call(&"common", "모든 직업", GROUP_ICONS.battle, UiStyle.TEXT)
	add.call(&"fate", ClassData.LUCK.display_name, ClassData.LUCK.icon, UiStyle.GOLD)
	add.call(&"pair", "둘이서", preload("res://assets/icons/hearts.svg"), Color(0.6, 0.85, 1.0))
	var box := _side_list(entries, UiStyle.GOLD_DIM, 47.0)
	if bundle == DESTINY:
		_fates(box)
		return
	var whose := Database.player_class(bundle)
	var pack := CardBook.of(bundle)
	var fusions := FusionData.of(bundle) if whose else ([] as Array[FusionData])
	var row := UiStyle.row(box, 26)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override(&"h_separation", 11)
	grid.add_theme_constant_override(&"v_separation", 11)
	var shelf := UiStyle.scroll(row, Vector2(816, 730))
	# 금테의 빛이 굴림 칸의 가장자리에서 잘리지 않게 조금 띄운다.
	var margin := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_top", &"margin_bottom"]:
		margin.add_theme_constant_override(side, 8)
	shelf.add_child(margin)
	margin.add_child(grid)
	var keys := pack.map(func(b: BoonData) -> String: return String(b.id)) + fusions.map(CardBook.fusion_key)
	if not keys.has(picked):
		var known := keys.filter(func(k: String) -> bool: return Profile.cards.has(k))
		picked = known.back() if known else keys[0]
	for boon in pack:
		grid.add_child(SmallCard.make(boon.icon, boon.display_name, boon.color(), CardBook.rim(String(boon.id)), picked == String(boon.id), _look_at.bind(String(boon.id)), not Unlocks.is_open(boon.id)))
	for fusion in fusions:
		grid.add_child(SmallCard.make(fusion.icon, fusion.display_name, fusion.color, CardBook.rim(CardBook.fusion_key(fusion)), picked == CardBook.fusion_key(fusion), _look_at.bind(CardBook.fusion_key(fusion))))
	_card_side(UiStyle.column(row, 380, 10), whose if whose else Database.player_class(Profile.class_id))


## 운명 열둘. 잠긴 것도 무엇을 하는지는 보여 준다. 무엇을 열지 정하는 데 쓴다.
func _fates(box: VBoxContainer) -> void:
	var row := UiStyle.row(box, 26)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override(&"h_separation", 11)
	grid.add_theme_constant_override(&"v_separation", 11)
	UiStyle.scroll(row, Vector2(816, 730)).add_child(grid)
	if not Destiny.TABLE.has(StringName(picked)):
		picked = String(Unlocks.fates()[0])
	for id: StringName in Destiny.TABLE:
		var open := Unlocks.is_open(id)
		var fate: Dictionary = Destiny.TABLE[id]
		grid.add_child(SmallCard.make(fate.icon, fate.name, fate.color, CardBook.Rim.NONE if not open else CardBook.Rim.GOLD if Destiny.wins(id) else CardBook.Rim.SEEN, picked == String(id), _look_at.bind(String(id)), not open))
	var side := UiStyle.column(row, 380, 12)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	var id := StringName(picked)
	var card := DestinyMenu.face(id, Callable())
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.focus_mode = Control.FOCUS_NONE
	side.add_child(card)
	if Unlocks.is_open(id):
		var won := Destiny.wins(id)
		side.add_child(UiStyle.label("이 운명으로 %d번 이겼다" % won if won else "이 운명으로 이기면 금테", UiStyle.BODY_FONT, 18, UiStyle.GOLD if won else UiStyle.TEXT_DIM))
	else:
		card.modulate = Color(0.62, 0.62, 0.68)
		side.add_child(UnlockRow.make(id, 360.0, 17))


func _look_at(key: String) -> void:
	picked = key
	refresh.call_deferred()


## 고른 카드를 크게 보여 주고, 그 카드와 함께한 판을 적는다.
func _card_side(side: VBoxContainer, whose: ClassData) -> void:
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	var every := CardBook.all()
	var rims := [0, 0, 0, 0]
	for boon in every:
		rims[CardBook.rim(String(boon.id))] += 1
	var sum := UiStyle.row(side, 18)
	sum.alignment = BoxContainer.ALIGNMENT_CENTER
	for part: Array in [["모은 카드  %d / %d" % [every.size() - rims[0], every.size()], UiStyle.TEXT], ["은테 %d" % rims[2], CardBook.RIM_COLORS[2]], ["금테 %d" % rims[3], CardBook.RIM_COLORS[3]]]:
		sum.add_child(UiStyle.label(part[0], UiStyle.HEAD_FONT, 20, part[1]))
	side.add_child(UiStyle.rule())
	var known := Profile.cards.has(picked)
	var mine := CardBook.record(picked)
	if picked.begins_with(CardBook.FUSION):
		var fusion: FusionData = Database.table("fusions")[StringName(picked.trim_prefix(CardBook.FUSION))]
		var frame := UiStyle.card(side, Vector2(FateCard.BOX.x, 0), fusion.color.darkened(0.2), Color(fusion.color.r * 0.1, fusion.color.g * 0.1, fusion.color.b * 0.12, 0.97))
		frame.get_parent().size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		frame.add_child(UiStyle.label("융합", UiStyle.HEAD_FONT, 23, fusion.color))
		frame.add_child(UiStyle.icon(fusion.icon if known else UNKNOWN, 110, fusion.color.lightened(0.3)))
		frame.add_child(UiStyle.label(fusion.display_name if known else "???", UiStyle.HEAD_FONT, 28, fusion.color.lightened(0.35)))
		frame.add_child(UiStyle.rule(0.0, fusion.color.darkened(0.4)))
		# 만드는 법은 처음부터 보여 준다. 무엇을 모을지 정하는 데 쓴다.
		for line: String in [fusion.recipe()] + ([fusion.description] if known else []):
			var text := UiStyle.label(line, UiStyle.BODY_FONT, 20)
			text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			frame.add_child(text)
	else:
		var boon := Database.boon(StringName(picked))
		var card := FateCard.make(boon, whose, boon.tier)
		card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		side.add_child(card)
		card.card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.card.focus_mode = Control.FOCUS_NONE
		if known:
			card.flip(true)
	var note := func(text: String, color: Color, size := 18) -> void:
		var line := UiStyle.label(text, UiStyle.BODY_FONT, size, color)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		side.add_child(line)
	# 오늘의 판에서 먼저 가져 본 카드라도 여는 법은 늘 보여 준다.
	if not Unlocks.is_open(StringName(picked)):
		side.add_child(UnlockRow.make(StringName(picked), 360.0, 17))
		if not known:
			return
	if not known:
		note.call("아직 깨워 본 적이 없다" if picked.begins_with(CardBook.FUSION) else "둘이서 내려가야 나온다" if bundle == &"pair" else "아직 가져 본 적이 없다", UiStyle.TEXT_DIM)
		return
	note.call("%d판에서 가졌다%s%s" % [mine.runs, "   ·   %d번 이겼다" % mine.wins if mine.get("wins", 0) else "", "   ·   %d걸음" % mine.best if mine.get("best", 0) else ""], UiStyle.TEXT)
	match CardBook.rim(picked):
		CardBook.Rim.SEEN:
			note.call("은테까지 %d판" % (CardBook.SILVER_RUNS - mine.runs), CardBook.RIM_COLORS[CardBook.Rim.SILVER].darkened(0.2))
		CardBook.Rim.SILVER:
			note.call("이것을 든 채로 끝의 목소리를 이기면 금테", UiStyle.GOLD)
		CardBook.Rim.GOLD:
			note.call("금테", CardBook.RIM_COLORS[CardBook.Rim.GOLD], 22)


func _regions(_host: Control) -> void:
	var box := _region_list(func(r: RegionData) -> String:
		var clears: int = Profile.region_clears.get(String(r.id), 0)
		return "돌파 %d회" % clears if clears else "아직 돌파하지 못했다")
	var region := _here()
	if not region.is_open():
		box.add_child(UiStyle.heading("???"))
		box.add_child(UiStyle.text("%s의 주인을 쓰러뜨리면 길이 열린다." % Database.region(region.unlock_after).display_name, UiStyle.TEXT_DIM))
		return
	var head := UiStyle.row(box, 20)
	head.add_child(UiStyle.icon(region.icon, 92, region.accent))
	var names := UiStyle.column(head, 0, 4)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_child(UiStyle.text(region.display_name, region.accent.lightened(0.25), 32, UiStyle.HEAD_FONT))
	names.add_child(UiStyle.text(region.description, UiStyle.TEXT, 18))
	box.add_child(UiStyle.rule(0.0, region.accent.darkened(0.3)))
	var row := UiStyle.row(box, 40)
	var left := UiStyle.column(row, 560, 12)
	var right := UiStyle.column(row, 600, 10)
	var natives := _natives(region.id)
	var pages := PageData.of_region(region.id)
	var relics := _region_relics(region.id)
	left.add_child(UiStyle.heading("탐사"))
	_progress(left, "돌파", Profile.region_clears.get(String(region.id), 0), 5, region.accent)
	_progress(left, "몬스터", natives.filter(func(e: EnemyData) -> bool: return Profile.codex.has(String(e.id))).size(), natives.size(), region.accent)
	_progress(left, "유물", relics.filter(func(i: ItemData) -> bool: return Profile.relics_found.has(String(i.id))).size(), relics.size(), region.accent)
	_progress(left, "기록 조각", pages.filter(func(p: PageData) -> bool: return Profile.pages.has(String(p.id))).size(), pages.size(), region.accent)
	left.add_child(UiStyle.text("금화 ×%.1f    경험치 ×%.1f    좋은 장비 ×%.1f" % [region.gold_mult, region.xp_mult, 1.0 + region.luck], UiStyle.GOLD, 18))
	var stuff := MaterialData.of_region(region.id)
	if stuff:
		entry(left, stuff.icon, stuff.color, stuff.display_name, "%d개 있음" % Profile.materials.get(String(stuff.id), 0), "각인: " + stuff.imprint_text(), 44)
	right.add_child(UiStyle.heading("이곳에서만 나오는 장비"))
	if not Database.table("items").values().any(func(i: ItemData) -> bool: return i.region == region.id and i.slot != "relic"):
		right.add_child(UiStyle.text("모든 지역에서 나오는 장비만 있다.", UiStyle.TEXT_DIM))
	var view := UiStyle.scroll(right, Vector2(600, 470))
	for item: ItemData in Database.table("items").values():
		if item.region == region.id and item.slot != "relic":
			var parts: PackedStringArray = []
			for stat in item.mods:
				parts.append(Stats.describe(stat, item.mods[stat]))
			var users := "모든 직업" if item.classes.is_empty() else ", ".join(item.classes.map(func(c: StringName) -> String: return Database.player_class(c).display_name))
			entry(view, item.icon, region.accent, item.display_name, users, ", ".join(parts), 42)


func _progress(box: Control, text: String, have: int, all: int, color: Color) -> void:
	var line := UiStyle.row(box)
	line.add_child(UiStyle.text(text, UiStyle.TEXT_DIM, 17))
	line.add_child(UiStyle.bar(have, all, color, Vector2(150, 8)))
	var count := UiStyle.label("%d / %d" % [have, all], UiStyle.BODY_FONT, 17)
	count.custom_minimum_size.x = 66
	line.add_child(count)


func _natives(region: StringName) -> Array[EnemyData]:
	var list: Array[EnemyData] = []
	for data: EnemyData in Database.table("enemies").values():
		if data.region == region:
			list.append(data)
	list.sort_custom(func(a: EnemyData, b: EnemyData) -> bool: return a.xp < b.xp)
	return list


func _region_relics(region: StringName) -> Array[ItemData]:
	var list: Array[ItemData] = []
	for item: ItemData in Database.table("items").values():
		if item.slot == "relic" and item.region == region:
			list.append(item)
	return list


func _enemies(_host: Control) -> void:
	var box := _region_list(func(r: RegionData) -> String:
		var natives := _natives(r.id)
		return "만난 몬스터 %d / %d" % [natives.filter(func(e: EnemyData) -> bool: return Profile.codex.has(String(e.id))).size(), natives.size()])
	var region := _here()
	box.add_child(UiStyle.heading(region.display_name if region.is_open() else "???", region.accent.lightened(0.2)))
	var grid := _grid(box, 660)
	for data in _natives(region.id):
		var kills: int = Profile.codex.get(String(data.id), 0)
		var inner := entry(UiStyle.column(grid, 590), preload("res://assets/icons/horned-skull.svg") if kills else UNKNOWN, region.accent if kills else UiStyle.TEXT_DIM, data.display_name if kills else "???",
			("%s   " % RANKS[data.rank] if RANKS.has(data.rank) else "") + "%d 처치" % kills if kills else "", data.lore if kills else "아직 만나지 못했다.", 46)
		if kills >= STUDY or (kills and data.rank >= EnemyData.Rank.ELITE):
			inner.add_child(UiStyle.text("체력 %d   공격 %d   방어 %d%s" % [data.max_health * region.enemy_health * (region.boss_health if data.rank == EnemyData.Rank.BOSS else 1.0), data.attack_power * region.enemy_attack, data.defense, "   신성에 약함" if data.undead else ""], Color(0.65, 0.8, 1.0), 16))
		elif kills:
			inner.add_child(UiStyle.text("%d마리 더 잡으면 능력치를 알 수 있다." % (STUDY - kills), UiStyle.TEXT_DIM, 15))


## 세트를 골라 지금 직업에게 입혀 본다. 아직 얻지 못한 부위는 이름을 가린다.
func _sets(_host: Control) -> void:
	var entries := []
	for one in SetData.ordered():
		var pieces := one.armor()
		var have := pieces.values().filter(func(i: ItemData) -> bool: return _has_gear(i)).size()
		entries.append({"name": one.display_name, "icon": one.icon, "color": one.color(), "on": one.id == kit, "note": "찾은 방어구 %d / %d" % [have, pieces.size()], "pick": func() -> void: kit = one.id, "hot": have == pieces.size()})
	var chosen: SetData = Database.table("sets")[kit]
	var box := _side_list(entries, chosen.color().darkened(0.45), 60)
	box.add_child(UiStyle.heading(chosen.display_name, chosen.color().lightened(0.25)))
	var row := UiStyle.row(box, 26)
	var worn := {}
	for slot: String in Profile.equipped:
		if slot == "weapon":
			worn[slot] = Profile.equipped[slot]
	var parts := chosen.armor()
	for slot: String in parts:
		worn[slot] = {"base": String(parts[slot].id), "rarity": 4}
	var model := ModelPreview.create(Vector2(480, 600))
	row.add_child(model)
	model.present(Database.player_class(Profile.class_id), worn, {})
	var side := UiStyle.column(row, 520, 14)
	for pieces: int in [SetData.SMALL, SetData.FULL]:
		side.add_child(UiStyle.text("%d부위" % pieces, chosen.color().lightened(0.25), 21, UiStyle.HEAD_FONT))
		side.add_child(UiStyle.text(chosen.text(pieces), UiStyle.TEXT, 19))
	side.add_child(UiStyle.rule())
	for slot: String in ItemFactory.SLOTS:
		if parts.has(slot):
			var item: ItemData = parts[slot]
			var known := _has_gear(item)
			entry(side, item.icon if known else UNKNOWN, chosen.color() if known else UiStyle.TEXT_DIM, item.display_name if known else "???", ItemFactory.SLOT_NAMES[slot], "", 46)
	var home := Database.region(kit)
	side.add_child(UiStyle.text(("%s에서 나온다." % (home.display_name if home.is_open() else "아직 닿지 못한 곳")) + (" 그곳의 무기, 목걸이, 반지도 부위로 센다." if chosen.has_extras() else "") if home else "어느 지역에서나 나온다.", UiStyle.TEXT_DIM, 17))
	side.add_child(UiStyle.text("등급이 오르면 장식이 자란다. 외형을 따로 골라 두었다면 그 부위는 외형이 보인다.", UiStyle.TEXT_DIM, 17))


func _has_gear(item: ItemData) -> bool:
	return Profile.gear_found.has(String(item.id)) or Profile.owns(item.id)


func _relics(host: Control) -> void:
	var box := UiStyle.card(host, BODY)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override(&"h_separation", 24)
	grid.add_theme_constant_override(&"v_separation", 18)
	UiStyle.scroll(box, BODY - Vector2(40, 40)).add_child(grid)
	for region: RegionData in RegionData.ordered():
		for item in _region_relics(region.id):
			var known := Profile.relics_found.has(String(item.id)) or Profile.owns(item.id)
			var cell := UiStyle.column(grid, 480)
			entry(cell, item.icon if known else UNKNOWN, item.tint if known and item.tint != Color.WHITE else region.accent if known else UiStyle.TEXT_DIM, item.display_name if known else "???",
				region.display_name, Database.boon(item.effect).description if known else "보스나 숨겨진 방의 상자에서 나온다.")


## 지금 직업이 겪은 이야기를 다시 읽는다. 던전의 자막은 싸우느라 놓치기 쉽다.
func _story(_host: Control) -> void:
	var story := StoryData.of(Profile.class_id)
	var entries := []
	var chapters := story.chapters()
	if not chapters.any(func(c: Dictionary) -> bool: return c.id == chapter):
		chapter = "prologue"
	var open: Dictionary = {}
	for one in chapters:
		var read: int = one.scenes.filter(func(s: Array) -> bool: return story.is_known(s[0])).size()
		if one.id == chapter:
			open = one
		entries.append({"name": one.name if read else "???", "icon": one.icon if read else UNKNOWN, "color": story.partner_color if read else UiStyle.TEXT_DIM, "on": one.id == chapter,
			"note": "%d / %d" % [read, one.scenes.size()], "pick": func() -> void: chapter = one.id})
	var box := _side_list(entries, story.partner_color.darkened(0.45), 46.0)
	box.add_child(UiStyle.heading("%s의 이야기" % story.hero, story.partner_color.lightened(0.25)))
	var list := UiStyle.scroll(box, Vector2(BODY.x - SIDE - 58, 660))
	list.name = "Story"
	list.add_theme_constant_override(&"separation", 7)
	for scene: Array in open.scenes:
		var known := story.is_known(scene[0])
		list.add_child(UiStyle.text(scene[1] if known else "아직 겪지 않은 이야기", UiStyle.GOLD if known else UiStyle.TEXT_DIM, 22, UiStyle.HEAD_FONT))
		for line in story.lines(scene[0]) if known else []:
			if line.kind == StoryData.CHOICE:
				continue
			var row := UiStyle.row(list, 14)
			var who := UiStyle.text(line.who, line.color, 18)
			who.custom_minimum_size.x = 130
			who.size_flags_horizontal = Control.SIZE_FILL
			row.add_child(who)
			var say := UiStyle.text(line.text, UiStyle.TEXT_DIM if line.kind == StoryData.TELL else UiStyle.TEXT, 18)
			say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			say.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(say)
		list.add_child(UiStyle.rule())


func _pages(_host: Control) -> void:
	var box := _region_list(func(r: RegionData) -> String:
		var pages := PageData.of_region(r.id)
		return "찾은 조각 %d / %d" % [pages.filter(func(p: PageData) -> bool: return Profile.pages.has(String(p.id))).size(), pages.size()])
	box.add_child(UiStyle.heading(_here().display_name if _here().is_open() else "???", _here().accent.lightened(0.2)))
	var list := UiStyle.scroll(box, Vector2(BODY.x - SIDE - 58, 660))
	list.add_theme_constant_override(&"separation", 12)
	for page_data in PageData.of_region(place):
		var found := Profile.pages.has(String(page_data.id))
		list.add_child(UiStyle.text(page_data.title if found else "찾지 못한 조각", UiStyle.GOLD if found else UiStyle.TEXT_DIM, 24, UiStyle.HEAD_FONT))
		list.add_child(UiStyle.text(page_data.text if found else "숨겨진 방, 정예, 사건에서 찾을 수 있다.", UiStyle.TEXT if found else UiStyle.TEXT_DIM, 20))
		list.add_child(UiStyle.rule())


func _history(_host: Control) -> void:
	var row := columns()
	var left := UiStyle.card(row, Vector2(900, 0))
	left.add_child(UiStyle.heading("최근 탐험"))
	InventoryMenu.history_list(UiStyle.scroll(left, Vector2(860, 660)))
	var right := UiStyle.card(row, Vector2(640, 0))
	right.add_child(UiStyle.heading("모든 기록"))
	for line: Array in [["탐험", Profile.runs], ["돌파", Profile.wins], ["처치", Goals.progress(&"kills")], ["특수 정예 처치", Goals.progress(&"specials")], ["완벽 방어·회피", Goals.progress(&"parries")],
			["넘은 보스 시련", Goals.progress(&"trials")], ["맞받아친 공격", Goals.progress(&"counters")], ["숨겨진 방", Goals.progress(&"secrets")], ["겪은 사건", Goals.progress(&"events")], ["피해 없이 이긴 보스전", Goals.progress(&"flawless")], ["장비 강화", Goals.progress(&"upgrades")], ["장비 분해", Goals.progress(&"dismantled")], ["장비 승급", Goals.progress(&"promotions")], ["각인", Goals.progress(&"imprints")], ["최고 물결", Profile.best_wave()]]:
		var entry_row := UiStyle.row(right)
		entry_row.add_child(UiStyle.text(line[0], UiStyle.TEXT_DIM))
		entry_row.add_child(UiStyle.label(str(line[1]), UiStyle.HEAD_FONT, 22))
