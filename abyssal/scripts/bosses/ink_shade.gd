class_name InkShade
extends Node3D
## 먹으로 그린 잔상. 자리를 잡고 겨눈 뒤 획을 따라 베고 지나간다. 때릴 수 없다.

const AIM := 0.95


static func strike(host: Node3D, user: Enemy, from: Vector3, to: Vector3, wait: float, data: AttackData, strength := 0.8) -> void:
	var one := InkShade.new()
	host.add_child(one)
	one.global_position = from * Vector3(1, 0, 1)
	one._run(user, to * Vector3(1, 0, 1), wait, data, strength)


func _run(user: Enemy, to: Vector3, wait: float, data: AttackData, strength: float) -> void:
	var from := global_position
	rotation.y = atan2(to.x - from.x, to.z - from.z)
	reset_physics_interpolation()
	Vfx.dust(from, 10, Color(0.05, 0.05, 0.07, 0.8))
	var look := (user as Boss).make_likeness() if user is Boss else CharacterVisual.new()
	add_child(look)
	look.setup(user.data.model, user.data.hidden_nodes, user.data.right_hand, user.data.left_hand, user.data.rim_color, user.data.model_scale)
	EnemyLook.apply(look, user.data, {})
	look.make_ghost(Color(0.03, 0.03, 0.05), 0.72, 0.0)
	look.loop(user.data.idle_anim)
	var stroke := InkStroke.draw(get_parent(), user, from, to, 1.7, wait + AIM, data, strength)
	var tween := create_tween()
	tween.tween_interval(maxf(wait + AIM - 0.16, 0.05))
	tween.tween_callback(func() -> void: look.once(data.anim, 0.45))
	tween.tween_property(self, "global_position", to, 0.16)
	tween.tween_interval(0.16)
	tween.tween_callback(func() -> void: Vfx.dust(global_position, 12, Color(0.05, 0.05, 0.07, 0.8)))
	tween.tween_callback(queue_free)
	stroke.tree_exited.connect(func() -> void:
		if is_instance_valid(self) and not is_queued_for_deletion() and (not is_instance_valid(user) or user.is_dead):
			queue_free())
