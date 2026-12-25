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
var _back := OrnateBox.make(Color(0.03, 0.03, 0.05, 0.8), Color.TRANSPARENT, 12.0)
var _frame := OrnateBox.make(Color.TRANSPARENT, UiStyle.GOLD_DIM, 12.0)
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
	draw_style_box(_back, Rect2(Vector2.ZERO, size))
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
		var line := UiStyle.GOLD if room.id == _stage.chunk else Color(0, 0, 0, 0.6)
		if room.cut.is_empty():
			draw_rect(rect, fill)
			draw_rect(rect, line, false, 1.5)
			continue
		for cell in _stage.layout.cells_of(room, true):
			var at := (Vector2(cell) - here) * unit
			draw_rect(Rect2(at - Vector2.ONE * 0.5 * unit, Vector2.ONE * unit).grow(0.3), fill)
			for dir in DungeonLayout.NEIGHBORS:
				if not room.has(cell + dir):
					var out := at + Vector2(dir) * 0.5 * unit
					var along := Vector2(dir.y, dir.x) * 0.5 * unit
					draw_line(out - along, out + along, line, 1.5)
	draw_set_transform(size * 0.5)
	var badge := 18.0 if whole else 9.0
	for room in _stage.layout.rooms:
		if _stage.discovered.has(room.id) and ICONS.has(room.type):
			var pos := ((Vector2(room.macro * DungeonLayout.PITCH) - here) * unit).rotated(deg_to_rad(45.0))
			draw_texture_rect(ICONS[room.type], Rect2(pos - Vector2.ONE * badge, Vector2.ONE * badge * 2.0), false, Color(1, 1, 1, 0.4 if _stage.cleared.has(room.id) else 0.95))
	var spot := func(pos: Vector3) -> Vector2: return ((Vector2(pos.x, pos.z) / DungeonLayout.CELL - here) * unit).rotated(deg_to_rad(45.0))
	var grow := 1.7 if whole else 1.0
	for foe: Enemy in get_tree().get_nodes_in_group(&"enemies"):
		if not foe.is_dead and foe.is_inside_tree() and _stage.discovered.has(_stage.layout.chunk_at(foe.global_position)):
			draw_circle(spot.call(foe.global_position), (4.5 if foe.data.rank >= EnemyData.Rank.ELITE else 2.8) * grow, Color(1.0, 0.32, 0.26), true, -1.0, true)
	for mark: Array in _stage.landmarks():
		OrnateBox._diamond(get_canvas_item(), spot.call(mark[0]), 5.0 * grow, mark[1])
	if Coop.is_on() and is_instance_valid(Coop.mate):
		var mate: Vector2 = spot.call(Coop.mate.global_position)
		draw_circle(mate, 5.5 * grow, Color(0, 0, 0, 0.8), true, -1.0, true)
		draw_circle(mate, 4.0 * grow, Color(1.0, 0.4, 0.35) if Coop.mate.is_dead else Coop.mate.tone(), true, -1.0, true)
	_draw_target(spot, grow)
	var facing := _stage.player.forward()
	var dir := Vector2(facing.x, facing.z).rotated(deg_to_rad(45.0))
	draw_set_transform(size * 0.5 + spot.call(_stage.player.global_position), 0.0, Vector2.ONE * grow)
	draw_colored_polygon(PackedVector2Array([dir * 8.0, dir.rotated(2.5) * 6.0, dir.rotated(-2.5) * 6.0]), Color(1.0, 0.95, 0.75))
	draw_set_transform(Vector2.ZERO)
	draw_style_box(_frame, Rect2(Vector2.ZERO, size))


## 다음 목적지. 지도 밖이면 가장자리에 방향을 표시한다.
func _draw_target(spot: Callable, grow: float) -> void:
	var goal := _stage.destination()
	if goal == Vector3.INF:
		return
	var at: Vector2 = spot.call(goal)
	var edge := size * 0.5 - Vector2(14, 14)
	var outside := absf(at.x) > edge.x or absf(at.y) > edge.y
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.005)
	if outside:
		var way := at.normalized()
		at = way * minf(edge.x / maxf(absf(way.x), 0.001), edge.y / maxf(absf(way.y), 0.001))
		draw_colored_polygon(PackedVector2Array([at + way * 9.0, at + way.rotated(2.4) * 8.0, at + way.rotated(-2.4) * 8.0]), UiStyle.GOLD_BRIGHT)
		return
	draw_arc(at, (11.0 + beat * 4.0) * grow, 0, TAU, 32, Color(UiStyle.GOLD_BRIGHT, 1.0 - beat * 0.5), 2.2, true)


func in_fight() -> bool:
	return _stage != null and _stage.in_combat


func place_name() -> String:
	return _stage.region.display_name if _stage else ""


func objective() -> String:
	return _stage.objective() if _stage else ""
