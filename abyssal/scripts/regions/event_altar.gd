class_name EventAltar
extends Node3D
## 사건방 한가운데의 제단. 다가가면 선택 창이 열린다.

const TRIGGER := 2.0
## 사건의 모습이 서는 곳. 화면에서 제단 바로 뒤다.
const BEHIND := Vector3(-1.55, 0, -1.55)
## 사건에 사람이 있으면 빌려 입는 몸과 옷. "" 이면 지금 직업의 몸이다.
const PEOPLE: Dictionary[StringName, Dictionary] = {
	&"prisoner": {"body": &"ranger", "outfit": preload("res://assets/characters/outfits/ranger_night.png"), "at": Vector3(0, 0, 0.1), "pose": &"Lie_StandUp", "still": 0.5},
	&"merchant": {"body": &"rogue", "outfit": preload("res://assets/characters/outfits/rogue_gold.png"), "at": Vector3(0.1, 0, -0.1), "pose": &"Idle"},
	&"gambler": {"enemy": &"skeleton_minion", "at": Vector3(0, 0, -0.15), "pose": &"Idle"},
	&"frozen_traveler": {"body": &"ranger", "outfit": preload("res://assets/characters/outfits/rogue_frost.png"), "at": Vector3(0, 0.1, 0.1), "pose": &"Idle", "still": 0.4, "tint": Color(0.55, 0.8, 1.0)},
	&"grove_host": {"body": &"warlock", "outfit": preload("res://assets/characters/outfits/warlock_plague.png"), "at": Vector3(0, 0, 0.15), "pose": &"Idle"},
	&"ink_seller": {"body": &"mage", "outfit": preload("res://assets/characters/outfits/ink_mage.png"), "at": Vector3(0, 0, -0.05), "pose": &"m/mage_idle"},
	&"mirror_self": {"body": &"", "at": Vector3(0, 0.24, -0.25), "pose": &"Idle", "tint": Color(0.6, 0.45, 0.95)},
}

signal touched()

var used := false
var scene: Node3D

var _armed := true
var _event: EventData
var _rune := ShaderMaterial.new()
var _light := OmniLight3D.new()
var _accent := Color.WHITE


static func create(region: RegionData, event: EventData = null) -> EventAltar:
	var node := EventAltar.new()
	node._event = event
	node._accent = region.accent
	return node


func _ready() -> void:
	var plate := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 4.2
	plate.mesh = plane
	plate.position.y = 0.1
	_rune.shader = Vfx.GROUND
	_rune.set_shader_parameter(&"shape", Vfx.GroundShape.RUNE)
	_rune.set_shader_parameter(&"color", _accent)
	plate.material_override = _rune
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plate)
	var sprite := Sprite3D.new()
	sprite.texture = preload("res://assets/icons/aura.svg")
	sprite.pixel_size = 0.012
	sprite.modulate = _accent.lightened(0.3)
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.position.y = 1.7
	sprite.name = "Mark"
	add_child(sprite)
	_light.light_color = _accent
	_light.light_energy = 2.2
	_light.omni_range = 6.0
	_light.position.y = 1.6
	add_child(_light)
	if _event:
		_stage_scene()


## 사건마다 다른 모습을 제단 뒤에 세운다.
func _stage_scene() -> void:
	scene = Node3D.new()
	scene.position = BEHIND
	scene.rotation.y = PI * 0.25
	add_child(scene)
	var prop := RegionProps.node("gen_event_" + _event.id)
	scene.add_child(prop)
	# 장면이 말하게 두고, 표시는 머리 위의 작은 점으로 물러난다.
	var mark := $Mark as Sprite3D
	mark.pixel_size = 0.0045
	mark.position = BEHIND + Vector3.UP * 3.35
	_rune.set_shader_parameter(&"color", Color(_accent, 0.45))
	_light.position = BEHIND * 0.25 + Vector3.UP * 2.3
	_light.light_color = _accent.lerp(Color(1.0, 0.93, 0.82), 0.55)
	_light.light_energy = 2.6
	var body := StaticBody3D.new()
	body.collision_layer = MeleeQuery.WORLD
	var shape := CollisionShape3D.new()
	var round_shape := CylinderShape3D.new()
	round_shape.radius = 0.9
	round_shape.height = 2.4
	shape.shape = round_shape
	shape.position.y = 1.2
	body.add_child(shape)
	scene.add_child(body)
	if not PEOPLE.has(_event.id):
		return
	var who := PEOPLE[_event.id]
	var visual := CharacterVisual.new()
	scene.add_child(visual)
	if who.has("enemy"):
		var foe := Database.enemy(who.enemy)
		visual.setup(foe.model, foe.hidden_nodes, null, null, foe.rim_color, foe.model_scale)
	else:
		var wear := Database.player_class(who.body if who.body else Profile.class_id)
		visual.dress(wear, null)
		if who.has("outfit"):
			visual.apply_texture(who.outfit)
	if who.has("tint"):
		visual.tint_skin(who.tint, 0.12)
	visual.position = who.at
	visual.loop(who.pose)
	if who.has("still"):
		# 한 동작의 가운데에서 멈춘 채로 둔다. 웅크린 사람, 얼어붙은 사람.
		var anim := visual.root.get_node("AnimationPlayer") as AnimationPlayer
		anim.play(who.pose)
		anim.seek(anim.current_animation_length * who.still, true)
		visual.process_mode = Node.PROCESS_MODE_DISABLED


func _physics_process(_delta: float) -> void:
	if used or not is_visible_in_tree():
		return
	var player: Player = get_tree().get_first_node_in_group(&"player")
	if player == null or player.is_dead:
		return
	var near := player.global_position.distance_to(global_position) < TRIGGER
	if near and _armed and not player.is_busy():
		_armed = false
		touched.emit()
	elif not near:
		_armed = true


func spend() -> void:
	used = true
	$Mark.hide()
	Vfx.explosion(global_position, 1.8, _accent)
	Vfx.tween_param(create_tween(), _rune, &"fade", 1.0, 0.1, 1.0)
	create_tween().tween_property(_light, "light_energy", 0.2, 1.0)
