extends BossTrial
## 여백: 먹이 방을 삼키고 하얗게 빈 자리 하나만 흘러간다. 그 안에서 함께 걸어야 한다.

const TIME := 9.0
const RADIUS := 2.7
const SPEED := 2.6
const BITE := 0.045

var _spot := Vector3.ZERO
var _goal := Vector3.ZERO
var _floor: ShaderMaterial
var _tick := 0.6
var _missed := 0
var _slash := 3.2
## 획이 떨어질 때까지 남은 시간과, 그때 서 있을 곳.
var _falling := 0.0
var _refuge := Vector3.ZERO


func _begin() -> void:
	title = "여백"
	advice = "하얀 자리를 따라 걸어라. 먹에 닿으면 스며든다"
	_spot = walk_to(player.global_position * Vector3(1, 0, 1), (center - player.global_position).normalized(), 1.5)
	_goal = _spot
	# 여백이 지나갈 자리를 비우고 가장자리에서 붓을 든다.
	var back := ((center - player.global_position) * Vector3(1, 0, 1)).normalized()
	Vfx.dust(boss.global_position, 12, Color(0.05, 0.05, 0.07, 0.8))
	boss.global_position = walk_to(center, back if back.length() > 0.5 else Vector3.FORWARD, 8.5)
	boss.reset_physics_interpolation()
	_floor = floor_mark(3, Color(0.05, 0.05, 0.07), Color(1.0, 0.93, 0.8), 17.0)
	_floor.set_shader_parameter(&"safe", Vector3(_spot.x, _spot.z, RADIUS))
	gauge = 1.0


func taken() -> float:
	return 0.5


func _pick() -> void:
	for attempt in 14:
		var next := walk_to(_spot, Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU), randf_range(3.5, 6.0))
		# 가만히 선 이에게 돌아가지 않는다. 반드시 걸어야 한다.
		if next.distance_to(player.global_position * Vector3(1, 0, 1)) > RADIUS + 0.7 and next.distance_to(_spot) > 2.5 and next.distance_to(center) < 9.0 and not InkStroke.across(_spot, next, boss.global_position, 2.2):
			_goal = next
			return
	_goal = walk_to(_spot, (center - _spot).normalized(), 4.0)


func _run(delta: float) -> void:
	gauge = 1.0 - age / TIME
	_floor.set_shader_parameter(&"progress", clampf(age / 1.3, 0.0, 1.0))
	if age > 1.3:
		_falling -= delta
		# 획이 예고된 동안에는 방향을 바꾸지 않는다. 피할 곳이 도중에 사라지지 않는다.
		if _spot.distance_to(_goal) < 0.2 and _falling <= 0.0:
			_pick()
		# 화면 밖으로 달아나지 않게, 멀어지면 서서 기다린다.
		var gap := (player.global_position * Vector3(1, 0, 1)).distance_to(_spot)
		_spot = _spot.move_toward(_goal, SPEED * delta * clampf(remap(gap, 3.5, 5.5, 1.0, 0.0), 0.0, 1.0))
		_floor.set_shader_parameter(&"safe", Vector3(_spot.x, _spot.z, RADIUS))
		_tick -= delta
		if _tick <= 0.0:
			_tick = 0.55
			if (player.global_position * Vector3(1, 0, 1)).distance_to(_spot) > RADIUS + 0.3:
				_missed += 1
				hurt(BITE)
				player.statuses.add_chill(0.12)
	# 여백을 가르는 획. 반대쪽으로 비키면 된다.
	_slash -= delta
	if _slash <= 0.0 and age < TIME - 1.4:
		_slash = 2.4
		var way := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		var side: Vector3 = way.cross(Vector3.UP) * [-1.0, 1.0].pick_random()
		var ahead: Vector3 = _spot + (_goal - _spot).limit_length(SPEED)
		_falling = 1.1
		_refuge = ahead - side * 0.9
		ahead += side * 1.7
		InkStroke.draw(get_parent(), boss, ahead - way * 8.0, ahead + way * 8.0, 1.5, 1.0, preload("res://resources/attacks/mk_stroke.tres"), 0.7)
	if age >= TIME:
		if _missed <= 1:
			succeed(4.5)
		else:
			burst()
			_close()


func task() -> Dictionary:
	if _falling > 0.0:
		return {"go": _spot + (_refuge - _spot).limit_length(RADIUS - 0.3)}
	return {"go": _spot + (_goal - _spot).limit_length(0.8)}
