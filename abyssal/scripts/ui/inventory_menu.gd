class_name InventoryMenu
extends TabMenu
## 모험가 창: 장비, 능력, 스킬, 빌드, 외형.

var player: Player


func _init() -> void:
	super()
	title = "모험가"


func _tabs() -> Array:
	return [["장비", _gear], ["능력", _stats], ["스킬", _skills], ["빌드", _builds], ["외형", _looks]]


func _gear(host: Control) -> void:
	host.add_child(EquipPage.create(self, player))


func _looks(host: Control) -> void:
	host.add_child(LooksPage.create(self, player))


func show_detail(item: Dictionary, worn: bool) -> void:
	(body.get_node("Row") as EquipPage).show_detail(item, worn)


# --- 능력 ---

func _stats(_host: Control) -> void:
	var row := columns()
	var data := player.class_data
	var left := UiStyle.card(row, Vector2(430, 0))
	var model := ModelPreview.create(Vector2(390, 460))
	left.add_child(model)
	model.present(data, Profile.equipped, Profile.looks_of(data.id))
	left.add_child(UiStyle.label(data.display_name, UiStyle.HEAD_FONT, 32, UiStyle.GOLD))
	left.add_child(UiStyle.label(data.playstyle, UiStyle.BODY_FONT, UiStyle.SIZE_BODY, data.power_color))
	var rank := Profile.mastery_level()
	var span := Profile.mastery_progress()
	left.add_child(UiStyle.label("숙련도 %d    %d / %d" % [rank, span.x, span.y], UiStyle.BODY_FONT, UiStyle.SIZE_BODY))
	var bar := UiStyle.bar(span.x, span.y, data.power_color, Vector2(380, 10))
	left.add_child(bar)
	left.add_child(UiStyle.label("단계마다 최대 체력 +4, 공격력 +0.5", UiStyle.BODY_FONT, UiStyle.SIZE_NOTE, UiStyle.TEXT_DIM))
	var middle := UiStyle.card(row, Vector2(500, 0))
	middle.add_child(UiStyle.heading("능력치"))
	var sources := _sources()
	for line: Array in player.stat_table():
		var entry_row := UiStyle.row(middle)
		entry_row.add_child(UiStyle.text(line[0], UiStyle.TEXT_DIM))
		var bonus: float = sources.get(line[2], 0.0)
		if absf(bonus) > 0.004:
			entry_row.add_child(UiStyle.label("장비 " + Stats.signed(line[2], bonus), UiStyle.BODY_FONT, UiStyle.SIZE_NOTE, Color(0.6, 0.8, 1.0)))
		var value := UiStyle.label(line[1], UiStyle.HEAD_FONT, 22)
		value.custom_minimum_size.x = 96
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		entry_row.add_child(value)
	middle.add_child(UiStyle.gap(4))
	middle.add_child(UiStyle.heading("고유 자원  " + data.power_name, data.power_color))
	middle.add_child(UiStyle.text(Controls.hint(data.power_note), UiStyle.TEXT, 17))
	var right := UiStyle.card(row, Vector2(570, 0))
	if Run.active:
		right.add_child(UiStyle.heading("이번 탐험"))
		var inner := UiStyle.scroll(right, Vector2(530, 640))
		_run_notes(inner)
	else:
		right.add_child(UiStyle.heading("최근 탐험"))
		history_list(UiStyle.scroll(right, Vector2(530, 640)))


## 장비에서 오는 능력치 합.
func _sources() -> Dictionary:
	var total := {}
	for slot: String in Profile.equipped:
		Stats.merge(total, ItemFactory.mods(Profile.equipped[slot]))
	Stats.merge(total, SetData.mods_of(Profile.equipped))
	return total


func _run_notes(box: VBoxContainer) -> void:
	for slot: String in Profile.equipped:
		if Profile.equipped[slot].effect:
			entry(box, ItemFactory.data(Profile.equipped[slot]).icon, ItemFactory.color(Profile.equipped[slot]), ItemFactory.title(Profile.equipped[slot]), "", ItemFactory.effect_text(Profile.equipped[slot]), 40)
	var found := SetData.count(Profile.equipped)
	for kit in SetData.ordered():
		if found.get(kit.id, 0) >= SetData.SMALL:
			var full: bool = found[kit.id] >= SetData.FULL
			entry(box, kit.icon, kit.color(), kit.display_name, "%d부위" % (SetData.FULL if full else SetData.SMALL), kit.text(SetData.SMALL) + ("\n" + kit.text(SetData.FULL) if full else ""), 40)
	for pact in Run.pacts:
		var parts: PackedStringArray = []
		for stat: String in pact.mods:
			parts.append(Stats.describe(stat, pact.mods[stat]))
		entry(box, preload("res://assets/icons/uncertainty.svg"), Color(0.85, 0.6, 1.0), pact.name, "사건", ", ".join(parts), 40)
	for id in Run.boons:
		_boon(box, Database.boon(id))
	if box.get_child_count() == 0:
		box.add_child(UiStyle.text("아직 얻은 증강이 없다. 적의 혼을 모아 뽑을 수 있다.", UiStyle.TEXT_DIM))


func _boon(box: Node, boon: BoonData) -> void:
	var parts: PackedStringArray = [boon.description] if boon.description else []
	for stat in boon.mods:
		parts.append(Stats.describe(stat, boon.mods[stat]))
	var have: int = Run.boons.get(boon.id, 0)
	entry(box, boon.icon, boon.color(), boon.display_name, BoonData.TIER_NAMES[boon.tier] + ("  ×%d" % have if have > 1 else ""), ", ".join(parts), 40)


static func history_list(box: VBoxContainer) -> void:
	if Profile.history.is_empty():
		box.add_child(UiStyle.text("아직 탐험 기록이 없다.", UiStyle.TEXT_DIM))
	for run in Profile.history:
		var region := Database.region(run.region)
		var data := Database.player_class(run["class"])
		if region == null or data == null:
			continue
		entry(box, region.icon, region.accent if run.victory else UiStyle.TEXT_DIM, "%s  %s" % [region.display_name, "물결 %d" % run.get("wave", 0) if run.region == String(Run.ENDLESS) else ("끝까지 내려갔다" if run.victory else "%d걸음" % run.get("wave", 0)) + (Night.title(run.get("night", 0)).insert(0, "  · ") if run.get("night", 0) else "") if run.region == String(Run.DESCENT) else ("돌파" if run.victory else "실패") + ("" if run.get("difficulty", 1) == 1 else "  · " + String(Run.DIFFICULTIES[run.difficulty].name))], data.display_name,
			"Lv.%d   %d분 %02d초   처치 %d   금화 +%d" % [run.level, run.time / 60, run.time % 60, run.kills, run.gold], 44)


# --- 스킬 ---

func _skills(_host: Control) -> void:
	var data := player.class_data
	var row := columns()
	for i in data.skills.size():
		var skill := data.skills[i]
		var open := not Run.active or player.skill_unlocked(i)
		var rank: int = player.skill_ranks.get(skill.id, 0)
		var box := UiStyle.card(row, Vector2(375, 0), data.power_color.darkened(0.3) if open else UiStyle.GOLD_DIM)
		box.add_child(UiStyle.icon(skill.icon, 92, data.power_color if open else UiStyle.TEXT_DIM))
		box.add_child(UiStyle.label(skill.display_name, UiStyle.HEAD_FONT, 26, UiStyle.GOLD))
		box.add_child(UiStyle.label("%s    강화 %d단계" % ["Lv.%d에 열린다" % skill.unlock_level if skill.unlock_level > 1 and not (Run.active and open) else "사용 가능", rank], UiStyle.BODY_FONT, UiStyle.SIZE_NOTE, UiStyle.TEXT_DIM))
		box.add_child(UiStyle.text(skill.description, UiStyle.TEXT, 18))
		var facts: PackedStringArray = ["재사용  %.1f초" % (player.skill_cooldown(i) if Run.active else skill.cooldown)]
		if skill.attack:
			facts.append("피해  공격력의 %d%%" % roundi(skill.scaled_attack(rank).damage_mult * 100.0))
		if skill.stamina_cost > 0.0:
			facts.append("기력  %d" % skill.stamina_cost)
		if skill.resource_cost > 0.0:
			facts.append("%s  %d" % [data.power_name, skill.resource_cost])
		if skill.health_cost > 0.0:
			facts.append("체력  %d%%" % roundi(skill.health_cost * 100.0))
		box.add_child(UiStyle.text("\n".join(facts), Color(0.65, 0.8, 1.0), 17))
		box.add_child(UiStyle.text("강화 1단계마다 피해 +%d%%, 재사용 -%d%%" % [SkillData.RANK_POWER * 100, SkillData.RANK_COOLDOWN * 100], UiStyle.TEXT_DIM, UiStyle.SIZE_NOTE))
		var links := _builds_with(skill)
		if links:
			box.add_child(UiStyle.text("어울리는 빌드", UiStyle.GOLD, 18, UiStyle.HEAD_FONT))
			for build in links:
				entry(box, build.icon, data.power_color, build.display_name, "%d / %d" % [build.count(Run.boons), BuildData.THRESHOLD] if Run.active else "", "", 34)


## 이 스킬의 강화 능력이 속한 빌드.
func _builds_with(skill: SkillData) -> Array[BuildData]:
	var tags := {}
	for boon: BoonData in Database.table("boons").values():
		if boon.skill == skill.id:
			for tag in boon.tags:
				tags[tag] = true
	return player.class_data.builds.filter(func(b: BuildData) -> bool: return tags.has(b.id))


# --- 빌드 ---

func _builds(_host: Control) -> void:
	var data := player.class_data
	var stack := UiStyle.column(body, 0, 12)
	var fused := UiStyle.row(stack, 14)
	for fusion in FusionData.of(data.id):
		var have := fusion.progress(Run.boons) if Run.active else 0
		var on := have >= FusionData.NEED * 2
		var box := UiStyle.card(fused, Vector2(506, 0), fusion.color if on else UiStyle.GOLD_DIM)
		entry(box, fusion.icon, fusion.color, "융합  " + fusion.display_name, "발동 중" if on else fusion.recipe() if not have else "%d / %d    %s" % [have, FusionData.NEED * 2, fusion.recipe()], fusion.description, 52)
	var row := UiStyle.row(stack, 14)
	for build in data.builds:
		var have := build.count(Run.boons) if Run.active else 0
		var on := have >= BuildData.THRESHOLD
		var box := UiStyle.card(row, Vector2(506, 0), data.power_color if on else UiStyle.GOLD_DIM)
		entry(box, build.icon, data.power_color, build.display_name, build.state_text(Run.boons) if Run.active else "", build.description, 52)
		box.add_child(UiStyle.bar(have, BuildData.THRESHOLD if not on else BuildData.MASTERY, data.power_color, Vector2(460, 8)))
		box.add_child(UiStyle.text("%d개  %s\n%d개  %s" % [BuildData.THRESHOLD, build.bonus_text(), BuildData.MASTERY, build.bonus_text(2)], data.power_color if on else UiStyle.TEXT, 16))
		var list := UiStyle.scroll(box, Vector2(466, 330))
		var members := Database.table("boons").values().filter(func(b: BoonData) -> bool:
			return b.tags.has(build.id) and not b.relic and (b.classes.is_empty() or b.classes.has(data.id)))
		members.sort_custom(func(a: BoonData, b: BoonData) -> bool: return Run.boons.has(a.id) and not Run.boons.has(b.id) if Run.boons.has(a.id) != Run.boons.has(b.id) else a.tier < b.tier if a.tier != b.tier else a.display_name < b.display_name)
		for boon: BoonData in members:
			var owned := Run.active and Run.boons.has(boon.id)
			var line := UiStyle.column(list)
			line.modulate = Color.WHITE if owned or not Run.active else Color(1, 1, 1, 0.5)
			_boon(line, boon)
