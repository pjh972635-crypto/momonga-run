extends RoomGimmick
## 움직이는 지형: 살덩이 같은 땅이 솟아 천천히 기어 다니다 가라앉는다. 길과 시야를 바꾼다.

const PERIOD := 10.0
const WARNING := 1.3
const STAY := 6.0
const RADIUS := 1.25
const CRAWL := 0.7

var time_left := 3.0
var mounds: Array[AnimatableBody3D] = []
var _ages: Array[float] = []
var _ways: Array[Vector3] = []


func _run(delta: float) -> void:
	time_left -= delta
	if time_left <= 0.0:
		time_left = PERIOD
		for pos in spots(3, 5.0, 1, true):
			Vfx.telegraph(null, pos, Vfx.GroundShape.CIRCLE, Vector2.ONE * RADIUS * 2.4, 360, WARNING, Color(0.95, 0.45, 0.5))
			create_tween().tween_callback(_rise.bind(pos)).set_delay(WARNING)
	_crawl(delta)


func _idle(delta: float) -> void:
	for i in _ages.size():
		_ages[i] = maxf(_ages[i], STAY)
	_crawl(delta)


func _rise(pos: Vector3) -> void:
	if not is_live():
		return
	for body in bodies():
		if body.global_position.distance_to(pos) < RADIUS + 0.5:
			body.receive_hit(Hazard.info(body, 0.05, pos, 14.0))
	var mound := AnimatableBody3D.new()
	mound.collision_layer = MeleeQuery.WORLD
	mound.collision_mask = 0
	mound.sync_to_physics = false
	var mesh := RegionProps.node("gen_flesh_mound", 1.0, 0.35)
	mound.add_child(mesh)
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = RADIUS
	cylinder.height = 2.2
	shape.shape = cylinder
	shape.position.y = 1.1
	mound.add_child(shape)
	mound.position = pos
	add_child(mound)
	mesh.position.y = -2.4
	mesh.create_tween().tween_property(mesh, "position:y", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	mounds.append(mound)
	_ages.append(0.0)
	_ways.append(((room.center() - pos) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, rng.randf_range(-1.0, 1.0)))
	Sfx.play(&"splat", -5.0)


func _crawl(delta: float) -> void:
	for i in range(mounds.size() - 1, -1, -1):
		var mound := mounds[i]
		_ages[i] += delta
		if _ages[i] < STAY:
			mound.position += _ways[i] * CRAWL * delta
			(mound.get_child(0) as Node3D).scale = Vector3(1.0 + 0.05 * sin(_ages[i] * 5.0), 1.0 + 0.07 * cos(_ages[i] * 5.0), 1.0)
			continue
		mounds.remove_at(i)
		_ages.remove_at(i)
		_ways.remove_at(i)
		(mound.get_child(1) as CollisionShape3D).disabled = true
		var tween := mound.create_tween()
		tween.tween_property(mound.get_child(0), "position:y", -2.6, 0.5)
		tween.tween_callback(mound.queue_free)
