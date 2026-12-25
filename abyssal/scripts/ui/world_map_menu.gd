class_name WorldMapMenu
extends Modal
## 세계 지도. 찾은 곳을 누르면 설명이 나오고, 길목석으로 바로 옮겨 갈 수 있다.

signal travel(id: StringName)

const BOX := 800.0

var stage: HubStage

var _map: WorldMinimap
var _detail: VBoxContainer
var _go: Button
var _picked: StringName


func _init() -> void:
	dim = 0.88


func _fill() -> void:
	column.add_child(UiStyle.label("심연 위의 세계", UiStyle.HEAD_FONT, UiStyle.SIZE_TITLE, UiStyle.GOLD))
	column.add_child(UiStyle.rule())
	var row := UiStyle.row(column, 20)
	_map = WorldMinimap.new()
	_map.whole = true
	_map.stage = stage
	_map.custom_minimum_size = Vector2(BOX, BOX)
	_map.process_mode = Node.PROCESS_MODE_ALWAYS
	_map.gui_input.connect(_on_map_input)
	row.add_child(_map)
	var side := UiStyle.card(row, Vector2(560, BOX))
	_detail = UiStyle.column(side, 520, 12)
	_detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_go = UiStyle.primary(UiStyle.button("길목석으로 이동", func() -> void:
		var goal := _picked
		close()
		travel.emit(goal)))
	side.add_child(_go)
	side.add_child(UiStyle.button("닫기", close))
	pick(stage.nearest())


func _on_map_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var best := 46.0
		var hit := &""
		for id in WorldPlan.PLACES:
			var gap := _map.spot(WorldPlan.PLACES[id].pos).distance_to(event.position)
			if gap < best:
				best = gap
				hit = id
		if hit:
			Sfx.play(&"ui_click", -10.0)
			pick(hit)


func pick(id: StringName) -> void:
	_picked = id
	_map.picked = id
	UiStyle.clear(_detail)
	var place := WorldPlan.PLACES[id]
	var known := Profile.found.has(String(id))
	var tone := WorldMinimap.tone_of(id) if known else UiStyle.TEXT_DIM
	_detail.add_child(UiStyle.icon(WorldMinimap.icon_of(id) if known else preload("res://assets/icons/uncertainty.svg"), 84, tone))
	_detail.add_child(UiStyle.text(Homestead.name_of(id) if known else "가 보지 못한 곳", tone.lightened(0.2), 32, UiStyle.HEAD_FONT))
	_detail.add_child(UiStyle.text(Homestead.note_of(id) if known else "안개에 가려 보이지 않는다. 길을 따라 걸어가면 지도에 새겨진다.", UiStyle.TEXT, 19))
	if known and place.has("region"):
		var region := Database.region(place.region)
		var state := "들어갈 수 있다" if region.is_open() else "아직 닫혀 있다"
		if place.region != Run.ENDLESS and Profile.region_clears.get(String(place.region), 0) > 0:
			state = "돌파 %d회" % Profile.region_clears[String(place.region)]
		_detail.add_child(UiStyle.text(state, UiStyle.GOOD if region.is_open() else UiStyle.BAD, 19))
	if known:
		for villager: Villager in stage.villagers:
			if villager.data.place == id:
				_detail.add_child(UiStyle.text("·  %s  %s" % [villager.data.display_name, villager.data.role], UiStyle.TEXT, 17))
		for region in WorldSites.GROWTH:
			var plan := WorldSites.GROWTH[region]
			if plan.place == id:
				var back := WorldGrowth.has(region)
				_detail.add_child(UiStyle.text(("✿  " + plan.text) if back else "○  %s 돌파하면 이곳에 돌아오는 것이 있다" % UiStyle.particle(Database.region(region).display_name, "을", "를"), Color(0.7, 1.0, 0.72) if back else UiStyle.TEXT_DIM, 16))
	_detail.add_child(UiStyle.gap(8))
	_detail.add_child(UiStyle.text("찾은 곳  %d / %d" % [Profile.found.size(), WorldPlan.PLACES.size()], UiStyle.TEXT_DIM, 17))
	_detail.add_child(UiStyle.text("다음 목적지  " + stage.objective(), UiStyle.GOLD, 17))
	if stage.lord:
		_detail.add_child(UiStyle.text("◆  밤의 군주   %s   %s 근처" % [stage.lord.title(), WorldPlan.PLACES[stage.near_place(stage.lord.position)].name], WildPack.LORD_TONE, 16))
	if stage.siege:
		_detail.add_child(UiStyle.text("◆  마을 습격   %s" % stage.siege.title(), Siege.TONE.lightened(0.15), 16))
	if stage.step:
		_detail.add_child(UiStyle.text("◉  %s   %s   %s" % ["지난날의 그늘" if stage.step.has("foil") else "발자취", stage.step.title, WorldPlan.PLACES[stage.step.place].name], StoryData.of(Profile.class_id).partner_color.lightened(0.2), 16))
	for event: RoadEvent in stage.roads:
		_detail.add_child(UiStyle.text("●  %s   %s 근처" % [event.title(), WorldPlan.PLACES[stage.near_place(event.position)].name], RoadEvent.TONES[event.data.kind], 16))
	for request in RequestData.active().slice(0, 5):
		_detail.add_child(UiStyle.text("◆  %s   %s" % [request.display_name, request.task()], UiStyle.GOOD if request.is_ready() else Color(0.6, 0.85, 1.0), 16))
	_go.disabled = not known
	_go.text = "길목석으로 이동" if known else "걸어서 찾아야 한다"
