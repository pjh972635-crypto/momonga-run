class_name SmithMenu
extends Modal
## 대장간. 왼쪽에서 장비를 고르면 오른쪽에서 강화, 다시 굴리기, 승급, 각인을 한 화면에서 한다.

const HEIGHT := 770.0

## 창을 다시 그려도 고른 장비와 재료는 남는다.
var picked := {}
var stuff: MaterialData

var _body: Control
var _done := ""


func _init() -> void:
	dim = 0.9


func _fill() -> void:
	var top := UiStyle.row(column, 26)
	var title := UiStyle.label("대장간", UiStyle.HEAD_FONT, 34, UiStyle.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	top.add_child(title)
	top.add_child(UiStyle.chip("닫기", close, 120))
	column.add_child(UiStyle.rule())
	_body = Control.new()
	_body.custom_minimum_size = Vector2(1640, HEIGHT)
	column.add_child(_body)
	if picked.is_empty():
		for slot in ItemFactory.SLOTS:
			if Profile.equipped.has(slot):
				picked = Profile.equipped[slot]
				break
	_draw_all()


func _draw_all() -> void:
	var offset := 0
	for view: ScrollContainer in _body.find_children("*", "ScrollContainer", true, false):
		offset = view.scroll_vertical
	UiStyle.clear(_body)
	var row := UiStyle.row(_body, 18)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_list(row)
	_item(row)
	_works(row)
	if offset:
		await get_tree().process_frame
		for view: ScrollContainer in _body.find_children("*", "ScrollContainer", true, false):
			view.scroll_vertical = offset


func _list(row: Control) -> void:
	var box := UiStyle.card(row, Vector2(500, 0))
	box.add_child(UiStyle.heading("입은 장비"))
	_grid(box, ItemFactory.SLOTS.filter(func(s: String) -> bool: return Profile.equipped.has(s)).map(func(s: String) -> Dictionary: return Profile.equipped[s]))
	box.add_child(UiStyle.heading("가방"))
	var view := UiStyle.scroll(box, Vector2(460, 400))
	view.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid(view, Profile.bag)
	for button: Button in view.find_children("*", "Button", true, false):
		button.mouse_filter = Control.MOUSE_FILTER_PASS


func _grid(parent: Control, items: Array) -> void:
	if items.is_empty():
		parent.add_child(UiStyle.text("비어 있다.", UiStyle.TEXT_DIM))
		return
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override(&"h_separation", 10)
	grid.add_theme_constant_override(&"v_separation", 8)
	parent.add_child(grid)
	for item: Dictionary in items:
		var button := ItemButton.create(item)
		button.mark(item, false)
		if picked and item.uid == picked.uid:
			button.glow()
		button.pressed.connect(func() -> void:
			picked = item
			_done = ""
			_draw_all())
		grid.add_child(button)


func _item(row: Control) -> void:
	var box := UiStyle.card(row, Vector2(430, 0), ItemFactory.color(picked).darkened(0.3) if picked else UiStyle.GOLD_DIM)
	if picked.is_empty():
		box.add_child(UiStyle.text("장비를 고르면 여기에 나온다.", UiStyle.TEXT_DIM))
		return
	var info := ItemFactory.data(picked)
	box.add_child(UiStyle.icon(info.icon, 104, ItemFactory.color(picked).lightened(0.15)))
	box.add_child(UiStyle.label(ItemFactory.title(picked), UiStyle.HEAD_FONT, 27, ItemFactory.color(picked)))
	box.add_child(UiStyle.label("%s %s    전투력 %d" % [ItemFactory.RARITY_NAMES[picked.rarity], ItemFactory.SLOT_NAMES.get(info.slot, "반지"), ItemFactory.power(picked)], UiStyle.BODY_FONT, 18, UiStyle.TEXT_DIM))
	box.add_child(UiStyle.rule())
	for line in ItemFactory.describe(picked):
		box.add_child(UiStyle.text(line, Color(1.0, 0.72, 0.38) if line.contains("효과") else UiStyle.TEXT, 18))
	if _done:
		var note := UiStyle.label(_done, UiStyle.HEAD_FONT, 22, UiStyle.GOOD)
		note.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
		box.add_child(note)


func _works(row: Control) -> void:
	var box := UiStyle.card(row, Vector2(670, 0))
	_stock(box)
	if picked.is_empty():
		return
	var maxed: bool = picked.upgrade >= ItemFactory.MAX_UPGRADE
	var next := picked.duplicate(true)
	next.upgrade += 1
	var cost := ItemFactory.upgrade_cost(picked)
	_work(box, preload("res://assets/icons/anvil.svg"), "강화", "더 강화할 수 없다" if maxed else "전투력 %d  →  %d" % [ItemFactory.power(picked), ItemFactory.power(next)],
		{} if maxed else {"금화": [Profile.gold, cost]}, not maxed and Profile.gold >= cost, func() -> bool: return Profile.upgrade(picked), "강화했다")
	var price := ItemFactory.reroll_cost(picked)
	var has_options: bool = not picked.affixes.is_empty()
	_work(box, preload("res://assets/icons/uncertainty.svg"), "다시 굴리기", "추가 옵션 %d개를 새로 정한다" % picked.affixes.size() if has_options else "추가 옵션이 없는 장비다",
		{"조각": [Profile.shards, price]} if has_options else {}, has_options and Profile.shards >= price, func() -> bool: return Profile.reroll(picked), "옵션이 바뀌었다")
	_promote_work(box)
	_imprint_work(box)


## 가진 금화, 조각, 재료.
func _stock(box: Control) -> void:
	var line := HFlowContainer.new()
	line.add_theme_constant_override(&"h_separation", 18)
	line.add_theme_constant_override(&"v_separation", 4)
	box.add_child(line)
	var entries := [[preload("res://assets/icons/coins.svg"), Profile.gold, UiStyle.GOLD, "금화"], [preload("res://assets/icons/gems.svg"), Profile.shards, Color(0.7, 0.8, 1.0), "조각"]]
	for kind in MaterialData.ordered():
		var have: int = Profile.materials.get(String(kind.id), 0)
		if have:
			entries.append([kind.icon, have, kind.color, kind.display_name])
	for entry: Array in entries:
		var cell := UiStyle.row(line, 5)
		cell.tooltip_text = entry[3]
		cell.add_child(UiStyle.icon(entry[0], 24, entry[2]))
		cell.add_child(UiStyle.label(str(entry[1]), UiStyle.HEAD_FONT, 19))


func _promote_work(box: Control) -> void:
	var icon := preload("res://assets/icons/armor-upgrade.svg")
	var cost := ItemFactory.promote_cost(picked)
	if cost.is_empty():
		_work(box, icon, "승급", "이미 가장 높은 등급이다", {}, false, Callable(), "")
		return
	var needs := {"금화": [Profile.gold, cost.gold]}
	for id: String in cost.materials:
		needs[Database.table("materials")[StringName(id)].display_name] = [Profile.materials.get(id, 0), cost.materials[id]]
	_work(box, icon, "승급", "%s  →  %s" % [ItemFactory.RARITY_NAMES[picked.rarity], ItemFactory.RARITY_NAMES[picked.rarity + 1]], needs, Profile.can_pay(cost), func() -> bool: return Profile.promote(picked), "등급이 올랐다")


func _imprint_work(box: Control) -> void:
	var icon := preload("res://assets/icons/rune-stone.svg")
	if ItemFactory.data(picked).slot == "relic":
		_work(box, icon, "각인", "유물에는 새길 수 없다", {}, false, Callable(), "")
		return
	if stuff == null:
		stuff = MaterialData.ordered()[0]
		for kind in MaterialData.ordered():
			if Profile.materials.get(String(kind.id), 0) > Profile.materials.get(String(stuff.id), 0):
				stuff = kind
	var cost := ItemFactory.imprint_cost(picked, stuff)
	var now: String = picked.get("imprint", "")
	var same := now == String(stuff.id)
	var text := stuff.imprint_text()
	if same:
		text += "  새겨져 있다"
	elif now:
		text += "  지금 각인을 지우고 새긴다"
	var amount: int = cost.materials[String(stuff.id)]
	var inner := _work(box, icon, "각인", text, {"금화": [Profile.gold, cost.gold], stuff.display_name: [Profile.materials.get(String(stuff.id), 0), amount]},
		not same and Profile.can_pay(cost), func() -> bool: return Profile.imprint(picked, stuff), "각인을 새겼다")
	var picks := UiStyle.row(inner, 6)
	for kind in MaterialData.ordered():
		var button := UiStyle.chip("", func() -> void:
			stuff = kind
			_draw_all(), 58 if Controls.touch else 48)
		button.tooltip_text = "%s\n%s" % [kind.display_name, kind.imprint_text()]
		var picture := UiStyle.icon(kind.icon, 28, kind.color if Profile.materials.get(String(kind.id), 0) else UiStyle.TEXT_DIM)
		picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
		button.add_child(picture)
		UiStyle.select(button, kind == stuff)
		picks.add_child(button)


## 작업 한 칸. 모자란 재료는 붉게 보인다.
func _work(parent: Control, icon: Texture2D, title: String, effect: String, needs: Dictionary, ready_now: bool, job: Callable, done: String) -> VBoxContainer:
	parent.add_child(UiStyle.rule())
	var row := UiStyle.row(parent, 16)
	row.add_child(UiStyle.icon(icon, 56, UiStyle.GOLD if ready_now else UiStyle.TEXT_DIM))
	var box := UiStyle.column(row, 0, 3)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(UiStyle.text(title, UiStyle.GOLD, 23, UiStyle.HEAD_FONT))
	box.add_child(UiStyle.text(effect, UiStyle.TEXT, 18))
	var costs := HFlowContainer.new()
	costs.add_theme_constant_override(&"h_separation", 18)
	box.add_child(costs)
	for need: String in needs:
		costs.add_child(UiStyle.label("%s  %d / %d" % [need, needs[need][0], needs[need][1]], UiStyle.BODY_FONT, 17, UiStyle.TEXT_DIM.lightened(0.2) if needs[need][0] >= needs[need][1] else UiStyle.BAD))
	if job.is_valid():
		var button := UiStyle.chip(title, func() -> void:
			if job.call():
				Sfx.play(&"upgrade", -3.0)
				_done = done
				Profile.save()
				_draw_all.call_deferred(), 150)
		button.name = "Do" + title.replace(" ", "")
		button.disabled = not ready_now
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if ready_now:
			UiStyle.paint(button, Color(0.36, 0.24, 0.1, 0.97), UiStyle.GOLD)
		row.add_child(button)
	return box
