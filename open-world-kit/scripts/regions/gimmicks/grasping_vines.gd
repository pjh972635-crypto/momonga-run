extends RoomGimmick
## 살아 있는 덩굴: 벽에서 뻗어 나와 줄 위에 선 자를 묶는다. 적도 묶인다.

const PERIOD := 6.5
const WARNING := 1.15
const WIDTH := 1.5
const HOLD := 0.9
const DAMAGE := 0.07

var time_left := 4.5


func _run(delta: float) -> void:
	time_left -= delta
	if time_left > 0.0:
		return
	time_left = PERIOD * rng.randf_range(0.85, 1.15)
	_reach(player.global_position + player.velocity * 0.3)


## 가장 가까운 벽 두 방향 중 하나에서 표적을 지나 뻗는다.
func _reach(through: Vector3) -> void:
	var across := rng.randf() < 0.5
	var half := Vector2(room.rect.size) * DungeonLayout.CELL * 0.5
	var origin := (Vector2(room.rect.position) + (Vector2(room.rect.size) - Vector2.ONE) * 0.5) * DungeonLayout.CELL
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	var from := Vector3(origin.x + half.x * side, 0, through.z) if across else Vector3(through.x, 0, origin.y + half.y * side)
	var dir := Vector3(-side, 0, 0) if across else Vector3(0, 0, -side)
	var length := (half.x if across else half.y) * 1.7
	var middle := from + dir * length * 0.5
	var pivot := Node3D.new()
	pivot.position = from
	pivot.rotation.y = atan2(dir.x, dir.z)
	add_child(pivot)
	Vfx.telegraph(pivot, Vector3.ZERO, Vfx.GroundShape.LINE, Vector2(WIDTH, length), 0, WARNING, Color(0.6, 0.85, 0.2))
	Sfx.play(&"vine", -8.0)
	var tween := pivot.create_tween()
	tween.tween_interval(WARNING)
	tween.tween_callback(func() -> void:
		Sfx.play(&"vine", 0.0)
		Events.camera_shake.emit(0.2)
		var count := int(length / 2.0)
		for i in count:
			var root := RegionProps.node("gen_thorn_vine", 1.0)
			root.position = Vector3(0, -1.6, 1.0 + i * 2.0)
			pivot.add_child(root)
			var rise := root.create_tween()
			rise.tween_property(root, "position:y", 0.0, 0.14).set_delay(i * 0.015)
			rise.tween_interval(1.1)
			rise.tween_property(root, "position:y", -1.8, 0.4)
		for body in bodies():
			var to := (body.global_position - from) * Vector3(1, 0, 1)
			var along := to.dot(dir)
			if along > 0.0 and along < length and (to - dir * along).length() < WIDTH * 0.5 + 0.3:
				_grab(body, middle))
	tween.tween_interval(1.9)
	tween.tween_callback(pivot.queue_free)


func _grab(body: Combatant, from: Vector3) -> void:
	if body.statuses.immunities.has(AttackData.Element.POISON) and body is Enemy:
		return
	if body.receive_hit(Hazard.info(body, DAMAGE, from, 0.0)) != DamageInfo.Result.EVADED and not body.is_dead:
		body.statuses.hold(HOLD)
