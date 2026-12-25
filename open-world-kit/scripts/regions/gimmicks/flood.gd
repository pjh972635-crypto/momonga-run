extends RoomGimmick
## 침수: 방에 물이 찼다 빠지기를 반복한다. 물속에서는 발이 무거워진다.

const HIGH_TIME := 7.0
const LOW_TIME := 9.0
const DEPTH := 0.42
const SLOW := 0.72

var level := 0.0
var rising := false
var time_left := 6.0

var _water: MeshInstance3D
var _material: ShaderMaterial


func _build() -> void:
	_material = zone_material(5, Color(0.2, 0.62, 0.7))
	_material.set_shader_parameter(&"power", 0.0)
	var origin := (Vector2(room.rect.position) + (Vector2(room.rect.size) - Vector2.ONE) * 0.5) * DungeonLayout.CELL
	_water = flat_mesh(Vector3(origin.x, 0, origin.y), Vector2(room.rect.size) * DungeonLayout.CELL - Vector2.ONE * 0.9, _material)


func _run(delta: float) -> void:
	time_left -= delta
	if time_left <= 0.0:
		rising = not rising
		time_left = HIGH_TIME if rising else LOW_TIME
		Sfx.play(&"water_rush", -5.0)
		if rising:
			Events.region_warning.emit("밀물", "물이 차오른다", 2.0, Color(0.45, 0.95, 0.95))
	_shift(delta, 1.0 if rising else 0.0)
	if level > 0.5:
		for body in bodies():
			# 물속에 사는 적은 느려지지 않는다.
			if body == player:
				body.wade = minf(body.wade, SLOW)


func _idle(delta: float) -> void:
	_shift(delta, 0.0)


func _shift(delta: float, goal: float) -> void:
	level = move_toward(level, goal, delta * 0.6)
	_water.position.y = 0.05 + DEPTH * level
	_water.visible = level > 0.01
	_material.set_shader_parameter(&"power", level)
