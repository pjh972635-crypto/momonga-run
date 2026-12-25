extends RoomGimmick
## 해류: 띠 모양의 물길이 모두를 한쪽으로 떠민다. 주기적으로 방향이 뒤집힌다.

const PERIOD := 9.0
const STRENGTH := 2.7
const WIDTH := 4.6

var direction := Vector3.RIGHT
var time_left := PERIOD

var _rect := Rect2()
var _material: ShaderMaterial


func _build() -> void:
	var across := rng.randf() < 0.5
	direction = Vector3.RIGHT if across else Vector3.BACK
	var middle := room.center()
	var side := (1.0 if rng.randf() < 0.5 else -1.0) * DungeonLayout.CELL
	middle += Vector3(0, 0, side) if across else Vector3(side, 0, 0)
	var length := (room.rect.size.x if across else room.rect.size.y) * DungeonLayout.CELL - 1.2
	var area := Vector2(length, WIDTH) if across else Vector2(WIDTH, length)
	# 방 크기가 짝수면 중심이 반 칸 치우친다.
	var origin := (Vector2(room.rect.position) + (Vector2(room.rect.size) - Vector2.ONE) * 0.5) * DungeonLayout.CELL
	if across:
		middle.x = origin.x
	else:
		middle.z = origin.y
	_rect = Rect2(Vector2(middle.x, middle.z) - area * 0.5, area)
	_material = zone_material(1, Color(0.3, 0.9, 0.85))
	flat_mesh(Vector3(middle.x, 0, middle.z), area, _material, 0.11)
	_show_flow()


func contains(pos: Vector3) -> bool:
	return _rect.has_point(Vector2(pos.x, pos.z))


func _show_flow() -> void:
	_material.set_shader_parameter(&"flow", Vector2(direction.x, direction.z))


func _run(delta: float) -> void:
	time_left -= delta
	_material.set_shader_parameter(&"power", 1.0 if time_left > 1.2 else 0.35 + 0.3 * sin(time_left * 18.0))
	if time_left <= 0.0:
		time_left = PERIOD
		direction = -direction
		_show_flow()
		Sfx.play(&"water_rush", -8.0)
	for body in bodies():
		if contains(body.global_position):
			body.push(direction * (STRENGTH if body == player else STRENGTH * 0.75))


func _idle(_delta: float) -> void:
	_material.set_shader_parameter(&"power", 0.5)
	if contains(player.global_position):
		player.push(direction * STRENGTH * 0.5)
