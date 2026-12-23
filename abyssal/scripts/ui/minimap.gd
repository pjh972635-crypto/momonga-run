class_name Minimap
extends Control
## 발견한 방만 그리는 미니맵.

const SCALE := 5.6
const ICONS := {
	DungeonLayout.RoomType.BOSS: preload("res://assets/icons/crown.svg"),
	DungeonLayout.RoomType.ELITE: preload("res://assets/icons/horned-skull.svg"),
	DungeonLayout.RoomType.TREASURE: preload("res://assets/icons/locked-chest.svg"),
	DungeonLayout.RoomType.REST: preload("res://assets/icons/campfire.svg"),
	DungeonLayout.RoomType.EVENT: preload("res://assets/icons/uncertainty.svg"),
	DungeonLayout.RoomType.SECRET: preload("res://assets/icons/gems.svg"),
}

var _stage: DungeonStage


func setup(stage: DungeonStage) -> void:
	_stage = stage
	visible = true


func _ready() -> void:
	clip_contents = true
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if _stage:
		queue_redraw()


func _draw() -> void:
	if _stage == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.035, 0.72))
	var here := Vector2(_stage.player.global_position.x, _stage.player.global_position.z) / DungeonLayout.CELL
	# 카메라가 45도 돌아가 있으므로 지도도 같은 방향으로 돌린다.
	draw_set_transform(size * 0.5, deg_to_rad(45.0))
	for cell in _stage.layout.cells:
		var id := _stage.layout.cells[cell]
		if id >= DungeonLayout.CORRIDOR and _stage.discovered.has(id):
			draw_rect(Rect2((Vector2(cell) - here - Vector2(0.5, 0.5)) * SCALE, Vector2.ONE * SCALE), Color(0.3, 0.29, 0.3))
	for room in _stage.layout.rooms:
		if not _stage.discovered.has(room.id):
			continue
		var rect := Rect2((Vector2(room.rect.position) - here - Vector2(0.5, 0.5)) * SCALE, Vector2(room.rect.size) * SCALE)
		var fill := Color(0.36, 0.35, 0.36)
		if room.locks():
			fill = Color(0.3, 0.42, 0.33) if _stage.cleared.has(room.id) else Color(0.5, 0.2, 0.18)
		draw_rect(rect, fill)
		draw_rect(rect, UiStyle.GOLD if room.id == _stage.chunk else Color(0, 0, 0, 0.6), false, 1.5)
	draw_set_transform(size * 0.5)
	for room in _stage.layout.rooms:
		if _stage.discovered.has(room.id) and ICONS.has(room.type):
			var pos := ((Vector2(room.macro * DungeonLayout.PITCH) - here) * SCALE).rotated(deg_to_rad(45.0))
			draw_texture_rect(ICONS[room.type], Rect2(pos - Vector2.ONE * 9, Vector2.ONE * 18), false, Color(1, 1, 1, 0.4 if _stage.cleared.has(room.id) else 0.95))
	var facing := _stage.player.forward()
	var dir := Vector2(facing.x, facing.z).rotated(deg_to_rad(45.0))
	draw_colored_polygon(PackedVector2Array([dir * 7.0, dir.rotated(2.5) * 5.5, dir.rotated(-2.5) * 5.5]), Color(0.95, 0.9, 0.7))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(Vector2.ONE, size - Vector2.ONE * 2), UiStyle.GOLD_DIM, false, 2.0)
