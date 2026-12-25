class_name InkStroke
extends Node3D
## 바닥에 그은 먹 획 하나. 다 그어지면 잠시 뒤 그 줄 전체가 베인다.

signal cut(result: int)

const TINT := Color(0.9, 0.2, 0.14)

var from := Vector3.ZERO
var to := Vector3.ZERO
var width := 1.8
var attack: AttackData
var power := 1.0
## 있으면 주인이 이 공격을 그만두는 순간 획도 지워진다.
var bound: AttackData

var _source: Combatant
var _delay := 1.0
var _age := 0.0
var _done := false
var _paint := ShaderMaterial.new()


## delay초 뒤에 베인다. 피해는 attack에서 오고, 막거나 흘릴 수 있는지도 attack이 정한다.
static func draw(host: Node, user: Combatant, start: Vector3, end: Vector3, wide: float, delay: float, data: AttackData, strength := 1.0) -> InkStroke:
	var one := InkStroke.new()
	one.from = start * Vector3(1, 0, 1)
	one.to = end * Vector3(1, 0, 1)
	one.width = wide
	one.attack = data
	one.power = strength
	one._source = user
	one._delay = delay
	host.add_child(one)
	return one


func _ready() -> void:
	set_meta(&"grounded", true)
	var way := to - from
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(width, way.length())
	plane.subdivide_depth = ceili(way.length())
	plane.subdivide_width = 1
	mesh.mesh = plane
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paint.shader = preload("res://shaders/ink_stroke.gdshader")
	_paint.set_shader_parameter(&"seed", randf() * 40.0)
	_paint.set_shader_parameter(&"aspect", way.length() / width)
	_paint.set_shader_parameter(&"draw", 0.0)
	mesh.material_override = _paint
	add_child(mesh)
	global_position = (from + to) * 0.5
	# 판의 -Z(UV.y=0) 끝이 획의 끝이다.
	rotation.y = atan2(-way.x, -way.z)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_age += delta
	if _done:
		_paint.set_shader_parameter(&"flash", maxf(0.0, 1.0 - (_age - _delay) * 5.0))
		_paint.set_shader_parameter(&"fade", clampf(1.0 - (_age - _delay) * 2.4, 0.0, 1.0))
		if _age > _delay + 0.45:
			queue_free()
		return
	if not is_instance_valid(_source) or _source.is_dead or (bound and _source is Enemy and (_source._attack != bound or _source.state == Enemy.State.STAGGER)):
		queue_free()
		return
	_paint.set_shader_parameter(&"draw", clampf(_age / minf(0.28, _delay * 0.6), 0.0, 1.0))
	# 뒤에 베일 획은 옅게 두어 차례가 보이게 한다.
	_paint.set_shader_parameter(&"fade", remap(clampf(_delay - _age, 0.85, 1.25), 0.85, 1.25, 1.0, 0.42))
	_paint.set_shader_parameter(&"heat", smoothstep(maxf(_delay - 0.45, 0.0), _delay, _age))
	if _age >= _delay:
		_done = true
		_strike()


func time_left() -> float:
	return maxf(0.0, _delay - _age)


func covers(pos: Vector3, margin := 0.35) -> bool:
	return across(from, to, pos, width * 0.5 + margin)


static func across(a: Vector3, b: Vector3, pos: Vector3, near: float) -> bool:
	var way := b - a
	var along := clampf((pos - a).dot(way) / maxf(way.length_squared(), 0.01), 0.0, 1.0)
	return ((pos - a - way * along) * Vector3(1, 0, 1)).length() < near


func _strike() -> void:
	Sfx.play(&"swing_heavy", -3.0)
	Events.camera_shake.emit(0.22)
	var steps := ceili(from.distance_to(to) / 2.2)
	for i in steps:
		var spot := from.lerp(to, (i + 0.5) / steps)
		if i % 2 == 0:
			Vfx.dust(spot, 4, Color(0.06, 0.06, 0.08, 0.7))
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var result := DamageInfo.Result.EVADED
	if player and not player.is_dead and covers(player.global_position):
		var info := DamageInfo.from_attack(attack, _source, player.global_position)
		info.amount *= power
		if not attack.blockable:
			info.kind = DamageInfo.Kind.AREA
		result = player.receive_hit(info) as DamageInfo.Result
	cut.emit(result)
