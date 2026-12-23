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
## 큰 지도: 플레이어를 따라가지 않고 찾은 곳 전체를 창에 맞춘다.
var whole := false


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


## (가운데 칸, 칸 하나의 크기)
func _framing() -> Array:
	var here := Vector2(_stage.player.global_position.x, _stage.player.global_position.z) / DungeonLayout.CELL
	if not whole:
		return [here, SCALE]
	var low := Vector2.INF
	var high := -Vector2.INF
	for room in _stage.layout.rooms:
		if _stage.discovered.has(room.id):
			for corner: Vector2 in [Vector2(room.rect.position), Vector2(room.rect.end), Vector2(room.rect.position.x, room.rect.end.y), Vector2(room.rect.end.x, room.rect.position.y)]:
				low = low.min(corner.rotated(deg_to_rad(45.0)))
				high = high.max(corner.rotated(deg_to_rad(45.0)))
	var span := high - low
	return [((low + high) * 0.5).rotated(deg_to_rad(-45.0)), minf(16.0, minf((size.x - 60.0) / span.x, (size.y - 60.0) / span.y))]


func _draw() -> void:
	if _stage == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.035, 0.72))
	var framing := _framing()
	var here: Vector2 = framing[0]
	var unit: float = framing[1]
	# 카메라가 45도 돌아가 있으므로 지도도 같은 방향으로 돌린다.
	draw_set_transform(size * 0.5, deg_to_rad(45.0))
	for cell in _stage.layout.cells:
		var id := _stage.layout.cells[cell]
		if id >= DungeonLayout.CORRIDOR and _stage.discovered.has(id):
			draw_rect(Rect2((Vector2(cell) - here - Vector2(0.5, 0.5)) * unit, Vector2.ONE * unit), Color(0.3, 0.29, 0.3))
	for room in _stage.layout.rooms:
		if not _stage.discovered.has(room.id):
			continue
		var rect := Rect2((Vector2(room.rect.position) - here - Vector2(0.5, 0.5)) * unit, Vector2(room.rect.size) * unit)
		var fill := Color(0.36, 0.35, 0.36)
		if room.locks():
			fill = Color(0.3, 0.42, 0.33) if _stage.cleared.has(room.id) else Color(0.5, 0.2, 0.18)
		draw_rect(rect, fill)
		draw_rect(rect, UiStyle.GOLD if room.id == _stage.chunk else Color(0, 0, 0, 0.6), false, 1.5)
	draw_set_transform(size * 0.5)
	var badge := 18.0 if whole else 9.0
	for room in _stage.layout.rooms:
		if _stage.discovered.has(room.id) and ICONS.has(room.type):
			var pos := ((Vector2(room.macro * DungeonLayout.PITCH) - here) * unit).rotated(deg_to_rad(45.0))
			draw_texture_rect(ICONS[room.type], Rect2(pos - Vector2.ONE * badge, Vector2.ONE * badge * 2.0), false, Color(1, 1, 1, 0.4 if _stage.cleared.has(room.id) else 0.95))
	var facing := _stage.player.forward()
	var dir := Vector2(facing.x, facing.z).rotated(deg_to_rad(45.0))
	var at := ((Vector2(_stage.player.global_position.x, _stage.player.global_position.z) / DungeonLayout.CELL - here) * unit).rotated(deg_to_rad(45.0))
	draw_set_transform(size * 0.5 + at, 0.0, Vector2.ONE * (1.7 if whole else 1.0))
	draw_colored_polygon(PackedVector2Array([dir * 7.0, dir.rotated(2.5) * 5.5, dir.rotated(-2.5) * 5.5]), Color(0.95, 0.9, 0.7))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(Vector2.ONE, size - Vector2.ONE * 2), UiStyle.GOLD_DIM, false, 2.0)


func objective() -> String:
	return _stage.objective() if _stage else ""
