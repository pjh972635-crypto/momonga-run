class_name Decoy
extends Combatant
## 도적의 분신: 적의 표적이 되고, 사라질 때 능력에 따라 폭발한다.

const COLOR := Color(0.55, 0.35, 1.0)

var _player: Player
var _left := 4.0


static func spawn(player: Player, pos: Vector3, seconds: float) -> Decoy:
	var decoy := Decoy.new()
	decoy._player = player
	decoy._left = seconds
	decoy.max_health = player.max_health * 0.7
	decoy.health = decoy.max_health
	decoy.defense = player.defense
	decoy.collision_layer = MeleeQuery.PLAYER
	decoy.collision_mask = MeleeQuery.WORLD
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.45
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	decoy.add_child(shape)
	decoy.visual = CharacterVisual.new()
	decoy.add_child(decoy.visual)
	player.get_parent().add_child(decoy)
	decoy.global_position = pos * Vector3(1, 0, 1)
	decoy.reset_physics_interpolation()
	var data := player.class_data
	decoy.visual.setup(data.model, data.hidden_nodes, data.right_hand, data.left_hand, COLOR)
	decoy.visual.decorate(data)
	var worn: Dictionary = Profile.equipped.get("weapon", {})
	if worn:
		decoy.visual.set_hand_item(ItemFactory.data(worn).hand_model, ItemFactory.data(worn).hand_bone)
	for part in player.shown_parts:
		decoy.visual.set_part_visible(part, true)
	decoy.visual.make_ghost(COLOR)
	decoy.visual.loop(data.idle_anim)
	decoy.face_direction(player.forward())
	decoy.add_to_group(&"decoys")
	Vfx.dust(decoy.global_position, 10, Color(COLOR, 0.4))
	return decoy


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_vanish()


func _on_death(_info: DamageInfo) -> void:
	_vanish.call_deferred()


func _vanish() -> void:
	if is_queued_for_deletion():
		return
	is_dead = true
	Vfx.dust(global_position, 14, Color(COLOR, 0.5))
	if is_instance_valid(_player) and _player.effects.has(&"rg_blade"):
		_player.boon_effects.blast(global_position, 3.2, 1.8 * _player.effects[&"rg_blade"], COLOR, AttackData.Element.BLEED, 2.0)
	queue_free()
