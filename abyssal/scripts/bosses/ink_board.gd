class_name InkBoard
extends Node3D
## 초고의 바닥 무늬 하나: 바둑판(칸이 번갈아 베인다) 또는 올가미(틈이 하나 있는 고리가 조여든다).

const CELL := 2.8
const REACH := 11.0
const BEAT := 1.0
## 올가미가 시작하는 반지름, 조여드는 빠르기, 틈의 절반 너비, 판정의 두께.
const NOOSE := 8.5
const CLOSING := 3.4
const HALF_GAP := 0.62
const THICK := 0.42

var beats := 1
var parity := 0

var _attack: AttackData
var _source: Combatant
var _wait := 1.0
var _delay := 0.0
var _left := 1.0
var _noose := false
var _radius := NOOSE
var _gap := 0.0
var _done := false
var _fade := 0.0
var _paint: ShaderMaterial


static func paint(mode: int, reach: float, color: Color) -> ShaderMaterial:
	var one := ShaderMaterial.new()
	one.shader = preload("res://shaders/draft_floor.gdshader")
	one.set_shader_parameter(&"mode", mode)
	one.set_shader_parameter(&"reach", reach)
	one.set_shader_parameter(&"color", color)
	return one


## 땅에 붙는 판.
static func sheet(reach: float, material: ShaderMaterial, cuts := 0) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * reach * 2.0
	plane.subdivide_width = cuts if cuts else ceili(reach * 2.0)
	plane.subdivide_depth = plane.subdivide_width
	mesh.mesh = plane
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.material_override = material
	mesh.set_meta(&"grounded", true)
	return mesh


## 표적이 첫 박자에 베일 칸의 한가운데 서도록 판을 놓는다.
static func checker(user: Combatant, attack: AttackData, target: Combatant, count: int) -> InkBoard:
	var one := InkBoard.new()
	one._attack = attack
	one._source = user
	one.beats = count
	one._wait = attack.windup
	one._left = attack.windup
	one._paint = paint(0, REACH, attack.blast_color)
	one._paint.set_shader_parameter(&"cell", CELL)
	user.get_parent().add_child(one)
	one.rotation.y = randf() * TAU
	one.global_position = target.global_position * Vector3(1, 0, 1) - one.global_basis * Vector3(CELL * 0.5, 0, CELL * 0.5)
	one.reset_physics_interpolation()
	return one


static func noose(user: Combatant, attack: AttackData, center: Vector3, gap: float, delay: float) -> InkBoard:
	var one := InkBoard.new()
	one._attack = attack
	one._source = user
	one._noose = true
	one._gap = gap
	one._delay = delay
	one._paint = paint(1, NOOSE + 3.0, attack.blast_color)
	one._paint.set_shader_parameter(&"radius", NOOSE)
	one._paint.set_shader_parameter(&"gap", gap)
	one._paint.set_shader_parameter(&"half_gap", HALF_GAP)
	user.get_parent().add_child(one)
	one.global_position = center * Vector3(1, 0, 1)
	one.visible = delay <= 0.0
	return one


func _ready() -> void:
	set_meta(&"grounded", true)
	add_child(sheet(NOOSE + 3.0 if _noose else REACH, _paint))


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_source) or _source.is_dead:
		queue_free()
		return
	if _delay > 0.0:
		_delay -= delta
		visible = _delay <= 0.0
		return
	if _noose:
		_close_in(delta)
		return
	_left -= delta
	_fade = maxf(0.0, _fade - delta * 4.0)
	_paint.set_shader_parameter(&"heat", clampf(1.0 - _left / _wait, 0.0, 1.0))
	_paint.set_shader_parameter(&"flash", _fade)
	if _left > 0.0:
		return
	if beats <= 0:
		queue_free()
		return
	_strike()
	beats -= 1
	_wait = BEAT
	_left = BEAT if beats > 0 else 0.25
	if beats > 0:
		parity = 1 - parity
		_paint.set_shader_parameter(&"parity", float(parity))


func _close_in(delta: float) -> void:
	_fade += delta
	_paint.set_shader_parameter(&"heat", minf(_fade * 3.0, 1.0))
	# 틈을 찾을 겨를을 먼저 준다.
	if _fade < 0.75:
		return
	_radius -= CLOSING * delta
	_paint.set_shader_parameter(&"radius", _radius)
	if _radius < 0.1:
		Vfx.dust(global_position, 10, Color(0.05, 0.05, 0.07, 0.8))
		queue_free()
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if _done or player == null or player.is_dead:
		return
	if absf(_out(player.global_position) - _radius) < THICK and not in_gap(player.global_position, 0.0) and _hit(player) != DamageInfo.Result.EVADED:
		_done = true


func _out(pos: Vector3) -> float:
	return ((pos - global_position) * Vector3(1, 0, 1)).length()


func in_gap(pos: Vector3, margin := 0.12) -> bool:
	var way := pos - global_position
	return absf(angle_difference(atan2(way.x, way.z), _gap)) < HALF_GAP - margin


func _cell_of(pos: Vector3) -> int:
	var here := to_local(pos)
	return posmod(floori(here.x / CELL) + floori(here.z / CELL), 2)


## pos가 곧 다치는 자리인가. seconds 안에 닥칠 것만 본다.
func threatens(pos: Vector3, seconds: float) -> bool:
	if _delay > 0.0 or _done:
		return false
	if _noose:
		var far := _out(pos)
		return far < _radius + THICK and (_radius - far) / CLOSING < seconds + 0.6 and not in_gap(pos)
	return beats > 0 and _left < seconds and _out(pos) < REACH and _cell_of(pos) == parity


## pos에 닿기까지 남은 시간.
func eta(pos: Vector3) -> float:
	return maxf(_radius - _out(pos), 0.0) / CLOSING if _noose else _left


## 지금 가장 먼저 닥칠 것. 없으면 null.
static func nearest(host: Node, pos: Vector3, seconds: float) -> InkBoard:
	var best: InkBoard = null
	for node in host.get_children():
		if node is InkBoard and node.threatens(pos, seconds) and (best == null or node.eta(pos) < best.eta(pos)):
			best = node
	return best


## 가장 가까운 안전한 자리.
func refuge(pos: Vector3) -> Vector3:
	if _noose:
		# 틈과 나란히 서기 전에는 고리 안에서 돌고, 맞은편에 서면 곧장 나간다.
		var far := _out(pos)
		return global_position + Vector3(sin(_gap), 0, cos(_gap)) * (_radius + 1.4 if far < 0.7 or in_gap(pos, 0.2) else clampf(far, 0.6, maxf(_radius - 1.2, 0.6)))
	var here := to_local(pos)
	var mid := Vector3((floorf(here.x / CELL) + 0.5) * CELL, 0, (floorf(here.z / CELL) + 0.5) * CELL)
	var off := here - mid
	var step := Vector3(signf(off.x), 0, 0) if absf(off.x) > absf(off.z) else Vector3(0, 0, signf(off.z))
	return to_global(mid + (step if step != Vector3.ZERO else Vector3.RIGHT) * CELL)


func _strike() -> void:
	_fade = 1.0
	Sfx.play(&"explosion", -3.0)
	Events.camera_shake.emit(0.35)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player and not player.is_dead and _out(player.global_position) < REACH - 0.6 and _cell_of(player.global_position) == parity:
		_hit(player)


func _hit(player: Player) -> int:
	var info := DamageInfo.from_attack(_attack, _source, player.global_position)
	info.kind = DamageInfo.Kind.AREA
	return player.receive_hit(info)
