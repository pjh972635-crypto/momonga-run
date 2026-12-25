class_name EquipPage
extends HBoxContainer
## 장비 쪽: 입은 장비와 모습, 가방(정렬·거르기·일괄 분해), 비교 설명.

const COLUMNS := 8
const FILTERS := ["전체", "무기", "방어구", "장신구", "유물"]
const FILTER_SLOTS := [[], ["weapon"], ["helmet", "armor", "gloves", "boots"], ["necklace", "ring"], ["relic"]]
const SORTS := {"rarity": "등급순", "score": "전투력순", "slot": "부위순"}
const LOCK := preload("res://assets/icons/padlock.svg")

## 창을 다시 그려도 고른 거르기는 남는다.
static var filter := 0
static var usable_only := false

var player: Player

var _menu: TabMenu
var _detail: VBoxContainer
var _model: ModelPreview
var _hovered := {}


static func create(menu: TabMenu, target: Player) -> EquipPage:
	var node := EquipPage.new()
	node.name = "Row"
	node._menu = menu
	node.player = target
	node.add_theme_constant_override(&"separation", 18)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return node


func _ready() -> void:
	_equipment_panel()
	_bag_panel()
	var side := UiStyle.card(self, Vector2(400, 0))
	_detail = UiStyle.scroll(side, Vector2(360, 0))
	_detail.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	show_detail({}, false)


func _equipment_panel() -> void:
	var box := UiStyle.card(self, Vector2(360, 0))
	_model = ModelPreview.create(Vector2(320, 330))
	box.add_child(_model)
	_model.present(player.class_data, Profile.equipped, Profile.looks_of(player.class_data.id))
	box.add_child(UiStyle.label("%s   숙련도 %d" % [player.class_data.display_name, Profile.mastery_level()], UiStyle.HEAD_FONT, 22, UiStyle.GOLD))
	var total := 0
	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override(&"h_separation", 6)
	grid.add_theme_constant_override(&"v_separation", 6)
	box.add_child(grid)
	for slot in ItemFactory.SLOTS:
		var item: Dictionary = Profile.equipped.get(slot, {})
		var button := ItemButton.create(item, ItemFactory.SLOT_NAMES[slot])
		if item:
			total += ItemFactory.power(item)
			_wire(button, item, true)
		grid.add_child(button)
	box.add_child(UiStyle.label("장비 전투력  %d" % total, UiStyle.BODY_FONT, UiStyle.SIZE_BODY))
	var found := SetData.count(Profile.equipped)
	for kit in SetData.ordered():
		if found.get(kit.id, 0) >= SetData.SMALL:
			var line := UiStyle.row(box, 8)
			line.add_child(UiStyle.icon(kit.icon, 24, kit.color()))
			line.add_child(UiStyle.label("%s %d / %d" % [kit.display_name, mini(found[kit.id], SetData.FULL), SetData.FULL], UiStyle.BODY_FONT, UiStyle.SIZE_NOTE, kit.color().lightened(0.2)))


func _bag_panel() -> void:
	var box := UiStyle.card(self, Vector2(700, 0))
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var money := "금화 %d   조각 %d" % [Profile.gold + (Run.gold if Run.active else 0), Profile.shards]
	var top := UiStyle.row(box)
	top.add_child(UiStyle.heading("가방  %d / %d" % [Profile.bag.size(), Profile.BAG_SIZE]))
	top.add_child(UiStyle.label(money, UiStyle.BODY_FONT, UiStyle.SIZE_BODY, UiStyle.TEXT_DIM))
	var tools := UiStyle.row(box, 6)
	for i in FILTERS.size():
		var chip := UiStyle.chip(FILTERS[i], func() -> void:
			filter = i
			_menu.refresh())
		UiStyle.select(chip, i == filter)
		tools.add_child(chip)
	tools.add_child(UiStyle.chip("쓸 수 있는 것만" if usable_only else "모든 직업", func() -> void:
		usable_only = not usable_only
		_menu.refresh()))
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override(&"h_separation", 6)
	grid.add_theme_constant_override(&"v_separation", 6)
	box.add_child(grid)
	var shown := Profile.bag.filter(_passes)
	for i in Profile.BAG_SIZE:
		if i >= shown.size():
			var empty := ItemButton.create({})
			empty.disabled = true
			grid.add_child(empty)
			continue
		var item: Dictionary = shown[i]
		var button := ItemButton.create(item)
		button.mark(item, Profile.is_better(item))
		if not Profile.can_equip(item):
			button.modulate = Color(1, 1, 1, 0.4)
		elif ItemFactory.data(item).slot != "relic":
			var worn: Dictionary = Profile.equipped.get(Profile.slot_for(item), {})
			button.compare(ItemFactory.power(item) - (ItemFactory.power(worn) if worn else 0))
		_wire(button, item, false)
		grid.add_child(button)
	var sorts := UiStyle.row(box, 6)
	sorts.add_child(UiStyle.label("정렬", UiStyle.BODY_FONT, UiStyle.SIZE_NOTE, UiStyle.TEXT_DIM))
	for mode: String in SORTS:
		sorts.add_child(UiStyle.chip(SORTS[mode], func() -> void:
			Profile.sort_bag(mode)
			_changed()))
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sorts.add_child(space)
	sorts.add_child(UiStyle.chip("일괄 정리", _show_bulk))
	_materials(box)
	var hint := "장비를 누르면 자세히 볼 수 있다" if Controls.touch else "좌클릭 장착   %s   F 잠금   X 분해" % ("" if Run.active else "우클릭 판매")
	box.add_child(UiStyle.label(hint, UiStyle.BODY_FONT, UiStyle.SIZE_NOTE, UiStyle.TEXT_DIM))


## 모은 재료. 무엇에 쓰는지는 이름에 마우스를 올리면 나온다.
func _materials(box: Control) -> void:
	var line := HFlowContainer.new()
	line.add_theme_constant_override(&"h_separation", 20)
	box.add_child(line)
	for kind in MaterialData.ordered():
		var have: int = Profile.materials.get(String(kind.id), 0)
		if have:
			var cell := UiStyle.row(line, 6)
			cell.tooltip_text = "%s\n각인: %s" % [kind.lore, kind.imprint_text()]
			cell.add_child(UiStyle.icon(kind.icon, 24, kind.color))
			cell.add_child(UiStyle.label("%s %d" % [kind.display_name, have], UiStyle.BODY_FONT, UiStyle.SIZE_NOTE, kind.color.lightened(0.3)))


func _passes(item: Dictionary) -> bool:
	if usable_only and not Profile.can_equip(item):
		return false
	return filter == 0 or FILTER_SLOTS[filter].has(ItemFactory.data(item).slot)


func _wire(button: ItemButton, item: Dictionary, worn: bool) -> void:
	if Controls.touch:
		button.pressed.connect(show_detail.bind(item, worn))
		return
	button.mouse_entered.connect(func() -> void:
		_hovered = {} if worn else item
		show_detail(item, worn))
	button.mouse_exited.connect(func() -> void: _hovered = {})
	if worn:
		button.pressed.connect(func() -> void: _unequip(Profile.worn_slot(item)))
	else:
		button.gui_input.connect(func(event: InputEvent) -> void: _on_bag_input(event, item))


func _on_bag_input(event: InputEvent, item: Dictionary) -> void:
	if event is not InputEventMouseButton or not event.pressed:
		return
	if event.button_index == MOUSE_BUTTON_LEFT:
		_equip(item)
	elif event.button_index == MOUSE_BUTTON_RIGHT and not Run.active:
		_sell(item)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.is_echo() or _hovered.is_empty():
		return
	if event.physical_keycode == KEY_F:
		_lock(_hovered)
	elif event.physical_keycode == KEY_X:
		_dismantle(_hovered)


func _deny() -> void:
	Sfx.play(&"deny", -10.0)


func _equip(item: Dictionary) -> void:
	if not Profile.can_equip(item):
		_deny()
		return
	Profile.equip(item)
	_changed()


func _unequip(slot: String) -> void:
	if Profile.unequip(slot):
		_changed()
	else:
		_deny()


func _sell(item: Dictionary) -> void:
	if Profile.sell(item):
		_changed()
	else:
		_deny()


func _lock(item: Dictionary) -> void:
	item.fav = not item.get("fav", false)
	_changed()


func _dismantle(item: Dictionary) -> void:
	if Profile.dismantle(item):
		_changed()
	else:
		_deny()


func _changed() -> void:
	Sfx.play(&"equip", -5.0)
	Profile.save()
	_menu.refresh.call_deferred()


## 일괄 분해와 판매: 무엇이 사라지고 얼마를 얻는지 먼저 보여준다.
func _show_bulk() -> void:
	UiStyle.clear(_detail)
	_detail.add_child(UiStyle.heading("일괄 분해"))
	_detail.add_child(UiStyle.text("조각은 대장간에서 옵션을 다시 굴릴 때 쓴다.", UiStyle.TEXT_DIM, 17))
	_bulk("조각", ItemFactory.shard_value, Profile.dismantle)
	_detail.add_child(UiStyle.heading("일괄 판매"))
	if Run.active:
		_detail.add_child(UiStyle.text("판매는 야영지에서만 할 수 있다.", UiStyle.TEXT_DIM, 17))
	else:
		_detail.add_child(UiStyle.text("금화는 강화와 승급에 쓴다.", UiStyle.TEXT_DIM, 17))
		_bulk("금화", ItemFactory.sell_price, Profile.sell)
	_detail.add_child(UiStyle.rule())
	_detail.add_child(UiStyle.text("잠근 장비, 강화하거나 각인한 장비, 유물, 지금 장비보다 나은 것은 언제나 남긴다.", UiStyle.TEXT_DIM, 17))


func _bulk(unit: String, value: Callable, action: Callable) -> void:
	for rarity in 3:
		var junk := Profile.junk(rarity)
		var gain := 0
		for item in junk:
			gain += value.call(item)
		var button := UiStyle.chip("%s 이하  %d개  →  %s %d" % [ItemFactory.RARITY_NAMES[rarity], junk.size(), unit, gain], func() -> void:
			for item in Profile.junk(rarity):
				action.call(item)
			_changed(), 350)
		button.disabled = junk.is_empty()
		_detail.add_child(button)


func show_detail(item: Dictionary, worn: bool) -> void:
	UiStyle.clear(_detail)
	if item.is_empty():
		_detail.add_child(UiStyle.text("장비를 누르면 자세한 정보를 볼 수 있다." if Controls.touch else "장비 위에 마우스를 올리면 자세한 정보를 볼 수 있다.", UiStyle.TEXT_DIM))
		return
	if Controls.touch:
		_add_actions(item, worn)
	_describe(item)
	_set_lines(item, worn)
	if worn:
		return
	var current: Dictionary = Profile.equipped.get(Profile.slot_for(item), {})
	if current:
		_compare(item, current)
	_detail.add_child(UiStyle.text("분해하면 조각 %d    팔면 금화 %d" % [ItemFactory.shard_value(item), ItemFactory.sell_price(item)], UiStyle.TEXT_DIM, UiStyle.SIZE_NOTE))


## 이 장비의 세트. 입고 있거나 입었을 때 몇 부위가 되는지 함께 보여준다.
func _set_lines(item: Dictionary, worn: bool) -> void:
	var kit := SetData.of(item)
	if kit == null:
		return
	var after := Profile.equipped.duplicate()
	if not worn and Profile.can_equip(item):
		after[Profile.slot_for(item)] = item
	var have: int = SetData.count(after).get(kit.id, 0)
	_detail.add_child(UiStyle.rule())
	var head := UiStyle.row(_detail, 8)
	head.add_child(UiStyle.icon(kit.icon, 26, kit.color()))
	head.add_child(UiStyle.text("%s  %d / %d" % [kit.display_name, mini(have, SetData.FULL), SetData.FULL], kit.color().lightened(0.2), 20, UiStyle.HEAD_FONT))
	for pieces: int in [SetData.SMALL, SetData.FULL]:
		_detail.add_child(UiStyle.text("%d부위  %s" % [pieces, kit.text(pieces)], UiStyle.TEXT if have >= pieces else UiStyle.TEXT_DIM, 17))
	if worn:
		return
	var before := SetData.count(Profile.equipped)
	for id: StringName in before:
		var now: int = SetData.count(after).get(id, 0)
		if now < before[id] and (before[id] == SetData.FULL or before[id] == SetData.SMALL):
			var other: SetData = Database.table("sets")[id]
			_detail.add_child(UiStyle.text("바꾸면 %s %d부위 효과가 풀린다" % [other.display_name, before[id]], UiStyle.BAD, 17))


## 바꿔 끼우면 달라지는 수치만 모아 보여준다.
func _compare(item: Dictionary, current: Dictionary) -> void:
	_detail.add_child(UiStyle.gap(4))
	var change := ItemFactory.power(item) - ItemFactory.power(current)
	_detail.add_child(UiStyle.rule())
	_detail.add_child(UiStyle.text("바꿔 끼우면  전투력 %+d" % change, UiStyle.GOOD if change >= 0 else UiStyle.BAD, 21, UiStyle.HEAD_FONT))
	var gain := ItemFactory.mods(item)
	Stats.merge(gain, ItemFactory.mods(current), -1.0)
	for stat: StringName in gain:
		if absf(gain[stat]) >= (0.005 if Stats.INFO[stat][1] else 0.5):
			_detail.add_child(UiStyle.text(Stats.describe(stat, gain[stat]), UiStyle.GOOD if gain[stat] > 0.0 else UiStyle.BAD, 18))
	_detail.add_child(UiStyle.text("지금 장비:  " + ItemFactory.title(current), ItemFactory.color(current), 18))
	if current.effect:
		_detail.add_child(UiStyle.text(ItemFactory.effect_text(current), Color(1.0, 0.72, 0.38), 17))


func _describe(item: Dictionary) -> void:
	var info := ItemFactory.data(item)
	var head := UiStyle.row(_detail, 14)
	head.add_child(UiStyle.icon(info.icon, 64, ItemFactory.color(item)))
	var names := UiStyle.column(head, 0, 0)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_child(UiStyle.text(ItemFactory.title(item), ItemFactory.color(item), 25, UiStyle.HEAD_FONT))
	names.add_child(UiStyle.text("%s %s  전투력 %d%s" % [ItemFactory.RARITY_NAMES[item.rarity], ItemFactory.SLOT_NAMES.get(info.slot, "반지"), ItemFactory.power(item), "  잠김" if item.get("fav", false) else ""], UiStyle.TEXT_DIM, UiStyle.SIZE_NOTE))
	if info.classes:
		var owners := info.classes.map(func(id: StringName) -> String: return Database.player_class(id).display_name)
		_detail.add_child(UiStyle.text(", ".join(owners) + " 전용", UiStyle.TEXT_DIM if Profile.can_equip(item) else UiStyle.BAD, UiStyle.SIZE_NOTE))
	for line in ItemFactory.describe(item):
		_detail.add_child(UiStyle.text(line, Color(1.0, 0.72, 0.38) if line.contains("효과") else UiStyle.TEXT))


## 터치에서는 설명을 먼저 보여주고, 실제 동작은 여기 버튼으로 한다.
func _add_actions(item: Dictionary, worn: bool) -> void:
	var row := HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", 8)
	row.add_theme_constant_override(&"v_separation", 8)
	_detail.add_child(row)
	var actions := {}
	if worn:
		actions["해제"] = func() -> void: _unequip(Profile.worn_slot(item))
	else:
		if Profile.can_equip(item):
			actions["장착"] = _equip.bind(item)
		actions["잠금 풀기" if item.get("fav", false) else "잠금"] = _lock.bind(item)
		if not item.get("fav", false):
			actions["분해"] = _dismantle.bind(item)
			if not Run.active:
				actions["판매"] = _sell.bind(item)
	for text: String in actions:
		row.add_child(UiStyle.chip(text, actions[text], 165))
