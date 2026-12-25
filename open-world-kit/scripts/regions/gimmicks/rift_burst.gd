extends RoomGimmick
## 균열 폭발: 방을 가로지르는 줄이 순서대로 터진다.

const PERIOD := 8.0
const STEP := 2.6
const RADIUS := 1.5
const DAMAGE := 0.13

var time_left := 5.0


func _run(delta: float) -> void:
	time_left -= delta
	if time_left > 0.0:
		return
	time_left = PERIOD
	line(self, player.global_position - Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU) * STEP * 3.0, player.global_position, 7, DAMAGE)


## from에서 through를 지나는 폭발 줄.
static func line(host: Node3D, from: Vector3, through: Vector3, count: int, damage: float, delay := 1.0, color := Color(0.7, 0.25, 1.0), element := AttackData.Element.NONE, power := 0.0, zone: StringName = &"", sound: StringName = &"explosion") -> void:
	var step := ((through - from) * Vector3(1, 0, 1)).normalized() * STEP
	for i in count:
		var spot := (from + step * i) * Vector3(1, 0, 1)
		var wait := delay + i * 0.11
		Vfx.telegraph(null, spot, Vfx.GroundShape.CIRCLE, Vector2.ONE * RADIUS * 2.0, 360, wait, color)
		host.create_tween().tween_callback(func() -> void:
			Sfx.play(sound, -12.0)
			Hazard.blast(host, spot, RADIUS, damage, color, 5.0, element, power)
			if zone:
				LingerZone.place(host, zone, spot, RADIUS * 0.8, 3.5)).set_delay(wait)
