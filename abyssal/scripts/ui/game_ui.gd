class_name GameUi
extends CanvasLayer
## HUD와 창(모달)을 관리한다. 창은 한 번에 하나만 열린다.

var player: Player
var modal: Modal
var pad: TouchControls

@onready var hud: Hud = $Hud


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func bind(target: Player) -> void:
	player = target
	hud.bind(target)
	if Controls.touch:
		pad = TouchControls.new()
		add_child(pad)
		pad.setup(target, hud)
		_fit_safe_area()
		get_viewport().size_changed.connect(_fit_safe_area)


## 노치에 HUD가 가려지지 않게 안쪽으로 민다.
func _fit_safe_area() -> void:
	var inset := TouchControls.safe_insets(get_viewport().get_visible_rect().size)
	hud.offset_left = inset.x
	hud.offset_top = inset.y
	hud.offset_right = -inset.z
	hud.offset_bottom = -inset.w
	hud.overlay.offset_left = -inset.x
	hud.overlay.offset_top = -inset.y
	hud.overlay.offset_right = inset.z
	hud.overlay.offset_bottom = inset.w


## 전화가 오거나 앱을 내리면 멈춘다.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and pad:
		pad.clear(true)
	if what == NOTIFICATION_APPLICATION_PAUSED and player and Run.active and not player.is_dead and not Router.busy and not is_open():
		open_pause()


func is_open() -> bool:
	return is_instance_valid(modal) and not modal.is_queued_for_deletion()


func show_modal(next: Modal) -> void:
	if is_open():
		modal.close()
	modal = next
	hud.clear_banner()
	if pad:
		pad.clear()
	add_child(next)


func open_inventory(page := 0) -> void:
	var menu := InventoryMenu.new()
	menu.player = player
	menu.page = page
	show_modal(menu)


func open_map() -> void:
	var stage := get_parent() as DungeonStage
	if stage:
		var menu := MapMenu.new()
		menu.stage = stage
		show_modal(menu)


func open_pause() -> void:
	var menu := PauseMenu.new()
	menu.ui = self
	show_modal(menu)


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
				open_pause()
		elif modal.dismissible:
			modal.close()
	elif event.is_action_pressed(&"inventory"):
		get_viewport().set_input_as_handled()
		if not is_open():
			if not player.is_dead:
				open_inventory()
		elif modal is InventoryMenu:
			modal.close()
	elif event.is_action_pressed(&"map") and get_parent() is DungeonStage:
		get_viewport().set_input_as_handled()
		if not is_open():
			if not player.is_dead:
				open_map()
		elif modal is MapMenu:
			modal.close()
