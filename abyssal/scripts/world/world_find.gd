class_name WorldFind
extends Node3D
## 길가에 돋은 재료. 한 번 거두면 다음 탐험을 다녀와야 다시 돋는다.

var data: MaterialData
var _gem: MeshInstance3D
var _clock := randf() * TAU


static func create(material: MaterialData) -> WorldFind:
	var node := WorldFind.new()
	node.data = material
	return node


func _ready() -> void:
	add_child(RegionProps.node("gen_plinth", 1.0, 0.8))
	var brush := RegionProps.Brush.new(5)
	brush.cluster(4, 0.2, Vector2(0.35, 0.6), Vector2(0.07, 0.12), Color(data.color.darkened(0.4), 0.5), Color(data.color, 1.8))
	_gem = MeshInstance3D.new()
	_gem.mesh = brush.finish()
	_gem.material_override = RegionProps.material()
	_gem.position.y = 0.34
	add_child(_gem)
	var light := OmniLight3D.new()
	light.light_color = data.color
	light.light_energy = 1.2
	light.omni_range = 3.4
	light.position.y = 1.0
	light.distance_fade_enabled = true
	light.distance_fade_begin = 30.0
	add_child(light)


func _process(delta: float) -> void:
	_clock += delta
	_gem.rotation.y = _clock * 0.5


func take() -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(_gem, "position:y", 1.6, 0.4).set_ease(Tween.EASE_OUT)
	tween.tween_property(_gem, "scale", Vector3.ONE * 0.01, 0.4)
	tween.chain().tween_callback(queue_free)
