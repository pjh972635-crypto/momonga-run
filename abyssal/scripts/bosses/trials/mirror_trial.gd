extends BossTrial
## 뒤집힌 나: 한가운데의 문양을 사이에 두고 나와 거꾸로 움직이는 또 하나의 나. 그를 빛 위에 세워야 한다.

const BEATS := 4
const BEAT := 3.2
const RADIUS := 1.45

var _spots: Array[Vector3] = []
var _beat := 0
var _missed := 0
var _twin: Node3D
var _look: CharacterVisual
var _ring: ShaderMaterial
var _mark: MeshInstance3D
var _feet: MeshInstance3D


func _begin() -> void:
	title = "뒤집힌 나"
	advice = "나와 거꾸로 움직이는 그를 빛 위에 세워라"
	behold(1.25)
	# 가운데를 비우고 화면 위쪽으로 물러난다. 거울 속의 나를 가리지 않는다.
	Vfx.dust(boss.global_position, 12, Color(0.05, 0.05, 0.07, 0.8))
	boss.global_position = walk_to(center, Vector3(-1, 0, -1).normalized(), 8.0)
	boss.reset_physics_interpolation()
	var heart := InkBoard.sheet(0.7, InkBoard.paint(3, 0.7, color), 2)
	add_child(heart)
	heart.global_position = center
	var here := player.global_position * Vector3(1, 0, 1)
	var last := here
	for i in BEATS:
		var best := last
		for attempt in 24:
			var next := walk_to(center, Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU), randf_range(2.4, 5.4))
			# 내가 설 자리도 그가 설 자리도 화면 안이고, 보스를 뚫고 가지 않아도 된다.
			if next.distance_to(center) > 2.2 and next.distance_to(last) > 3.0 and next.distance_to(last) < 7.5 and not InkStroke.across(last, next, boss.global_position, 2.0):
				best = next
				break
			if attempt == 23:
				var way := (last - center).normalized() if last.distance_to(center) > 0.5 else Vector3.BACK
				best = walk_to(center, way.rotated(Vector3.UP, 1.1), 4.6)
		_spots.append(best)
		last = best
	_twin = Node3D.new()
	add_child(_twin)
	_twin.global_position = Ground.lifted(_reflect(here))
	_look = CharacterVisual.new()
	_twin.add_child(_look)
	var kin := player.class_data
	_look.setup(kin.model, kin.hidden_nodes, kin.right_hand, kin.left_hand, kin.rim_color, kin.height, kin.body)
	_look.make_ghost(Color(0.55, 0.85, 1.0), 0.75, 0.5)
	_twin.reset_physics_interpolation()
	_feet = InkBoard.sheet(0.9, InkBoard.paint(3, 0.9, Color(0.45, 0.95, 1.0)), 2)
	add_child(_feet)
	_ring = InkBoard.paint(3, RADIUS, Color(1.0, 0.3, 0.15))
	_ring.set_shader_parameter(&"other", Color(1.0, 0.85, 0.35))
	_mark = InkBoard.sheet(RADIUS, _ring, 4)
	add_child(_mark)
	_place()
	gauge = 1.0


func taken() -> float:
	return 0.5


func _reflect(pos: Vector3) -> Vector3:
	return (center * 2.0 - pos) * Vector3(1, 0, 1)


func _place() -> void:
	_mark.global_position = _reflect(_spots[_beat])
	_mark.reset_physics_interpolation()
	Vfx.gust(_mark.global_position, Vector2(3, 3), Color(1.0, 0.85, 0.35))


func _run(_delta: float) -> void:
	var goal := _reflect(player.global_position)
	var way := (goal - _twin.global_position) * Vector3(1, 0, 1)
	_twin.global_position = Ground.lifted(goal)
	_feet.global_position = goal
	if way.length() > 0.012:
		_twin.rotation.y = atan2(way.x, way.z)
		_look.loop(&"Running_A")
	else:
		_look.loop(&"Idle")
	# 첫 박자는 알아볼 틈을 더 준다.
	var clock := (age - 1.2 - _beat * BEAT) / BEAT
	gauge = 1.0 - clampf(clock, 0.0, 1.0)
	_ring.set_shader_parameter(&"heat", clampf(clock, 0.0, 1.0))
	if clock < 1.0:
		return
	burst()
	if goal.distance_to(_mark.global_position * Vector3(1, 0, 1)) > RADIUS:
		_missed += 1
		hurt(0.13)
	_beat += 1
	if _beat < BEATS:
		_place()
	elif _missed == 0:
		succeed(5.0)
	else:
		_close()


func task() -> Dictionary:
	return {"go": _spots[mini(_beat, BEATS - 1)]}
