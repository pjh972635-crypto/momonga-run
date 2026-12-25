extends RoomGimmick
## 공전하는 균열: 방 한가운데를 축으로 빛의 사슬이 돈다. 사슬 사이를 함께 돌거나 회피로 넘는다.

const SPEED := 0.55
const FLIP := 11.0
const FIRST := 2.6
const GAP := 1.35
const DAMAGE := 0.1
const TOUCH := 0.75

var angle := 0.0
var spin := 1.0
var time_left := FLIP
var arms := 2
var _links: Array[MeshInstance3D] = []
var _count := 0
var _warm := 0.0


func _build() -> void:
	spin = 1.0 if rng.randf() < 0.5 else -1.0
	angle = rng.randf() * TAU
	_count = int((mini(room.rect.size.x, room.rect.size.y) * DungeonLayout.CELL * 0.5 - 1.0 - FIRST) / GAP) + 1
	for i in arms * _count:
		var link := RegionProps.node("gen_rift_star", 0.85)
		add_child(link)
		_links.append(link)
	_arrange()


func _arrange() -> void:
	for i in _links.size():
		var dir := Vector3.FORWARD.rotated(Vector3.UP, angle + TAU * (i / _count) / arms)
		_links[i].position = room.center() + dir * (FIRST + GAP * (i % _count)) + Vector3.UP * (0.85 if _warm >= 1.0 else 0.25)
		_links[i].rotation.y = angle * 3.0 + i
		_links[i].scale = Vector3.ONE * lerpf(0.3, 0.85, _warm)


func touches(pos: Vector3) -> bool:
	return _links.any(func(link: Node3D) -> bool: return Vector2(link.global_position.x - pos.x, link.global_position.z - pos.z).length() < TOUCH)


func _run(delta: float) -> void:
	# 천천히 떠오른 뒤에야 아프다.
	_warm = minf(_warm + delta * 0.6, 1.0)
	time_left -= delta
	var pace := SPEED
	if time_left < 1.0:
		pace *= maxf(time_left, 0.0)
	if time_left <= 0.0:
		time_left = FLIP
		spin = -spin
		Sfx.play(&"warp", -10.0)
	angle += spin * pace * delta
	_arrange()
	if _warm >= 1.0 and not player.is_dead and touches(player.global_position):
		player.receive_hit(Hazard.info(player, DAMAGE, room.center(), 5.0))


func _idle(delta: float) -> void:
	_warm = maxf(_warm - delta, 0.0)
	_arrange()
