extends RoomGimmick
## 포자 주머니: 때리거나 오래 곁에 있으면 터져 독안개를 남긴다. 적 곁에서 터뜨리면 무기가 된다.

const REGROW := 9.0
const RADIUS := 2.4
const NEAR := 1.3
const FUSE := 0.9

var pods: Array[Dictionary] = []


class Pod extends Breakable:
	func receive_hit(info: DamageInfo) -> int:
		if is_dead or info.is_proc:
			return DamageInfo.Result.EVADED
		shatter()
		return DamageInfo.Result.HIT


func _build() -> void:
	for pos in spots(rng.randi_range(4, 5), 4.5, 0, true):
		pods.append({"pos": pos, "wait": 0.0, "near": 0.0, "pod": null})
		_grow(pods.back())


func _grow(slot: Dictionary) -> void:
	var pod := Pod.new()
	pod._mesh = RegionProps.node("gen_spore_pod")
	pod._assemble(Vector3(1.1, 1.3, 1.1), 1, Color(0.6, 0.9, 0.25), false)
	pod.sound = &"splat"
	pod.position = slot.pos
	pod.broken.connect(_burst.bind(slot))
	add_child(pod)
	pod._mesh.scale = Vector3.ONE * 0.1
	pod.create_tween().tween_property(pod._mesh, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	slot.pod = pod
	slot.near = 0.0


func _burst(slot: Dictionary) -> void:
	slot.pod = null
	slot.wait = REGROW
	Vfx.explosion(slot.pos, RADIUS, Color(0.6, 0.95, 0.25))
	LingerZone.place(self, &"poison", slot.pos, RADIUS, 5.0)


func _run(delta: float) -> void:
	for slot in pods:
		if not is_instance_valid(slot.pod):
			slot.wait -= delta
			if slot.wait <= 0.0:
				_grow(slot)
			continue
		slot.near = slot.near + delta if player.global_position.distance_to(slot.pos) < NEAR else 0.0
		slot.pod._mesh.scale = Vector3.ONE * (1.0 + slot.near * 0.4)
		if slot.near > FUSE:
			slot.pod.shatter()


func _idle(_delta: float) -> void:
	for zone in get_children():
		if zone is LingerZone:
			zone.left = minf(zone.left, LingerZone.FADE)
