extends RoomGimmick
## 재폭풍: 앞이 흐려지고 바람이 모두를 떠민다. 바람을 등진 기둥 뒤에서는 견딜 수 있다.

const PERIOD := 17.0
const WARNING := 2.2
const LENGTH := 6.5
const PUSH := 2.6
const SHELTER := 3.6
const EMBER := 0.018

var direction := Vector3.RIGHT
var time_left := 7.0
var _storm := 0.0
var _warned := false
var _tick := 0.0
var _clear_fog := -1.0
var _ash: CPUParticles3D


func _build() -> void:
	direction = Vector3.RIGHT.rotated(Vector3.UP, rng.randi_range(0, 3) * PI * 0.5 + 0.35)
	_ash = CPUParticles3D.new()
	_ash.mesh = Vfx.sized_soft_mesh()
	_ash.amount = 220
	_ash.lifetime = 1.4
	_ash.emitting = false
	_ash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_ash.emission_box_extents = Vector3(room.rect.size.x * 2.0, 1.6, room.rect.size.y * 2.0)
	_ash.position = room.center() + Vector3.UP * 1.6 - direction * 5.0
	_ash.direction = direction
	_ash.spread = 6.0
	_ash.gravity = Vector3.ZERO
	_ash.initial_velocity_min = 10.0
	_ash.initial_velocity_max = 17.0
	_ash.scale_amount_min = 0.3
	_ash.scale_amount_max = 2.2
	_ash.color = Color(0.62, 0.5, 0.42, 0.42)
	_ash.color_ramp = Vfx.fade_ramp()
	add_child(_ash)


func is_blowing() -> bool:
	return _storm > 0.0


## 바람이 불어오는 쪽이 가려져 있는가.
func sheltered(pos: Vector3) -> bool:
	return not MeleeQuery.has_line_of_sight(get_world_3d(), pos, pos - direction * SHELTER)


func _run(delta: float) -> void:
	time_left -= delta
	if not _warned and time_left <= WARNING:
		_warned = true
		Sfx.play(&"cold_wind", 0.0)
		Events.region_warning.emit("재폭풍", "바람을 등진 기둥 뒤로", WARNING, Color(0.9, 0.7, 0.5))
	if time_left <= 0.0:
		time_left = PERIOD
		_storm = LENGTH
		_warned = false
		_ash.emitting = true
		_fog(0.05)
	if _storm <= 0.0:
		return
	_storm -= delta
	_tick -= delta
	for body in bodies():
		if not sheltered(body.global_position):
			body.push(direction * (PUSH if body == player else PUSH * 0.6))
			if body == player and _tick <= 0.0:
				player.sear(EMBER, AttackData.Element.FIRE, 0.0)
	if _tick <= 0.0:
		_tick = 1.0
		Sfx.play(&"cold_wind", -10.0)
	if _storm <= 0.0:
		_calm()


func _idle(_delta: float) -> void:
	if _storm > 0.0:
		_storm = 0.0
		_calm()


func _calm() -> void:
	_ash.emitting = false
	_fog(-1.0)


## 안개를 짙게 했다가 원래대로 돌린다.
func _fog(density: float) -> void:
	var environment := get_world_3d().environment
	if environment == null:
		return
	if _clear_fog < 0.0:
		_clear_fog = environment.fog_density
	create_tween().tween_property(environment, "fog_density", density if density >= 0.0 else _clear_fog, 0.9)


func _exit_tree() -> void:
	if _clear_fog >= 0.0 and get_world_3d() and get_world_3d().environment:
		get_world_3d().environment.fog_density = _clear_fog
