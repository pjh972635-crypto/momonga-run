class_name CodexMenu
extends TabMenu
## 도감: 의뢰, 지역, 몬스터, 유물, 기록 조각, 최근 탐험.

const UNKNOWN := preload("res://assets/icons/uncertainty.svg")
const RANKS := {EnemyData.Rank.ELITE: "정예", EnemyData.Rank.MINIBOSS: "중간 보스", EnemyData.Rank.BOSS: "지역 보스", EnemyData.Rank.FINAL_BOSS: "최종 보스"}
const GROUP_ICONS := {"journey": preload("res://assets/icons/boot-prints.svg"), "battle": preload("res://assets/icons/crossed-swords.svg"), "collect": preload("res://assets/icons/gems.svg"), "region": preload("res://assets/icons/magic-gate.svg"), "endless": preload("res://assets/icons/infinity.svg")}
## 이만큼 잡으면 몬스터의 자세한 정보가 열린다.
const STUDY := 10


func _init() -> void:
	super()
	title = "도감"


func _tabs() -> Array:
	var ready_count := AchievementData.waiting()
	return [["의뢰" + (" (%d)" % ready_count if ready_count else ""), _quests], ["지역", _regions], ["몬스터", _enemies], ["유물", _relics], ["기록 조각", _pages], ["탐험 기록", _history]]


func _quests(_host: Control) -> void:
	var row := columns(14)
	for group: String in AchievementData.GROUPS:
		var goals := AchievementData.all().filter(func(a: AchievementData) -> bool: return a.group == group)
		var done := goals.filter(func(a: AchievementData) -> bool: return a.is_claimed()).size()
		var box := UiStyle.card(row, Vector2(379, 0))
		box.add_child(UiStyle.heading("%s   %d / %d" % [AchievementData.GROUPS[group], done, goals.size()]))
		var list := UiStyle.scroll(box, Vector2(339, 670))
		# 받을 보상, 진행 중, 끝난 것 순서로 보여준다.
		var rank := func(a: AchievementData) -> int: return 2 if a.is_claimed() else 0 if a.is_done() else 1
		goals.sort_custom(func(a: AchievementData, b: AchievementData) -> bool: return rank.call(a) < rank.call(b) if rank.call(a) != rank.call(b) else a.order < b.order)
		for goal: AchievementData in goals:
			_quest(list, goal)


func _quest(list: Control, goal: AchievementData) -> void:
	var claimed := goal.is_claimed()
	var ready_now := goal.is_done() and not claimed
	var box := entry(list, GROUP_ICONS[goal.group], UiStyle.GOLD if goal.is_done() else UiStyle.TEXT_DIM, goal.display_name, "완료" if claimed else "", goal.condition(), 38)
	if claimed:
		box.get_parent().modulate = Color(1, 1, 1, 0.5)
		return
	var line := UiStyle.row(box, 7)
	line.add_child(UiStyle.bar(goal.current(), goal.goal_amount, UiStyle.GOLD, Vector2(76, 8)))
	line.add_child(UiStyle.label("%d/%d" % [mini(goal.current(), goal.goal_amount), goal.goal_amount], UiStyle.BODY_FONT, 14, UiStyle.TEXT_DIM))
	line.add_child(UiStyle.label(goal.reward_text(), UiStyle.BODY_FONT, 14, Color(0.6, 0.85, 1.0)))
	if ready_now:
		box.add_child(UiStyle.chip("보상 받기", func() -> void:
			if Profile.claim(goal):
				Sfx.play(&"upgrade", -3.0)
				_buttons[0].text = _tabs()[0][0]
				refresh.call_deferred(), 180))


func _regions(_host: Control) -> void:
	var row := columns(14)
	for region in RegionData.ordered():
		var open := region.is_open()
		var box := UiStyle.card(row, Vector2(379, 0), region.accent.darkened(0.4) if open else UiStyle.GOLD_DIM)
		box.add_child(UiStyle.icon(region.icon if open else UNKNOWN, 96, region.accent if open else UiStyle.TEXT_DIM))
		box.add_child(UiStyle.label(region.display_name if open else "???", UiStyle.HEAD_FONT, 28, region.accent.lightened(0.25) if open else UiStyle.TEXT_DIM))
		if not open:
			box.add_child(UiStyle.text("%s의 주인을 쓰러뜨리면 길이 열린다." % Database.region(region.unlock_after).display_name, UiStyle.TEXT_DIM))
			continue
		box.add_child(UiStyle.text(region.description, UiStyle.TEXT, 18))
		var clears: int = Profile.region_clears.get(String(region.id), 0)
		var natives := _natives(region.id)
		var pages := PageData.of_region(region.id)
		var relics := _region_relics(region.id)
		_progress(box, "돌파", clears, 5, region.accent)
		_progress(box, "몬스터", natives.filter(func(e: EnemyData) -> bool: return Profile.codex.has(String(e.id))).size(), natives.size(), region.accent)
		_progress(box, "유물", relics.filter(func(i: ItemData) -> bool: return Profile.relics_found.has(String(i.id))).size(), relics.size(), region.accent)
		_progress(box, "기록 조각", pages.filter(func(p: PageData) -> bool: return Profile.pages.has(String(p.id))).size(), pages.size(), region.accent)
		var gear := Database.table("items").values().filter(func(i: ItemData) -> bool: return i.region == region.id and i.slot != "relic")
		if gear:
			box.add_child(UiStyle.text("이곳에서만 나오는 장비 %d종" % gear.size(), Color(0.65, 0.8, 1.0), 17))
		box.add_child(UiStyle.text("금화 ×%.1f    좋은 장비 ×%.1f" % [region.gold_mult, 1.0 + region.luck], UiStyle.TEXT_DIM, UiStyle.SIZE_NOTE))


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
	var row := columns(14)
	for region in RegionData.ordered():
		var box := UiStyle.card(row, Vector2(379, 0))
		box.add_child(UiStyle.heading(region.display_name, region.accent.lightened(0.2)))
		var list := UiStyle.scroll(box, Vector2(339, 670))
		for data in _natives(region.id):
			var kills: int = Profile.codex.get(String(data.id), 0)
			var note := data.lore if kills else "아직 만나지 못했다."
			var inner := entry(list, preload("res://assets/icons/horned-skull.svg") if kills else UNKNOWN, region.accent if kills else UiStyle.TEXT_DIM, data.display_name if kills else "???", "%d 처치" % kills if kills else "", note, 38)
			if kills >= STUDY or (kills and data.rank >= EnemyData.Rank.ELITE):
				var facts := "%s체력 %d   공격 %d   방어 %d" % [RANKS[data.rank] + "   " if RANKS.has(data.rank) else "", data.max_health * region.enemy_health, data.attack_power * region.enemy_attack, data.defense]
				inner.add_child(UiStyle.text(facts + ("   신성에 약함" if data.undead else ""), Color(0.65, 0.8, 1.0), 15))
			elif kills:
				inner.add_child(UiStyle.text("%d마리 더 잡으면 능력치를 알 수 있다." % (STUDY - kills), UiStyle.TEXT_DIM, 14))


func _relics(host: Control) -> void:
	var box := UiStyle.card(host, BODY)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override(&"h_separation", 24)
	grid.add_theme_constant_override(&"v_separation", 18)
	UiStyle.scroll(box, BODY - Vector2(40, 40)).add_child(grid)
	for region in RegionData.ordered():
		for item in _region_relics(region.id):
			var known := Profile.relics_found.has(String(item.id)) or Profile.owns(item.id)
			var cell := UiStyle.column(grid, 480)
			entry(cell, item.icon if known else UNKNOWN, item.tint if known and item.tint != Color.WHITE else region.accent if known else UiStyle.TEXT_DIM, item.display_name if known else "???",
				region.display_name, Database.boon(item.effect).description if known else "보스나 숨겨진 방의 상자에서 나온다.")


func _pages(_host: Control) -> void:
	var row := columns(14)
	for region in RegionData.ordered():
		var box := UiStyle.card(row, Vector2(379, 0))
		box.add_child(UiStyle.heading(region.display_name, region.accent.lightened(0.2)))
		var list := UiStyle.scroll(box, Vector2(339, 670))
		for page_data in PageData.of_region(region.id):
			var found := Profile.pages.has(String(page_data.id))
			list.add_child(UiStyle.text(page_data.title if found else "찾지 못한 조각", UiStyle.TEXT if found else UiStyle.TEXT_DIM, 21, UiStyle.HEAD_FONT))
			list.add_child(UiStyle.text(page_data.text if found else "숨겨진 방, 정예, 사건에서 찾을 수 있다.", UiStyle.TEXT_DIM.lightened(0.15 if found else 0.0), 17))
			list.add_child(UiStyle.gap(8))


func _history(_host: Control) -> void:
	var row := columns()
	var left := UiStyle.card(row, Vector2(900, 0))
	left.add_child(UiStyle.heading("최근 탐험"))
	InventoryMenu.history_list(UiStyle.scroll(left, Vector2(860, 660)))
	var right := UiStyle.card(row, Vector2(640, 0))
	right.add_child(UiStyle.heading("모든 기록"))
	for line: Array in [["탐험", Profile.runs], ["돌파", Profile.wins], ["처치", Goals.progress(&"kills")], ["특수 정예 처치", Goals.progress(&"specials")], ["완벽 방어·회피", Goals.progress(&"parries")],
			["숨겨진 방", Goals.progress(&"secrets")], ["겪은 사건", Goals.progress(&"events")], ["피해 없이 이긴 보스전", Goals.progress(&"flawless")], ["장비 강화", Goals.progress(&"upgrades")], ["장비 분해", Goals.progress(&"dismantled")]]:
		var entry_row := UiStyle.row(right)
		entry_row.add_child(UiStyle.text(line[0], UiStyle.TEXT_DIM))
		entry_row.add_child(UiStyle.label(str(line[1]), UiStyle.HEAD_FONT, 22))
