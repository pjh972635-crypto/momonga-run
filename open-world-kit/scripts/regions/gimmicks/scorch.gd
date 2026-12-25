extends RoomGimmick
## 작열: 붉은 태양 아래 서 있는 동안 열기가 쌓인다. 돌기둥 그늘에서 식힌다.
## 태양이 타오르는 동안에는 네 배 빨리 쌓인다.

const PERIOD := 15.0
const FLARE := 5.0
const WARNING := 2.6
const RISE := 0.045
const FLARE_RISE := 0.2
const COOL := 0.45
const SHADE := 2.5

var shades: Array[Vector3] = []
var time_left := 9.0
var _flare := 0.0
var _warned := false
var _sun: OmniLight3D
var _rings: Array[ShaderMaterial] = []


func _build() -> void:
	for pos in spots(2, 8.0, 0, true):
		var stone := SunShade.build()
		stone.position = pos
		add_child(stone)
		var away := Vector3(1.4, 0, 0.9)
		shades.append(pos + away * 0.6)
		var ring := zone_material(9, Color(0.35, 0.6, 1.0))
		_rings.append(ring)
		flat_mesh(pos + away * 0.6, Vector2.ONE * SHADE * 2.0, ring, 0.06)
	_sun = OmniLight3D.new()
	_sun.light_color = Color(1.0, 0.35, 0.12)
	_sun.omni_range = 26.0
	_sun.light_energy = 0.0
	_sun.position = room.center() + Vector3.UP * 11.0
	add_child(_sun)


func in_shade(pos: Vector3) -> bool:
	return shades.any(func(spot: Vector3) -> bool: return (pos - spot).length() < SHADE)


func is_flaring() -> bool:
	return _flare > 0.0


func _run(delta: float) -> void:
	time_left -= delta
	_flare = maxf(0.0, _flare - delta)
	if not _warned and time_left <= WARNING:
		_warned = true
		Sfx.play(&"heat", -3.0)
		Events.region_warning.emit("작열", "돌기둥 그늘로", WARNING, Color(1.0, 0.5, 0.2))
	if time_left <= 0.0:
		time_left = PERIOD
		_flare = FLARE
		_warned = false
	_sun.light_energy = move_toward(_sun.light_energy, 5.0 if _flare > 0.0 else 0.0, delta * 6.0)
	if player.is_dead:
		return
	if in_shade(player.global_position):
		player.statuses.add_heat(-COOL * delta)
	elif player.statuses.add_heat((FLARE_RISE if _flare > 0.0 else RISE) * delta):
		Sfx.play(&"heat", 0.0)
		Vfx.explosion(player.global_position, 1.2, Color(1.0, 0.45, 0.15))
		Events.toast.emit("몸에 불이 붙었다", null, Color(1.0, 0.55, 0.25))


func _idle(delta: float) -> void:
	_sun.light_energy = move_toward(_sun.light_energy, 0.0, delta * 6.0)
	if combat.state == CombatRoom.State.CLEARED and not player.is_dead and player.statuses.heat > 0.0:
		player.statuses.add_heat(-0.25 * delta)
