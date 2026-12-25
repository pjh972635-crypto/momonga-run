extends BossTrial
## 빛 가로채기: 보스에게 흘러드는 빛에 몸을 대어 먼저 삼킨다.

const COUNT := 8
const GAP := 1.05
const SPEED := 2.3
const HEAL := 0.015
const TOUCH := 1.15

var _orbs: Array[Node3D] = []
var _sent := 0
var _lost := 0
var _wait := 0.6
var _turn := 0.0
var _floor: ShaderMaterial


func _begin() -> void:
	title = "빛을 빨아들인다"
	advice = "흘러드는 빛에 몸을 대어 가로채라"
	center = boss.global_position * Vector3(1, 0, 1)
	_turn = randf() * TAU
	_floor = floor_mark(2, color, color, 9.0)


func _run(delta: float) -> void:
	_wait -= delta
	if _sent < COUNT and _wait <= 0.0:
		_wait = GAP
		_sent += 1
		# 연달아 나오는 빛은 서로 가까운 쪽에서 온다. 뛰어다니면 모두 막을 수 있다.
		_turn += [-1.0, 1.0].pick_random() * randf_range(0.5, 1.0)
		var orb := piece("a_trial_orb", 1.0)
		add_child(orb)
		orb.global_position = walk_to(center, Vector3.FORWARD.rotated(Vector3.UP, _turn), 8.5) + Vector3.UP * 0.9
		orb.reset_physics_interpolation()
		_orbs.append(orb)
	for orb: Node3D in _orbs.duplicate():
		var way := (center - orb.global_position) * Vector3(1, 0, 1)
		orb.global_position += way.normalized() * SPEED * delta
		orb.global_position.y = Ground.height(orb.global_position) + 0.9
		orb.rotate_y(delta * 3.0)
		if (orb.global_position - player.global_position).slide(Vector3.UP).length() < TOUCH:
			Vfx.explosion(player.global_position, 1.3, color)
			Sfx.play(&"pickup", -4.0)
			player.heal(player.max_health * 0.015)
			_drop(orb)
		elif way.length() < boss.body_radius + 0.4:
			_lost += 1
			boss.heal(boss.max_health * HEAL)
			boss.visual.flash(color, 0.8)
			Sfx.play(&"heal", -6.0)
			_drop(orb)
	gauge = float(COUNT - _sent + _orbs.size()) / COUNT
	_floor.set_shader_parameter(&"progress", 1.0 - gauge)
	if _sent >= COUNT and _orbs.is_empty():
		if _lost <= 2:
			succeed(4.0)
		else:
			fail(0.05 * _lost)


func _drop(orb: Node3D) -> void:
	_orbs.erase(orb)
	orb.queue_free()


func task() -> Dictionary:
	var best: Node3D = null
	for orb in _orbs:
		if best == null or orb.global_position.distance_to(center) < best.global_position.distance_to(center):
			best = orb
	return {"go": best.global_position * Vector3(1, 0, 1)} if best else {"hit": boss}
