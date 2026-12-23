class_name PauseMenu
extends Modal

## 거점과 탐험에서 지도, 모험가 창을 열 때 쓴다.
var ui: GameUi


func _fill() -> void:
	clear_column()
	column.add_child(UiStyle.label("일시정지", UiStyle.HEAD_FONT, 56))
	column.add_child(UiStyle.gap(16))
	add_button("계속하기", close, true)
	if ui:
		if Run.active:
			add_button("지도", ui.open_map)
		add_button("모험가", ui.open_inventory)
	add_button("설정", func() -> void:
		var settings := SettingsMenu.new()
		settings.pauses = false
		add_child(settings))
	if Run.active:
		add_button("탐험 포기", _confirm.bind(Router.HUB))
	add_button("메인 메뉴", _confirm.bind(Router.MENU) if Run.active else _leave.bind(Router.MENU))


## 탐험을 버리기 전에 무엇을 잃는지 알려준다.
func _confirm(scene: String) -> void:
	clear_column()
	column.add_child(UiStyle.label("탐험을 포기할까", UiStyle.HEAD_FONT, 50))
	column.add_child(UiStyle.label("금화 %d 중 절반을 잃는다. 주운 장비 %d개는 그대로 가져간다." % [Run.gold, Run.loot.size()], UiStyle.BODY_FONT, 21, UiStyle.TEXT_DIM))
	column.add_child(UiStyle.gap(16))
	add_button("돌아가기", _fill, true)
	add_button("포기하고 나가기", _leave.bind(scene))


func _leave(scene: String) -> void:
	Run.finish(false)
	Profile.save()
	Router.go(scene)
