class_name RegionMenu
extends Modal
## 거점의 관문: 심연의 지도에서 갈 곳을 고른다.
## 한 번 누르면 설명이 바뀌고, 고른 곳을 다시 누르거나 아래 단추를 누르면 떠난다.

signal chosen(id: StringName)

const MAP := Vector2(800, 760)
const NODE := 78.0

var picked: RegionData
## 던전의 문 앞에서 열면 그 던전을 먼저 보여준다.
var only: StringName

var _nodes: Dictionary[StringName, Button] = {}
var _places: Array[RegionData] = []
var _detail: VBoxContainer
var _go: Button
var _levels: HBoxContainer
var _level_note: Label
var _vow_button: Button
var _swearing := false


func _init() -> void:
	dim = 0.9


func _fill() -> void:
	_places = RegionData.ordered()
	_places.append(Database.region(Run.ENDLESS))
	column.add_child(UiStyle.label("심연의 지도", UiStyle.HEAD_FONT, UiStyle.SIZE_TITLE, UiStyle.GOLD))
	column.add_child(UiStyle.rule())
	var row := UiStyle.row(column, 20)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override(&"panel", UiStyle.panel(Color(0.045, 0.04, 0.07, 0.96), UiStyle.GOLD_DIM, true))
	row.add_child(frame)
	var map := Control.new()
	map.custom_minimum_size = MAP
	map.draw.connect(_draw_path.bind(map))
	frame.add_child(map)
	for i in _places.size():
		_add_node(map, i)
	var side := UiStyle.card(row, Vector2(700, MAP.y + 40))
	_detail = UiStyle.column(side, 660, 10)
	_detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_add_levels(side)
	_vow_button = UiStyle.button("", func() -> void:
		_swearing = not _swearing
		_show(picked))
	_vow_button.custom_minimum_size.y = 50
	side.add_child(_vow_button)
	var buttons := UiStyle.row(side, 14)
	_go = UiStyle.primary(UiStyle.button("내려가기", func() -> void: go(picked.id)))
	_go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(_go)
	var back := UiStyle.button("돌아가기", close)
	back.custom_minimum_size.x = 200
	buttons.add_child(back)
	pick(Database.region(only) if only else _next_place())
	_nodes[picked.id].grab_focus.call_deferred()


## 난이도는 언제든 바꿀 수 있고, 들어갈 때 정해진다.
func _add_levels(side: Control) -> void:
	_levels = UiStyle.row(side, 10)
	for i in Run.DIFFICULTIES.size():
		var level := UiStyle.button(Run.DIFFICULTIES[i].name, func() -> void:
			Profile.difficulty = i
			Profile.save()
			_mark_level())
		level.custom_minimum_size = Vector2(0, 50)
		level.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_levels.add_child(level)
	_level_note = UiStyle.text("", UiStyle.TEXT_DIM.lightened(0.15), 17)
	side.add_child(_level_note)
	_mark_level()


func _mark_level() -> void:
	for i in _levels.get_child_count():
		UiStyle.select(_levels.get_child(i), i == Profile.difficulty)
	_level_note.text = Run.DIFFICULTIES[Profile.difficulty].note


## 아직 돌파하지 못한 가장 가까운 곳. 모두 돌파했으면 가장 깊은 곳.
func _next_place() -> RegionData:
	var latest := _places[0]
	for place in _places:
		if place.is_open():
			latest = place
			if not _is_done(place):
				return place
	return latest


func _is_done(place: RegionData) -> bool:
	return Profile.best_wave() > 0 if place.id == Run.ENDLESS else Profile.region_clears.get(String(place.id), 0) > 0


## 아래로 갈수록 깊어지는 갈지자 길.
func _spot(index: int) -> Vector2:
	var step := (MAP.y - NODE) / (_places.size() - 1)
	return Vector2(MAP.x * (0.44 if index % 2 == 0 else 0.56), NODE * 0.5 + step * index)


func _draw_path(map: Control) -> void:
	for i in _places.size():
		var tone := _places[i].accent
		var here := _spot(i)
		# 깊이를 나타내는 옅은 띠.
		map.draw_rect(Rect2(0, here.y - 34, MAP.x, 68), Color(tone, 0.045))
		if i == 0:
			continue
		var from := _spot(i - 1)
		var open := _places[i].is_open()
		var color := UiStyle.GOLD if open else Color(0.3, 0.29, 0.34)
		if open:
			map.draw_line(from, here, Color(color, 0.25), 9.0, true)
			map.draw_line(from, here, color, 2.5, true)
		else:
			map.draw_dashed_line(from, here, color, 2.0, 9.0)


func _add_node(map: Control, index: int) -> void:
	var place := _places[index]
	var open := place.is_open()
	var tone := place.accent if open else Color(0.4, 0.4, 0.46)
	var button := UiStyle.button("", func() -> void:
		if picked == place and place.is_open() and _is_reached(place):
			go(place.id)
		else:
			pick(place))
	button.custom_minimum_size = Vector2.ONE * NODE
	button.set_meta(&"id", place.id)
	UiStyle.paint(button, Color(tone.r * 0.2, tone.g * 0.2, tone.b * 0.22, 1.0), tone.darkened(0.2), NODE * 0.3)
	button.position = _spot(index) - Vector2.ONE * NODE * 0.5
	map.add_child(button)
	button.size = Vector2.ONE * NODE
	var picture := UiStyle.icon(place.icon if open else preload("res://assets/icons/padlock.svg"), NODE - 30, tone.lightened(0.3))
	picture.position = Vector2.ONE * 15
	button.add_child(picture)
	var label := UiStyle.column(map, 0, 0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 길을 사이에 두고 이름은 바깥쪽에 쓴다.
	var left := index % 2 == 0
	label.custom_minimum_size.x = 270
	label.position = _spot(index) + Vector2(-NODE * 0.5 - 286 if left else NODE * 0.5 + 16, -30)
	var side := HORIZONTAL_ALIGNMENT_RIGHT if left else HORIZONTAL_ALIGNMENT_LEFT
	var title := UiStyle.label(place.display_name, UiStyle.HEAD_FONT, 23, tone.lightened(0.3) if open else UiStyle.TEXT_DIM)
	title.horizontal_alignment = side
	label.add_child(title)
	var note := UiStyle.label(_note(place), UiStyle.BODY_FONT, UiStyle.SIZE_NOTE, UiStyle.GOOD if open and not _is_done(place) else UiStyle.TEXT_DIM)
	note.horizontal_alignment = side
	label.add_child(note)
	_nodes[place.id] = button


func _note(place: RegionData) -> String:
	if not place.is_open():
		return "잠김"
	if place.id == Run.ENDLESS:
		return "최고 물결 %d" % Profile.best_wave() if Profile.best_wave() else "새로운 도전"
	var clears: int = Profile.region_clears.get(String(place.id), 0)
	var hard: int = Profile.nightmares.get(String(place.id), 0)
	return ("돌파 %d회" % clears + ("    악몽 %d회" % hard if hard else "")) if clears else "다음 목적지"


func pick(place: RegionData) -> void:
	picked = place
	_swearing = false
	for id in _nodes:
		var box: OrnateBox = _nodes[id].get_theme_stylebox(&"normal")
		box.halo = 1.0 if id == place.id else 0.0
		box.line = 3.0 if id == place.id else 1.6
		_nodes[id].queue_redraw()
	_go.disabled = not place.is_open() or not _is_reached(place)
	_levels.visible = place.is_open() and place.id != Run.ENDLESS
	_level_note.visible = _levels.visible
	_go.text = "아직 닫혀 있다" if not place.is_open() else "내려가기" if _is_reached(place) else "입구를 걸어서 찾아야 한다"
	_show(place)


## 입구를 찾은 던전이면 길드의 문으로도 갈 수 있다.
func _is_reached(place: RegionData) -> bool:
	# 친구와 이어져 있으면 입구를 찾지 않았어도 함께 간다.
	return Coop.is_linked() or Profile.found.has(String(WorldPlan.gate_of(place.id)))


func go(id: StringName) -> void:
	if not Database.region(id).is_open():
		Sfx.play(&"deny", -10.0)
		return
	close()
	chosen.emit(id)


## 맹약을 고르는 화면. 단추를 누를 때마다 걸고 푼다.
func _show_vows() -> void:
	_detail.add_child(UiStyle.text("심연의 맹약", UiStyle.GOLD_BRIGHT, 30, UiStyle.HEAD_FONT))
	_detail.add_child(UiStyle.text("이미 돌파한 던전에 스스로 짐을 진다. 무거울수록 얻는 것이 많다.", UiStyle.TEXT_DIM, 17))
	for id: StringName in Vow.TABLE:
		if not Vow.fits(id, picked.id):
			continue
		var vow: Dictionary = Vow.TABLE[id]
		var button := UiStyle.button("%s  %s    %s" % ["◆".repeat(vow.weight), vow.name, vow.text], func() -> void: _toggle(id))
		button.icon = vow.icon
		button.expand_icon = true
		button.add_theme_constant_override(&"icon_max_width", 28)
		button.add_theme_font_size_override(&"font_size", 17)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(650, 42)
		button.set_meta(&"vow", id)
		for look: StringName in [&"normal", &"hover", &"pressed", &"focus"]:
			button.get_theme_stylebox(look).content_margin_left = 16
		button.add_theme_color_override(&"icon_normal_color", vow.color if Profile.vows.has(id) else Color(vow.color, 0.55))
		UiStyle.select(button, Profile.vows.has(id))
		_detail.add_child(button)
	var total := Vow.weight_of(Vow.fitting(picked.id))
	_detail.add_child(UiStyle.text(Vow.reward_text(total), Color(0.65, 0.82, 1.0), 18))


func _toggle(id: StringName) -> void:
	if Profile.vows.has(id):
		Profile.vows.erase(id)
	else:
		Profile.vows.append(id)
	Profile.save()
	_show(picked)
	for button in _detail.get_children():
		if button.get_meta(&"vow", &"") == id:
			button.grab_focus.call_deferred()


func _show(place: RegionData) -> void:
	UiStyle.clear(_detail)
	var free := Vow.can_swear(place.id)
	_vow_button.visible = free
	var burden := Vow.weight_of(Vow.fitting(picked.id))
	var best: int = Profile.vow_best.get(String(place.id), 0)
	_vow_button.text = "맹약을 정했다    무게 %d" % burden if _swearing else "심연의 맹약    무게 %d%s" % [burden, "    최고 %d" % best if best else ""]
	if _swearing and free:
		_show_vows()
		return
	var open := place.is_open()
	var tone := place.accent if open else UiStyle.TEXT_DIM
	var head := UiStyle.row(_detail, 18)
	head.add_child(UiStyle.icon(place.icon if open else preload("res://assets/icons/padlock.svg"), 86, tone))
	var names := UiStyle.column(head, 0, 2)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_child(UiStyle.text(place.display_name, tone.lightened(0.25), 34, UiStyle.HEAD_FONT))
	names.add_child(UiStyle.text(place.subtitle, UiStyle.TEXT_DIM, 18))
	_detail.add_child(_danger(place))
	_detail.add_child(UiStyle.text(place.description, UiStyle.TEXT, 19))
	if not open:
		_show_condition(place)
		return
	var fare: FareData = Database.table("fares").get(StringName(Profile.fare))
	if fare:
		_detail.add_child(UiStyle.text("챙긴 채비    %s   %s" % [fare.display_name, fare.note], UiStyle.GOLD_BRIGHT, 18))
	if place.id == Run.ENDLESS:
		_show_endless()
		return
	_detail.add_child(UiStyle.text("환경", UiStyle.GOLD, 21, UiStyle.HEAD_FONT))
	var shown := 0
	for index in maxi(place.stages, 1):
		for id: StringName in place.gimmicks_of(index):
			if shown < 4:
				shown += 1
				_detail.add_child(UiStyle.text("·  " + RoomGimmick.HINTS[id], UiStyle.TEXT, 17))
	if shown == 0:
		_detail.add_child(UiStyle.text("·  특별한 위험이 없다. 전투를 익히기 좋다", UiStyle.TEXT, 17))
	_detail.add_child(UiStyle.text("보상", UiStyle.GOLD, 21, UiStyle.HEAD_FONT))
	_detail.add_child(UiStyle.text("금화 ×%.1f    경험치 ×%.1f    좋은 장비 ×%.1f" % [place.gold_mult, place.xp_mult, 1.0 + place.luck], Color(0.65, 0.82, 1.0), 18))
	var relics := Database.table("items").values().filter(func(i: ItemData) -> bool: return i.slot == "relic" and i.region == place.id)
	var pages := PageData.of_region(place.id)
	var gear := Database.table("items").values().filter(func(i: ItemData) -> bool: return i.region == place.id and i.slot != "relic").size()
	_detail.add_child(UiStyle.text("유물 %d / %d    기록 조각 %d / %d%s" % [relics.filter(func(i: ItemData) -> bool: return Profile.relics_found.has(String(i.id))).size(), relics.size(),
		pages.filter(func(p: PageData) -> bool: return Profile.pages.has(String(p.id))).size(), pages.size(), "    고유 장비 %d종" % gear if gear else ""], UiStyle.TEXT, 18))


## 위험도를 마름모로 보여준다.
func _danger(place: RegionData) -> Control:
	var level := _places.find(place) + 1
	var node := Control.new()
	node.custom_minimum_size = Vector2(400, 26)
	node.draw.connect(func() -> void:
		node.draw_string(UiStyle.BODY_FONT, Vector2(0, 19), "위험도", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UiStyle.TEXT_DIM)
		for i in _places.size():
			OrnateBox._diamond(node.get_canvas_item(), Vector2(78 + i * 24, 13), 8.0, Color(0.95, 0.75 - 0.08 * i, 0.3) if i < level else Color(0.18, 0.17, 0.2)))
	return node


func _show_condition(place: RegionData) -> void:
	var before := Database.region(place.unlock_after)
	var boss := ""
	for enemy: EnemyData in Database.table("enemies").values():
		if enemy.region == before.id and enemy.rank >= EnemyData.Rank.BOSS:
			boss = enemy.display_name
	_detail.add_child(UiStyle.text("열리는 조건", UiStyle.GOLD, 21, UiStyle.HEAD_FONT))
	_detail.add_child(UiStyle.text("◇  %s 돌파   0 / 1" % before.display_name, UiStyle.TEXT, 19))
	if before.is_open():
		_detail.add_child(UiStyle.text("그곳의 주인 %s 쓰러뜨리면 된다." % UiStyle.particle(boss, "을", "를"), UiStyle.TEXT_DIM, 17))
	else:
		_detail.add_child(UiStyle.text("먼저 앞의 지역들을 차례로 돌파해야 한다.", UiStyle.TEXT_DIM, 17))


func _show_endless() -> void:
	_detail.add_child(UiStyle.text("규칙", UiStyle.GOLD, 21, UiStyle.HEAD_FONT))
	for text: String in ["끝나는 층은 없다. 쓰러질 때까지 내려간다", "다섯 물결마다 왕이 온다. 다른 왕의 기술까지 쓴다", "왕을 이기면 법칙이 하나 쌓이고, 새 무대로 떨어진다", "쓰러져도, 일시정지에서 스스로 멈춰도 얻은 것은 모두 남는다"]:
		_detail.add_child(UiStyle.text("·  " + text, UiStyle.TEXT, 17))
	_detail.add_child(UiStyle.text("직업별 최고 기록", UiStyle.GOLD, 21, UiStyle.HEAD_FONT))
	var parts: PackedStringArray = []
	for data in ClassMenu.ordered():
		parts.append("%s %s" % [data.display_name, "%d" % Profile.best_wave(data.id) if Profile.best_wave(data.id) else "–"])
	_detail.add_child(UiStyle.text("     ".join(parts), Color(0.65, 0.82, 1.0), 18))
