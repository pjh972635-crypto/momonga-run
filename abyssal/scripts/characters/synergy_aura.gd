class_name SynergyAura
extends Node3D
## 깨어난 시너지를 몸 둘레에 보여 준다: 발밑 고리 한 장과 떠오르는 빛 한 무리.

const SIZE := 2.7

var player: Player
var _ring := MeshInstance3D.new()
var _material := ShaderMaterial.new()
var _motes := CPUParticles3D.new()
var _shown := -1


func _ready() -> void:
	player = get_parent()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * SIZE
	_ring.mesh = plane
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material.shader = preload("res://shaders/synergy_ring.gdshader")
	_ring.material_override = _material
	_ring.position.y = 0.05
	add_child(_ring)
	_motes.mesh = Vfx.sized_soft_mesh()
	_motes.amount = 12
	_motes.lifetime = 1.5
	_motes.local_coords = false
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_motes.emission_ring_axis = Vector3.UP
	_motes.emission_ring_radius = 0.95
	_motes.emission_ring_inner_radius = 0.8
	_motes.emission_ring_height = 0.1
	_motes.direction = Vector3.UP
	_motes.spread = 8.0
	_motes.gravity = Vector3(0, 0.5, 0)
	_motes.initial_velocity_min = 0.3
	_motes.initial_velocity_max = 0.9
	_motes.scale_amount_min = 0.08
	_motes.scale_amount_max = 0.2
	_motes.scale_amount_curve = Vfx._shrink()
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_motes)
	player.stats_refreshed.connect(_refresh)
	_refresh()


static func colors_of(who: Player) -> PackedColorArray:
	var colors: PackedColorArray = []
	for i in who.active_builds.size():
		colors.append(who.class_data.power_color.lerp(who.class_data.fx_color, i * 0.5))
	for fusion in FusionData.of(who.class_data.id):
		if who.fusions.has(fusion.id):
			colors.append(fusion.color)
	return colors


func _refresh() -> void:
	var colors := colors_of(player)
	var myth := Run.active and Run.boons.keys().any(func(id: StringName) -> bool: return Database.boon(id).tier == BoonData.Tier.MYTHIC)
	var state := hash([colors, myth])
	if state == _shown:
		return
	var grew: bool = _shown != -1 and colors.size() > _material.get_shader_parameter(&"lit")
	_shown = state
	visible = colors.size() > 0 or myth
	_motes.emitting = colors.size() > 0
	var tones: PackedColorArray = colors.duplicate()
	tones.resize(9)
	_material.set_shader_parameter(&"colors", tones)
	_material.set_shader_parameter(&"lit", colors.size())
	_material.set_shader_parameter(&"myth", 1.0 if myth else 0.0)
	if colors:
		var ramp := Gradient.new()
		ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		ramp.offsets = PackedFloat32Array(range(colors.size()).map(func(i: int) -> float: return float(i) / colors.size()))
		ramp.colors = colors
		_motes.color_initial_ramp = ramp
	if grew:
		_awaken.call_deferred(colors[-1])


## 새 시너지가 깨어나는 순간.
func _awaken(color: Color) -> void:
	if not is_inside_tree() or player.is_dead:
		return
	Vfx.beam(player.global_position, color, 1.6)
	Vfx.explosion(player.global_position, 3.0, color)
	Sfx.play(&"secret", -3.0)
	var tween := create_tween()
	Vfx.tween_param(tween, _material, &"surge", 1.0, 0.0, 1.4)
