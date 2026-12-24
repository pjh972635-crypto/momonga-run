extends CanvasLayer
## 화면 전환. 검은 화면으로 덮은 뒤 씬을 바꾼다.

const MENU := "res://scenes/main_menu.tscn"
const DUNGEON := "res://scenes/dungeon.tscn"
const ENDLESS := "res://scenes/endless.tscn"
const HUB := "res://scenes/hub.tscn"

var busy := false

var _shade := ColorRect.new()


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shade.color = Color(0, 0, 0, 0)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)


func go(scene: String, fade := 0.35) -> void:
	if busy:
		return
	busy = true
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween()
	tween.tween_property(_shade, "color:a", 1.0, fade)
	await tween.finished
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().change_scene_to_file(scene)
	await get_tree().scene_changed
	await get_tree().process_frame
	var stage := get_tree().current_scene as Stage
	if stage and stage.player:
		await Vfx.warm_up(stage.player.global_position, stage.player.class_data)
	busy = false
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	create_tween().tween_property(_shade, "color:a", 0.0, fade * 1.4)
