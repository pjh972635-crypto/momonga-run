class_name MainMenu
extends Node3D
## 메인 메뉴와 직업 선택.

var _visual: CharacterVisual
var _root: Control


func _ready() -> void:
	Profile.take_back()
	var layout := DungeonLayout.single_room(DungeonLayout.RoomType.HUB, Vector2i(5, 4))
	$Dungeon.build(layout, 3)
	RenderingServer.global_shader_parameter_set(&"cutout_player", Vector3(0, -50, 0))
	RenderingServer.global_shader_parameter_set(&"cutout_camera", $Camera3D.global_position)
	$KeyLight.shadow_enabled = Settings.can_point_shadow()
	$Environment.environment.ssao_enabled = Settings.can_ssao()
	Settings.match_brightness($Environment.environment, 0.62)
	Ink.add_to($Camera3D)
	var data := Database.player_class(Profile.class_id)
	_visual = CharacterVisual.new()
	_visual.position = Vector3(1.75, 0, -1.3)
	_visual.rotation.y = deg_to_rad(-14)
	add_child(_visual)
	_visual.dress(data, null)
	PlayerLook.new(_visual, data).refresh(Profile.equipped, Profile.looks_of(data.id))
	_visual.loop(data.idle_anim)
	_root = $UI/Root
	# 글자가 읽히도록 왼쪽을 어둡게 덮는다.
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.01, 0.01, 0.02, 0.93))
	gradient.set_color(1, Color(0.01, 0.01, 0.02, 0.0))
	gradient.set_offset(0, 0.25)
	gradient.set_offset(1, 0.72)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	var shade := TextureRect.new()
	shade.texture = texture
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$UI.add_child(shade)
	$UI.move_child(shade, 0)
	Sfx.music(&"music_ambient")
	show_main()


func _column(left := 90.0 if Controls.touch else 150.0) -> VBoxContainer:
	for child in _root.get_children():
		child.queue_free()
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	column.offset_left = left
	column.offset_right = left + 760
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override(&"separation", 14)
	_root.add_child(column)
	column.minimum_size_changed.connect(func() -> void: _fit.call_deferred(column))
	return column


## 뒤로 가기(ESC): 열린 창을 닫고, 첫 화면이면 휴대폰에서만 게임을 끝낸다.
func _input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"pause") or Router.busy:
		return
	for child in $UI.get_children():
		if child is Modal and not child.is_queued_for_deletion():
			child.close()
			return
	if Controls.touch and not OS.has_feature("web"):
		get_tree().quit()


## 화면이 낮으면 메뉴 전체를 줄인다.
func _fit(column: VBoxContainer) -> void:
	var ratio := minf(1.0, (_root.size.y - 20.0) / maxf(column.get_combined_minimum_size().y, 1.0))
	column.scale = Vector2.ONE * ratio
	column.size.y = _root.size.y / ratio


func _left(node: Label) -> Label:
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return node


func _add_button(column: VBoxContainer, text: String, action: Callable, focus := false) -> Button:
	var node := UiStyle.button(text, action)
	node.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	node.custom_minimum_size = Vector2(420, (74 if focus else 64) if Controls.touch else (66 if focus else 56))
	column.add_child(node)
	if focus:
		UiStyle.primary(node)
		node.grab_focus.call_deferred()
	return node


func _add_small(grid: Control, text: String, action: Callable) -> void:
	var node := UiStyle.button(text, action)
	node.custom_minimum_size = Vector2(170, 62) if Controls.touch else Vector2(204, 48)
	grid.add_child(node)


## 어디까지 왔는지 한눈에: 직업, 숙련도, 열린 지역, 최고 물결.
func _progress(column: VBoxContainer) -> void:
	var data := Database.player_class(Profile.class_id)
	var box := UiStyle.card(column, Vector2(420, 0), data.power_color.darkened(0.45), Color(0.05, 0.045, 0.065, 0.82))
	box.get_parent().size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var head := UiStyle.row(box, 14)
	head.add_child(UiStyle.icon(data.skills[0].icon, 48, data.power_color))
	var names := UiStyle.column(head, 0, 0)
	names.add_child(_left(UiStyle.label("%s   숙련도 %d" % [data.display_name, Profile.mastery_level()], UiStyle.HEAD_FONT, 22, UiStyle.GOLD)))
	var open := RegionData.ordered().filter(func(r: RegionData) -> bool: return Profile.region_clears.get(String(r.id), 0) > 0).size()
	var mine := Profile.descent_record()
	if mine:
		var line := "%d승 / %d판    최고 %d걸음" % [mine.get("wins", 0), mine.get("runs", 0), mine.get("best", 0)]
		if Profile.open_night(false):
			line += "    %s까지 열렸다" % Night.title(Profile.open_night(false))
		names.add_child(_left(UiStyle.label(line, UiStyle.BODY_FONT, 19 if Controls.touch else 17, Color(0.6, 0.92, 0.65))))
	else:
		names.add_child(_left(UiStyle.label("첫 판이 기다린다", UiStyle.BODY_FONT, 19 if Controls.touch else 17, UiStyle.TEXT_DIM.lightened(0.2))))
	# 옛길을 다녀 본 이에게만 적는다.
	if open or Profile.best_wave():
		var note := "돌파한 지역 %d / %d" % [open, RegionData.ordered().size()]
		if Profile.best_wave():
			note += "    최고 물결 %d" % Profile.best_wave()
		names.add_child(_left(UiStyle.label(note, UiStyle.BODY_FONT, 19 if Controls.touch else 17, UiStyle.TEXT_DIM.lightened(0.2))))


func show_main() -> void:
	var column := _column()
	column.add_child(_left(UiStyle.label("ABYSSAL", UiStyle.TITLE_FONT, 96 if Controls.touch else 128, UiStyle.GOLD)))
	column.add_child(_left(UiStyle.label("THE LOST DEPTHS", UiStyle.TITLE_FONT, 31)))
	var line := UiStyle.rule(420, UiStyle.GOLD)
	line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(line)
	column.add_child(UiStyle.gap(18))
	if Profile.exists:
		_progress(column)
		if CoopMenu.has_invite():
			_add_button(column, "초대받은 방으로", Router.go.bind(Router.HUB), true)
		else:
			_add_button(column, "이어서 내려가기" if Bookmark.exists() else "심연으로 내려가기", _descend, true)
			if Profile.descent_runs():
				var mine := Daily.record(Daily.today())
				_add_button(column, "오늘의 판" + ("  이어서" if Bookmark.exists(true) else "" if mine.is_empty() else "  ·  끝까지" if mine.won else "  ·  %d걸음" % mine.step), _open_daily)
			_add_button(column, "야영지로", Router.go.bind(Router.HUB))
	elif CoopMenu.has_invite():
		column.add_child(_left(UiStyle.label("친구의 초대를 받았다. 직업을 고르면 바로 친구의 방으로 간다", UiStyle.BODY_FONT, 21, UiStyle.GOLD_BRIGHT)))
	if not Profile.exists:
		_add_button(column, "새 게임", show_classes, true)
	# 자주 누르지 않는 것은 작게 모은다.
	var rest := GridContainer.new()
	rest.columns = 4 if Controls.touch else 2
	rest.add_theme_constant_override(&"h_separation", 12)
	rest.add_theme_constant_override(&"v_separation", 10)
	column.add_child(rest)
	if Profile.exists:
		_add_small(rest, "새 게임", _confirm_new)
	_add_small(rest, "설정", func() -> void:
		var menu := SettingsMenu.new()
		menu.pauses = false
		$UI.add_child(menu))
	_add_small(rest, "제작 정보", func() -> void: $UI.add_child(CreditsMenu.new()))
	if not OS.has_feature("web"):
		_add_small(rest, "종료", get_tree().quit)
	column.add_child(UiStyle.gap(8))
	column.add_child(_left(UiStyle.label("v%s" % ProjectSettings.get_setting("application/config/version"), UiStyle.BODY_FONT, 16, UiStyle.TEXT_DIM)))


## 야영지를 거치지 않고 바로 한 판을 시작한다.
func _descend() -> void:
	if Bookmark.exists():
		var menu := ResumeMenu.new()
		menu.pauses = false
		menu.resumed.connect(_go_down.bind(true))
		menu.renewed.connect(_ask_night)
		menu.turned_daily.connect(_open_daily)
		$UI.add_child(menu)
		return
	_ask_night()


func _ask_night() -> void:
	if Profile.descent_runs() == 0:
		_go_down(false)
		return
	var menu := NightMenu.new()
	menu.pauses = false
	menu.chosen.connect(_go_down.bind(false))
	menu.turned_daily.connect(_open_daily)
	$UI.add_child(menu)


func _open_daily() -> void:
	var menu := DailyMenu.new()
	menu.pauses = false
	menu.chosen.connect(func() -> void: Router.go(Router.DESCENT))
	$UI.add_child(menu)


func _go_down(resume: bool) -> void:
	DescentStage.resume = resume
	Run.region_id = Run.DESCENT
	Router.go(Router.DESCENT)


func _confirm_new() -> void:
	var column := _column()
	column.add_child(_left(UiStyle.label("새 게임", UiStyle.HEAD_FONT, 54, UiStyle.GOLD)))
	column.add_child(_left(UiStyle.label("기존 기록과 장비가 모두 사라진다.", UiStyle.BODY_FONT, 22)))
	column.add_child(UiStyle.gap(20))
	_add_button(column, "돌아가기", show_main, true)
	_add_button(column, "기록을 지우고 시작", show_classes)


func show_classes() -> void:
	show_main()
	var menu := ClassMenu.new()
	menu.pauses = false
	menu.chosen.connect(_start)
	_root.hide()
	_visual.hide()
	menu.closed.connect(func() -> void:
		_root.show()
		_visual.show())
	$UI.add_child(menu)


func _start(id: StringName) -> void:
	Profile.reset(id)
	# 초대받은 이는 친구가 기다리므로 첫 무대를 건너뛴다. 야영지의 제단에서 직업을 다시 고르면 볼 수 있다.
	Router.go(Router.HUB if CoopMenu.has_invite() else Router.PROLOGUE)
