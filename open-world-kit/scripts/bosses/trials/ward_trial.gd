extends BossTrial
## 수호석: 보스를 지키는 돌을 모두 부순다. 그동안 보스는 거의 다치지 않지만 싸움은 이어진다.

const HITS := 4
const TIME := 26.0
const HEAL := 0.06

var _wards: Array[Breakable] = []


func _begin() -> void:
	holds = false
	title = "수호석이 솟는다"
	advice = "빛나는 돌을 모두 부숴라"
	var turn := randf() * TAU
	for i in 3:
		var way := Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * i / 3.0)
		var spot := walk_to(center, way, 7.0)
		if spot.distance_to(player.global_position) < 1.8:
			spot = walk_to(center, way, 4.5)
		var ward := Breakable.create(piece("a_trial_ward", 1.0), Vector3(1.3, 2.4, 1.0), HITS, color, false)
		ward.sound = &"hit_heavy"
		ward.add_to_group(&"wards")
		get_parent().add_child(ward)
		ward.global_position = spot
		ward.reset_physics_interpolation()
		ward.broken.connect(_on_broken)
		Vfx.beam(spot, color, 2.0)
		ChainLine.stretch(ward, boss, "a_trial_link", TIME, color)
		_wards.append(ward)
	gauge = 1.0


func standing() -> Array:
	return _wards.filter(func(w: Variant) -> bool: return is_instance_valid(w) and not w.is_dead)


func _on_broken() -> void:
	gauge = standing().size() / 3.0
	if standing().is_empty() and not over:
		succeed(3.5)


func _run(_delta: float) -> void:
	if age >= TIME:
		boss.heal(boss.max_health * HEAL * standing().size())
		fail(0.2)


func taken() -> float:
	return 0.15


func _clear() -> void:
	for ward: Breakable in standing():
		ward.queue_free()


func task() -> Dictionary:
	var left := standing()
	left.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(player.global_position) < b.global_position.distance_squared_to(player.global_position))
	return {"hit": left[0]} if left else {}
