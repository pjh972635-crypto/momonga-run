class_name LostLights
extends Node3D
## 길잃은 등불: 등불 셋이 몸을 맴돌다가 가까운 적에게 날아가 터지고, 잠시 뒤 되살아난다.

const COUNT := 3
const REACH := 8.0
const SPEED := 15.0
const BACK := 3.0
const POWER := 0.6
## 등불이 잇달아 떠나는 간격.
const GAP := 0.3
const SIZE := 1.55
const COLOR := Color(1.0, 0.7, 0.35)

var _player: Player
var _lamps: Array[Node3D] = []
## 등불마다 쫓는 적. 없으면 맴도는 중이다.
var _hunted: Array[Combatant] = []
## 꺼진 등불이 되살아나기까지 남은 시간.
var _dark: Array[float] = []
var _time := 0.0
var _gap := 1.0


static func light(player: Player) -> LostLights:
	var node := LostLights.new()
	node._player = player
	player.get_parent().add_child(node)
	return node


func _ready() -> void:
	for i in COUNT:
		var lamp := RegionProps.node(RegionProps.PREFIX + "c_lantern", SIZE)
		lamp.material_override = RegionProps.material(0.4, true)
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lamp)
		_lamps.append(lamp)
		_hunted.append(null)
		_dark.append(0.0)
		lamp.global_position = _seat(i)
		lamp.reset_physics_interpolation()


func _seat(i: int) -> Vector3:
	var turn := _time * 1.7 + TAU * i / COUNT
	return _player.global_position + Vector3(cos(turn) * 1.15, 1.55 + _player.lift + 0.12 * sin(_time * 2.3 + i * 2.0), sin(turn) * 1.15)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player) or _player.is_dead:
		queue_free()
		return
	_time += delta
	_gap -= delta
	for i in COUNT:
		var lamp := _lamps[i]
		if _dark[i] > 0.0:
			_dark[i] -= delta
			if _dark[i] <= 0.0:
				lamp.visible = true
				lamp.global_position = _seat(i)
				lamp.reset_physics_interpolation()
			continue
		var prey: Combatant = _hunted[i] if is_instance_valid(_hunted[i]) and not _hunted[i].is_dead else null
		if prey == null:
			_hunted[i] = null
			lamp.global_position = lamp.global_position.lerp(_seat(i), minf(1.0, delta * 9.0))
			lamp.scale = lamp.scale.move_toward(Vector3.ONE * SIZE, delta * 3.0)
			if _gap <= 0.0:
				_hunted[i] = _nearest()
				if _hunted[i]:
					_gap = GAP
					Sfx.play(&"fire", -18.0, 0.2)
			continue
		var goal := prey.global_position + Vector3.UP * (1.0 + prey.lift)
		lamp.global_position = lamp.global_position.move_toward(goal, SPEED * delta)
		if lamp.global_position.distance_to(goal) < 0.5:
			_player.boon_effects.blast(prey.global_position, 1.7, POWER, COLOR, AttackData.Element.NONE, 0.0, 8.0, &"l_lights")
			_hunted[i] = null
			_dark[i] = BACK
			lamp.visible = false
			lamp.scale = Vector3.ONE * 0.2


## 아직 다른 등불이 쫓지 않는 가장 가까운 적. 모두 쫓기고 있으면 그 가운데 가장 가까운 적.
func _nearest() -> Combatant:
	var best: Combatant = null
	var gap := INF
	for foe in MeleeQuery.targets_in_circle(_player.get_world_3d(), _player.global_position, REACH, MeleeQuery.ENEMY):
		var far := foe.global_position.distance_to(_player.global_position) + (REACH if _hunted.has(foe) else 0.0)
		if far < gap:
			gap = far
			best = foe
	return best
