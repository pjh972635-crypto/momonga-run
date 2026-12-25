class_name Modal
extends Control
## 화면을 멈추고 뜨는 창의 공통 동작. 하위 클래스는 _fill()에서 내용을 채운다.

signal closed()

var dim := 0.72
var pauses := true
## ESC로 닫을 수 있는가.
var dismissible := true
var column: VBoxContainer

## 협동 던전에서는 세상이 멈추지 않는다. 그동안 손만 뗀다.
static var _open := 0
static var _sheltered := 0
## 고르는 동안 다치지 않는 창인가. 싸움이 없을 때만 열리는 창에 쓴다.
var shelters := false

var _center := CenterContainer.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.01, 0.02, dim)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	add_child(_center)
	column = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 14)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	_center.add_child(column)
	column.minimum_size_changed.connect(_fit.call_deferred)
	resized.connect(_fit)
	if pauses and Coop.is_on():
		pauses = false
		_open += 1
		_sheltered += int(shelters)
		tree_exiting.connect(func() -> void:
			_open -= 1
			_sheltered -= int(shelters), CONNECT_ONE_SHOT)
	if pauses:
		get_tree().paused = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.12)
	_fill()
	_fit()
	if Controls.touch:
		_shield()


## 화면보다 큰 내용은 줄여서 모두 보이게 한다.
func _fit() -> void:
	var need := column.get_combined_minimum_size()
	var inset := TouchControls.safe_insets(size)
	var room := size - Vector2(inset.x + inset.z, inset.y + inset.w)
	var ratio := minf(1.0, minf((room.x - 24.0) / maxf(need.x, 1.0), (room.y - 20.0) / maxf(need.y, 1.0)))
	_center.scale = Vector2.ONE * ratio
	_center.position = Vector2(inset.x, inset.y)
	_center.size = room / ratio


## 공격 버튼을 두드리던 손가락이 막 열린 창을 누르지 않게 잠깐 막는다.
func _shield() -> void:
	var guard := Control.new()
	guard.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(guard)
	get_tree().create_timer(0.35).timeout.connect(guard.queue_free)


func _fill() -> void:
	pass


## 창을 보느라 손을 뗀 상태인가.
static func holding() -> bool:
	return _open > 0


static func sheltering() -> bool:
	return _sheltered > 0


## 뒤로 가기(ESC). 안쪽 쪽이 있는 창은 먼저 거기서 나온다.
func back() -> void:
	close()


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
		UiStyle.primary(node)
		(func() -> void:
			if is_instance_valid(node) and node.is_inside_tree():
				node.grab_focus()).call_deferred()
	return node


func clear_column() -> void:
	for child in column.get_children():
		column.remove_child(child)
		child.queue_free()
