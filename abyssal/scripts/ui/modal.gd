class_name Modal
extends Control
## 화면을 멈추고 뜨는 창의 공통 동작. 하위 클래스는 _fill()에서 내용을 채운다.

signal closed()

var dim := 0.72
var pauses := true
## ESC로 닫을 수 있는가.
var dismissible := true
var column: VBoxContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.01, 0.02, dim)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	column = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 14)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(column)
	if pauses:
		get_tree().paused = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)
	_fill()


func _fill() -> void:
	pass


func close() -> void:
	if is_queued_for_deletion():
		return
	if pauses:
		get_tree().paused = false
	closed.emit()
	queue_free()


func add_button(text: String, action: Callable, focus := false) -> Button:
	var node := UiStyle.button(text, action)
	node.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(node)
	if focus:
		node.grab_focus.call_deferred()
	return node


func clear_column() -> void:
	for child in column.get_children():
		column.remove_child(child)
		child.queue_free()
