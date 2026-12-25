extends CanvasLayer
## 화면 전환. 검은 화면으로 덮은 뒤 씬을 바꾼다.

const HUB := "res://scenes/hub.tscn"

var busy := false

## 불러오는 동안 까만 화면 가운데에 뜨는 글.
var _card := VBoxContainer.new()
var _title: Label
var _tip: Label

var _shade := ColorRect.new()


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shade.color = Color(0, 0, 0, 0)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.add_theme_constant_override(&"separation", 16)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.modulate.a = 0.0
	add_child(_card)
	_title = UiStyle.label("", UiStyle.HEAD_FONT, 44, UiStyle.GOLD)
	_card.add_child(_title)
	_tip = UiStyle.label("", UiStyle.BODY_FONT, 21, UiStyle.TEXT_DIM.lightened(0.2))
	_card.add_child(_tip)


## 장면은 그대로 두고, 화면을 가린 사이에 무대만 바꾼다.
func veil(title: String, note: String, work: Callable, fade := 0.3) -> void:
	if busy:
		return
	busy = true
	_title.text = title
	_tip.text = note
	var tween := create_tween().set_parallel()
	tween.tween_property(_shade, "color:a", 1.0, fade)
	tween.tween_property(_card, "modulate:a", 1.0, fade)
	await tween.finished
	await get_tree().process_frame
	work.call()
	# 길찾기 지도는 물리 틱이 지나야 바뀐다.
	for i in 3:
		await get_tree().physics_frame
	await get_tree().create_timer(0.35).timeout
	busy = false
	var out := create_tween().set_parallel()
	out.tween_property(_shade, "color:a", 0.0, fade * 1.4)
	out.tween_property(_card, "modulate:a", 0.0, fade)


func go(scene: String, fade := 0.35) -> void:
	if busy:
		return
	busy = true
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween()
	tween.tween_property(_shade, "color:a", 1.0, fade)
	await tween.finished
	# 장면을 읽는 동안에는 화면이 멈춘다. 글이 먼저 그려지게 한다.
	await get_tree().process_frame
	await get_tree().process_frame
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
	var out := create_tween().set_parallel()
	out.tween_property(_shade, "color:a", 0.0, fade * 1.4)
	out.tween_property(_card, "modulate:a", 0.0, fade)
