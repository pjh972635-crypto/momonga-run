class_name CharacterVisual
extends Node3D
## 캐릭터 모델과 애니메이션. 모든 직업/몬스터가 동일한 KayKit 골격 규격을 공유한다.

const LOOPS: Array[StringName] = [
	&"Idle", &"Idle_Combat", &"2H_Melee_Idle", &"Unarmed_Idle", &"Blocking",
	&"Walking_A", &"Walking_B", &"Walking_Backwards", &"Walking_D_Skeletons",
	&"Running_A", &"Running_B", &"Running_C", &"Running_Strafe_Left", &"Running_Strafe_Right",
]
const OVERLAY := preload("res://shaders/character_overlay.gdshader")

var root: Node3D

var _anim: AnimationPlayer
var _hand_item: Node3D
var _overlay := ShaderMaterial.new()
var _speed := 1.0
var _frozen := false
var _time_scale := 1.0
var _flash_tween: Tween
## 타격 시점 이후 재생 속도를 바꾸기 위한 예약값.
var _hit_at := -1.0
## [원본 재질, 텍스처] -> 색을 바꾼 재질. 같은 직업의 모든 모델이 함께 쓴다.
static var _dyed := {}
var _follow_speed := 1.0


func setup(model: PackedScene, hidden_nodes: Array[String], right_hand: PackedScene, left_hand: PackedScene, rim: Color, model_scale := 1.0) -> void:
	root = model.instantiate() as Node3D
	root.scale = Vector3.ONE * model_scale
	add_child(root)
	for node_name in hidden_nodes:
		set_part_visible(node_name, false)
	attach("handslot.r", right_hand)
	attach("handslot.l", left_hand)
	_anim = root.get_node("AnimationPlayer")
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	for loop in LOOPS:
		if _anim.has_animation(loop):
			_anim.get_animation(loop).loop_mode = Animation.LOOP_LINEAR
	_overlay.shader = OVERLAY
	_overlay.set_shader_parameter(&"rim_color", rim)
	_apply_overlay(root)


func _apply_overlay(node: Node) -> void:
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = _overlay


func set_part_visible(part: String, shown: bool) -> void:
	var node := root.find_child(part, true, false) as Node3D
	if node:
		node.visible = shown


## 직업 데이터만으로 메뉴/분신용 모습을 갖춘다.
func dress(data: ClassData, weapon: ItemData) -> void:
	setup(data.model, data.hidden_nodes, data.right_hand, data.left_hand, data.rim_color)
	decorate(data)
	if weapon:
		for part in weapon.show_nodes:
			set_part_visible(part, true)
		set_hand_item(weapon.hand_model, weapon.hand_bone)


## 색 옷과 고정 장식.
func decorate(data: ClassData) -> void:
	if data.texture:
		apply_texture(data.texture)
	for bone in data.attachments:
		attach(bone, data.attachments[bone])
	for part in data.part_scale:
		var ratio: float = data.part_scale[part]
		var node := root.find_child(part, true, false) as Node3D
		node.scale *= ratio
		# 줄인 만큼 올려야 머리카락이 뚫고 나오지 않는다.
		node.position.y += (1.0 - ratio) * 0.8


## 장비 교체: 오른손의 외부 모델을 바꾼다.
func set_hand_item(scene: PackedScene, bone := "handslot.r") -> void:
	if _hand_item:
		_hand_item.queue_free()
		_hand_item = null
	if scene:
		_hand_item = attach(bone, scene)
		_apply_overlay(_hand_item)


func attach(bone: String, scene: PackedScene) -> Node3D:
	if scene == null:
		return null
	return attach_node(bone, scene.instantiate())


func attach_node(bone: String, node: Node) -> Node3D:
	var skeleton := root.find_child("Skeleton3D", true, false) as Skeleton3D
	var slot := BoneAttachment3D.new()
	skeleton.add_child(slot)
	slot.bone_name = bone
	slot.add_child(node)
	return slot


func _physics_process(_delta: float) -> void:
	if _hit_at >= 0.0 and _anim.current_animation_position >= _hit_at:
		_hit_at = -1.0
		_set_speed(_follow_speed)


func loop(anim: StringName, speed := 1.0, blend := 0.14) -> void:
	_hit_at = -1.0
	if _anim.current_animation != anim:
		_anim.play(anim, blend)
	_set_speed(speed)


func once(anim: StringName, duration := 0.0, blend := 0.06) -> void:
	_hit_at = -1.0
	_anim.stop(true)
	_anim.play(anim, blend)
	_set_speed(_anim.get_animation(anim).length / duration if duration > 0.0 else 1.0)


## 타격 프레임이 정확히 windup 뒤에 오도록 재생 속도를 맞춘다.
func attack(data: AttackData, haste := 1.0) -> void:
	_anim.stop(true)
	_anim.play(data.anim, 0.05)
	var end := data.anim_end_time if data.anim_end_time > 0.0 else _anim.get_animation(data.anim).length
	_hit_at = data.anim_hit_time
	_follow_speed = clampf((end - data.anim_hit_time) / maxf(data.active + data.recovery, 0.05), 0.4, 2.2) * haste
	_set_speed(data.anim_hit_time / data.windup * haste)


func anim_position() -> float:
	return _anim.current_animation_position


func set_frozen(frozen: bool) -> void:
	_frozen = frozen
	_anim.speed_scale = 0.0 if frozen else _speed * _time_scale


func _set_speed(speed: float) -> void:
	_speed = speed
	if not _frozen:
		_anim.speed_scale = speed * _time_scale


func set_status(burning: bool, chill: float) -> void:
	_overlay.set_shader_parameter(&"burn", 1.0 if burning else 0.0)
	_overlay.set_shader_parameter(&"frost", chill)


## 둔화/빙결로 느려진 정도를 동작에도 반영한다.
func set_time_scale(value: float) -> void:
	if not is_equal_approx(_time_scale, value):
		_time_scale = value
		_set_speed(_speed)


## 같은 모델에 다른 색 옷을 입힌다.
func apply_texture(texture: Texture2D) -> void:
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var source: BaseMaterial3D = mesh.mesh.surface_get_material(i)
			var key := [source, texture]
			if not _dyed.has(key):
				_dyed[key] = source.duplicate()
				_dyed[key].albedo_texture = texture
			mesh.set_surface_override_material(i, _dyed[key])


## 분신처럼 보이도록 온몸을 한 색으로 빛나게 한다.
func make_ghost(color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color, 0.4)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.7
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = material


func flash(color := Color.WHITE, strength := 0.6) -> void:
	if _flash_tween:
		_flash_tween.kill()
	_overlay.set_shader_parameter(&"flash_color", color)
	_overlay.set_shader_parameter(&"flash", strength)
	_flash_tween = create_tween()
	_flash_tween.tween_interval(0.05)
	Vfx.tween_param(_flash_tween, _overlay, &"flash", strength, 0.0, 0.14)
