extends RoomGimmick
## 천장의 고드름이 플레이어 근처와 무작위 자리에 떨어진다.

const PERIOD := 5.5
const WARNING := 1.15
const RADIUS := 1.7

var time_left := 4.0


func _run(delta: float) -> void:
	time_left -= delta
	if time_left > 0.0:
		return
	time_left = PERIOD * rng.randf_range(0.8, 1.2)
	var targets: Array[Vector3] = [player.global_position + player.velocity * 0.35]
	targets.append_array(spots(2, 3.0))
	for spot in targets:
		drop(self, spot * Vector3(1, 0, 1), WARNING)


## 보스도 같은 고드름을 쓴다.
static func drop(host: Node3D, spot: Vector3, delay: float, damage := 0.13) -> void:
	Vfx.telegraph(null, spot, Vfx.GroundShape.CIRCLE, Vector2.ONE * RADIUS * 2.0, 360, delay, Color(0.45, 0.8, 1.0))
	var spike := RegionProps.node("gen_ice_shards", 2.2)
	spike.rotation.x = PI
	spike.position = spot + Vector3.UP * 9.0
	spike.visible = false
	host.add_child(spike)
	var tween := spike.create_tween()
	tween.tween_interval(maxf(delay - 0.3, 0.0))
	tween.tween_callback(spike.show)
	tween.tween_property(spike, "position:y", 0.6, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(func() -> void:
		Sfx.play(&"ice_break", -5.0)
		Events.camera_shake.emit(0.18)
		Hazard.blast(host, spot, RADIUS, damage, Color(0.6, 0.88, 1.0), 4.0, AttackData.Element.ICE, 0.25)
		spike.queue_free())
