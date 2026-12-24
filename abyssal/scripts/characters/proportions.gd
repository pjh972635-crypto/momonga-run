class_name Proportions
extends RefCounted
## 모든 인물이 함께 쓰는 몸의 규격. 원본 모델(두 등신 남짓)을 세 등신 반쯤의 사람 비율로 고친다.
##  tools/bake_models.gd, tools/bake_motions.gd  몸, 옷, 뼈, 동작을 이 규격으로 다시 굽는다
##  CharacterVisual.attach_node                  뼈에 다는 장비와 장식을 같은 비율로 맞춘다
## 값은 뼈의 자리에서 본 배율이다. 팔다리 뼈의 Y는 길이, 몸통과 머리의 Y는 높이다.

const LEG := 1.9
const ARM := 1.26
const SHAPE := {
	"hips": Vector3(0.84, 1.0, 0.8),
	"spine": Vector3(0.82, 1.0, 0.78),
	"chest": Vector3(0.95, 1.0, 0.84),
	"head": Vector3(0.62, 0.65, 0.63),
	"eyes": Vector3(0.62, 0.65, 0.63),
	"upperarm": Vector3(0.8, ARM, 0.8),
	"lowerarm": Vector3(0.78, ARM, 0.78),
	"wrist": Vector3(0.82, 0.9, 0.82),
	"hand": Vector3(0.84, 0.88, 0.84),
	"upperleg": Vector3(0.9, LEG, 0.88),
	"lowerleg": Vector3(0.86, LEG, 0.86),
	"foot": Vector3(0.88, 0.95, 0.92),
	"toes": Vector3(0.88, 0.92, 0.95),
}
## 길이를 늘인 것에 더해 옮기는 관절. 어깨는 넓히고 목은 뽑는다.
const SHIFT := {"upperarm.l": Vector3(0.03, 0.0, 0.0), "upperarm.r": Vector3(-0.03, 0.0, 0.0), "head": Vector3(0.0, 0.05, 0.0)}
## 원본 뼈대에서 잰 값.
const OLD_ANKLE := 0.145
const OLD_SOCKET := 0.5195
const HIP_TO_SOCKET := 0.1136


static func shape(bone: String) -> Vector3:
	return SHAPE.get(bone.get_slice(".", 0), Vector3.ONE)


static func ankle() -> float:
	return OLD_ANKLE * 0.95


## 골반의 새 높이. 발목이 땅에서 뜬 만큼은 그대로 두고 다리 길이만 늘인다.
static func hips_height(old: float) -> float:
	var tall := ankle() + (old + HIP_TO_SOCKET - OLD_ANKLE) * LEG - HIP_TO_SOCKET
	# 바닥에 쓰러진 자세는 다리 길이와 상관없다.
	return lerpf(old * 0.95, tall, smoothstep(0.1, 0.3, old))


## 뼈의 새 자리(부모 기준). 돌아간 방향은 바꾸지 않는다.
static func joint(bone: String, parent: String, at: Vector3) -> Vector3:
	if bone == "hips":
		return Vector3(at.x * 1.2, hips_height(at.y), at.z * 1.2)
	return at * shape(parent) + (SHIFT.get(bone, Vector3.ZERO) as Vector3)


## 뼈대의 기본 자세를 고치고 옛 자세를 돌려준다. {뼈 이름: 모델 기준 자리}
static func reshape(skeleton: Skeleton3D) -> Dictionary:
	var before := {}
	for i in skeleton.get_bone_count():
		before[skeleton.get_bone_name(i)] = skeleton.get_bone_global_rest(i)
	for i in skeleton.get_bone_count():
		var parent := skeleton.get_bone_parent(i)
		if parent < 0:
			continue
		var rest := skeleton.get_bone_rest(i)
		rest.origin = joint(skeleton.get_bone_name(i), skeleton.get_bone_name(parent), rest.origin)
		skeleton.set_bone_rest(i, rest)
		skeleton.set_bone_pose_position(i, rest.origin)
	return before


## 옛 몸의 점을 새 몸으로 옮기는 변환.
static func carry(skeleton: Skeleton3D, before: Dictionary, bone: String) -> Transform3D:
	var own: Transform3D = before[bone]
	return skeleton.get_bone_global_rest(skeleton.find_bone(bone)) * Transform3D(Basis.from_scale(shape(bone)), Vector3.ZERO) * own.affine_inverse()
