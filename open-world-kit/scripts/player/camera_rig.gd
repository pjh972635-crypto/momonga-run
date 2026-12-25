class_name CameraRig
extends Node3D
## 쿼터뷰 추적 카메라. 조준 방향으로 살짝 앞서가고, 벽 단면 셰이더에 위치를 알린다.

@export var yaw_deg := 45.0
@export var pitch_deg := 50.0
@export var distance := 19.0
@export var follow_speed := 7.0
@export var look_ahead := 0.13
@export var max_look_ahead := 1.8

var target: Player
var zoom := 1.0

var _trauma := 0.0
var _focus := Vector3.ZERO
var _noise := FastNoiseLite.new()
var _clock := 0.0
var _event: Node3D
var _event_time := 0.0
## 시련처럼 자리 전체를 보아야 할 때 붙드는 곳. 풀면 다시 플레이어를 따른다.
var _held := Vector3.INF
var _wide := 1.0
var _breadth := 1.0

@onready var _camera: Camera3D = $Camera3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_noise.frequency = 1.0
	rotation = Vector3(deg_to_rad(-pitch_deg), deg_to_rad(yaw_deg), 0)
	Events.camera_shake.connect(add_shake)
	Ink.add_to(_camera)
	add_to_group(&"camera_rig")


func snap() -> void:
	_focus = target.global_position + Vector3.UP * target.lift
	_process(0.0)


## 잠시 대상 쪽을 비춘다. 플레이어도 화면에 남도록 중간쯤을 본다.
func look_at_event(node: Node3D, time: float) -> void:
	_event = node
	_event_time = time


## 자리 하나를 붙들고 조금 물러선다. 플레이어가 화면을 벗어나지 않게 그쪽으로도 기운다.
func hold(spot: Vector3, breadth := 1.2) -> void:
	_held = Ground.lifted(spot)
	_breadth = breadth


func let_go() -> void:
	_held = Vector3.INF
	_breadth = 1.0


func add_shake(amount: float) -> void:
	_trauma = minf(1.0, _trauma + amount * Settings.values.shake)


func _process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	_clock += delta
	var body := Ground.feet(target)
	var lead := Vector3.ZERO
	if target.input and target.state != Player.State.LOCKED and not target.is_dead:
		lead = ((target.input.aim_point - body) * Vector3(1, 0, 1) * look_ahead).limit_length(max_look_ahead)
	var goal := body + lead
	var speed := follow_speed
	if _event_time > 0.0 and is_instance_valid(_event):
		_event_time -= delta
		goal = body.lerp(Ground.lifted(_event.global_position), 0.6)
		speed = 3.0
	elif _held != Vector3.INF:
		goal = body.lerp(_held, 0.72)
		speed = 4.0
	_wide = lerpf(_wide, _breadth, 1.0 - exp(-3.5 * delta))
	_focus = _focus.lerp(goal, 1.0 - exp(-speed * delta))
	_trauma = maxf(0.0, _trauma - delta * 1.9)
	var shake := _trauma * _trauma * 0.55
	var offset := Vector3(_noise.get_noise_2d(_clock * 28.0, 0.0), _noise.get_noise_2d(0.0, _clock * 28.0), 0) * shake * 2.0
	position = _focus + Vector3.UP * 0.8
	_camera.position = Vector3(offset.x, offset.y, distance * zoom * _wide)
	RenderingServer.global_shader_parameter_set(&"cutout_player", body)
	RenderingServer.global_shader_parameter_set(&"cutout_camera", _camera.global_position)
