class_name GameUi
extends CanvasLayer
## HUD와 창(모달)을 관리한다. 창은 한 번에 하나만 열린다.

var player: Player
var modal: Modal

@onready var hud: Hud = $Hud


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func bind(target: Player) -> void:
	player = target
	hud.bind(target)


func is_open() -> bool:
	return is_instance_valid(modal) and not modal.is_queued_for_deletion()


func show_modal(next: Modal) -> void:
	if is_open():
		modal.close()
	modal = next
	hud.clear_banner()
	add_child(next)


func open_level_up() -> void:
	show_modal(LevelUpMenu.new())


func open_result(result: Dictionary) -> void:
	hud.visible = false
	var menu := ResultMenu.new()
	menu.result = result
	show_modal(menu)


func _input(event: InputEvent) -> void:
	if Router.busy or player == null:
		return
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		if not is_open():
			if not player.is_dead:
				show_modal(PauseMenu.new())
		elif modal.dismissible:
			modal.close()
	elif event.is_action_pressed(&"inventory"):
		get_viewport().set_input_as_handled()
		if not is_open():
			if not player.is_dead:
				var menu := InventoryMenu.new()
				menu.player = player
				show_modal(menu)
		elif modal is InventoryMenu:
			modal.close()
