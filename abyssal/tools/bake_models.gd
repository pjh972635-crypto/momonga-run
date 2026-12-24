extends SceneTree
## 원본 모델(tools/source)에서 게임이 쓰는 것만 골라 assets/characters에 담는다.
##  models/   몸을 한 덩어리로 합치고 쓰지 않는 물건을 뺀 모델
##  bodies/   직업별 전용 옷이 붙은 몸
##  anims/    같은 골격이 함께 쓰는 동작. 모델마다 똑같은 동작이 들어 있던 것을 하나로 줄인다
##  materials/ 재질

const HUMANS := ["Knight", "Mage", "Rogue", "Rogue_Hooded", "Barbarian"]
const SKELETONS := ["Skeleton_Minion", "Skeleton_Warrior", "Skeleton_Rogue", "Skeleton_Mage"]
const CLASSES := {
	"knight": "Knight", "mage": "Mage", "rogue": "Rogue_Hooded", "ranger": "Rogue", "cleric": "Mage", "berserker": "Barbarian",
	"abyssal": "Mage", "shade": "Knight", "warlock": "Mage", "chainer": "Rogue",
}
const OUT := "res://assets/characters/"
## 모델에 들어 있지만 게임이 쓰지 않는 물건.
const UNUSED := ["1H_Sword_Offhand", "2H_Sword", "1H_Crossbow", "2H_Crossbow", "Throwable"]
const TEXTURES := {
	"skeleton": "Skeleton_texture.png", "knight_texture": "Knight_knight_texture.png", "mage_texture": "Mage_mage_texture.png",
	"rogue_texture": "Rogue_rogue_texture.png", "barbarian_texture": "Barbarian_barbarian_texture.png",
}
const LOOPS := [
	"Idle", "Idle_Combat", "2H_Melee_Idle", "Unarmed_Idle", "Walking_A", "Walking_B", "Walking_Backwards", "Walking_D_Skeletons",
	"Running_A", "Running_B", "Running_C", "Running_Strafe_Left", "Running_Strafe_Right",
]
const ONCE := [
	"1H_Melee_Attack_Jump_Chop", "Death_C_Skeletons", "Spawn_Ground", "Taunt", "Taunt_Longer", "1H_Melee_Attack_Chop",
	"1H_Melee_Attack_Slice_Horizontal", "1H_Melee_Attack_Stab", "2H_Melee_Attack_Chop", "2H_Melee_Attack_Slice", "2H_Melee_Attack_Spin",
	"2H_Melee_Attack_Stab", "2H_Ranged_Shoot", "Block", "Cheer", "Death_A", "Dodge_Backward", "Dualwield_Melee_Attack_Slice",
	"Hit_A", "Hit_B", "Lie_StandUp", "Spellcast_Raise", "Spellcast_Shoot", "Unarmed_Melee_Attack_Punch_A",
]

## 직업마다의 표정. [눈썹 기울기(+ 순함, - 매서움), 눈썹 높이, 입꼬리, 눈 크기]
const FACES := {
	"": [0.12, 0.01, 0.008, 1.05],
	"knight": [0.1, 0.0, 0.0, 1.0], "mage": [0.18, 0.018, 0.02, 1.12], "rogue": [-0.05, 0.012, 0.028, 1.0], "ranger": [0.12, 0.0, 0.004, 1.06],
	"cleric": [0.28, 0.014, 0.016, 0.95], "berserker": [-0.12, -0.012, -0.018, 0.92], "abyssal": [0.22, 0.034, 0.024, 1.25],
	"shade": [0.0, 0.0, 0.0, 1.0], "warlock": [0.12, 0.01, 0.022, 1.0], "chainer": [0.24, -0.012, -0.012, 0.86],
}
## 두 눈의 가운데. 이 자리에 단 뼈를 눌러 눈을 깜박인다.
const EYES := Vector3(0.0, 1.608, 0.39)

var _materials := {}
## 비율을 고치기 전의 뼈 자리.
var _before := {}


func _init() -> void:
	var only := OS.get_environment("ONLY")
	if only:
		# 이미 구운 모델과 동작은 두고 새 직업의 몸만 굽는다. ONLY="abyssal shade"
		for kind in only.split(" "):
			var root := _open(CLASSES[kind])
			_save(_merge(root, kind), OUT + "bodies/%s.res" % kind)
			root.free()
		quit()
		return
	for folder in ["models", "bodies", "anims", "materials"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + folder))
	var human := _bake_clips("Knight", "human")
	var bones := _bake_clips("Skeleton_Minion", "skeleton")
	for model: String in HUMANS:
		_bake_model(model, human)
	for model: String in SKELETONS:
		_bake_model(model, bones)
	for kind: String in CLASSES:
		var root := _open(CLASSES[kind])
		_save(_merge(root, kind), OUT + "bodies/%s.res" % kind)
		root.free()
	quit()


func _open(model: String) -> Node:
	var root: Node = load("res://tools/source/%s.glb" % model).instantiate()
	var skeleton: Skeleton3D = root.find_child("Skeleton3D", true, false)
	_before = Proportions.reshape(skeleton)
	if model in HUMANS:
		var head: Transform3D = _before.head
		var bone := skeleton.add_bone("eyes")
		var spot := head.affine_inverse() * EYES * Proportions.shape("head")
		skeleton.set_bone_parent(bone, skeleton.find_bone("head"))
		skeleton.set_bone_rest(bone, Transform3D(Basis.IDENTITY, spot))
		skeleton.reset_bone_pose(bone)
		_before["eyes"] = head * Transform3D(Basis.IDENTITY, head.affine_inverse() * EYES)
	return root


func _save(what: Resource, path: String) -> void:
	var error := ResourceSaver.save(what, path, ResourceSaver.FLAG_COMPRESS)
	print("SAVED %s error=%d %dKB" % [path.trim_prefix(OUT), error, FileAccess.get_file_as_bytes(path).size() / 1024])
	what.take_over_path(path)


## 쓰는 동작만, 몸을 움직이는 뼈만, 꼭 필요한 키만 남긴다.
func _bake_clips(model: String, rig: String) -> AnimationLibrary:
	var root := _open(model)
	var player: AnimationPlayer = root.find_child("AnimationPlayer", true, false)
	var skeleton: Skeleton3D = root.find_child("Skeleton3D", true, false)
	var library := AnimationLibrary.new()
	var before := 0
	var after := 0
	for id: String in LOOPS + ONCE:
		if not player.has_animation(id):
			continue
		var clip: Animation = player.get_animation(id).duplicate(true)
		clip.loop_mode = Animation.LOOP_LINEAR if id in LOOPS else Animation.LOOP_NONE
		for track in range(clip.get_track_count() - 1, -1, -1):
			before += clip.track_get_key_count(track)
			var bone := String(clip.track_get_path(track).get_concatenated_subnames())
			if bone.begins_with("control") or bone.contains("IK") or bone.contains("-ik") or clip.track_get_type(track) == Animation.TYPE_SCALE_3D:
				clip.remove_track(track)
				continue
			if clip.track_get_type(track) == Animation.TYPE_POSITION_3D:
				_fit(clip, track, bone, skeleton)
			_thin(clip, track)
			after += clip.track_get_key_count(track)
		library.add_animation(id, clip)
	print("CLIPS %s %d keys %d -> %d" % [rig, library.get_animation_list().size(), before, after])
	root.free()
	_save(library, OUT + "anims/%s.res" % rig)
	return library


## 뼈가 움직이는 동작을 새 비율에 맞춘다.
func _fit(clip: Animation, track: int, bone: String, skeleton: Skeleton3D) -> void:
	var parent := skeleton.get_bone_parent(skeleton.find_bone(bone))
	if parent < 0:
		return
	for key in clip.track_get_key_count(track):
		clip.track_set_key_value(track, key, Proportions.joint(bone, skeleton.get_bone_name(parent), clip.track_get_key_value(track, key)))


## 앞뒤를 이은 값과 거의 같은 키를 지운다. 0.3도, 0.5mm보다 작은 차이는 눈에 보이지 않는다.
func _thin(clip: Animation, track: int) -> void:
	var turning := clip.track_get_type(track) == Animation.TYPE_ROTATION_3D
	var kept := 0
	var i := 1
	while i < clip.track_get_key_count(track) - 1:
		var from := clip.track_get_key_time(track, i - 1)
		var weight := (clip.track_get_key_time(track, i) - from) / (clip.track_get_key_time(track, i + 1) - from)
		var a: Variant = clip.track_get_key_value(track, i - 1)
		var b: Variant = clip.track_get_key_value(track, i)
		var c: Variant = clip.track_get_key_value(track, i + 1)
		var gap: float = (a as Quaternion).slerp(c, weight).angle_to(b) if turning else (a as Vector3).lerp(c, weight).distance_to(b) * 10.0
		if gap < 0.005 and kept < 4:
			clip.track_remove_key(track, i)
			kept += 1
		else:
			kept = 0
			i += 1


func _material(source: Material) -> Material:
	var id := source.resource_name
	if OS.has_environment("ONLY"):
		return load(OUT + "materials/%s.res" % id.to_lower())
	if not _materials.has(id):
		var copy: BaseMaterial3D = source.duplicate()
		copy.resource_name = id
		if copy.albedo_texture:
			copy.albedo_texture = load(OUT + TEXTURES[id])
		if copy.emission_texture:
			copy.emission_texture = load(OUT + TEXTURES[id])
		_save(copy, OUT + "materials/%s.res" % id.to_lower())
		_materials[id] = copy
	return _materials[id]


func _bake_model(model: String, library: AnimationLibrary) -> void:
	var root := _open(model)
	var skeleton: Skeleton3D = root.find_child("Skeleton3D", true, false)
	var body := _merge(root, "")
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mesh.skin or mesh.name in UNUSED:
			mesh.free()
			continue
		var slot := mesh.get_parent() as BoneAttachment3D
		if slot:
			mesh.transform = Transform3D(Basis.from_scale(Proportions.shape(slot.bone_name)), Vector3.ZERO) * mesh.transform
			if String(mesh.name).ends_with("_Cape"):
				mesh.transform = Transform3D(Basis.from_scale(Vector3(1.0, 1.35, 1.0)), Vector3.ZERO) * mesh.transform
		mesh.mesh = mesh.mesh.duplicate(true)
		for i in mesh.mesh.get_surface_count():
			mesh.mesh.surface_set_material(i, _material(mesh.mesh.surface_get_material(i)))
	var whole := MeshInstance3D.new()
	whole.name = "Body"
	whole.mesh = body
	whole.skin = body.get_meta(&"skin")
	skeleton.add_child(whole)
	whole.owner = root
	whole.skeleton = ^".."
	var player: AnimationPlayer = root.find_child("AnimationPlayer", true, false)
	for id in player.get_animation_library_list():
		player.remove_animation_library(id)
	player.add_animation_library(&"", library)
	_free_scene(root)
	var scene := PackedScene.new()
	scene.pack(root)
	_save(scene, OUT + "models/%s.scn" % model)
	root.free()


## 원본 장면을 물려받은 흔적을 지워 홀로 서는 장면이 되게 한다.
func _free_scene(root: Node) -> void:
	root.scene_file_path = ""


## 몸 조각을 재질마다 한 면으로 합친다. kind가 있으면 직업 전용 옷도 붙인다.
func _merge(root: Node, kind: String) -> ArrayMesh:
	var skeleton: Skeleton3D = root.find_child("Skeleton3D", true, false)
	var skin := Skin.new()
	var bones := {}
	var carry: Array[Transform3D] = []
	for i in skeleton.get_bone_count():
		bones[skeleton.get_bone_name(i)] = i
		carry.append(Proportions.carry(skeleton, _before, skeleton.get_bone_name(i)))
		skin.add_named_bind(skeleton.get_bone_name(i), skeleton.get_bone_global_rest(i).affine_inverse())
	var tools := {}
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mesh.skin == null:
			continue
		# 원래 모델의 뼈 번호를 새 번호로 바꾼다.
		var map := {}
		for i in mesh.skin.get_bind_count():
			var bone := String(mesh.skin.get_bind_name(i))
			map[i] = bones[bone if bone else skeleton.get_bone_name(mesh.skin.get_bind_bone(i))]
		var material := _material(mesh.mesh.surface_get_material(0))
		if not tools.has(material):
			tools[material] = SurfaceTool.new()
			tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
		# 베일을 쓰는 성직자는 묶은 머리를 뺀다.
		_append(tools[material], mesh.mesh.surface_get_arrays(0), map, carry, String(mesh.name).ends_with("_Head"), -0.5 if kind in ["cleric", "abyssal"] and mesh.name == &"Mage_Head" else -INF, FACES[kind] if bones.has("eyes") and String(mesh.name).contains("_Head") else [], bones.get("eyes", -1), _feet(bones) if kind else {})
	if kind:
		_append(tools.values()[0], Garments.new(bones).finish(kind), {}, carry)
	var out := ArrayMesh.new()
	for material: Material in tools:
		var tool: SurfaceTool = tools[material]
		tool.index()
		tool.optimize_indices_for_cache()
		# 압축 옵션을 켜면 뼈가 달린 면이 깨진다.
		tool.commit(out)
		out.surface_set_material(out.get_surface_count() - 1, material)
	out.set_meta(&"skin", skin)
	return out


func _feet(bones: Dictionary) -> Dictionary:
	var out := {}
	for name_: String in ["foot.l", "foot.r", "toes.l", "toes.r", "lowerleg.l", "lowerleg.r"]:
		out[bones[name_]] = true
	return out


## 살빛이 도는 칸으로 칠한 신발은 짙은 가죽 칸으로 옮긴다. 명암의 자리는 지킨다.
func _shoe(uv: Vector2) -> Vector2:
	var cell := Vector2i(int(uv.x * 8.0), int(uv.y * 4.0))
	if cell != Vector2i(3, 2):
		return uv
	return Vector2((6.42) / 8.0, (0.62 + 0.34 * fposmod(uv.y * 4.0, 1.0)) / 4.0)


## 눈과 눈썹은 색판의 칸으로 가른다.
func _is_eye(p: Vector3, uv: Vector2) -> bool:
	return uv.x > 0.25 and uv.x < 0.35 and _on_face(p, 1.54, 1.675)


func _on_face(p: Vector3, low: float, high: float) -> bool:
	return absf(p.x) > 0.06 and absf(p.x) < 0.35 and p.y > low and p.y < high and p.z > 0.25


## 눈썹, 눈, 입꼬리를 움직여 표정을 만든다. 원본은 모두 같은 찡그린 얼굴이다.
func _express(p: Vector3, uv: Vector2, face: Array) -> Vector3:
	var side := absf(p.x)
	if _is_eye(p, uv):
		return Vector3(p.x, EYES.y + (p.y - EYES.y) * float(face[3]), p.z)
	if uv.x > 0.15 and uv.x < 0.25 and _on_face(p, 1.645, 1.826):
		return p + Vector3.UP * (float(face[1]) - float(face[0]) * (side - 0.2))
	if p.z > 0.37 and p.y > 1.36 and p.y < 1.41 and side < 0.21:
		return p + Vector3.UP * float(face[2]) * (15.0 * side - 0.7)
	return p


## 네모난 얼굴의 볼과 턱을 좁혀 사람 얼굴에 가깝게 한다. 정수리는 모자와 투구가 맞물리므로 그대로 둔다.
func _slim_face(p: Vector3) -> Vector3:
	var low := smoothstep(1.78, 1.3, p.y)
	return Vector3(p.x * lerpf(1.0, 0.8, low), p.y, p.z * lerpf(1.0, 0.92, low))


func _append(tool: SurfaceTool, arrays: Array, map: Dictionary, carry: Array[Transform3D], slim := false, back := -INF, face := [], eyes := -1, feet := {}) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var list: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
	var stride := list.size() / points.size()
	for n in order.size():
		var i := order[n]
		var first := n - n % 3
		if minf(points[order[first]].z, minf(points[order[first + 1]].z, points[order[first + 2]].z)) < back:
			continue
		var ids := PackedInt32Array([0, 0, 0, 0])
		var amount := PackedFloat32Array([0, 0, 0, 0])
		for k in 4:
			var id := list[i * stride + k]
			ids[k] = map.get(id, id)
			amount[k] = weights[i * stride + k]
		var point := points[i]
		if face:
			if _is_eye(point, uvs[i]):
				ids = PackedInt32Array([eyes, 0, 0, 0])
				amount = PackedFloat32Array([1, 0, 0, 0])
			point = _express(point, uvs[i], face)
		if slim:
			point = _slim_face(point)
		var moved := Vector3.ZERO
		var normal := Vector3.ZERO
		var total := amount[0] + amount[1] + amount[2] + amount[3]
		for k in 4:
			if amount[k] > 0.0:
				moved += carry[ids[k]] * point * (amount[k] / total)
				normal += carry[ids[k]].basis.inverse().transposed() * normals[i] * (amount[k] / total)
		tool.set_normal(normal.normalized())
		tool.set_uv(_shoe(uvs[i]) if feet.has(ids[0]) and amount[0] > 0.5 else uvs[i])
		tool.set_bones(ids)
		tool.set_weights(amount)
		tool.add_vertex(moved)
