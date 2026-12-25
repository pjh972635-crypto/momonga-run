class_name LorePage
extends Node3D
## 바닥에 떨어진 기록 조각. 주우면 도감에 남는다.

const TRIGGER := 1.4

var data: PageData


func _ready() -> void:
	add_to_group(&"drops")
	set_meta(&"map_color", Color(1.0, 0.92, 0.65))
	var sprite := Sprite3D.new()
	sprite.texture = preload("res://assets/icons/book-cover.svg")
	sprite.pixel_size = 0.006
	sprite.modulate = Color(1.0, 0.92, 0.65)
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.position.y = 0.9
	add_child(sprite)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.88, 0.55)
	light.light_energy = 1.6
	light.omni_range = 3.5
	light.position.y = 1.0
	add_child(light)


func _physics_process(_delta: float) -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player")
	if player == null or player.is_dead or not is_visible_in_tree() or player.global_position.distance_to(global_position) > TRIGGER:
		return
	Profile.add_page(data.id)
	Sfx.play(&"boon_pick", -6.0)
	Events.toast.emit("기록 조각: %s" % data.title, preload("res://assets/icons/book-cover.svg"), Color(1.0, 0.9, 0.6))
	queue_free()
