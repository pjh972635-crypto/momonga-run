class_name PauseMenu
extends Modal

## 야영지와 탐험에서 지도, 모험가 창을 열 때 쓴다.
var ui: GameUi


func _fill() -> void:
	clear_column()
	column.add_child(UiStyle.label("일시정지", UiStyle.HEAD_FONT, 46, UiStyle.GOLD))
	column.add_child(UiStyle.rule())
	var row := UiStyle.row(column, 26)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var list := UiStyle.column(row, 0, 12)
	var add := func(text: String, action: Callable) -> Button:
		var node := UiStyle.button(text, action)
		list.add_child(node)
		return node
	UiStyle.primary(add.call("계속하기", close)).grab_focus.call_deferred()
	if ui:
		if Run.active:
			add.call("지도", ui.open_map)
		add.call("모험가", ui.open_inventory)
	add.call("설정", func() -> void:
		var settings := SettingsMenu.new()
		settings.pauses = false
		add_child(settings))
	if Run.tale and Run.active:
		add.call("건너뛰고 야영지로", (get_tree().current_scene as PrologueStage).leave)
	elif Run.active:
		if _can_rest():
			add.call("적어 두고 나가기", _rest)
		add.call("여기서 마치기" if _keeps_all() else "탐험 포기", _confirm.bind(Router.HUB))
	if _can_rest():
		var at := get_tree().current_scene as DungeonStage
		_run_card(row, at)
		return
	add.call("메인 메뉴", _confirm.bind(Router.MENU) if Run.active and not Run.tale else _leave.bind(Router.MENU))
	var stage := get_tree().current_scene as DungeonStage
	if Run.active and stage:
		_run_card(row, stage)


## 지금 탐험의 상황: 할 일, 모은 것, 심연의 법칙.
func _run_card(row: Control, stage: DungeonStage) -> void:
	var box := UiStyle.card(row, Vector2(500, 0), stage.region.accent.darkened(0.35))
	box.add_child(UiStyle.heading(stage.region.display_name, stage.region.accent.lightened(0.25)))
	box.add_child(UiStyle.text("할 일   " + stage.objective(), UiStyle.TEXT, 19))
	var time := int(Run.stats.time)
	box.add_child(UiStyle.text("%d분 %02d초    처치 %d    금화 %d    장비 %d개" % [time / 60, time % 60, Run.stats.kills, Run.gold, Run.loot.size()], UiStyle.TEXT_DIM.lightened(0.15), 17))
	for id: String in Run.materials:
		var kind: MaterialData = Database.table("materials")[StringName(id)]
		var line := UiStyle.row(box, 8)
		line.add_child(UiStyle.icon(kind.icon, 26, kind.color))
		line.add_child(UiStyle.text("%s  %d" % [kind.display_name, Run.materials[id]], kind.color.lightened(0.3), 17))
	var player: Player = get_tree().get_first_node_in_group(&"player")
	box.add_child(UiStyle.rule())
	for build in player.class_data.lines():
		if build == ClassData.LUCK and build.count(Run.boons) == 0:
			continue
		_synergy(box, build.icon, build.display_name, build.state_text(Run.boons), player.class_data.power_color, build.count(Run.boons) > 0, build.rank(Run.boons) > 0)
	for fusion in FusionData.of(player.class_data.id):
		var have := fusion.progress(Run.boons)
		_synergy(box, fusion.icon, fusion.display_name, "발동 중" if fusion.is_awake(Run.boons) else "%d / %d" % [have, FusionData.NEED * 2], fusion.color, have > 0, fusion.is_awake(Run.boons))
	_vows(box)
	var endless := stage as EndlessStage
	if endless and endless.laws:
		box.add_child(UiStyle.rule())
		for id in endless.laws:
			var law: Dictionary = AbyssLaw.TABLE[id]
			var line := UiStyle.row(box, 10)
			line.add_child(UiStyle.icon(law.icon, 28, law.color))
			line.add_child(UiStyle.text("%s%s   %s" % [law.name, " %d" % endless.laws[id] if endless.laws[id] > 1 else "", law.text], UiStyle.TEXT, 16))


func _vows(box: Control) -> void:
	if Run.vows.is_empty():
		return
	box.add_child(UiStyle.rule())
	for id in Run.vows:
		var vow: Dictionary = Vow.TABLE[id]
		var line := UiStyle.row(box, 10)
		line.add_child(UiStyle.icon(vow.icon, 26, vow.color))
		line.add_child(UiStyle.text("%s   %s" % [vow.name, vow.text], UiStyle.TEXT, 16))


func _synergy(box: Control, icon: Texture2D, title: String, note: String, color: Color, begun: bool, on: bool) -> void:
	var line := UiStyle.row(box, 10)
	line.add_child(UiStyle.icon(icon, 26, color if begun else UiStyle.TEXT_DIM))
	line.add_child(UiStyle.text(title, UiStyle.TEXT if begun else UiStyle.TEXT_DIM, 17))
	line.add_child(UiStyle.label(note, UiStyle.BODY_FONT, 16, UiStyle.GOOD if on else UiStyle.TEXT_DIM))


## 이어지는 한 판은 걸음마다 적혀 있다. 잃는 것 없이 나갔다가 이어서 할 수 있다.
func _can_rest() -> bool:
	var stage := get_tree().current_scene as DescentStage
	return stage != null and Run.active and not Run.shared and Bookmark.exists(Run.daily != "")


func _rest() -> void:
	clear_column()
	column.add_child(UiStyle.label("쉬었다 갈까", UiStyle.HEAD_FONT, 50))
	column.add_child(UiStyle.label("여기까지 온 길은 적혀 있다. %s" % ("오늘 안에 '오늘의 판'에서 이어서 내려갈 수 있다." if Run.daily else "첫 화면에서 이어서 내려갈 수 있다.") + ("\n싸우던 중이면 이 싸움의 처음부터 다시 한다." if get_tree().current_scene.in_combat else ""), UiStyle.BODY_FONT, 21, UiStyle.TEXT_DIM))
	column.add_child(UiStyle.gap(16))
	add_button("돌아가기", _fill, true)
	add_button("나가기", func() -> void:
		Run.active = false
		Router.go(Router.MENU))


## 탐험을 버리기 전에 무엇을 잃는지 알려준다.
func _confirm(scene: String) -> void:
	clear_column()
	var stage := get_tree().current_scene as EndlessStage
	if stage and _keeps_all():
		column.add_child(UiStyle.label("여기서 마칠까", UiStyle.HEAD_FONT, 50))
		column.add_child(UiStyle.label(("%d걸음까지 내려왔다. 금화" if Run.is_descent() else "물결 %d까지 돌파했다. 금화") + " %d과 장비 %d개를 모두 가지고 돌아간다." % [Run.stats.rooms, Run.gold, Run.loot.size()], UiStyle.BODY_FONT, 21, UiStyle.TEXT_DIM))
		column.add_child(UiStyle.gap(16))
		add_button("더 버티기", _fill, true)
		add_button("마치고 정산하기", func() -> void:
			close()
			stage.settle())
		return
	column.add_child(UiStyle.label("탐험을 포기할까", UiStyle.HEAD_FONT, 50))
	column.add_child(UiStyle.label("금화 %d 중 절반을 잃는다. 주운 장비 %d개는 그대로 가져간다." % [Run.gold, Run.loot.size()], UiStyle.BODY_FONT, 21, UiStyle.TEXT_DIM))
	column.add_child(UiStyle.gap(16))
	add_button("돌아가기", _fill, true)
	add_button("포기하고 나가기", _leave.bind(scene))


## 지금 마쳐도 모두 가져가는가.
func _keeps_all() -> bool:
	var stage := get_tree().current_scene as DescentStage
	return Run.is_endless() or stage != null and stage.won


func _leave(scene: String) -> void:
	Run.finish(false)
	Profile.save()
	Router.go(scene)
