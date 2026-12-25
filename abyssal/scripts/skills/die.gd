class_name Die
extends MeshInstance3D
## 머리 위로 던져 올린 주사위. 구르다가 나온 눈을 위로 하고 멎는다. 눈은 던지기 전에 정해져 있다.

const SIZE := 0.56
const FLY := 0.62
const REST := 1.15
const HEIGHT := 3.35
const SHADER := preload("res://shaders/die.gdshader")
## 눈마다 위를 향해야 하는 면.
const FACES: Array[Vector3] = [Vector3.UP, Vector3.RIGHT, Vector3.BACK, Vector3.FORWARD, Vector3.LEFT, Vector3.DOWN]

var _owner: Player
var _time := 0.0
var _landed := false
var _value := 1
var _goal := Quaternion.IDENTITY
var _axis := Vector3.RIGHT
var _paint := ShaderMaterial.new()


static func toss(who: Player, value: int) -> Die:
	var node := Die.new()
	node._owner = who
	node._value = value
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	node.mesh = box
	node._paint.shader = SHADER
	node.material_override = node._paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	who.get_parent().add_child(node)
	Sfx.play(&"card_flip", -4.0, 0.1)
	return node


func _ready() -> void:
	# 나온 면이 비스듬히 내려다보는 눈을 향한다.
	var lens := get_viewport().get_camera_3d()
	var up := (lens.global_basis.z if lens else Vector3.UP).lerp(Vector3.UP, 0.45).normalized()
	_goal = Quaternion(FACES[_value - 1], up) if FACES[_value - 1].dot(up) > -0.999 else Quaternion(Vector3.RIGHT, PI)
	_axis = Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)).normalized()
	scale = Vector3.ONE * 0.01


func _process(delta: float) -> void:
	_time += delta
	if not is_instance_valid(_owner) or _time > FLY + REST:
		queue_free()
		return
	var fly := clampf(_time / FLY, 0.0, 1.0)
	var lift := HEIGHT + sin(fly * PI) * 0.9
	global_position = _owner.global_position + Vector3.UP * lerpf(1.2, lift, minf(fly * 3.0, 1.0))
	var left := pow(1.0 - fly, 1.6)
	var fade := clampf((FLY + REST - _time) / 0.2, 0.0, 1.0)
	var pop := 1.0 + 0.35 * maxf(0.0, 1.0 - (_time - FLY) / 0.18) if _landed else 1.0
	basis = Basis(Quaternion(_axis, left * 15.0) * _goal).scaled(Vector3.ONE * SIZE * minf(fly * 4.0, 1.0) * fade * pop + Vector3.ONE * 0.001)
	if fly >= 1.0 and not _landed:
		_landed = true
		Sfx.play(&"hit_heavy", -14.0, 0.1)
		if _value == 6:
			Vfx.explosion(global_position, 1.1, UiStyle.GOLD_BRIGHT)
	_paint.set_shader_parameter(&"heat", (1.6 if _value == 6 else 0.7) * maxf(0.0, 1.0 - (_time - FLY) / 0.5) if _landed else 0.0)
