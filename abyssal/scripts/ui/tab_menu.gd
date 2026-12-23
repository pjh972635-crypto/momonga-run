class_name TabMenu
extends Modal
## 위쪽 탭으로 쪽을 넘기는 큰 창. 하위 클래스는 _tabs()로 [이름, 내용을 채우는 함수] 목록을 준다.

const BODY := Vector2(1560, 760)

var title := ""
var page := 0
var body: Control

var _buttons: Array[Button] = []
var _entries: Array = []


func _init() -> void:
	dim = 0.88


func _tabs() -> Array:
	return []


func _fill() -> void:
	_entries = _tabs()
	column.add_theme_constant_override(&"separation", 16)
	var top := UiStyle.row(column, 10)
	var name_label := UiStyle.label(title, UiStyle.HEAD_FONT, 34, UiStyle.GOLD)
	name_label.custom_minimum_size.x = 190
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	top.add_child(name_label)
	for i in _entries.size():
		var tab := UiStyle.chip(_entries[i][0], open_page.bind(i), 160)
		tab.name = "Tab%d" % i
		top.add_child(tab)
		_buttons.append(tab)
	var filler := Control.new()
	filler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(filler)
	top.add_child(UiStyle.chip("닫기", close, 120))
	body = Control.new()
	body.custom_minimum_size = BODY
	column.add_child(body)
	open_page(page)
	_buttons[page].grab_focus.call_deferred()


func open_page(index: int) -> void:
	page = index
	for i in _buttons.size():
		_buttons[i].add_theme_color_override(&"font_color", UiStyle.GOLD if i == index else UiStyle.TEXT_DIM)
	refresh()


## 보고 있던 위치를 지키며 지금 쪽을 다시 그린다.
func refresh() -> void:
	var offsets: Array[int] = []
	for view: ScrollContainer in body.find_children("*", "ScrollContainer", true, false):
		offsets.append(view.scroll_vertical)
	var same: bool = body.get_meta(&"page", -1) == page
	body.set_meta(&"page", page)
	UiStyle.clear(body)
	_entries[page][1].call(body)
	# 목록 안의 버튼 위에서 손가락을 끌어도 목록이 굴러가게 한다.
	for view: ScrollContainer in body.find_children("*", "ScrollContainer", true, false):
		for button: Button in view.find_children("*", "Button", true, false):
			button.mouse_filter = Control.MOUSE_FILTER_PASS
	if not same or offsets.is_empty():
		return
	await get_tree().process_frame
	var views := body.find_children("*", "ScrollContainer", true, false)
	for i in mini(offsets.size(), views.size()):
		views[i].scroll_vertical = offsets[i]


## 몸통 전체를 쓰는 가로 줄.
func columns(separation := 20) -> HBoxContainer:
	var row := UiStyle.row(body, separation)
	row.name = "Row"
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return row


## 쪽지: 왼쪽 그림, 오른쪽 제목과 설명.
static func entry(parent: Node, icon: Texture2D, tone: Color, title_text: String, note: String, detail: String, size := 52.0) -> VBoxContainer:
	var line := UiStyle.row(parent, 14)
	line.add_child(UiStyle.icon(icon, size, tone))
	var box := UiStyle.column(line, 0, 1)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := UiStyle.row(box, 12)
	head.add_child(UiStyle.label(title_text, UiStyle.HEAD_FONT, 21))
	if note:
		head.add_child(UiStyle.label(note, UiStyle.BODY_FONT, UiStyle.SIZE_NOTE, UiStyle.TEXT_DIM))
	if detail:
		box.add_child(UiStyle.text(detail, UiStyle.TEXT_DIM.lightened(0.15), 17))
	return box
