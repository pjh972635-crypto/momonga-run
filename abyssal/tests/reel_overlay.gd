extends Control
## 세로 영상용 화면 표시: 피해 숫자, 적 체력, 보스 체력만 크게 그린다.

var hud: Hud


func _process(_delta: float) -> void:
	queue_redraw()


func _label(pos: Vector2, text: String, font_size: int, color: Color) -> void:
	var font: Font = UiStyle.HEAD_FONT
	pos.x -= font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x * 0.5
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, maxi(6, font_size / 5), Color(0, 0, 0, color.a * 0.8))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_instance_valid(hud):
		return
	for id: int in hud._enemies:
		var enemy := instance_from_id(id) as Enemy
		if enemy == null or enemy is Boss or hud._enemies[id].shown <= 0.0:
			continue
		var pos := camera.unproject_position(enemy.global_position + Vector3.UP * 2.75 * enemy.data.model_scale) - Vector2(55, 0)
		draw_rect(Rect2(pos - Vector2(3, 3), Vector2(116, 16)), Color(0, 0, 0, 0.75))
		draw_rect(Rect2(pos, Vector2(110.0 * enemy.health / enemy.max_health, 10)), Color(0.85, 0.16, 0.13))
	for number: Dictionary in hud._numbers:
		var t: float = number.age / Hud.NUMBER_LIFE
		var pop := 1.0 + 0.7 * pow(1.0 - minf(t * 6.0, 1.0), 2.0)
		var color: Color = number.color
		color.a = clampf((1.0 - t) * 3.0, 0.0, 1.0)
		_label(camera.unproject_position(number.pos) + Vector2(number.drift * t, -100.0 * (1.0 - pow(1.0 - t, 3.0))), number.text, int(number.size * pop * 1.7), color)
	var boss: Boss = hud._bosses[0].boss if hud._bosses else null
	if is_instance_valid(boss) and not boss.is_dead:
		var bar := Vector2(760, 24)
		var pos := Vector2((size.x - bar.x) * 0.5, 390)
		_label(pos + Vector2(bar.x * 0.5, -18), boss.data.display_name, 42, UiStyle.GOLD)
		draw_rect(Rect2(pos - Vector2(4, 4), bar + Vector2(8, 8)), UiStyle.GOLD_DIM)
		draw_rect(Rect2(pos - Vector2(2, 2), bar + Vector2(4, 4)), Color(0.03, 0.02, 0.03))
		draw_rect(Rect2(pos, Vector2(bar.x * (hud._bosses[0].ghost if hud._bosses else 1.0), bar.y)), Color(0.95, 0.78, 0.55))
		draw_rect(Rect2(pos, Vector2(bar.x * boss.health / boss.max_health, bar.y)), Color(0.7, 0.1, 0.32))
