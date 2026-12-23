class_name MainMenu
extends Node3D
## 메인 메뉴와 직업 선택.

const PLANNED: Array[String] = ["마법사", "도적", "궁수", "성직자", "광전사"]

var _visual: CharacterVisual
var _root: Control


func _ready() -> void:
	var layout := DungeonLayout.single_room(DungeonLayout.RoomType.HUB, Vector2i(5, 4))
	$Dungeon.build(layout, 3)
	RenderingServer.global_shader_parameter_set(&"cutout_player", Vector3(0, -50, 0))
	RenderingServer.global_shader_parameter_set(&"cutout_camera", $Camera3D.global_position)
	var data := Database.player_class(&"knight")
	_visual = CharacterVisual.new()
	_visual.position = Vector3(1.6, 0, -2.2)
	_visual.rotation.y = deg_to_rad(12)
	add_child(_visual)
	_visual.setup(data.model, data.hidden_nodes, null, null, data.rim_color)
	_visual.set_part_visible("1H_Sword", true)
	_visual.loop(&"Idle")
	_root = $UI/Root
	# 글자가 읽히도록 왼쪽을 어둡게 덮는다.
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.01, 0.01, 0.02, 0.93))
	gradient.set_color(1, Color(0.01, 0.01, 0.02, 0.0))
	gradient.set_offset(0, 0.25)
	gradient.set_offset(1, 0.72)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	var shade := TextureRect.new()
	shade.texture = texture
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$UI.add_child(shade)
	$UI.move_child(shade, 0)
	Sfx.music(&"music_ambient")
	show_main()


func _column(left := 150.0) -> VBoxContainer:
	for child in _root.get_children():
		child.queue_free()
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	column.offset_left = left
	column.offset_right = left + 760
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override(&"separation", 14)
	_root.add_child(column)
	return column


func _left(node: Label) -> Label:
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return node


func _add_button(column: VBoxContainer, text: String, action: Callable, focus := false) -> Button:
	var node := UiStyle.button(text, action)
	node.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(node)
	if focus:
		node.grab_focus.call_deferred()
	return node


func show_main() -> void:
	var column := _column()
	column.add_child(_left(UiStyle.label("ABYSSAL", UiStyle.TITLE_FONT, 128, UiStyle.GOLD)))
	column.add_child(_left(UiStyle.label("THE LOST DEPTHS", UiStyle.TITLE_FONT, 31)))
	column.add_child(UiStyle.gap(56))
	if Profile.exists:
		_add_button(column, "이어하기", Router.go.bind(Router.HUB), true)
	_add_button(column, "새 게임", _confirm_new if Profile.exists else show_classes, not Profile.exists)
	_add_button(column, "설정", func() -> void:
		var menu := SettingsMenu.new()
		menu.pauses = false
		$UI.add_child(menu))
	_add_button(column, "제작 정보", func() -> void: $UI.add_child(CreditsMenu.new()))
	_add_button(column, "종료", get_tree().quit)
	column.add_child(UiStyle.gap(24))
	column.add_child(_left(UiStyle.label("v%s 개발 빌드" % ProjectSettings.get_setting("application/config/version"), UiStyle.BODY_FONT, 16, UiStyle.TEXT_DIM)))


func _confirm_new() -> void:
	var column := _column()
	column.add_child(_left(UiStyle.label("새 게임", UiStyle.HEAD_FONT, 54, UiStyle.GOLD)))
	column.add_child(_left(UiStyle.label("기존 기록과 장비가 모두 사라진다.", UiStyle.BODY_FONT, 22)))
	column.add_child(UiStyle.gap(20))
	_add_button(column, "돌아가기", show_main, true)
	_add_button(column, "기록을 지우고 시작", show_classes)


func show_classes() -> void:
	var data := Database.player_class(&"knight")
	var column := _column()
	column.add_child(_left(UiStyle.label("직업 선택", UiStyle.HEAD_FONT, 34, UiStyle.TEXT_DIM)))
	column.add_child(_left(UiStyle.label(data.display_name, UiStyle.HEAD_FONT, 68, UiStyle.GOLD)))
	var body := _left(UiStyle.label(data.description, UiStyle.BODY_FONT, 22))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(body)
	column.add_child(_left(UiStyle.label("체력 %d    공격력 %d    방어력 %d    기력 %d" % [data.max_health, data.attack_power, data.defense, data.max_stamina], UiStyle.BODY_FONT, 21, UiStyle.TEXT_DIM)))
	for skill in data.skills:
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 16)
		row.add_child(UiStyle.icon(skill.icon, 46, UiStyle.GOLD))
		var text := _left(UiStyle.label("%s\n%s" % [skill.display_name, skill.description], UiStyle.BODY_FONT, 18))
		row.add_child(text)
		column.add_child(row)
	column.add_child(UiStyle.gap(10))
	_add_button(column, "이 직업으로 시작", _start, true)
	_add_button(column, "돌아가기", show_main)
	column.add_child(_left(UiStyle.label("준비 중인 직업:  " + "  ".join(PLANNED), UiStyle.BODY_FONT, 17, UiStyle.TEXT_DIM)))
	_visual.once(&"Cheer")
	get_tree().create_timer(1.6).timeout.connect(func() -> void: _visual.loop(&"Idle"))


func _start() -> void:
	Profile.reset()
	Router.go(Router.DUNGEON)
