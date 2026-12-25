extends RoomGimmick
## 빙판: 위에 있으면 멈추거나 방향을 바꾸기 어렵다.

const RADIUS := Vector2(2.6, 3.6)

var _patches: Array[Vector4] = []


func _build() -> void:
	for pos in spots(rng.randi_range(3, 4), 5.0):
		var radius := rng.randf_range(RADIUS.x, RADIUS.y)
		_patches.append(Vector4(pos.x, 0, pos.z, radius * 0.74))
		flat_mesh(pos, Vector2.ONE * radius * 2.0, zone_material(0, Color(0.45, 0.75, 1.0)), 0.06)


func on_ice(pos: Vector3) -> bool:
	return _patches.any(func(patch: Vector4) -> bool: return Vector2(pos.x - patch.x, pos.z - patch.z).length() < patch.w)


func _run(_delta: float) -> void:
	if on_ice(player.global_position):
		player.slide = 1.0


func _idle(delta: float) -> void:
	_run(delta)
