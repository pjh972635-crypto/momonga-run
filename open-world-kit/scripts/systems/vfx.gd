extends Node
## 일회성 전투 이펙트 생성기. 모든 이펙트는 수명이 끝나면 스스로 제거된다.

const SLASH := preload("res://shaders/slash.gdshader")
const BEAM := preload("res://shaders/beam.gdshader")
const GROUND := preload("res://shaders/ground_fx.gdshader")
const CONTACT := preload("res://shaders/contact.gdshader")

enum GroundShape { SECTOR, CIRCLE, LINE, RUNE, RING }

const WARM_FRAMES := 4

var _warming: Node3D
var _contact_paint: ShaderMaterial
var _spark_mesh: QuadMesh
var _soft_mesh: QuadMesh
var _sized_mesh: QuadMesh
var _bone_mesh: BoxMesh
var _beam_mesh: CylinderMesh


func _ready() -> void:
	_spark_mesh = _particle_mesh(Vector2(0.05, 0.32), true)
	_soft_mesh = _particle_mesh(Vector2(0.5, 0.5), false)


func _particle_mesh(size: Vector2, additive: bool) -> QuadMesh:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if not additive:
		material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		var gradient := Gradient.new()
		gradient.set_color(0, Color.WHITE)
		gradient.set_color(1, Color(1, 1, 1, 0))
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1.0, 0.5)
		texture.width = 64
		texture.height = 64
		material.albedo_texture = texture
	var mesh := QuadMesh.new()
	mesh.size = size
	mesh.material = material
	return mesh


## 가장자리가 부드러운 점. 날씨 입자가 함께 쓴다.
func soft_mesh() -> QuadMesh:
	return _soft_mesh


## 공용 메시는 입자 크기를 무시한다. 크기를 지켜야 하는 입자는 이 사본을 쓴다.
func sized_soft_mesh() -> QuadMesh:
	if _sized_mesh == null:
		_sized_mesh = _soft_mesh.duplicate(true)
		(_sized_mesh.material as BaseMaterial3D).billboard_keep_scale = true
	return _sized_mesh


func _host() -> Node:
	return _warming if _warming else get_tree().current_scene


## 처음 쓰는 효과는 그 순간 셰이더를 준비하느라 화면이 멈칫한다. 화면이 까맣게 덮인 동안 한 번씩 그려 둔다.
func warm_up(at: Vector3, data: ClassData) -> void:
	_warming = Node3D.new()
	get_tree().current_scene.add_child(_warming)
	var visual := Node3D.new()
	_warming.add_child(visual)
	visual.global_position = at
	var white := Color.WHITE
	hit(at + Vector3.UP, Vector3.BACK, true)
	bones(at + Vector3.UP, Vector3.UP)
	shatter(at, white)
	explosion(at, 2.0, white)
	slash(visual, AttackData.new(), 2.0)
	telegraph(visual, Vector3.ZERO, GroundShape.CIRCLE, Vector2(2, 2), 360.0, 1.0)
	lightning(at + Vector3(-1, 1, 0), at + Vector3(1, 1, 0))
	sigil(at, data, 1.0)
	class_burst(at, data)
	beam(at, white)
	var shaders: Array[Shader] = [preload("res://shaders/synergy_ring.gdshader"), preload("res://shaders/zone.gdshader"), preload("res://shaders/portal.gdshader"), preload("res://shaders/trial_floor.gdshader"), preload("res://shaders/spirit.gdshader"), preload("res://shaders/pool.gdshader"), preload("res://shaders/rift.gdshader"), preload("res://shaders/statue.gdshader")]
	if data.id == &"abyssal":
		shaders.append_array([preload("res://shaders/tentacle.gdshader"), preload("res://shaders/abyss_eye.gdshader")])
	for shader in shaders:
		var mesh := MeshInstance3D.new()
		mesh.mesh = PlaneMesh.new()
		var material := ShaderMaterial.new()
		material.shader = shader
		mesh.material_override = material
		visual.add_child(mesh)
	var made := _warming
	_warming = null
	for i in WARM_FRAMES:
		await get_tree().process_frame
	made.queue_free()


## 셰이더 파라미터를 트윈한다. (값이 설정된 적 없는 파라미터는 속성으로 존재하지 않는다)
func tween_param(tween: Tween, material: ShaderMaterial, param: StringName, from: float, to: float, seconds: float) -> void:
	tween.tween_method(func(value: float) -> void: material.set_shader_parameter(param, value), from, to, seconds)


func _expire(node: Node, seconds: float) -> void:
	node.create_tween().tween_callback(node.queue_free).set_delay(seconds)


func _burst(pos: Vector3, amount: int, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = maxi(1, roundi(amount * Settings.values.effects))
	p.lifetime = life
	p.position = pos
	p.emitting = true
	return p


func _start(p: CPUParticles3D) -> void:
	_host().add_child(p)
	p.reset_physics_interpolation()
	_expire(p, p.lifetime + 0.3)


func hit(pos: Vector3, dir: Vector3, crit: bool, color := Color(1.0, 0.78, 0.4)) -> void:
	var p := _burst(pos, 22 if crit else 12, 0.32)
	p.mesh = _spark_mesh
	p.particle_flag_align_y = true
	p.direction = (dir + Vector3.UP * 0.35).normalized()
	p.spread = 50.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 13.0 if crit else 9.0
	p.damping_min = 10.0
	p.damping_max = 18.0
	p.gravity = Vector3(0, -9, 0)
	p.color = color * (1.6 if crit else 1.2)
	p.scale_amount_curve = _shrink()
	_start(p)
	if Settings.values.effects < 0.5:
		return
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = color
	light.light_energy = 3.5 if crit else 2.0
	light.omni_range = 3.5
	_host().add_child(light)
	light.create_tween().tween_property(light, "light_energy", 0.0, 0.14)
	_expire(light, 0.16)


func bones(pos: Vector3, dir: Vector3) -> void:
	var p := _burst(pos, 14, 0.8)
	if _bone_mesh == null:
		_bone_mesh = BoxMesh.new()
		_bone_mesh.size = Vector3(0.07, 0.07, 0.2)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.78, 0.72, 0.6)
		_bone_mesh.material = material
	p.mesh = _bone_mesh
	p.direction = (dir + Vector3.UP).normalized()
	p.spread = 45.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 6.0
	p.gravity = Vector3(0, -16, 0)
	p.angular_velocity_max = 700.0
	p.scale_amount_curve = _shrink()
	_start(p)


## 아군이 긋는 먹 획. 잠깐 보였다 사라지고 판정은 없다.
func ink_cut(host: Node, from: Vector3, to: Vector3, wide := 1.3) -> void:
	var way := (to - from) * Vector3(1, 0, 1)
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(wide, way.length())
	plane.subdivide_depth = ceili(way.length())
	mesh.mesh = plane
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.set_meta(&"grounded", true)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/ink_stroke.gdshader")
	paint.set_shader_parameter(&"seed", randf() * 40.0)
	paint.set_shader_parameter(&"aspect", way.length() / wide)
	paint.set_shader_parameter(&"rim_color", Vector3(0.85, 0.8, 0.68))
	mesh.material_override = paint
	host.add_child(mesh)
	mesh.global_position = (from + to) * 0.5 * Vector3(1, 0, 1)
	mesh.rotation.y = atan2(-way.x, -way.z)
	var tween := mesh.create_tween()
	tween_param(tween, paint, &"draw", 0.0, 1.0, 0.09)
	tween_param(tween, paint, &"fade", 1.0, 0.0, 0.32)
	tween.tween_callback(mesh.queue_free)


func dust(pos: Vector3, amount := 8, color := Color(0.42, 0.4, 0.42, 0.35)) -> void:
	var p := _burst(pos + Vector3.UP * 0.15, amount, 0.55)
	p.mesh = _soft_mesh
	p.direction = Vector3.UP
	p.spread = 85.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 2.2
	p.damping_min = 2.0
	p.damping_max = 3.0
	p.gravity = Vector3(0, 0.6, 0)
	p.scale_amount_min = 0.8
	p.scale_amount_max = 2.0
	p.color = color
	p.color_ramp = _fade_ramp()
	_start(p)


func slash(owner_visual: Node3D, attack: AttackData, reach: float, tone := Color.TRANSPARENT) -> void:
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * reach * 2.0
	mesh.mesh = plane
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = SLASH
	material.set_shader_parameter(&"arc", deg_to_rad(attack.arc_deg))
	material.set_shader_parameter(&"flip", -1.0 if attack.trail_flip else 1.0)
	material.set_shader_parameter(&"color", tone if tone.a > 0.0 else attack.trail_color)
	mesh.material_override = material
	mesh.position.y = 0.95
	mesh.rotation.z = deg_to_rad(attack.trail_tilt)
	owner_visual.add_child(mesh)
	var tween := mesh.create_tween()
	tween_param(tween, material, &"sweep", 0.0, 1.0, 0.11)
	tween_param(tween, material, &"fade", 1.0, 0.0, 0.14)
	tween.tween_callback(mesh.queue_free)


## 발밑 그늘. 몸을 따라다닌다.
func contact(body: Node3D, radius: float) -> MeshInstance3D:
	if _contact_paint == null:
		_contact_paint = ShaderMaterial.new()
		_contact_paint.shader = CONTACT
		_contact_paint.render_priority = -1
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 4.4
	mesh.name = "Contact"
	mesh.mesh = plane
	mesh.material_override = _contact_paint
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_contact_paint.set_shader_parameter(&"density", 0.72 if Settings.values.quality == 0 else 0.5)
	body.add_child(mesh)
	return mesh


## 공격 예고 장판. parent가 null이면 월드에 고정된다.
func telegraph(parent: Node3D, pos: Vector3, shape: GroundShape, size: Vector2, arc_deg: float, duration: float, color := Color(1.0, 0.16, 0.08)) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	mesh.mesh = plane
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = GROUND
	material.set_shader_parameter(&"shape", shape)
	material.set_shader_parameter(&"arc", arc_deg if shape == GroundShape.RING else deg_to_rad(arc_deg))
	material.set_shader_parameter(&"color", color)
	mesh.material_override = material
	mesh.position = pos + Vector3.UP * 0.09
	if shape == GroundShape.LINE:
		# UV.y = 1 이 +Z 이므로 뒤집어서 시전자 쪽을 0으로 맞춘다.
		mesh.rotation.y = PI
		mesh.position.z += size.y * 0.5
	(parent if parent else _host()).add_child(mesh)
	mesh.reset_physics_interpolation()
	var tween := mesh.create_tween()
	tween_param(tween, material, &"progress", 0.0, 1.0, duration)
	tween_param(tween, material, &"fade", 1.0, 0.0, 0.16)
	tween.tween_callback(mesh.queue_free)
	return mesh


func lightning(from: Vector3, to: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	var shape := ImmediateMesh.new()
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/bolt.gdshader")
	shape.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, material)
	var side := (to - from).cross(Vector3.UP).normalized()
	for i in 9:
		var t := i / 8.0
		var jitter := 0.0 if i in [0, 8] else randf_range(-0.3, 0.3)
		var point := from.lerp(to, t) + side * jitter + Vector3.UP * jitter * 0.6
		shape.surface_add_vertex(point - side * 0.06)
		shape.surface_add_vertex(point + side * 0.06)
	shape.surface_end()
	mesh.mesh = shape
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_host().add_child(mesh)
	var tween := mesh.create_tween()
	tween.tween_method(func(alpha: float) -> void: material.set_shader_parameter(&"color", Color(1.5, 2.1, 2.5, alpha)), 1.0, 0.0, 0.2)
	tween.tween_callback(mesh.queue_free)


## 하늘에서 떨어지는 빛기둥.
func beam(pos: Vector3, color: Color, width := 1.0) -> void:
	if _beam_mesh == null:
		_beam_mesh = CylinderMesh.new()
		_beam_mesh.top_radius = 0.42
		_beam_mesh.bottom_radius = 0.42
		_beam_mesh.height = 7.0
		_beam_mesh.radial_segments = 14
		_beam_mesh.rings = 0
		_beam_mesh.cap_top = false
		_beam_mesh.cap_bottom = false
	var mesh := MeshInstance3D.new()
	mesh.mesh = _beam_mesh
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = BEAM
	material.set_shader_parameter(&"color", color)
	mesh.material_override = material
	_host().add_child(mesh)
	mesh.global_position = pos * Vector3(1, 0, 1) + Vector3.UP * 3.5
	mesh.scale = Vector3(width, 1.0, width)
	mesh.reset_physics_interpolation()
	var tween := mesh.create_tween().set_parallel()
	tween_param(tween, material, &"fade", 1.0, 0.0, 0.45)
	tween.tween_property(mesh, "scale", Vector3(width * 0.25, 1.0, width * 0.25), 0.45).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(mesh.queue_free)


func explosion(pos: Vector3, radius: float, color: Color) -> void:
	var p := _burst(pos + Vector3.UP * 0.2, 36, 0.5)
	p.mesh = _spark_mesh
	p.particle_flag_align_y = true
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius * 0.6
	p.direction = Vector3.UP
	p.spread = 40.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 10.0
	p.gravity = Vector3(0, -8, 0)
	p.color = color * 1.6
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.scale_amount_curve = _shrink()
	_start(p)
	dust(pos, 14, Color(color.r * 0.5, color.g * 0.5, color.b * 0.5, 0.4))
	var light := OmniLight3D.new()
	light.position = pos + Vector3.UP
	light.light_color = color
	light.light_energy = 7.0
	light.omni_range = radius * 3.0
	_host().add_child(light)
	light.create_tween().tween_property(light, "light_energy", 0.0, 0.35)
	_expire(light, 0.36)


## 방 전체를 쓸고 지나가는 바람.
func gust(center: Vector3, area: Vector2, color: Color) -> void:
	var p := _burst(center + Vector3.UP * 1.2, 90, 0.9)
	p.mesh = _spark_mesh
	p.particle_flag_align_y = true
	p.explosiveness = 0.6
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(area.x * 0.5, 1.2, area.y * 0.5)
	p.direction = Vector3(-1, 0.05, 0.6)
	p.spread = 8.0
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 20.0
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.0
	p.color = Color(color, 0.8)
	p.color_ramp = _fade_ramp()
	_start(p)


## 위로 솟구치는 물기둥.
func geyser(pos: Vector3, radius: float, color: Color) -> void:
	var p := _burst(pos + Vector3.UP * 0.2, 44, 0.8)
	p.mesh = _soft_mesh
	p.explosiveness = 0.75
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius * 0.35
	p.direction = Vector3.UP
	p.spread = 9.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 13.0
	p.gravity = Vector3(0, -16, 0)
	p.scale_amount_min = 0.8
	p.scale_amount_max = 2.2
	p.color = Color(color, 0.7)
	p.color_ramp = _fade_ramp()
	_start(p)


## 얼음이나 돌이 깨진 조각.
func shatter(pos: Vector3, color: Color, amount := 20) -> void:
	var p := _burst(pos + Vector3.UP * 1.2, amount, 0.9)
	var chunk := PrismMesh.new()
	chunk.size = Vector3(0.22, 0.3, 0.16)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/shard.gdshader")
	material.set_shader_parameter(&"color", color)
	chunk.material = material
	p.mesh = chunk
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(1.0, 1.0, 1.0)
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 7.0
	p.gravity = Vector3(0, -16, 0)
	p.angular_velocity_max = 600.0
	p.scale_amount_curve = _shrink()
	_start(p)


func _shrink() -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	return curve


## 앞으로 뿜는 불길이나 독기.
func breath(owner_visual: Node3D, reach: float, arc_deg: float, color: Color, seconds: float) -> void:
	var p := CPUParticles3D.new()
	p.mesh = _soft_mesh
	p.amount = 46
	p.lifetime = 0.42
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.22
	p.direction = Vector3.BACK
	p.spread = arc_deg * 0.42
	p.flatness = 0.75
	p.gravity = Vector3(0, 1.5, 0)
	p.initial_velocity_min = reach * 1.9
	p.initial_velocity_max = reach * 2.7
	p.scale_amount_min = 1.0
	p.scale_amount_max = 3.2
	p.color = color * 1.5
	p.color_ramp = _fade_ramp()
	p.position = Vector3(0, 1.1, 0.8)
	p.local_coords = false
	owner_visual.add_child(p)
	p.reset_physics_interpolation()
	var tween := p.create_tween()
	tween.tween_interval(seconds)
	tween.tween_property(p, "emitting", false, 0.0)
	tween.tween_interval(0.5)
	tween.tween_callback(p.queue_free)


func fade_ramp() -> Gradient:
	return _fade_ramp()


func _fade_ramp() -> Gradient:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1, 1, 1, 0))
	return gradient


# --- 직업 효과 ---

const SIGIL := preload("res://shaders/sigil.gdshader")
var _disc: PlaneMesh


## 기술을 준비하는 동안 발밑에 직업 문양이 돈다.
func sigil(pos: Vector3, data: ClassData, seconds: float) -> void:
	if _disc == null:
		_disc = PlaneMesh.new()
		_disc.size = Vector2.ONE * 4.4
	var mesh := MeshInstance3D.new()
	mesh.mesh = _disc
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = SIGIL
	material.set_shader_parameter(&"color", data.fx_color)
	material.set_shader_parameter(&"sides", data.sigil_sides)
	mesh.material_override = material
	_host().add_child(mesh)
	mesh.global_position = pos * Vector3(1, 0, 1) + Vector3.UP * 0.06
	mesh.reset_physics_interpolation()
	var tween := mesh.create_tween().set_parallel()
	tween_param(tween, material, &"grow", 0.0, 1.0, seconds)
	tween_param(tween.chain(), material, &"fade", 1.0, 0.0, 0.22)
	tween.chain().tween_callback(mesh.queue_free)


## 기술이 나가는 순간 튀는 입자. 직업마다 움직임이 다르다.
func class_burst(pos: Vector3, data: ClassData) -> void:
	var p := _burst(pos + Vector3.UP * 0.5, 16, 0.6)
	p.mesh = sized_soft_mesh()
	p.color = Color(data.fx_color, 0.95)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.7
	p.scale_amount_min = 0.14
	p.scale_amount_max = 0.36
	p.scale_amount_curve = _shrink()
	p.direction = Vector3.UP
	p.gravity = Vector3.ZERO
	match data.id:
		&"knight":
			# 방패가 땅을 치듯 낮게 퍼진다.
			p.spread = 180.0
			p.flatness = 0.9
			p.initial_velocity_min = 4.0
			p.initial_velocity_max = 6.5
		&"mage":
			# 안쪽으로 감기며 떠오른다.
			p.spread = 60.0
			p.initial_velocity_min = 1.0
			p.initial_velocity_max = 2.6
			p.orbit_velocity_min = 0.6
			p.orbit_velocity_max = 1.1
		&"rogue":
			# 연기처럼 남는다.
			p.spread = 180.0
			p.initial_velocity_min = 0.3
			p.initial_velocity_max = 1.4
			p.lifetime = 0.9
			p.scale_amount_max = 0.7
			p.color = Color(data.fx_color, 0.5)
		&"ranger":
			# 바람에 날린 잎처럼 흩어진다.
			p.spread = 90.0
			p.initial_velocity_min = 2.0
			p.initial_velocity_max = 4.0
			p.gravity = Vector3(1.5, -5.0, 0.0)
		&"cleric":
			# 빛이 곧게 오른다.
			p.spread = 4.0
			p.initial_velocity_min = 2.4
			p.initial_velocity_max = 4.6
			p.emission_sphere_radius = 1.0
		&"berserker":
			# 불똥이 튀어 떨어진다.
			p.spread = 65.0
			p.initial_velocity_min = 4.5
			p.initial_velocity_max = 8.0
			p.gravity = Vector3(0, -16.0, 0)
		&"abyssal":
			# 물방울처럼 천천히 떠오르며 흔들린다.
			p.spread = 30.0
			p.lifetime = 1.0
			p.initial_velocity_min = 1.0
			p.initial_velocity_max = 2.4
			p.orbit_velocity_min = -0.25
			p.orbit_velocity_max = 0.25
			p.scale_amount_max = 0.28
		&"warlock":
			# 혼불이 나선으로 솟는다.
			p.spread = 12.0
			p.lifetime = 0.9
			p.initial_velocity_min = 1.8
			p.initial_velocity_max = 3.6
			p.orbit_velocity_min = 0.9
			p.orbit_velocity_max = 1.3
			p.emission_sphere_radius = 0.9
		&"chainer":
			# 쇠 부딪는 불꽃.
			p.spread = 80.0
			p.lifetime = 0.45
			p.initial_velocity_min = 5.0
			p.initial_velocity_max = 9.0
			p.gravity = Vector3(0, -20.0, 0)
			p.scale_amount_max = 0.2
		&"shade":
			# 바닥을 기는 검은 안개.
			p.spread = 180.0
			p.flatness = 0.95
			p.lifetime = 0.8
			p.initial_velocity_min = 1.5
			p.initial_velocity_max = 3.4
			p.scale_amount_max = 0.8
			p.color = Color(data.fx_color * 0.7, 0.6)
	_start(p)


## 회피하는 동안 뒤로 남는 자취.
func dash_trail(who: Node3D, color: Color, seconds: float) -> void:
	var p := CPUParticles3D.new()
	p.mesh = sized_soft_mesh()
	p.amount = 18
	p.lifetime = 0.34
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.22, 0.5, 0.22)
	p.gravity = Vector3.ZERO
	p.initial_velocity_max = 0.3
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.55
	p.scale_amount_curve = _shrink()
	p.color = Color(color, 0.55)
	p.position.y = 0.8
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	who.add_child(p)
	var tween := p.create_tween()
	tween.tween_interval(seconds * 0.85)
	tween.tween_callback(func() -> void: p.emitting = false)
	tween.tween_interval(0.4)
	tween.tween_callback(p.queue_free)
