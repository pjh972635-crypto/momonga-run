extends RoomGimmick
## 원소의 물결: 불, 서리, 독의 고리가 차례로 퍼진다. 회피로 뚫거나 기둥 뒤에 선다.

const PERIOD := 8.5
const WARNING := 1.8
const ORDER := [
	["불의 물결", Color(1.0, 0.45, 0.15), AttackData.Element.FIRE],
	["서리의 물결", Color(0.5, 0.85, 1.0), AttackData.Element.ICE],
	["독의 물결", Color(0.6, 0.95, 0.25), AttackData.Element.POISON],
]

var time_left := 6.0
var turn := 0
var _core: MeshInstance3D
var _warned := false


func _build() -> void:
	turn = rng.randi() % ORDER.size()
	_core = RegionProps.node("gen_rift_star", 1.5)
	_core.position = room.center() + Vector3.UP * 3.4
	add_child(_core)


func _run(delta: float) -> void:
	time_left -= delta
	_core.rotation.y += delta * (1.0 + 4.0 * (1.0 if _warned else 0.0))
	var wave: Array = ORDER[turn]
	if not _warned and time_left <= WARNING:
		_warned = true
		Sfx.play(&"gravity", -6.0)
		Vfx.telegraph(null, room.center(), Vfx.GroundShape.CIRCLE, Vector2.ONE * 3.0, 360, WARNING, wave[1])
		Events.region_warning.emit(wave[0], "고리를 굴러 넘어라", WARNING, wave[1])
	if time_left <= 0.0:
		time_left = PERIOD
		_warned = false
		turn = (turn + 1) % ORDER.size()
		Sfx.play(&"explosion", -7.0)
		RingWave.launch(self, room.center(), 13.0, 7.0, wave[1], 0.0, null, null, 0.1, wave[2])
