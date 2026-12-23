extends RoomGimmick
## 균열 발판 한 쌍: 밟으면 반대편으로 순간이동한다.

const RADIUS := 1.15
const COOLDOWN := 1.6

var pads: Array[Vector3] = []

var _wait := 0.0
var _materials: Array[ShaderMaterial] = []
var _armed := true


func _build() -> void:
	# 가장 멀리 떨어진 두 자리를 쓴다.
	var options := spots(6, 4.0, 0, true)
	var best := 0.0
	for a in options:
		for b in options:
			if a.distance_to(b) > best:
				best = a.distance_to(b)
				pads = [a, b]
	for pos in pads:
		var material := zone_material(2, Color(0.7, 0.35, 1.0))
		_materials.append(material)
		flat_mesh(pos, Vector2.ONE * RADIUS * 2.4, material)
		var light := OmniLight3D.new()
		light.light_color = Color(0.7, 0.35, 1.0)
		light.light_energy = 1.2
		light.omni_range = 3.5
		light.position = pos + Vector3.UP * 0.8
		add_child(light)


func _run(delta: float) -> void:
	_wait = maxf(0.0, _wait - delta)
	for material in _materials:
		material.set_shader_parameter(&"power", 0.35 if _wait > 0.0 else 1.0)
	if pads.size() < 2 or player.is_dead:
		return
	var here := -1
	for i in 2:
		if player.global_position.distance_to(pads[i]) < RADIUS:
			here = i
	if here < 0:
		_armed = true
	elif _armed and _wait <= 0.0:
		_armed = false
		_wait = COOLDOWN
		_travel(pads[here], pads[1 - here])


## 싸움이 끝나면 꺼진다. 지나가다 밟아 되돌아가는 일이 없게 한다.
func _idle(_delta: float) -> void:
	for material in _materials:
		material.set_shader_parameter(&"power", 0.12)


func _travel(from: Vector3, to: Vector3) -> void:
	Vfx.explosion(from, 1.3, Color(0.7, 0.35, 1.0))
	player.warp_to(to)
	Vfx.explosion(to, 1.3, Color(0.7, 0.35, 1.0))
	Sfx.play(&"warp", -4.0)
