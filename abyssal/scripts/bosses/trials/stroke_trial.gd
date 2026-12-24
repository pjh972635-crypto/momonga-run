extends BossTrial
## 여섯 획: 방 전체를 덮는 여섯 줄이 차례로 그어졌다 사라진다. 그어진 순서대로 베이니, 이미 베인 줄로 옮겨 서야 한다.

const LANES := 6
const WIDE := 3.6
const LONG := 26.0
const SHOW := 0.55
const HOLD := 1.5
const PACE := 0.95
const ATTACK := preload("res://resources/attacks/mk_stroke.tres")

## 차례 -> 줄 번호
var _order: Array[int] = []
var _way := Vector3.FORWARD
var _side := Vector3.RIGHT
var _shown := 0
var _cut := 0
var _missed := 0
var _plan: Array[int] = []
var _marks: Array[Node3D] = []


func _begin() -> void:
	title = "여섯 획"
	advice = "그은 차례를 외워라. 베이고 난 줄은 안전하다"
	pose = &"2H_Melee_Idle"
	_way = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	_side = _way.cross(Vector3.UP)
	for i in LANES:
		_order.append(i)
	# 이웃한 줄이 잇달아 베이면 옮겨 설 곳이 멀다. 섞되 첫 줄과 끝 줄은 붙여 둔다.
	_order.shuffle()
	gauge = 1.0


func _lane(index: int) -> Array[Vector3]:
	var mid := center + _side * (index - (LANES - 1) * 0.5) * WIDE
	return [mid - _way * LONG * 0.5, mid + _way * LONG * 0.5]


func _strike_time(turn: int) -> float:
	return LANES * SHOW + HOLD + turn * PACE


func _run(_delta: float) -> void:
	while _shown < LANES and age >= _shown * SHOW:
		_show(_shown)
		_shown += 1
	# 획은 베이기 0.8초 전에 다시 떠오른다.
	while _cut < LANES and age >= _strike_time(_cut) - 0.8:
		var line := _lane(_order[_cut])
		var stroke := InkStroke.draw(get_parent(), boss, line[0], line[1], WIDE, 0.8, ATTACK)
		stroke.cut.connect(_on_cut)
		_cut += 1
	gauge = 1.0 - clampf((age - _strike_time(0)) / (LANES * PACE), 0.0, 1.0)
	if age > _strike_time(LANES - 1) + 0.5:
		if _missed == 0:
			succeed(4.5)
		else:
			_close()


func _on_cut(result: int) -> void:
	if result in [DamageInfo.Result.HIT, DamageInfo.Result.BLOCKED]:
		_missed += 1


## 옅은 획과 차례 숫자. 잠시 뒤 스며들어 사라진다.
func _show(turn: int) -> void:
	var line := _lane(_order[turn])
	var holder := Node3D.new()
	holder.set_meta(&"grounded", true)
	add_child(holder)
	_marks.append(holder)
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(WIDE * 0.96, LONG)
	plane.subdivide_depth = 26
	mesh.mesh = plane
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/ink_stroke.gdshader")
	paint.set_shader_parameter(&"seed", turn * 7.0)
	paint.set_shader_parameter(&"aspect", LONG / WIDE)
	mesh.material_override = paint
	holder.add_child(mesh)
	holder.global_position = (line[0] + line[1]) * 0.5
	holder.rotation.y = atan2(-_way.x, -_way.z)
	Sfx.play(&"swing", -6.0)
	var spot := line[0].lerp(line[1], 0.5)
	var near := (player.global_position - line[0]).dot(_way)
	spot = line[0] + _way * clampf(near, 5.0, LONG - 5.0)
	var label := Label3D.new()
	label.text = str(turn + 1)
	label.font = UiStyle.HEAD_FONT
	label.font_size = 150
	label.pixel_size = 0.012
	label.outline_size = 30
	label.modulate = Color(1.0, 0.92, 0.8)
	label.outline_modulate = Color(0.5, 0.06, 0.04)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.set_meta(&"grounded", true)
	holder.add_child(label)
	label.global_position = spot + Vector3.UP * (Ground.height(spot) + 0.7)
	var tween := holder.create_tween().set_parallel()
	Vfx.tween_param(tween, paint, &"draw", 0.0, 1.0, 0.25)
	var out := holder.create_tween()
	out.tween_interval(SHOW * 1.6)
	Vfx.tween_param(out, paint, &"fade", 0.6, 0.0, 0.4)
	out.tween_callback(holder.queue_free)


## 어느 줄에 있는가. 방 밖으로 나간 줄은 -1.
func _lane_of(pos: Vector3) -> int:
	var at := int(floor((pos - center).dot(_side) / WIDE + LANES * 0.5))
	return at if at >= 0 and at < LANES else -1


## 늦게 베일 줄에서 기다리다가, 옆줄이 베이면 곧바로 건너간다. 그 두 줄을 골라 둔다.
func task() -> Dictionary:
	if _shown < LANES:
		return {}
	if _plan.is_empty():
		_plan = _choose()
	var here := player.global_position * Vector3(1, 0, 1)
	var at := _wait_spot(_plan[0], _plan[1]) if age < _strike_time(_order.find(_plan[1])) + 0.05 else _cross_spot(_plan[0], _plan[1])
	return {"go": here + _side * (at - (here - center).dot(_side))}


func _middle(lane: int) -> float:
	return (lane - (LANES - 1) * 0.5) * WIDE


func _wait_spot(late: int, early: int) -> float:
	return _middle(late) + signf(early - late) * (WIDE * 0.5 - 0.8)


func _cross_spot(late: int, early: int) -> float:
	return _middle(early) + signf(late - early) * (WIDE * 0.5 - 0.8)


func _choose() -> Array[int]:
	var here := player.global_position * Vector3(1, 0, 1)
	var start := (here - center).dot(_side)
	var best: Array[int] = [_order[-1], clampi(_order[-1] + 1, 0, LANES - 1) if _order[-1] < LANES - 1 else _order[-1] - 1]
	var best_cost := INF
	for late in LANES:
		for early: int in [late - 1, late + 1]:
			if early < 0 or early >= LANES or _order.find(early) > _order.find(late):
				continue
			var cost := 0.0
			for x: float in [_wait_spot(late, early), _cross_spot(late, early)]:
				var spot := here + _side * (x - start)
				if NavigationServer3D.map_get_closest_point(player.get_world_3d().navigation_map, spot).distance_to(spot) > 0.6:
					cost += 100.0
			cost += 50.0 * _hits(start, late, early) + absf(_wait_spot(late, early) - start)
			if cost < best_cost:
				best_cost = cost
				best = [late, early]
	return best


## 걸어서 이 두 줄을 쓰면 몇 번 맞는가.
func _hits(start: float, late: int, early: int) -> int:
	var x := start
	var now := age
	var hits := 0
	for turn in LANES:
		var strike := _strike_time(turn)
		if strike < now:
			continue
		var goal := _wait_spot(late, early) if _order.find(early) >= turn else _cross_spot(late, early)
		x = move_toward(x, goal, (strike - now) * 3.4)
		now = strike
		if absf(x - _middle(_order[turn])) < WIDE * 0.5 + 0.45:
			hits += 1
	return hits


func _clear() -> void:
	for mark: Variant in _marks:
		if is_instance_valid(mark):
			mark.queue_free()
