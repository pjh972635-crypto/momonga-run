class_name CodexMenu
extends TabMenu
## 도감: 의뢰, 이야기, 지역, 몬스터, 유물, 기록 조각, 최근 탐험.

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


func _init() -> void:
	super()
	title = "도감"


func _tabs() -> Array:
	var ready_count := AchievementData.waiting()
	return [["의뢰" + (" (%d)" % ready_count if ready_count else ""), _quests], ["이야기", _story], ["지역", _regions], ["몬스터", _enemies], ["장비 세트", _sets], ["유물", _relics], ["재료", _materials], ["기록 조각", _pages], ["탐험 기록", _history]]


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


func _materials(host: Control) -> void:
	var box := UiStyle.card(host, BODY)
	box.add_child(UiStyle.text("재료는 그 지역의 적과 상자에서 나온다. 대장간에서 장비의 등급을 올리거나 각인을 새길 때 쓴다.", UiStyle.TEXT_DIM.lightened(0.15), 19))
	box.add_child(UiStyle.rule())
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 40)
	grid.add_theme_constant_override(&"v_separation", 26)
	box.add_child(grid)
	for kind in MaterialData.ordered():
		var inner := entry(UiStyle.column(grid, 760), kind.icon, kind.color, kind.display_name, "%d개" % Profile.materials.get(String(kind.id), 0), kind.lore, 64)
		var region := Database.region(kind.region)
		inner.add_child(UiStyle.text("%s    각인: %s" % [region.display_name if region.is_open() else "???", kind.imprint_text()], kind.color.lightened(0.2), 17))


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
