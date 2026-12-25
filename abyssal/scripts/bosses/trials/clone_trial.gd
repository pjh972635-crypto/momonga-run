extends BossTrial
## 진짜 찾기: 넷으로 갈라진 보스 가운데 머리 위 고리가 끊기지 않은 것만 진짜다.

const TIME := 9.0
const STRIKES := 3

var _fakes: Array[Breakable] = []
var _hits := 0


func _begin() -> void:
	title = "넷으로 갈라진다"
	advice = "머리 위 고리가 끊기지 않은 것이 진짜다"
	var spots: Array[Vector3] = []
	var turn := randf() * TAU
	for i in 4:
		spots.append(walk_to(center, Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * i / 4.0), 5.5))
	spots.shuffle()
	Vfx.explosion(boss.global_position, 3.0, color)
	Sfx.play(&"warp")
	boss.global_position = spots[0]
	boss.reset_physics_interpolation()
	boss.face_direction(player.global_position - spots[0])
	_halo(spots[0], "a_trial_halo")
	for i in range(1, 4):
		var shell := Node3D.new()
		var fake := Breakable.create(shell, Vector3(1.3, 2.4, 1.3), 1, color, false)
		fake.sound = &"warp"
		fake.shared = false
		fake.add_to_group(&"wards")
		get_parent().add_child(fake)
		fake.global_position = spots[i]
		fake.rotation.y = atan2(player.global_position.x - spots[i].x, player.global_position.z - spots[i].z)
		fake.reset_physics_interpolation()
		var look := boss.make_likeness()
		shell.add_child(look)
		boss.dress_likeness(look)
		fake.broken.connect(_on_fake.bind(spots[i]))
		_halo(spots[i], "a_trial_brokenhalo")
		_fakes.append(fake)
	gauge = 1.0


func _halo(spot: Vector3, id: String) -> void:
	var halo := piece(id, 1.15)
	add_child(halo)
	halo.global_position = spot + Vector3.UP * (Ground.height(spot) + 2.35 * boss.data.model_scale)
	halo.rotation.y = randf() * TAU
	halo.set_meta(&"grounded", true)
	halo.reset_physics_interpolation()
	halo.create_tween().set_loops().tween_property(halo, "rotation:y", TAU, 5.0).as_relative()


func _on_fake(spot: Vector3) -> void:
	if over:
		return
	Vfx.explosion(spot, 2.4, color)
	hurt(0.1, spot)


func on_boss_hit(info: DamageInfo, _dealt: float) -> void:
	if info.is_proc:
		return
	_hits += 1
	gauge = 1.0 - float(_hits) / STRIKES
	if _hits >= STRIKES:
		succeed(4.0)


func _run(_delta: float) -> void:
	if age >= TIME:
		fail(0.28)


func _clear() -> void:
	for fake: Variant in _fakes:
		if is_instance_valid(fake) and not fake.is_dead:
			Vfx.dust(fake.global_position, 14, Color(color, 0.6))
			fake.queue_free()


func task() -> Dictionary:
	return {"hit": boss}
