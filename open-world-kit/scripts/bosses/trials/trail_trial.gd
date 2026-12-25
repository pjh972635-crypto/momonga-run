extends BossTrial
## 지워지지 않는 발자국: 걸은 자리에 먹이 남고, 그 자국을 따라 지난 자신이 쫓아온다. 제 길을 다시 밟지 말고 계속 걸어야 한다.

const TIME := 8.0
const STEP := 0.62
## 갓 찍힌 자국은 이만큼 지나야 마른다. 뒤쫓는 자신은 이만큼 늦게 온다.
const FRESH := 0.75
const BEHIND := 1.35
const LAST := 4.6
const NEAR := 0.62
const BITE := 0.05

var _marks: Array[Dictionary] = []
var _path: Array[Vector3] = []
var _past: Node3D
var _look: CharacterVisual
var _wait := 0.0
var _missed := 0
var _wet: ShaderMaterial
var _dry: ShaderMaterial
var _turn := 1.0


func _begin() -> void:
	title = "지워지지 않는 발자국"
	advice = "제 발자국을 다시 밟지 마라. 멈추면 지난 네가 따라잡는다"
	behold(1.15)
	_wet = InkBoard.paint(2, 0.72, color)
	_dry = InkBoard.paint(2, 0.72, Color(1.0, 0.25, 0.16))
	_dry.set_shader_parameter(&"heat", 1.0)
	_turn = [-1.0, 1.0].pick_random()
	boss.global_position = center
	boss.reset_physics_interpolation()
	# 겹쳐 서 있었다면 밀어낸다.
	var off := (player.global_position - center) * Vector3(1, 0, 1)
	if off.length() < 2.2:
		player.global_position = walk_to(center, off.normalized() if off.length() > 0.1 else Vector3.BACK, 3.4)
	gauge = 1.0


func taken() -> float:
	return 0.6


func _run(delta: float) -> void:
	var here := player.global_position * Vector3(1, 0, 1)
	gauge = 1.0 - age / TIME
	_path.append(here)
	if _marks.is_empty() or here.distance_to(_marks[-1].spot) >= STEP:
		var mesh := InkBoard.sheet(0.72, _wet, 2)
		add_child(mesh)
		mesh.global_position = here
		mesh.reset_physics_interpolation()
		_marks.append({"spot": here, "born": age, "mesh": mesh, "dry": false})
	for mark: Dictionary in _marks.duplicate():
		var old: float = age - mark.born
		if not mark.dry and old > FRESH:
			mark.dry = true
			mark.mesh.material_override = _dry
		if old > LAST:
			mark.mesh.queue_free()
			_marks.erase(mark)
	_follow(delta)
	_wait -= delta
	if _wait <= 0.0 and age > 1.2 and _touched(here):
		_wait = 0.6
		_missed += 1
		hurt(BITE, here + Vector3.FORWARD * 0.2)
		Vfx.dust(here, 10, Color(0.05, 0.05, 0.07, 0.8))
	if age >= TIME:
		if _missed <= 1:
			succeed(4.5)
		else:
			burst()
			_close()


func _touched(here: Vector3) -> bool:
	if _past and _past.global_position.slide(Vector3.UP).distance_to(here) < 0.8:
		return true
	return _marks.any(func(m: Dictionary) -> bool: return m.dry and m.spot.distance_to(here) < NEAR)


func _follow(delta: float) -> void:
	var late := roundi(BEHIND / maxf(delta, 0.001))
	if _path.size() <= late:
		return
	var spot := _path[_path.size() - 1 - late]
	if _past == null:
		_past = Node3D.new()
		add_child(_past)
		_past.global_position = Ground.lifted(spot)
		_look = CharacterVisual.new()
		_past.add_child(_look)
		var kin := player.class_data
		_look.setup(kin.model, kin.hidden_nodes, kin.right_hand, kin.left_hand, kin.rim_color, kin.height, kin.body)
		_look.make_ghost(Color(0.04, 0.035, 0.05), 0.82, 0.0)
		_past.reset_physics_interpolation()
		Vfx.dust(spot, 12, Color(0.05, 0.05, 0.07, 0.8))
	var way := (spot - _past.global_position) * Vector3(1, 0, 1)
	_past.global_position = Ground.lifted(spot)
	if way.length() > 0.01:
		_past.rotation.y = atan2(way.x, way.z)
		_look.loop(&"Running_A")
	else:
		_look.loop(&"Idle")


## 보스를 가운데 두고 크게 돈다. 자국이 마르기 전에 한 바퀴를 돌지는 못한다.
func task() -> Dictionary:
	var here := player.global_position * Vector3(1, 0, 1)
	var off := here - center
	var way := off.normalized() if off.length() > 0.2 else Vector3.BACK
	var ahead := way.rotated(Vector3.UP, 0.4 * _turn)
	return {"go": walk_to(center, ahead, 5.6)}
