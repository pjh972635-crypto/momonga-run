class_name CounterGlow
extends Node3D
## 맞받아칠 수 있는 동안 적을 감싸고 조여드는 푸른 고리.

static var _told := false

var _user: Enemy
var _time := 1.0
var _age := 0.0
var _ring: MeshInstance3D
var _light := OmniLight3D.new()


static func shine(user: Enemy, seconds: float) -> void:
	var glow := CounterGlow.new()
	glow._user = user
	glow._time = seconds
	user.add_child(glow)
	if not _told and Run.active:
		_told = true
		Events.region_warning.emit("푸른 빛", "앞에서 스킬이나 우클릭으로 맞받아쳐라", 2.6, Enemy.COUNTER_COLOR)


func _ready() -> void:
	_ring = RegionProps.node(RegionProps.PREFIX + "a_trial_glint", 1.0)
	_ring.material_override = RegionProps.material(0.3, true)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_light.light_color = Enemy.COUNTER_COLOR
	_light.light_energy = 3.0
	_light.omni_range = 5.0
	_light.position.y = 1.6
	add_child(_light)
	_process(0.0)


func _process(delta: float) -> void:
	_age += delta
	if _age >= _time or _user.is_dead or _user.state != Enemy.State.WINDUP:
		queue_free()
		return
	var t := _age / _time
	_ring.position.y = 1.1
	_ring.rotation.y = _age * 4.0
	_ring.scale = Vector3.ONE * _user.body_radius * lerpf(3.2, 1.5, t)
	_light.light_energy = 3.0 + 3.0 * t
