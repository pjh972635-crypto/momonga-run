class_name BroodEgg
extends Breakable
## 잠시 뒤 부화하는 알. 그 전에 깨뜨리면 아무것도 나오지 않는다.

const HATCH := 4.5

var brood: EnemyData
var nest: CombatRoom
var _left := HATCH


static func lay(host: Node3D, data: EnemyData, room: CombatRoom, spot: Vector3) -> BroodEgg:
	var egg := BroodEgg.new()
	egg.brood = data
	egg.nest = room
	egg._mesh = RegionProps.node("gen_egg", 0.9)
	egg._assemble(Vector3(0.9, 1.0, 0.9), 2, Color(0.75, 0.9, 0.35), false)
	egg.sound = &"splat"
	egg.position = spot * Vector3(1, 0, 1)
	host.add_child(egg)
	egg.add_to_group(&"eggs")
	Vfx.telegraph(null, egg.position, Vfx.GroundShape.CIRCLE, Vector2.ONE * 1.8, 360, HATCH, Color(0.7, 0.95, 0.3))
	return egg


func _physics_process(delta: float) -> void:
	_left -= delta
	_mesh.scale = Vector3.ONE * (0.9 + 0.08 * sin(_left * (6.0 + (HATCH - _left) * 3.0)))
	if _left > 0.0 or is_dead:
		return
	var alive := nest == null or nest.state == CombatRoom.State.FIGHTING
	shatter()
	if alive and nest:
		nest.join(brood, global_position)
