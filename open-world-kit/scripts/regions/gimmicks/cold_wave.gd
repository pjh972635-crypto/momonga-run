extends RoomGimmick
## 한파: 예고 뒤에 방 전체를 휩쓴다. 화로의 온기 안에 있으면 피한다.

const PERIOD := 15.0
const WARNING := 3.2
const WARM_RADIUS := 3.3
const CHILL := 0.72
const DAMAGE := 0.07

var time_left := 9.0
var braziers: Array[Vector3] = []

var _warned := false
var _rings: Array[ShaderMaterial] = []


func _build() -> void:
	braziers = spots(2, 9.0)
	for pos in braziers:
		var bowl := RegionProps.node("gen_brazier")
		bowl.position = pos
		add_child(bowl)
		var warm := zone_material(4, Color(1.0, 0.55, 0.22))
		warm.set_shader_parameter(&"power", 0.45)
		_rings.append(warm)
		flat_mesh(pos, Vector2.ONE * WARM_RADIUS * 2.0, warm)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.6, 0.3)
		light.light_energy = 2.4
		light.omni_range = 5.5
		light.position = pos + Vector3.UP * 1.7
		add_child(light)
		var body := StaticBody3D.new()
		body.collision_layer = MeleeQuery.WORLD
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var cylinder := CylinderShape3D.new()
		cylinder.radius = 0.5
		# 낮아서 시야와 투사체는 막지 않는다.
		cylinder.height = 0.9
		shape.shape = cylinder
		shape.position.y = 0.45
		body.add_child(shape)
		body.position = pos
		add_child(body)


func is_warm(pos: Vector3) -> bool:
	return braziers.any(func(spot: Vector3) -> bool: return (pos - spot).length() < WARM_RADIUS)


func _run(delta: float) -> void:
	time_left -= delta
	if not _warned and time_left <= WARNING:
		_warned = true
		Sfx.play(&"cold_wind", -2.0)
		Events.region_warning.emit("한파", "화로의 온기 안으로", WARNING, Color(0.6, 0.86, 1.0))
		for ring in _rings:
			Vfx.tween_param(create_tween(), ring, &"power", 0.45, 1.0, 0.3)
	if time_left <= 0.0:
		_sweep()
		time_left = PERIOD
		_warned = false
	if is_warm(player.global_position) and player.statuses.chill > 0.0:
		player.statuses.warm(delta * 0.8)


func _sweep() -> void:
	Sfx.play(&"ice_break", -4.0)
	Events.camera_shake.emit(0.3)
	Vfx.gust(room.center(), Vector2(room.rect.size) * DungeonLayout.CELL, Color(0.75, 0.92, 1.0))
	for ring in _rings:
		Vfx.tween_param(create_tween(), ring, &"power", 1.0, 0.45, 0.8)
	if not is_warm(player.global_position):
		player.receive_hit(Hazard.info(player, DAMAGE, player.global_position - Vector3(1, 0, 0), 0.0, AttackData.Element.ICE, CHILL))
