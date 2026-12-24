class_name HeroStatue
extends Node3D
## 이름의 뜰에 선 석상. 지난날의 그늘을 보낸 직업만 대좌에 오른다.

const ORDER: Array[StringName] = [&"knight", &"mage", &"rogue", &"ranger", &"cleric", &"berserker", &"abyssal", &"shade", &"warlock", &"chainer"]
const TOP := 0.84
## 석상의 자세와 그 동작에서 멈출 때(초)
const POSES: Dictionary[StringName, Array] = {
	&"knight": [&"m/knight_guard", 0.3], &"mage": [&"m/mage_meteor", 0.5], &"rogue": [&"m/rogue_idle", 0.2], &"ranger": [&"m/ranger_aimed", 0.4], &"cleric": [&"m/cleric_heal", 0.5],
	&"berserker": [&"m/berserker_burst", 0.45], &"abyssal": [&"m/abyssal_call", 0.5], &"shade": [&"m/shade_idle", 0.2], &"warlock": [&"m/warlock_idle", 0.2], &"chainer": [&"m/chainer_idle", 0.2],
}
const WORDS: Dictionary[StringName, String] = {
	&"knight": "명령을 기다리던 문지기를 보내고, 스스로 문을 연 이.",
	&"mage": "마지막 장을 넘기지 않기로 한 사서.",
	&"rogue": "훔치지 못한 것 하나를 끝내 돌려준 도적.",
	&"ranger": "돌아오지 못한 이의 발자국 곁에 자기 발자국을 남긴 사냥꾼.",
	&"cleric": "대답 없는 기도를 그치지 않은 사제.",
	&"berserker": "백 번을 이기고, 한 번의 이름을 새긴 투사.",
	&"abyssal": "부르는 소리에 이름으로 답한 이.",
	&"shade": "명부의 모자란 한 줄을 스스로 채운 기사.",
	&"warlock": "불 속에서 물 한 바가지를 건넨 약초사.",
	&"chainer": "사슬을 끊지 않고 끝까지 끌고 온 이.",
}

var id: StringName
var raised := false


static func create(class_id: StringName, index: int) -> HeroStatue:
	var node := HeroStatue.new()
	node.id = class_id
	var rows: Array = WorldSites.SITES[&"heroes"].filter(func(row: Array) -> bool: return row[0] == "hero_plinth")
	var row: Array = rows[index]
	node.position = WorldPlan.flat(WorldPlan.PLACES[&"heroes"].pos + Vector2(row[1], row[2]))
	node.rotation.y = deg_to_rad(row[3])
	node.raised = Profile.story.get(String(class_id), {}).get("foil.won", 0) > 0
	return node


func _ready() -> void:
	if not raised:
		return
	var wear := Database.player_class(id)
	var visual := CharacterVisual.new()
	visual.position.y = TOP
	visual.scale = Vector3.ONE * 1.18
	add_child(visual)
	visual.dress(wear, Database.item(wear.start_items[0]))
	visual.pose_at(POSES[id][0], POSES[id][1])
	visual.make_statue()
	_set_in_stone.call_deferred(visual)


## 뼈대와 조각들을 재질마다 한 덩어리로 굳힌다. 움직이지 않으므로 뼈를 다시 계산할 까닭이 없다.
func _set_in_stone(visual: CharacterVisual) -> void:
	# 화면 없는 시험에서는 메시를 읽을 수 없다.
	if DisplayServer.get_name() == "headless":
		return
	var here := global_transform.affine_inverse()
	var tools := {}
	for mesh: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		if not mesh.is_visible_in_tree() or mesh.mesh == null:
			continue
		var skeleton := mesh.get_node_or_null(mesh.skeleton) as Skeleton3D
		var shape: Mesh = mesh.mesh
		if mesh.skin and skeleton:
			skeleton.force_update_all_bone_transforms()
			shape = mesh.bake_mesh_from_current_skeleton_pose()
		if shape == null or shape.get_surface_count() == 0:
			return
		var key := mesh.material_override
		if not tools.has(key):
			tools[key] = SurfaceTool.new()
		for i in shape.get_surface_count():
			tools[key].append_from(shape, i, here * mesh.global_transform)
	for key: Material in tools:
		var made: ArrayMesh = tools[key].commit()
		if made == null or made.get_surface_count() == 0:
			return
		var stone := MeshInstance3D.new()
		stone.mesh = made
		stone.material_override = key
		stone.visibility_range_end = 46.0
		# 가는 무기의 그림자는 티가 나지 않는다.
		stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if key is ShaderMaterial and key.get_shader_parameter(&"painted") else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(stone)
	visual.queue_free()


func front() -> Vector3:
	return position + Vector3(0, 0, 1.5).rotated(Vector3.UP, rotation.y)


func title() -> String:
	return StoryData.of(id).hero + "의 석상" if raised else "빈 대좌"


func words() -> Array[Dictionary]:
	var story := StoryData.of(id)
	var name_ := Database.player_class(id).display_name
	var lines: Array[String] = ["%s %s" % [name_, story.hero], WORDS[id]]
	if not raised:
		lines = ["아직 아무도 서지 않은 대좌다. 이름판에는 ‘%s’라고만 적혀 있다." % name_, "그 직업으로 발자취를 모두 되짚고 지난날의 그늘을 보내면, 이 자리에 석상이 선다."]
	var out: Array[Dictionary] = []
	for text in lines:
		out.append({"kind": StoryData.TELL, "who": "", "text": text, "color": UiStyle.TEXT_DIM})
	return out
