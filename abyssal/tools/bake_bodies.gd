extends SceneTree
## 모델의 몸 조각을 하나로 합치고 직업에는 전용 옷을 입혀 assets/characters/bodies에 저장한다.
## 조각이 하나면 그리는 횟수가 줄어든다. 손에 드는 것과 모자는 따로 둔다.

const CLASSES := {
	"knight": "Knight", "mage": "Mage", "rogue": "Rogue_Hooded", "ranger": "Rogue", "cleric": "Mage", "berserker": "Barbarian",
}
const MODELS := ["Skeleton_Minion", "Skeleton_Warrior", "Skeleton_Rogue", "Skeleton_Mage", "Knight", "Mage", "Rogue", "Rogue_Hooded", "Barbarian"]
const OUT := "res://assets/characters/bodies/%s.res"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/characters/bodies"))
	for model: String in MODELS:
		_bake(model, "")
	for kind: String in CLASSES:
		_bake(CLASSES[kind], kind)
	quit()


func _bake(model: String, kind: String) -> void:
	var root: Node = load("res://assets/characters/%s.glb" % model).instantiate()
	var skeleton: Skeleton3D = root.find_child("Skeleton3D", true, false)
	var skin := Skin.new()
	var bones := {}
	for i in skeleton.get_bone_count():
		bones[skeleton.get_bone_name(i)] = i
		skin.add_named_bind(skeleton.get_bone_name(i), skeleton.get_bone_global_rest(i).affine_inverse())
	# 재질마다 한 면씩. 빛나는 눈은 몸과 재질이 다르다.
	var tools := {}
	var parts := 0
	var worst := 0.0
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mesh.skin == null:
			continue
		parts += 1
		# 원래 모델의 뼈 번호를 새 번호로 바꾼다.
		var map := {}
		for i in mesh.skin.get_bind_count():
			var bone := String(mesh.skin.get_bind_name(i))
			if bone.is_empty():
				bone = skeleton.get_bone_name(mesh.skin.get_bind_bone(i))
			map[i] = bones[bone]
			var gap := mesh.skin.get_bind_pose(i) * skeleton.get_bone_global_rest(bones[bone])
			worst = maxf(worst, gap.origin.length() + (gap.basis.x - Vector3.RIGHT).length())
		assert(mesh.mesh.get_surface_count() == 1)
		var skin_name := mesh.mesh.surface_get_material(0).resource_name
		if not tools.has(skin_name):
			tools[skin_name] = SurfaceTool.new()
			tools[skin_name].begin(Mesh.PRIMITIVE_TRIANGLES)
		# 베일을 쓰는 성직자는 묶은 머리를 뺀다.
		_append(tools[skin_name], mesh.mesh.surface_get_arrays(0), map, -0.5 if kind == "cleric" and mesh.name == &"Mage_Head" else -INF)
	if kind:
		_append(tools.values()[0], Garments.new(bones).finish(kind), {})
	var out := ArrayMesh.new()
	for skin_name: String in tools:
		var tool: SurfaceTool = tools[skin_name]
		tool.index()
		tool.optimize_indices_for_cache()
		tool.commit(out)
		out.surface_set_name(out.get_surface_count() - 1, skin_name)
	out.set_meta(&"skin", skin)
	var path := OUT % (kind if kind else model)
	var error := ResourceSaver.save(out, path, ResourceSaver.FLAG_COMPRESS)
	print("BODY %s parts=%d surfaces=%s vertices=%d gap=%.4f error=%d %dKB" % [path.get_file(), parts, tools.keys(), out.surface_get_array_len(0), worst, error, FileAccess.get_file_as_bytes(path).size() / 1024])
	root.free()


func _append(tool: SurfaceTool, arrays: Array, map: Dictionary, back := -INF) -> void:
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
		tool.set_normal(normals[i])
		tool.set_uv(uvs[i])
		tool.set_bones(ids)
		tool.set_weights(amount)
		tool.add_vertex(points[i])
