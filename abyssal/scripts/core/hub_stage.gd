class_name HubStage
extends Stage
## 거점: 모험가 길드. 시설 앞에서 상호작용 키를 누른다.

const REACH := 2.4

var stations: Array[Dictionary] = []
var _near: Dictionary = {}
var bar: HBoxContainer


func _build() -> void:
	layout = DungeonLayout.single_room(DungeonLayout.RoomType.HUB, Vector2i(6, 5))
	dungeon.tint = Color(1.0, 0.92, 0.8)
	dungeon.build(layout, 11)
	dungeon._begin_chunk(0)
	var rect := layout.rooms[0].rect
	var low := DungeonLayout.to_world(rect.position)
	var high := DungeonLayout.to_world(rect.end - Vector2i.ONE)
	dungeon.add_prop("keg", low + Vector3(0.2, 0, 0.1), 40, 0.9)
	dungeon.add_prop("barrel_large", Vector3(high.x, 0, low.z), 0, 0.9)
	dungeon.add_prop("crates_stacked", Vector3(low.x, 0, high.z), 20, 1.1)
	dungeon.add_prop("barrel_small_stack", Vector3(high.x, 0, high.z), 160, 0.9)
	# 무기를 강화할수록, 돌파할수록 길드가 채워진다.
	if Profile.wins >= 1:
		dungeon.add_prop("coin_stack_medium", low + Vector3(2.4, 0, 0.3), 0)
	if Profile.wins >= 3:
		dungeon.add_prop("trunk_large_A", low + Vector3(4.0, 0, 0.0), 15, 0.8)
	for x in [low.x + 1.0, high.x - 1.0]:
		dungeon.add_candles(Vector3(x, 0, 0.6))
	dungeon._flush()


func _start_position() -> Vector3:
	return Vector3(0, 0, 3)


func _populate() -> void:
	player.skills_enabled = false
	if Profile.bag.size() >= Profile.BAG_SIZE - 6:
		_warn_full_bag.call_deferred()
	camera_rig.zoom = 1.2
	var portal := ExitPortal.new()
	portal.position = Vector3(-2, 0, -5.4)
	add_child(portal)
	portal.set_physics_process(false)
	portal.activate()
	_add_station("심연으로 내려가기", portal.position, null, _open_regions)
	_add_station("대장간", Vector3(-9.0, 0, 0), preload("res://assets/icons/anvil.svg"), func() -> void: ui.show_modal(SmithMenu.new()))
	_add_station("도감", Vector3(5.5, 0, -5.8), preload("res://assets/icons/book-cover.svg"), func() -> void: ui.show_modal(CodexMenu.new()))
	_add_station("거울", Vector3(9.0, 0, 0), preload("res://assets/icons/robe.svg"), func() -> void: ui.open_inventory(4))
	_add_station("직업의 제단", Vector3(1.8, 0, -5.8), preload("res://assets/icons/crossed-swords.svg"), _open_classes)
	_quick_bar()
	Sfx.music(&"music_ambient")
	ui.hud.show_banner("모험가 길드", "돌아온 것을 환영한다" if Profile.runs else "")


## 걸어가지 않고도 시설을 바로 여는 줄.
func _quick_bar() -> void:
	bar = HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 10)
	ui.hud.add_child(bar)
	for entry: Array in [["출정", _open_regions], ["대장간", stations[1].action], ["도감", stations[2].action], ["모험가", ui.open_inventory], ["직업", _open_classes]]:
		var chip := UiStyle.chip(entry[0], func() -> void:
			if not ui.is_open() and not Router.busy:
				entry[1].call(), 104)
		chip.focus_mode = Control.FOCUS_NONE
		if bar.get_child_count() == 0:
			UiStyle.primary(chip)
		bar.add_child(chip)
	_badge()
	Profile.changed.connect(_badge)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	if Controls.touch:
		bar.position.x -= Hud.TOUCH_MAP.x + 180


## 받을 의뢰 보상이 있으면 도감 단추에 수를 적는다.
func _badge() -> void:
	var count := AchievementData.waiting()
	var chip: Button = bar.get_child(2)
	chip.text = "도감  %d" % count if count else "도감"
	chip.add_theme_color_override(&"font_color", UiStyle.GOOD if count else UiStyle.TEXT)


func _open_regions() -> void:
	var menu := RegionMenu.new()
	menu.chosen.connect(func(id: StringName) -> void:
		Run.region_id = id
		Router.go(Router.ENDLESS if id == Run.ENDLESS else Router.DUNGEON))
	ui.show_modal(menu)


func _open_classes() -> void:
	var menu := ClassMenu.new()
	menu.confirm_text = "이 직업으로 바꾼다"
	menu.chosen.connect(func(id: StringName) -> void:
		if id != Profile.class_id:
			Profile.select_class(id)
			Router.go(Router.HUB))
	ui.show_modal(menu)


func _add_station(title: String, pos: Vector3, icon: Texture2D, action: Callable) -> void:
	stations.append({"title": title, "pos": pos, "action": action})
	if icon:
		dungeon._begin_chunk(0)
		dungeon.add_prop("table_medium", pos, 0.0 if pos.z < -3.0 else 90.0, 1.0)
		dungeon._flush()
		var sprite := Sprite3D.new()
		sprite.texture = icon
		sprite.pixel_size = 0.011
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.modulate = Color(1.0, 0.85, 0.55)
		sprite.position = pos + Vector3.UP * 2.0
		add_child(sprite)
	var label := Label3D.new()
	label.text = title
	label.font = UiStyle.HEAD_FONT
	label.font_size = 52
	label.pixel_size = 0.008
	label.outline_size = 14
	label.modulate = Color(1.0, 0.9, 0.7)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = pos + Vector3.UP * 3.1
	add_child(label)


func _physics_process(_delta: float) -> void:
	_near = {}
	for station in stations:
		if player.global_position.distance_to(station.pos) < REACH:
			_near = station
	ui.hud.prompt = (_near.title if Controls.touch else "[%s]  %s" % [Controls.key_text(&"skill_2"), _near.title]) if _near and not ui.is_open() else ""


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"map") and not ui.is_open() and not Router.busy:
		get_viewport().set_input_as_handled()
		_open_regions()
		return
	if event.is_action_pressed(&"skill_2") and _near and not ui.is_open() and not Router.busy:
		get_viewport().set_input_as_handled()
		Sfx.play(&"ui_click", -8.0)
		_near.action.call()


## 가방이 거의 차면 다음 탐험에서 장비를 못 줍는다. 떠나기 전에 알린다.
func _warn_full_bag() -> void:
	await get_tree().create_timer(1.2).timeout
	Events.toast.emit("가방 %d / %d  모험가 창의 일괄 정리로 비워라" % [Profile.bag.size(), Profile.BAG_SIZE], null, Color(1.0, 0.7, 0.4))
