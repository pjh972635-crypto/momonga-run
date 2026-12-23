extends RoomGimmick
## 수압 분출구: 차례로 솟구쳐 위에 있는 것을 날려 버린다.

const PERIOD := 3.4
const WARNING := 1.2
const RADIUS := 1.9
const DAMAGE := 0.14

var vents: Array[Vector3] = []
var time_left := 3.0

var _next := 0


func _build() -> void:
	vents = spots(rng.randi_range(3, 4), 5.0)
	for pos in vents:
		var vent := RegionProps.node("gen_vent")
		vent.position = pos
		add_child(vent)


func _run(delta: float) -> void:
	time_left -= delta
	if time_left > 0.0 or vents.is_empty():
		return
	time_left = PERIOD
	for i in 2 if vents.size() > 3 else 1:
		_next = (_next + 1) % vents.size()
		erupt(self, vents[_next], WARNING, DAMAGE)


static func erupt(host: Node3D, spot: Vector3, delay: float, damage: float, radius := RADIUS) -> void:
	Vfx.telegraph(null, spot, Vfx.GroundShape.CIRCLE, Vector2.ONE * radius * 2.0, 360, delay, Color(0.25, 0.9, 1.0))
	host.create_tween().tween_callback(func() -> void:
		Sfx.play(&"water_burst", -4.0)
		Events.camera_shake.emit(0.22)
		Vfx.geyser(spot, radius, Color(0.55, 0.95, 1.0))
		Hazard.blast(host, spot, radius, damage, Color(0.35, 0.9, 1.0), 11.0)).set_delay(delay)
