class_name PauseMenu
extends Modal

## 거점과 탐험에서 지도, 모험가 창을 열 때 쓴다.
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
		add.call("모험가", ui.open_inventory)
	add.call("설정", func() -> void:
		var settings := SettingsMenu.new()
		settings.pauses = false
		add_child(settings))
	add.call("끝내기", _quit)



func _quit() -> void:
	Profile.save()
	get_tree().quit()
