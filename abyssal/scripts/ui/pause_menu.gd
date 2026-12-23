class_name PauseMenu
extends Modal


func _fill() -> void:
	clear_column()
	column.add_child(UiStyle.label("일시정지", UiStyle.HEAD_FONT, 56))
	column.add_child(UiStyle.gap(24))
	add_button("계속하기", close, true)
	add_button("설정", func() -> void:
		var settings := SettingsMenu.new()
		settings.pauses = false
		add_child(settings))
	if Run.active:
		add_button("탐험 포기 (금화 절반을 잃는다)", func() -> void:
			Run.finish(false)
			Router.go(Router.HUB)).custom_minimum_size.x = 460
	add_button("메인 메뉴 (탐험 포기)" if Run.active else "메인 메뉴", func() -> void:
		Run.finish(false)
		Profile.save()
		Router.go(Router.MENU))

