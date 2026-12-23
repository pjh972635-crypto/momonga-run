class_name SluiceValve
extends Node3D
## 수문을 여는 밸브. 전투가 끝난 뒤 다가가면 돌아간다.

signal turned()

const TRIGGER := 1.7

var is_turned := false
var room: DungeonLayout.Room
## 이 방이 정리됐는지 알려 주는 함수.
var ready_check: Callable

var _wheel: MeshInstance3D
var _light := OmniLight3D.new()


func _ready() -> void:
	_wheel = RegionProps.node("gen_valve")
	add_child(_wheel)
	_light.light_color = Color(1.0, 0.75, 0.35)
	_light.light_energy = 1.4
	_light.omni_range = 3.5
	_light.position.y = 1.8
	add_child(_light)


func _physics_process(_delta: float) -> void:
	if is_turned or not is_visible_in_tree() or not ready_check.call():
		return
	var player: Player = get_tree().get_first_node_in_group(&"player")
	if player and not player.is_dead and player.global_position.distance_to(global_position) < TRIGGER:
		is_turned = true
		Sfx.play(&"gate", -4.0)
		create_tween().tween_property(_wheel, "rotation:y", TAU * 1.5, 1.4).set_trans(Tween.TRANS_SINE)
		create_tween().tween_property(_light, "light_energy", 0.0, 1.4)
		get_tree().create_timer(1.2, false, true).timeout.connect(turned.emit)
