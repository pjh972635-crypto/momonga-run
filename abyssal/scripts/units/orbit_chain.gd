class_name OrbitChain
extends Node3D
## 도는 사슬: 사슬에 매달린 갈고리 날 둘이 주인의 둘레를 돌며 가까운 적을 친다.

const REACH := 3.4
const TURN := 0.9
const STEP := 0.5
const POWER := 0.45

var _player: Player
var _weights: Array[Node3D] = []
var _time := 0.0
var _beat := STEP
var _open := 0.0
var _ending := false


static func swing(player: Player) -> OrbitChain:
	var node := OrbitChain.new()
	node._player = player
	player.get_parent().add_child(node)
	node.global_position = player.global_position
	return node


func _ready() -> void:
	# 사슬과 날이 같은 자리에서 만나도록 화면을 그릴 때마다 직접 놓는다.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in 2:
		var weight := Node3D.new()
		var blade := RegionProps.node(RegionProps.PREFIX + "a_base_harpoon", 1.0, 0.3)
		blade.rotation.x = PI * 0.5
		weight.add_child(blade)
		add_child(weight)
		_weights.append(weight)
		ChainLine.stretch(_player, weight, "a_base_link", INF)
	_place()


## 사슬을 거둔다.
func stop() -> void:
	_ending = true


func _process(delta: float) -> void:
	if not is_instance_valid(_player):
		return
	_time += delta
	_place()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player) or _player.is_dead:
		queue_free()
		return
	_open = move_toward(_open, 0.0 if _ending else 1.0, delta * 3.0)
	if _ending and _open <= 0.0:
		queue_free()
		return
	_beat -= delta
	if _beat > 0.0 or _ending or _player.echo:
		return
	_beat = STEP
	var struck := _player.kit.enemies_near(_player.global_position, REACH)
	for target in struck:
		_player.boon_effects.strike(target, POWER, AttackData.Element.NONE, 0.0, &"ch_orbit")
	if struck:
		Sfx.play(&"block", -16.0, 0.15)


func _place() -> void:
	global_position = _player.global_position
	for i in _weights.size():
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * (_time / TURN + float(i) / _weights.size()))
		_weights[i].position = way * (0.4 + (REACH - 0.6) * _open) + Vector3.UP * 0.95
		_weights[i].rotation.y = atan2(way.x, way.z)
