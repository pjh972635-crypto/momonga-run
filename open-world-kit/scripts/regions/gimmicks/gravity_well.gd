extends RoomGimmick
## 중력 왜곡: 잠깐씩 모두를 한 점으로 끌어당기고, 끝나면 흩뜨린다.

const PERIOD := 12.0
const PULL_TIME := 3.4
const RADIUS := 6.5
const STRENGTH := 4.0
const CORE := 1.5
const DAMAGE := 0.12

var time_left := 6.0
var center := Vector3.ZERO

var _pull := 0.0
var _material: ShaderMaterial


func _build() -> void:
	var found := spots(1, 1.0, 1)
	center = found[0] if found else room.center()
	_material = zone_material(3, Color(0.62, 0.25, 1.0))
	_material.set_shader_parameter(&"power", 0.0)
	flat_mesh(center, Vector2.ONE * RADIUS * 2.0, _material)


func is_pulling() -> bool:
	return _pull > 0.0


func _run(delta: float) -> void:
	if _pull > 0.0:
		_pull -= delta
		for body in bodies():
			var to := (center - body.global_position) * Vector3(1, 0, 1)
			if to.length() < RADIUS and to.length() > 0.3:
				body.push(to.normalized() * STRENGTH * (0.55 + 0.45 * (1.0 - to.length() / RADIUS)))
		if _pull <= 0.0:
			_material.set_shader_parameter(&"power", 0.0)
			Sfx.play(&"warp", -2.0)
			Events.camera_shake.emit(0.4)
			Hazard.blast(self, center, CORE * 1.6, DAMAGE, Color(0.65, 0.3, 1.0), 13.0)
		return
	time_left -= delta
	if time_left <= 0.0:
		time_left = PERIOD
		_pull = PULL_TIME
		Sfx.play(&"gravity", -4.0)
		Events.region_warning.emit("중력 왜곡", "중심에서 벗어나라", PULL_TIME, Color(0.78, 0.5, 1.0))
		Vfx.telegraph(null, center, Vfx.GroundShape.CIRCLE, Vector2.ONE * CORE * 3.2, 360, PULL_TIME, Color(0.8, 0.3, 1.0))
		Vfx.tween_param(create_tween(), _material, &"power", 0.0, 1.0, 0.5)


func _idle(_delta: float) -> void:
	_pull = 0.0
	_material.set_shader_parameter(&"power", 0.0)
