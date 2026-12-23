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
	# 공용 메시는 입자 크기를 무시하므로 크기를 지키는 사본을 쓴다.
	var quad := Vfx.soft_mesh().duplicate(true) as QuadMesh
	(quad.material as BaseMaterial3D).billboard_keep_scale = true
	mesh = quad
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
	preprocess = lifetime


func _process(_delta: float) -> void:
	if is_instance_valid(target):
		global_position = Vector3(target.global_position.x, position.y, target.global_position.z)
