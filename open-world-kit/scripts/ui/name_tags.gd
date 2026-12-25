class_name NameTags
extends Control
## 세계의 이름표. 3D 해상도를 낮춘 화면에서도 읽히도록 화면 위에 바로 그린다.

const FADE := Vector2(13.0, 17.0)

## {pos, text, color} 목록. 자리는 글자가 뜰 높이까지 더한 값이다.
var tags: Array[Dictionary] = []
var who: Node3D


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true


func add(pos: Vector3, text: String, color := Color(1.0, 0.9, 0.7)) -> Dictionary:
	var tag := {"pos": pos, "text": text, "color": color}
	tags.append(tag)
	return tag


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_instance_valid(who):
		return
	var size_px := 22 if Controls.touch else 19
	var taken: Array[Rect2] = []
	var near := tags.filter(func(t: Dictionary) -> bool: return t.pos.distance_to(who.global_position) < FADE.y)
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.pos.distance_squared_to(who.global_position) < b.pos.distance_squared_to(who.global_position))
	for tag: Dictionary in near:
		var lifted: Vector3 = tag.pos + Vector3.UP * Ground.height(tag.pos)
		if camera.is_position_behind(lifted):
			continue
		var at := camera.unproject_position(lifted)
		var width := UiStyle.HEAD_FONT.get_string_size(tag.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
		var box := Rect2(at - Vector2(width * 0.5 + 6.0, size_px), Vector2(width + 12.0, size_px + 6.0))
		# 가까운 이름이 자리를 갖고, 겹치는 이름은 위로 비킨다.
		for other in taken:
			if box.intersects(other):
				box.position.y = other.position.y - box.size.y - 2.0
		taken.append(box)
		var alpha := remap(clampf(tag.pos.distance_to(who.global_position), FADE.x, FADE.y), FADE.x, FADE.y, 1.0, 0.0)
		draw_rect(box, Color(0.03, 0.03, 0.05, 0.5 * alpha))
		# 놀란 정도: 이름 아래의 가는 막대
		if tag.get("gauge", -1.0) >= 0.0:
			var full := Rect2(box.position + Vector2(4.0, box.size.y + 3.0), Vector2(box.size.x - 8.0, 5.0))
			draw_rect(full.grow(1.5), Color(0.03, 0.03, 0.05, 0.75 * alpha))
			draw_rect(Rect2(full.position, Vector2(full.size.x * tag.gauge, full.size.y)), Color(Color(0.55, 0.9, 0.6).lerp(Color(1.0, 0.35, 0.25), tag.gauge), alpha))
		draw_string(UiStyle.HEAD_FONT, box.position + Vector2(6.0, size_px - 1.0), tag.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, Color(tag.color, alpha))
