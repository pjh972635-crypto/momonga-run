class_name CharacterVisual
extends Node3D
## 캐릭터 모델과 애니메이션. 모든 직업/몬스터가 동일한 KayKit 골격 규격을 공유한다.

## 모험가 모델에는 해골 전용 동작이 없으므로 비슷한 것으로 바꾼다.
const FALLBACK := {
	&"Spawn_Ground": &"Lie_StandUp", &"Taunt": &"Cheer", &"Taunt_Longer": &"Cheer",
	&"Death_C_Skeletons": &"Death_A", &"Walking_D_Skeletons": &"Walking_A",
}
## 직접 만든 전투 동작. 이름 앞에 m/을 붙여 부른다. 자세는 tools/motions.gd에 있다.
const MOTIONS := preload("res://assets/characters/motions/motions.res")
const FACE := "Class_Face"
const FIGURES := "res://assets/characters/figures/%s.png"
const OVERLAY := preload("res://shaders/character_overlay.gdshader")

var root: Node3D
## 뼈 이름 -> 직업에 항상 붙는 장식.
var fixtures := {}
## 0보다 크면 그만큼 떠서 천천히 오르내린다.
var hover := 0.0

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

const TURN_RATE := 24.0
const LEAN_RATE := 11.0
## 몸이 아직 따라 돌지 못한 각도.
var _yaw_lag := 0.0
var _lean := Vector2.ZERO
var _lean_goal := Vector2.ZERO
## 눌리고 늘어나는 탄성: 값과 속도.
var _squash := 0.0
var _squash_speed := 0.0
var _base_scale := 1.0
## 눈의 뼈. 사람 모델에만 있다. 눌러서 감는다.
const BLINK := 0.13
var _skeleton: Skeleton3D
var _eyes := -1
var _blink := randf_range(0.5, 4.0)
var _shut := 1.0


func setup(model: PackedScene, hidden_nodes: Array[String], right_hand: PackedScene, left_hand: PackedScene, rim: Color, model_scale := 1.0, body: Mesh = null) -> void:
	root = model.instantiate() as Node3D
	if body:
		# 직업은 전용 옷까지 붙은 몸으로 갈아입는다. 모델과 몸은 tools/bake_models.gd가 만든다.
		var whole := root.find_child("Body", true, false) as MeshInstance3D
		whole.mesh = body
		whole.skin = body.get_meta(&"skin")
		# 겹겹이 입은 옷은 일찍 단순해지면 속이 비친다.
		whole.lod_bias = 2.0
		# 모자와 두건은 벗을 수 있고, 얼굴 그림은 온몸의 재질을 바꿀 때 따로 다룬다.
		for part: String in {"hat": "Class_Hat", "face": FACE}:
			if body.has_meta(part):
				var extra := MeshInstance3D.new()
				extra.name = {"hat": "Class_Hat", "face": FACE}[part]
				extra.mesh = body.get_meta(part)
				extra.skin = whole.skin
				whole.get_parent().add_child(extra)
				extra.owner = root
				extra.skeleton = ^".."
				if part == "face":
					extra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_rearm()
	root.scale = Vector3.ONE * model_scale
	_base_scale = model_scale
	add_child(root)
	for node_name in hidden_nodes:
		set_part_visible(node_name, false)
	var cape := root.find_child("*_Cape", true, false) as Node3D
	if cape:
		# 전용 옷의 부푼 치마 위로 흘러내리게 밑단을 뒤로 뺀다.
		cape.rotation.x += 0.2 if body else 0.0
		cape.position.z -= 0.05 if body else 0.0
	attach("handslot.r", right_hand)
	attach("handslot.l", left_hand)
	_anim = root.get_node("AnimationPlayer")
	_skeleton = root.find_child("Skeleton3D", true, false)
	_eyes = _skeleton.find_bone("eyes") if _skeleton else -1
	_anim.add_animation_library(&"m", MOTIONS)
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	_overlay.shader = OVERLAY
	_overlay.set_shader_parameter(&"rim_color", rim)
	_apply_overlay(root)


## 모델에 딸린 무기와 방패를 새 그림체의 것으로 갈아 끼운다. 이름과 자리는 그대로라 장비 데이터는 바뀌지 않는다.
func _rearm() -> void:
	for part: String in HeroProps.SWAPS:
		var held := root.find_child(part, true, false) as MeshInstance3D
		if held:
			held.mesh = RegionProps.mesh(RegionProps.PREFIX + String(HeroProps.SWAPS[part]))
			held.material_override = RegionProps.material(0.35)


## 윤곽의 굵기(작을수록 굵다)와 밝기.
func outline(power: float, strength: float) -> void:
	_overlay.set_shader_parameter(&"rim_power", power)
	_overlay.set_shader_parameter(&"rim_strength", strength)


func _apply_overlay(node: Node) -> void:
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		# 얼굴 그림은 투명한 판이라 테두리 빛을 얹으면 네모가 드러난다.
		if mesh.name != FACE:
			mesh.material_overlay = _overlay


## 온몸의 재질을 바꾼 모습에서 얼굴 그림을 그 빛깔로 맞춘다.
func _tone_face(color: Color) -> void:
	var face := root.find_child(FACE, true, false) as MeshInstance3D
	if face == null:
		return
	var key := [&"face", color]
	if not _dyed.has(key):
		_dyed[key] = face.mesh.surface_get_material(0).duplicate()
		_dyed[key].albedo_color = color
	face.material_override = _dyed[key]


func set_part_visible(part: String, shown: bool) -> void:
	var node := root.find_child(part, true, false) as Node3D
	if node:
		node.visible = shown


## 모델에 딸린 부위의 색을 바꾼다. 원래 재질은 건드리지 않는다.
func tint_part(part: String, color: Color) -> void:
	var mesh := root.find_child(part, true, false) as MeshInstance3D
	if mesh == null:
		return
	for i in mesh.mesh.get_surface_count():
		var paint := mesh.get_active_material(i).duplicate() as BaseMaterial3D
		paint.albedo_color = color
		mesh.set_surface_override_material(i, paint)


## 직업 데이터만으로 메뉴/분신용 모습을 갖춘다.
func dress(data: ClassData, weapon: ItemData) -> void:
	setup(data.model, data.hidden_nodes, data.right_hand, data.left_hand, data.rim_color, data.height, data.body)
	decorate(data)
	if weapon:
		for part in weapon.show_nodes:
			set_part_visible(part, true)
		hold_weapon(weapon)


## 색 옷과 고정 장식.
func decorate(data: ClassData) -> void:
	if data.texture:
		apply_texture(data.texture)
	var skeleton := root.find_child("Skeleton3D", true, false) as Skeleton3D
	for bone in data.build:
		# 동작에는 크기 트랙이 없으므로 한 번 정하면 그대로 남는다.
		skeleton.set_bone_pose_scale(skeleton.find_bone(bone), Vector3.ONE * data.build[bone])
	for bone in data.attachments:
		fixtures[bone] = attach(bone, data.attachments[bone])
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


## 무기 데이터의 모델, 크기, 색을 그대로 손에 쥐여 준다.
func hold_weapon(weapon: ItemData) -> void:
	if weapon == null:
		set_hand_item(null)
		return
	set_hand_item(weapon.hand_model, weapon.hand_bone)
	if _hand_item and (weapon.tint != Color.WHITE or weapon.glow > 0.0 or weapon.hand_scale != 1.0):
		(_hand_item.get_child(0) as Node3D).scale *= weapon.hand_scale
		_tint(_hand_item, weapon.tint, weapon.glow)


## 지금 손에 든 모델의 뿌리. 없으면 null.
func held_item() -> Node3D:
	return _hand_item.get_child(0) as Node3D if _hand_item else null


## 무기에 빛을 입힌다. 모델에 내장된 무기에도 통한다.
func enchant(weapon: ItemData, color: Color, glow: float) -> void:
	if _hand_item:
		_tint(_hand_item, color, glow)
	if weapon:
		for part in weapon.show_nodes:
			var node := root.find_child(part, true, false)
			if node and not part.contains("Shield") and not part.contains("book"):
				_tint(node, color, glow)


func attach(bone: String, scene: PackedScene) -> Node3D:
	if scene == null:
		return null
	return attach_node(bone, scene.instantiate())


func attach_node(bone: String, node: Node) -> Node3D:
	var skeleton := root.find_child("Skeleton3D", true, false) as Skeleton3D
	var slot := BoneAttachment3D.new()
	skeleton.add_child(slot)
	slot.bone_name = bone
	var shape := Proportions.shape(bone)
	if shape == Vector3.ONE:
		slot.add_child(node)
	else:
		# 원래 비율로 만든 장비를 몸의 규격에 맞춘다.
		var fit := Node3D.new()
		fit.scale = shape
		slot.add_child(fit)
		fit.add_child(node)
	return slot


## 나중에 붙인 장식에도 테두리 빛과 피격 섬광이 보이게 한다.
func refresh_overlay() -> void:
	_apply_overlay(root)


func absorb_turn(angle: float) -> void:
	if absf(angle) > 0.12:
		_yaw_lag = clampf(_yaw_lag - angle, -2.4, 2.4)


## 몸을 기울인다. x는 앞(+), y는 왼쪽(+).
func lean(goal: Vector2) -> void:
	_lean_goal = goal


## 양수는 위로 늘어나고 음수는 눌린다. 큰 몸은 덜 출렁인다.
func pulse(amount: float) -> void:
	_squash_speed += amount * 26.0 / maxf(_base_scale, 1.0)


func _spring(dt: float) -> void:
	if _yaw_lag != 0.0:
		_yaw_lag = 0.0 if absf(_yaw_lag) < 0.004 else _yaw_lag * exp(-TURN_RATE * dt)
	_lean = _lean.lerp(_lean_goal, 1.0 - exp(-LEAN_RATE * dt))
	root.rotation = Vector3(_lean.x, _yaw_lag, _lean.y)
	if _squash != 0.0 or _squash_speed != 0.0:
		_squash_speed += (-_squash * 420.0 - _squash_speed * 24.0) * dt
		_squash = clampf(_squash + _squash_speed * dt, -0.22, 0.22)
		if absf(_squash) < 0.001 and absf(_squash_speed) < 0.02:
			_squash = 0.0
			_squash_speed = 0.0
		root.scale = Vector3(1.0 - _squash * 0.5, 1.0 + _squash, 1.0 - _squash * 0.5) * _base_scale


## 손에 든 것을 감춘다. 초상에서 얼굴을 가리지 않게 한다.
func empty_hands() -> void:
	for slot: BoneAttachment3D in root.find_children("*", "BoneAttachment3D", true, false):
		if slot.bone_name.begins_with("handslot"):
			slot.hide()


## 손에 든 것을 잠시 거둔다. 탈것 위에서는 두 손으로 고삐를 쥔다.
func stow(away: bool) -> void:
	for slot: BoneAttachment3D in root.find_children("*", "BoneAttachment3D", true, false):
		if slot.bone_name.begins_with("handslot"):
			slot.visible = not away


## 바로 섰을 때의 눈높이.
func eye_height() -> float:
	return _skeleton.get_bone_global_rest(_eyes).origin.y * root.scale.y if _eyes >= 0 else 1.6 * _base_scale


## 이따금 눈을 깜박인다. 쓰러지면 감은 채로 둔다.
func _look_alive(dt: float) -> void:
	_blink -= dt
	var open := 1.0
	if String(_anim.current_animation if _anim.current_animation else _anim.assigned_animation).begins_with("Death"):
		open = 0.12
	elif _blink < BLINK:
		open = clampf(absf(_blink / BLINK * 2.0 - 1.0) * 1.4, 0.12, 1.0)
		if _blink <= 0.0:
			_blink = randf_range(1.8, 5.5)
			# 가끔 두 번 잇달아 깜박인다.
			if randf() < 0.2:
				_blink = 0.3
			open = 1.0
	if open != _shut:
		_shut = open
		_skeleton.set_bone_pose_scale(_eyes, Vector3(1.0, open, 1.0))


func _physics_process(delta: float) -> void:
	if _eyes >= 0 and not _frozen:
		_look_alive(delta)
	# 코드로 만든 몸은 스스로 움직이므로 root가 없다.
	if root and not _frozen:
		_spring(minf(delta, 0.034))
	if hover > 0.0:
		root.position.y = hover + sin(Time.get_ticks_msec() * 0.0024 + get_instance_id() % 7) * 0.1
	if _hit_at >= 0.0 and _anim.current_animation_position >= _hit_at:
		_hit_at = -1.0
		_set_speed(_follow_speed)


func _resolve(anim: StringName) -> StringName:
	return anim if _anim.has_animation(anim) else FALLBACK.get(anim, &"Idle")


func loop(anim: StringName, speed := 1.0, blend := 0.18) -> void:
	anim = _resolve(anim)
	_hit_at = -1.0
	if _anim.current_animation != anim:
		_anim.play(anim, blend)
	_set_speed(speed)


func once(anim: StringName, duration := 0.0, blend := 0.06) -> void:
	anim = _resolve(anim)
	_hit_at = -1.0
	_anim.stop(true)
	_anim.play(anim, blend)
	_set_speed(_anim.get_animation(anim).length / duration if duration > 0.0 else 1.0)


## 타격 프레임이 정확히 windup 뒤에 오도록 재생 속도를 맞춘다.
func attack(data: AttackData, haste := 1.0) -> void:
	var anim := _resolve(data.anim)
	_anim.stop(true)
	_anim.play(anim, 0.05)
	var end := data.anim_end_time if data.anim_end_time > 0.0 else _anim.get_animation(anim).length
	_hit_at = data.anim_hit_time
	_follow_speed = clampf((end - data.anim_hit_time) / maxf(data.active + data.recovery, 0.05), 0.4, 2.2) * haste
	_set_speed(data.anim_hit_time / data.windup * haste)


## 한 번짜리 몸짓을 하는 중인가.
func is_acting() -> bool:
	return _anim != null and _anim.is_playing() and _anim.get_animation(_anim.current_animation).loop_mode == Animation.LOOP_NONE


func anim_position() -> float:
	return _anim.current_animation_position


func set_frozen(frozen: bool) -> void:
	_frozen = frozen
	_anim.speed_scale = 0.0 if frozen else _speed * _time_scale


func _set_speed(speed: float) -> void:
	_speed = speed
	if not _frozen:
		_anim.speed_scale = speed * _time_scale


func set_status(burning: bool, chill: float, sick := false) -> void:
	_overlay.set_shader_parameter(&"sick", 1.0 if sick else 0.0)
	_overlay.set_shader_parameter(&"burn", 1.0 if burning else 0.0)
	_overlay.set_shader_parameter(&"frost", chill)


## 둔화/빙결로 느려진 정도를 동작에도 반영한다.
func set_time_scale(value: float) -> void:
	if not is_equal_approx(_time_scale, value):
		_time_scale = value
		_set_speed(_speed)


## 같은 모델에 다른 색 옷을 입힌다. null이면 원래 색으로 돌린다. 나중에 붙인 물건은 건드리지 않는다.
func apply_texture(texture: Texture2D) -> void:
	# 직접 빚은 몸은 색판의 짜임이 달라 같은 이름의 다른 색판을 쓴다.
	var figure: Texture2D = null
	if texture and ResourceLoader.exists(FIGURES % texture.resource_path.get_file().get_basename()):
		figure = load(FIGURES % texture.resource_path.get_file().get_basename())
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mesh.owner != root or mesh.material_override:
			continue
		if texture == null:
			for i in mesh.mesh.get_surface_count():
				mesh.set_surface_override_material(i, null)
			continue
		for i in mesh.mesh.get_surface_count():
			var source: BaseMaterial3D = mesh.mesh.surface_get_material(i)
			var paint := texture
			if mesh.name == FACE:
				continue
			if source.resource_name.begins_with("figure"):
				if figure == null:
					mesh.set_surface_override_material(i, null)
					continue
				paint = figure
			var key := [source, paint]
			if not _dyed.has(key):
				_dyed[key] = source.duplicate()
				_dyed[key].albedo_texture = paint
			mesh.set_surface_override_material(i, _dyed[key])


## 마을 사람: 다른 이의 얼굴을 빌리고 제 색판을 입는다.
func wear_face(from: ArrayMesh, skin: String) -> void:
	var face := root.find_child(FACE, true, false) as MeshInstance3D
	if face and from:
		face.mesh = from.get_meta(&"face")
	if not ResourceLoader.exists(skin):
		return
	for part: String in ["Body", "Class_Hat"]:
		var mesh := root.find_child(part, true, false) as MeshInstance3D
		if mesh == null:
			continue
		var source := mesh.mesh.surface_get_material(0)
		var key := [source, skin]
		if not _dyed.has(key):
			_dyed[key] = source.duplicate()
			_dyed[key].albedo_texture = load(skin)
		mesh.set_surface_override_material(0, _dyed[key])


## 텍스처 색에 곱하고 은은하게 빛나게 한다. 같은 색끼리는 재질을 함께 쓴다.
func tint_skin(color: Color, glow := 0.0) -> void:
	_tint(root, color, glow)


func _tint(node: Node, color: Color, glow: float) -> void:
	var meshes := node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for mesh: MeshInstance3D in meshes:
		if mesh.material_override is ShaderMaterial:
			# 코드로 만든 무기는 자기 색이 있으므로 고른 외형만 덧입힌다.
			mesh.material_override.set_shader_parameter(&"enchant", Vector3(color.r, color.g, color.b))
			mesh.material_override.set_shader_parameter(&"enchant_glow", glow)
			continue
		for i in mesh.mesh.get_surface_count():
			var source := mesh.get_active_material(i) as BaseMaterial3D
			if source == null:
				continue
			var key := [source, color, glow]
			if not _dyed.has(key):
				var skin: BaseMaterial3D = source.duplicate()
				skin.albedo_color = color
				if glow > 0.0:
					skin.emission_enabled = true
					skin.emission = color * glow
				_dyed[key] = skin
			mesh.set_surface_override_material(i, _dyed[key])


## 분신처럼 보이도록 온몸을 한 색으로 빛나게 한다.
func make_ghost(color: Color, alpha := 0.4, glow := 0.7) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color, alpha)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = glow
	_tone_face(Color(color, alpha))
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mesh.name == FACE:
			continue
		mesh.material_override = material


## 혼령으로 만든다. 얼굴과 옷의 명암은 남기고, torn이면 발치가 흩어진다. gloom만큼 속이 어둡다.
func make_spirit(color: Color, glow := 0.5, torn := true, gloom := 0.0, accent := Color(0, 0, 0, 0)) -> void:
	if accent.a == 0.0:
		accent = color.lerp(Color.WHITE, 0.45)
	_tone_face(Color(color.lerp(Color.WHITE, 0.3), 0.8))
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mesh.name == FACE:
			continue
		var source := mesh.get_active_material(0) as BaseMaterial3D
		var held := false
		var above := mesh.get_parent()
		while above != root and above != null:
			held = held or above is BoneAttachment3D
			above = above.get_parent()
		var texture: Texture2D = source.albedo_texture if source else null
		var key := [&"spirit", texture, color, glow, held or not torn, gloom, accent]
		if not _dyed.has(key):
			var material := ShaderMaterial.new()
			material.shader = preload("res://shaders/spirit.gdshader")
			material.set_shader_parameter(&"skin", texture)
			material.set_shader_parameter(&"tint", color)
			material.set_shader_parameter(&"glow", glow)
			material.set_shader_parameter(&"fade", 0.0 if held or not torn else 0.8)
			material.set_shader_parameter(&"gloom", gloom)
			material.set_shader_parameter(&"accent", accent)
			material.set_shader_parameter(&"painted", texture == null)
			_dyed[key] = material
		mesh.material_override = _dyed[key]


## 동작의 한순간에서 멈춘다.
func pose_at(anim: StringName, time: float) -> void:
	_anim.play(_resolve(anim), 0.0)
	_anim.seek(time, true)
	_anim.pause()
	_anim.process_mode = Node.PROCESS_MODE_DISABLED
	set_process(false)


## 돌로 새긴 듯한 몸. 옷과 얼굴의 명암만 남긴다.
func make_statue(tone := Color(0.4, 0.41, 0.42)) -> void:
	_tone_face(Color(tone * 1.5, 0.75))
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mesh.name == FACE:
			continue
		var source := mesh.get_active_material(0) as BaseMaterial3D
		var texture: Texture2D = source.albedo_texture if source else null
		var key := [&"statue", texture, tone]
		if not _dyed.has(key):
			var material := ShaderMaterial.new()
			material.shader = preload("res://shaders/statue.gdshader")
			material.set_shader_parameter(&"skin", texture)
			material.set_shader_parameter(&"tone", tone)
			material.set_shader_parameter(&"painted", texture == null)
			_dyed[key] = material
		mesh.material_override = _dyed[key]


## 그리다 만 몸. hands가 거짓이면 손에 든 것은 그대로 둔다.
func make_sketch(seal: Color, hands := true, bare := 0.5) -> void:
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mesh.name == FACE:
			continue
		var held := false
		var above := mesh.get_parent()
		while above != root and above != null:
			held = held or above is BoneAttachment3D
			above = above.get_parent()
		if held and not hands and _in_hand(mesh):
			continue
		var source := mesh.get_active_material(0) as BaseMaterial3D
		var texture: Texture2D = source.albedo_texture if source else null
		var tone := source.albedo_color if source else Color.WHITE
		var key := [&"sketch", texture, tone, seal, held, bare]
		if not _dyed.has(key):
			var material := ShaderMaterial.new()
			material.shader = preload("res://shaders/sketch.gdshader")
			material.set_shader_parameter(&"skin", texture)
			material.set_shader_parameter(&"base", tone)
			material.set_shader_parameter(&"seal", seal)
			material.set_shader_parameter(&"painted", texture == null)
			material.set_shader_parameter(&"bare", 0.0 if held else bare)
			_dyed[key] = material
		mesh.material_override = _dyed[key]


func clear_sketch() -> void:
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mesh.owner == root and mesh.material_override is ShaderMaterial and mesh.material_override.shader == preload("res://shaders/sketch.gdshader"):
			mesh.material_override = null


func _in_hand(node: Node) -> bool:
	while node != root and node != null:
		if node is BoneAttachment3D:
			return String(node.bone_name).begins_with("handslot")
		node = node.get_parent()
	return false


func flash(color := Color.WHITE, strength := 0.6) -> void:
	if _flash_tween:
		_flash_tween.kill()
	_overlay.set_shader_parameter(&"flash_color", color)
	_overlay.set_shader_parameter(&"flash", strength)
	pulse(-0.1)
	_flash_tween = create_tween()
	_flash_tween.tween_interval(0.05)
	Vfx.tween_param(_flash_tween, _overlay, &"flash", strength, 0.0, 0.14)
