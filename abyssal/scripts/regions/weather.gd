class_name RegionWeather
extends CPUParticles3D
## 카메라를 따라다니는 날씨 입자.

var target: Node3D


static func create(kind: RegionData.Weather, follow: Node3D) -> RegionWeather:
	if kind == RegionData.Weather.NONE:
		return null
	var node := RegionWeather.new()
	node.target = follow
	node._setup(kind)
	return node


func _setup(kind: RegionData.Weather) -> void:
	var density: float = [0.35, 0.7, 1.0][Settings.values.quality]
	local_coords = false
	emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = Vfx.sized_soft_mesh()
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.set_color(1, Color(1, 1, 1, 0))
	ramp.add_point(0.2, Color.WHITE)
	ramp.add_point(0.8, Color.WHITE)
	color_ramp = ramp
	match kind:
		RegionData.Weather.SNOW:
			amount = int(260 * density)
			lifetime = 5.0
			emission_box_extents = Vector3(15, 0.5, 13)
			position.y = 5.0
			direction = Vector3(-0.5, -1, 0.25)
			spread = 14.0
			gravity = Vector3.ZERO
			initial_velocity_min = 1.0
			initial_velocity_max = 2.2
			scale_amount_min = 0.1
			scale_amount_max = 0.3
			color = Color(0.92, 0.97, 1.0, 0.85)
		RegionData.Weather.BUBBLES:
			amount = int(110 * density)
			lifetime = 6.0
			emission_box_extents = Vector3(14, 0.3, 12)
			position.y = 0.1
			direction = Vector3.UP
			spread = 12.0
			gravity = Vector3(0, 0.12, 0)
			initial_velocity_min = 0.3
			initial_velocity_max = 0.9
			scale_amount_min = 0.08
			scale_amount_max = 0.26
			color = Color(0.55, 0.95, 0.95, 0.5)
		RegionData.Weather.MOTES:
			amount = int(140 * density)
			lifetime = 7.0
			emission_box_extents = Vector3(16, 1.5, 14)
			position.y = 0.5
			direction = Vector3(0.2, 1, 0)
			spread = 60.0
			gravity = Vector3.ZERO
			initial_velocity_min = 0.1
			initial_velocity_max = 0.6
			scale_amount_min = 0.07
			scale_amount_max = 0.22
			color = Color(0.75, 0.4, 1.0, 0.8)
		RegionData.Weather.ASH:
			amount = int(240 * density)
			lifetime = 5.0
			emission_box_extents = Vector3(16, 2.5, 14)
			position.y = 3.0
			direction = Vector3(1, -0.25, 0.3)
			spread = 18.0
			gravity = Vector3.ZERO
			initial_velocity_min = 1.2
			initial_velocity_max = 3.2
			scale_amount_min = 0.06
			scale_amount_max = 0.24
			color = Color.WHITE
			# 재와 불티가 섞여 날린다.
			color_initial_ramp = _mix([Color(0.55, 0.5, 0.47, 0.8), Color(0.55, 0.5, 0.47, 0.8), Color(0.35, 0.31, 0.3, 0.9), Color(2.2, 0.8, 0.2, 1.0)])
		RegionData.Weather.SPORES:
			amount = int(170 * density)
			lifetime = 7.0
			emission_box_extents = Vector3(15, 2.0, 13)
			position.y = 1.2
			direction = Vector3(0.3, 1, 0.2)
			spread = 70.0
			gravity = Vector3.ZERO
			initial_velocity_min = 0.15
			initial_velocity_max = 0.7
			scale_amount_min = 0.08
			scale_amount_max = 0.34
			color = Color.WHITE
			color_initial_ramp = _mix([Color(0.7, 1.0, 0.35, 0.6), Color(0.95, 0.5, 0.75, 0.55), Color(0.55, 1.0, 0.6, 0.6)])
		RegionData.Weather.STARS:
			amount = int(200 * density)
			lifetime = 8.0
			emission_box_extents = Vector3(17, 3.0, 15)
			position.y = 1.5
			direction = Vector3(0, 1, 0)
			spread = 25.0
			gravity = Vector3.ZERO
			initial_velocity_min = 0.2
			initial_velocity_max = 1.1
			scale_amount_min = 0.05
			scale_amount_max = 0.17
			color = Color.WHITE
			color_initial_ramp = _mix([Color(1.6, 1.3, 0.8), Color(0.7, 1.0, 1.7), Color(1.4, 0.7, 1.6)])
		RegionData.Weather.PETALS:
			amount = int(120 * density)
			lifetime = 7.0
			emission_box_extents = Vector3(17, 1.5, 15)
			position.y = 4.0
			direction = Vector3(0.8, -0.6, 0.3)
			spread = 30.0
			gravity = Vector3.ZERO
			initial_velocity_min = 0.5
			initial_velocity_max = 1.5
			scale_amount_min = 0.07
			scale_amount_max = 0.2
			color = Color.WHITE
			# 먹 재와 붉은 매화 꽃잎.
			color_initial_ramp = _mix([Color(0.07, 0.07, 0.08, 0.85), Color(0.2, 0.2, 0.22, 0.7), Color(0.07, 0.07, 0.08, 0.85), Color(0.75, 0.16, 0.13, 0.95)])
	preprocess = lifetime


func _mix(colors: Array[Color]) -> Gradient:
	var gradient := Gradient.new()
	gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	gradient.offsets = range(colors.size()).map(func(i: int) -> float: return float(i) / colors.size())
	gradient.colors = colors
	return gradient


func _process(_delta: float) -> void:
	if is_instance_valid(target):
		global_position = Vector3(target.global_position.x, position.y, target.global_position.z)
