class_name MotionBaker
extends RefCounted
## 자세를 손발의 위치와 무기 방향으로 적으면 뼈의 회전으로 바꿔 애니메이션으로 굽는다.
## 정면은 +Z, 오른손은 -X. 손 위치는 손목, 단위는 모델 단위(키 약 2)다.
##
## 자세의 항목 (적지 않으면 앞 자세의 값을 이어 쓴다)
##   h 골반 이동, b 골반 회전(숙임, 왼쪽 돌기, 기울기), c 상체 더 비틀기, hd 머리 더 돌리기
##   r l 손목, rd ld 든 것의 방향, pr pl 팔꿈치가 향하는 쪽, g 왼손이 자루를 쥐는 자리(0이면 놓는다)
##   rf lf 발, ry ly 발의 방향, rp lp 발끝 들기

const FPS := 60.0
const REST := {
	"h": Vector3.ZERO, "b": Vector3.ZERO, "c": Vector3.ZERO, "hd": Vector3.ZERO,
	"r": Vector3(-0.42, 0.74, 0.16), "l": Vector3(0.42, 0.74, 0.16),
	"rd": Vector3(0, 0.2, 1), "ld": Vector3(0, 0.2, 1),
	"pr": Vector3(-0.7, -0.3, -0.7), "pl": Vector3(0.7, -0.3, -0.7), "g": 0.0,
	"rf": Vector3(-0.19, 0, -0.04), "lf": Vector3(0.19, 0, 0.06),
	"ry": -14.0, "ly": 10.0, "rp": 0.0, "lp": 0.0,
}
const BONES: Array[String] = ["hips", "spine", "chest", "head", "upperarm.r", "lowerarm.r", "wrist.r", "hand.r", "handslot.r", "upperarm.l", "lowerarm.l", "wrist.l", "hand.l", "handslot.l", "upperleg.r", "lowerleg.r", "foot.r", "toes.r", "upperleg.l", "lowerleg.l", "foot.l", "toes.l"]

var skeleton: Skeleton3D
var _rest := {}


func _init(from: Skeleton3D) -> void:
	skeleton = from
	for bone in BONES:
		_rest[bone] = skeleton.get_bone_global_rest(skeleton.find_bone(bone))


## keys: [[시각, 빠르기, 자세], ...]. 빠르기는 이 자세로 올 때의 것: "io" "in" "out" "lin"
func bake(keys: Array, spin := false, loop := false) -> Animation:
	var full: Array[Dictionary] = []
	var last := REST
	for key in keys:
		var pose := last.duplicate()
		pose.merge(key[2], true)
		full.append(pose)
		last = pose
	var length: float = keys.back()[0]
	var out := Animation.new()
	out.length = length
	out.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var tracks := {}
	for bone in BONES:
		tracks[bone] = out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(tracks[bone], NodePath("Rig/Skeleton3D:" + bone))
	var move := out.add_track(Animation.TYPE_POSITION_3D)
	out.track_set_path(move, ^"Rig/Skeleton3D:hips")
	var count := maxi(2, ceili(length * (FPS if length < 0.9 else 30.0)) + 1)
	for i in count:
		var time := length * i / (count - 1)
		var at := 0
		while at < keys.size() - 2 and time > keys[at + 1][0]:
			at += 1
		var pose := full[0]
		if keys.size() > 1:
			var span: float = keys[at + 1][0] - keys[at][0]
			pose = _mix(full[at], full[at + 1], _ease(clampf((time - keys[at][0]) / span, 0, 1), keys[at + 1][1]))
		var solved := solve(pose, spin)
		for bone in BONES:
			out.rotation_track_insert_key(tracks[bone], time, solved[bone])
		out.position_track_insert_key(move, time, solved.move)
	for bone in BONES:
		_thin(out, tracks[bone])
	return out


## 변하지 않는 구간의 키를 지워 파일을 줄인다.
func _thin(out: Animation, track: int) -> void:
	var i := 1
	while i < out.track_get_key_count(track) - 1:
		var a: Quaternion = out.track_get_key_value(track, i - 1)
		var b: Quaternion = out.track_get_key_value(track, i)
		var c: Quaternion = out.track_get_key_value(track, i + 1)
		var ta := out.track_get_key_time(track, i - 1)
		var w := (out.track_get_key_time(track, i) - ta) / (out.track_get_key_time(track, i + 1) - ta)
		if a.slerp(c, w).angle_to(b) < 0.006:
			out.track_remove_key(track, i)
		else:
			i += 1


static func _ease(t: float, kind: String) -> float:
	match kind:
		"in": return t * t
		"out": return 1.0 - (1.0 - t) * (1.0 - t)
		"io": return t * t * (3.0 - 2.0 * t)
	return t


static func _mix(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	for name: String in a:
		if name in ["r", "l"]:
			out[name] = _swing(a[name], b[name], t)
		elif name in ["rd", "ld", "pr", "pl"]:
			var from: Vector3 = a[name].normalized()
			var to: Vector3 = b[name].normalized()
			out[name] = from.slerp(to, t) if from.dot(to) > -0.995 else from.lerp(to, t)
		elif name == "g" and (a.g == 0.0) != (b.g == 0.0):
			out.g = a.g if t < 0.5 else b.g
		else:
			out[name] = lerp(a[name], b[name], t)
	return out


## 손은 몸을 뚫지 않게 가슴을 중심으로 둥글게 움직인다.
static func _swing(a: Vector3, b: Vector3, t: float) -> Vector3:
	var middle := Vector3(0, 1.02, 0)
	var from := a - middle
	var to := b - middle
	var dir := from.normalized().slerp(to.normalized(), t) if from.normalized().dot(to.normalized()) > -0.99 else from.lerp(to, t).normalized()
	return middle + dir * lerpf(from.length(), to.length(), t)


static func _euler(v: Vector3) -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(v.x), deg_to_rad(v.y), deg_to_rad(v.z)))


## 자세는 원래 비율로 적혀 있다. 다리와 팔이 길어진 만큼 손발의 자리를 옮긴다.
func _fit(pose: Dictionary) -> Dictionary:
	var out := pose.duplicate()
	var middle := Vector3(0, _rest.chest.origin.y + 0.047, 0)
	out.h = pose.h * Vector3(1.4, Proportions.LEG, 1.4)
	for hand in ["r", "l"]:
		out[hand] = middle + (pose[hand] - Vector3(0, 1.02, 0)) * Vector3(Proportions.ARM * 0.96, Proportions.ARM, Proportions.ARM)
		out[hand + "f"] = pose[hand + "f"] * Vector3(1.0, 1.4, 1.4)
	return out


func solve(raw: Dictionary, spin: bool) -> Dictionary:
	var pose := _fit(raw)
	var world := {}
	var frame := Basis(Vector3.UP, deg_to_rad(pose.b.y)) if spin else Basis.IDENTITY
	var hips_basis := _euler(pose.b)
	var hips_rest: Transform3D = _rest.hips
	var hips_at: Vector3 = hips_rest.origin + pose.h
	# 발이 땅에 닿도록 골반을 낮춘다.
	var feet := {}
	var long: float = _rest["upperleg.r"].origin.distance_to(_rest["lowerleg.r"].origin) + _rest["lowerleg.r"].origin.distance_to(_rest["foot.r"].origin)
	var drop := 0.0
	for side: String in ["r", "l"]:
		var foot: Vector3 = frame * pose[side + "f"]
		var ankle_rest: Vector3 = _rest["foot." + side].origin
		var turn := Basis(Vector3.UP, (deg_to_rad(pose[side + "y"]) + (deg_to_rad(pose.b.y) if spin else 0.0))) * Basis(Vector3.RIGHT, -deg_to_rad(pose[side + "p"]))
		var ankle := foot + turn * Vector3(0, ankle_rest.y - 0.03, ankle_rest.z - 0.0) + Vector3.UP * 0.03
		feet[side] = [ankle, turn]
		var socket: Vector3 = hips_at + hips_basis * (_rest["upperleg." + side].origin - hips_rest.origin)
		if foot.y < 0.08:
			var flat := Vector2(socket.x - ankle.x, socket.z - ankle.z).length()
			var tall := sqrt(maxf(0.004, long * long * 0.985 - flat * flat))
			drop = maxf(drop, socket.y - ankle.y - tall)
	hips_at.y -= minf(drop, 0.24 * Proportions.LEG)
	world.hips = Transform3D(hips_basis, hips_at)
	var move: Vector3 = hips_at - hips_rest.origin
	var half := Basis(Quaternion.IDENTITY.slerp(_euler(pose.c).get_rotation_quaternion(), 0.45))
	world.spine = world.hips * Transform3D(half, _rest.spine.origin - hips_rest.origin)
	world.chest = world.hips * Transform3D(_euler(pose.c), half * (_rest.chest.origin - _rest.spine.origin) + _rest.spine.origin - hips_rest.origin)
	# 머리는 몸이 비틀려도 앞을 본다.
	var chest_basis: Basis = world.chest.basis
	var facing := frame.get_rotation_quaternion().slerp(chest_basis.get_rotation_quaternion(), 0.3)
	world.head = Transform3D(Basis(facing) * _euler(pose.hd), world.chest * (_rest.head.origin - _rest.chest.origin))
	var held: Vector3 = (frame * pose.rd).normalized()
	var right: Vector3 = frame * pose.r + move * Vector3(1, 0.75, 1)
	_arm(world, "r", right, held, frame * pose.pr)
	if pose.g != 0.0:
		# 왼손은 오른손이 실제로 닿은 자리의 자루를 잡는다.
		var slot: Vector3 = world["hand.r"].origin + world["hand.r"].basis * _local("hand.r", "handslot.r").origin
		var grip: Vector3 = slot + held * pose.g
		_arm(world, "l", grip - held.cross((grip - world.chest.origin).normalized()).normalized() * 0.02, held, frame * pose.pl, true)
	else:
		_arm(world, "l", frame * pose.l + move * Vector3(1, 0.75, 1), (frame * pose.ld).normalized(), frame * pose.pl)
	for side: String in ["r", "l"]:
		_leg(world, side, feet[side][0], feet[side][1], frame)
	var out := {"move": hips_at}
	for bone in BONES:
		var parent := skeleton.get_bone_name(skeleton.get_bone_parent(skeleton.find_bone(bone)))
		var above: Basis = world[parent].basis if world.has(parent) else Basis.IDENTITY
		out[bone] = (above.inverse() * world[bone].basis).orthonormalized().get_rotation_quaternion()
	return out


func _local(parent: String, child: String) -> Transform3D:
	return (_rest[parent] as Transform3D).affine_inverse() * _rest[child]


## 두 마디 관절. [첫 마디 방향, 둘째 마디 방향, 관절이 향한 쪽]
static func _two_bone(from: Vector3, to: Vector3, a: float, b: float, pole: Vector3) -> Array[Vector3]:
	var line := to - from
	var reach := clampf(line.length(), absf(a - b) + 0.02, (a + b) * 0.998)
	var dir := line.normalized()
	var side := (pole - dir * pole.dot(dir)).normalized()
	var along := (a * a + reach * reach - b * b) / (2.0 * reach)
	var out := sqrt(maxf(0.0, a * a - along * along))
	var joint := dir * along + side * out
	return [joint.normalized(), (dir * reach - joint).normalized(), side]


func _arm(world: Dictionary, side: String, target: Vector3, held: Vector3, pole: Vector3, gripping := false) -> void:
	var sign := 1.0 if side == "r" else -1.0
	var upper := "upperarm." + side
	var lower := "lowerarm." + side
	var chest: Transform3D = world.chest
	var shoulder: Vector3 = chest * (_rest[upper].origin - _rest.chest.origin)
	var a: float = _rest[upper].origin.distance_to(_rest[lower].origin)
	var b: float = _rest[lower].origin.distance_to(_rest["wrist." + side].origin)
	if gripping:
		# 손목이 아니라 손바닥이 자루에 닿아야 한다.
		target -= (target - shoulder).normalized() * 0.12
	var bent := _two_bone(shoulder, target, a, b, pole)
	var hinge := func(dir: Vector3) -> Basis:
		var x: Vector3 = (bent[2] - dir * bent[2].dot(dir)).normalized() * sign
		return Basis(x, dir, x.cross(dir))
	world[upper] = Transform3D(hinge.call(bent[0]), shoulder)
	var elbow := shoulder + bent[0] * a
	world[lower] = Transform3D(hinge.call(bent[1]), elbow)
	var wrist := elbow + bent[1] * b
	world["wrist." + side] = Transform3D(world[lower].basis, wrist)
	# 손: x축이 든 물건의 방향, y축은 되도록 팔을 따라간다.
	var x := -held * sign
	var y := bent[1] - x * bent[1].dot(x)
	if y.length() < 0.2:
		y = (y + (-bent[2] - x * -bent[2].dot(x)) * 0.5)
	y = y.normalized()
	var hand := Transform3D(Basis(x, y, x.cross(y)), wrist + bent[1] * _rest["wrist." + side].origin.distance_to(_rest["hand." + side].origin))
	world["hand." + side] = hand
	world["handslot." + side] = hand * _local("hand." + side, "handslot." + side)


func _leg(world: Dictionary, side: String, ankle: Vector3, turn: Basis, frame: Basis) -> void:
	var upper := "upperleg." + side
	var lower := "lowerleg." + side
	var hips: Transform3D = world.hips
	var socket: Vector3 = hips * (_rest[upper].origin - _rest.hips.origin)
	var a: float = _rest[upper].origin.distance_to(_rest[lower].origin)
	var b: float = _rest[lower].origin.distance_to(_rest["foot." + side].origin)
	var pole := (turn * Vector3.BACK + frame * Vector3.BACK).normalized() + Vector3.UP * 0.15
	var bent := _two_bone(socket, ankle, a, b, pole)
	var hinge := func(dir: Vector3) -> Basis:
		var z: Vector3 = -(bent[2] - dir * bent[2].dot(dir)).normalized()
		return Basis(dir.cross(z), dir, z)
	world[upper] = Transform3D(hinge.call(bent[0]), socket)
	world[lower] = Transform3D(hinge.call(bent[1]), socket + bent[0] * a)
	world["foot." + side] = Transform3D(turn * _rest["foot." + side].basis, socket + bent[0] * a + bent[1] * b)
	world["toes." + side] = Transform3D(turn * _rest["toes." + side].basis, world["foot." + side] * _local("foot." + side, "toes." + side).origin)
