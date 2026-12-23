class_name SmithMenu
extends Modal
## 대장간: 장착 중인 장비를 금화로 강화하고, 조각으로 추가 옵션을 다시 굴린다.


func _fill() -> void:
	clear_column()
	column.add_child(UiStyle.label("대장간", UiStyle.HEAD_FONT, UiStyle.SIZE_TITLE, UiStyle.GOLD))
	column.add_child(UiStyle.label("금화 %d        조각 %d" % [Profile.gold, Profile.shards], UiStyle.BODY_FONT, 22))
	column.add_child(UiStyle.label("강화는 전투력을, 다시 굴리기는 등급을 지킨 채 추가 옵션만 바꾼다. 조각은 장비를 분해하면 나온다.", UiStyle.BODY_FONT, 17, UiStyle.TEXT_DIM))
	if Profile.equipped.is_empty():
		column.add_child(UiStyle.label("장착한 장비가 없다.", UiStyle.BODY_FONT, 21, UiStyle.TEXT_DIM))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 16)
	grid.add_theme_constant_override(&"v_separation", 12)
	column.add_child(grid)
	for slot in ItemFactory.SLOTS:
		if Profile.equipped.has(slot):
			_row(grid, Profile.equipped[slot])
	add_button("닫기", close, true)


func _row(grid: Control, item: Dictionary) -> void:
	var box := UiStyle.card(grid, Vector2(800, 118))
	var row := UiStyle.row(box, 16)
	row.add_child(ItemButton.create(item))
	var info := UiStyle.column(row, 330, 0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UiStyle.text(ItemFactory.title(item), ItemFactory.color(item), 21, UiStyle.HEAD_FONT))
	var maxed: bool = item.upgrade >= ItemFactory.MAX_UPGRADE
	var next: Dictionary = item.duplicate()
	next.upgrade += 1
	info.add_child(UiStyle.text("전투력 %.1f" % ItemFactory.score(item) + ("" if maxed else "  →  %.1f" % ItemFactory.score(next)), UiStyle.TEXT, 18))
	var affixes: PackedStringArray = []
	for stat: String in item.affixes:
		affixes.append(Stats.describe(stat, item.affixes[stat]))
	info.add_child(UiStyle.text(", ".join(affixes) if affixes else "추가 옵션 없음", UiStyle.TEXT_DIM, UiStyle.SIZE_NOTE))
	var cost := ItemFactory.upgrade_cost(item)
	var buttons := UiStyle.column(row, 0, 6)
	var upgrade := UiStyle.chip("최대 강화" if maxed else "강화  금화 %d" % cost, _work.bind(Profile.upgrade.bind(item)), 220)
	upgrade.disabled = maxed or Profile.gold < cost
	buttons.add_child(upgrade)
	var price := ItemFactory.reroll_cost(item)
	var reroll := UiStyle.chip("다시 굴리기  조각 %d" % price, _work.bind(Profile.reroll.bind(item)), 220)
	reroll.disabled = affixes.is_empty() or Profile.shards < price
	buttons.add_child(reroll)


func _work(job: Callable) -> void:
	if job.call():
		Sfx.play(&"upgrade", -3.0)
		Profile.save()
		_fill.call_deferred()
