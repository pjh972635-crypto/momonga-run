class_name WorldLife
extends Node3D
## 들판의 작은 것들. 새 떼와 토끼는 다가가면 달아나고, 나비는 낮에, 반딧불이는 밤에 난다. 집의 굴뚝에서는 연기가 오른다.

const FLOCKS := 3
const NEAR := 15.0
const FAR := 21.0
const LOST := 32.0
const SCARE := 4.6
## 멀리서도 알아보게 실제보다 크다.
const SIZE := 1.65
## 고장마다 사는 것: [새의 빛깔, 토끼의 빛깔, 나비가 있는가]
const HOMES: Dictionary[StringName, Array] = {
	&"meadow": [Color(0.5, 0.36, 0.26), Color(0.56, 0.44, 0.34), true],
	&"grove": [Color(0.3, 0.46, 0.34), Color(0.5, 0.4, 0.32), true],
	&"snow": [Color(0.42, 0.48, 0.58), Color(0.78, 0.8, 0.84), false],
	&"coast": [Color(0.8, 0.82, 0.84), null, false],
	&"dust": [Color(0.24, 0.2, 0.2), Color(0.6, 0.46, 0.32), false],
	&"ash": [Color(0.17, 0.15, 0.17), null, false],
	&"grave": [Color(0.17, 0.16, 0.2), Color(0.46, 0.44, 0.44), false],
	&"void": [Color(0.3, 0.2, 0.42), null, false],
	&"star": [Color(0.4, 0.42, 0.66), null, true],
	&"ink": [Color(0.12, 0.12, 0.13), null, false],
}
const CHIMNEYS := {"house": Vector3(1.45, 5.6, -0.9), "house_blue": Vector3(1.3, 5.2, -0.85), "house_snow": Vector3(1.35, 5.3, -0.9), "house_dust": Vector3(1.4, 5.5, -0.9), "house_root": Vector3(0.1, 4.4, 0)}

static var _meshes := {}

## 살아 있는 것 하나: {node, kind, wings, state, clock, way, seed}
var critters: Array[Dictionary] = []
var _hub: HubStage
var _wait := 0.0


static func create(hub: HubStage) -> WorldLife:
	var life := WorldLife.new()
	life._hub = hub
	return life


func _ready() -> void:
	for id in WorldPlan.PLACES:
		for item: Array in WorldSites.SITES[id]:
			if CHIMNEYS.has(item[0]):
				var turn := Basis(Vector3.UP, deg_to_rad(item[3]))
				_smoke(WorldPlan.flat(WorldPlan.PLACES[id].pos + Vector2(item[1], item[2])) + turn * CHIMNEYS[item[0]])


func _smoke(at: Vector3) -> void:
	var smoke := CPUParticles3D.new()
	smoke.amount = 12
	smoke.lifetime = 4.5
	smoke.preprocess = 4.0
	smoke.mesh = Vfx.sized_soft_mesh()
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.direction = Vector3(0.25, 1, 0.1)
	smoke.spread = 9.0
	smoke.gravity = Vector3(0.12, 0.05, 0.05)
	smoke.initial_velocity_min = 0.7
	smoke.initial_velocity_max = 1.0
	smoke.scale_amount_min = 2.4
	smoke.scale_amount_max = 3.8
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1))
	smoke.scale_amount_curve = grow
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.set_color(1, Color(1, 1, 1, 0))
	ramp.add_point(0.18, Color.WHITE)
	smoke.color_ramp = ramp
	smoke.color = Color(0.9, 0.88, 0.88, 0.85)
	smoke.position = at + Vector3.UP * _hub.layout.height_at(at)
	smoke.visibility_range_end = 42.0
	add_child(smoke)


static func _paint(color: Color) -> Color:
	return RegionProps._glow(color, 0.0)


static func _mesh(key: String, color: Color) -> ArrayMesh:
	var id := "%s%s" % [key, color.to_html()]
	if _meshes.has(id):
		return _meshes[id]
	var b := RegionProps.Brush.new(3)
	var low := _paint(color.darkened(0.25))
	var top := _paint(color)
	var pale := _paint(color.lightened(0.45))
	match key:
		"bird":
			b.ball(Vector3(0, 0.2, 0), Vector3(0.12, 0.11, 0.2), pale, top, 7, 4)
			b.ball(Vector3(0, 0.34, 0.15), Vector3(0.085, 0.085, 0.09), top, top, 6, 4)
			b.shaft(Vector3(0, 0.33, 0.22), Vector3(0, 0.31, 0.33), 0.03, 0.0, 4, _paint(Color(0.9, 0.6, 0.2)), _paint(Color(0.9, 0.6, 0.2)))
			b.box(Vector3(0, 0.21, -0.25), Vector3(0.1, 0.03, 0.18), low)
			for x in [-0.04, 0.04]:
				b.shaft(Vector3(x, 0, 0.02), Vector3(x, 0.12, 0), 0.012, 0.012, 3, low, low)
		"wing":
			b.tri(Vector3(0, 0, 0.1), Vector3(0.34, 0.02, -0.04), Vector3(0, 0, -0.12), top, low, top)
			b.tri(Vector3(0, 0, -0.12), Vector3(0.34, 0.02, -0.04), Vector3(0, 0, 0.1), top, low, top)
		"rabbit":
			b.ball(Vector3(0, 0.17, -0.04), Vector3(0.14, 0.15, 0.22), pale, top, 8, 5)
			b.ball(Vector3(0, 0.31, 0.17), Vector3(0.1, 0.1, 0.12), top, top, 7, 4)
			b.ball(Vector3(0, 0.2, -0.26), Vector3(0.06, 0.06, 0.06), pale, pale, 6, 4)
			for x in [-0.045, 0.045]:
				b.shaft(Vector3(x, 0.38, 0.13), Vector3(x * 1.7, 0.6, 0.07), 0.035, 0.012, 5, top, pale)
				b.ball(Vector3(x * 1.8, 0.33, 0.24), Vector3(0.018, 0.022, 0.018), _paint(Color(0.06, 0.05, 0.06)), _paint(Color(0.06, 0.05, 0.06)), 4, 3)
		"leaf":
			for flip in 2:
				var points: Array[Vector3] = [Vector3(0, 0, 0.1), Vector3(0.15, 0, 0.09), Vector3(0.11, 0, -0.1), Vector3(0, 0, -0.03)]
				if flip:
					points.reverse()
				b.tri(points[0], points[1], points[2], top, pale, top)
				b.tri(points[0], points[2], points[3], top, top, low)
	_meshes[id] = b.finish()
	return _meshes[id]


func _process(delta: float) -> void:
	var here := _hub.player.global_position
	for i in range(critters.size() - 1, -1, -1):
		var one := critters[i]
		if _live(one, here, delta):
			continue
		one.node.queue_free()
		critters.remove_at(i)
	_wait -= delta
	if _wait <= 0.0:
		_wait = 1.6
		if critters.size() < FLOCKS * 3:
			_settle(here)


## 화면 바로 밖의 트인 땅에 한 무리를 앉힌다.
func _settle(here: Vector3, near := NEAR) -> void:
	var spot := here + Vector3(randf_range(near, FAR), 0, 0).rotated(Vector3.UP, randf() * TAU)
	var flat := Vector2(spot.x, spot.z)
	if _hub.terrain.data.openness(flat) < 2.5 or not _hub.terrain.is_clear(flat, 0.8):
		return
	var home := HOMES[WorldPlan.biome_at(flat)]
	var night := DayTime.is_night(Profile.hour)
	var kinds: Array[StringName] = []
	if not night:
		kinds.append(&"bird")
	if home[1] != null:
		kinds.append(&"rabbit")
	if home[2] and not night:
		kinds.append(&"butterfly")
	if kinds.is_empty():
		return
	var kind: StringName = kinds.pick_random()
	for i in {&"bird": randi_range(2, 4), &"rabbit": randi_range(1, 2), &"butterfly": randi_range(2, 3)}[kind]:
		var at := spot + Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.6, 1.6))
		if _hub.terrain.data.openness(Vector2(at.x, at.z)) > 0.6:
			_add(kind, at, home)


func _add(kind: StringName, at: Vector3, home: Array) -> void:
	var node := Node3D.new()
	node.position = at + Vector3.UP * _hub.layout.height_at(at)
	node.rotation.y = randf() * TAU
	node.scale = Vector3.ONE * SIZE
	var wings: Array[MeshInstance3D] = []
	var color: Color = home[0] if kind == &"bird" else home[1] if kind == &"rabbit" else [Color(0.95, 0.8, 0.4), Color(0.55, 0.7, 0.95), Color(0.95, 0.6, 0.65)].pick_random()
	if kind != &"butterfly":
		_part(node, "bird" if kind == &"bird" else "rabbit", color)
	if kind != &"rabbit":
		for side in [1.0, -1.0]:
			var wing := _part(node, "wing" if kind == &"bird" else "leaf", color)
			wing.position = Vector3(0.06 * side, 0.24, 0) if kind == &"bird" else Vector3.ZERO
			wing.scale.x = side
			wing.visible = kind == &"butterfly"
			wings.append(wing)
	add_child(node)
	critters.append({"node": node, "kind": kind, "wings": wings, "scared": false, "clock": randf() * 4.0, "way": Vector3.ZERO, "hop": 0.0, "next": randf_range(0.5, 2.5), "gone": 0.0})


func _part(node: Node3D, key: String, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = _mesh(key, color)
	part.material_override = RegionProps.material(0.8)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if key in ["bird", "rabbit"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(part)
	return part


## 한 걸음 살게 한다. 거짓이면 사라질 때다.
func _live(one: Dictionary, here: Vector3, delta: float) -> bool:
	var node: Node3D = one.node
	one.clock += delta
	var away := (node.position - here) * Vector3(1, 0, 1)
	if away.length() > LOST:
		return false
	if one.kind == &"butterfly":
		var t: float = one.clock
		node.position += Vector3(sin(t * 0.7) + sin(t * 1.9) * 0.6, 0, cos(t * 0.83) + cos(t * 2.3) * 0.5) * delta * 0.7
		node.position.y = _hub.layout.height_at(node.position) + 0.85 + sin(t * 2.6) * 0.25
		node.rotation.y = t * 0.6
		for i in 2:
			one.wings[i].rotation.z = (0.35 + 0.75 * absf(sin(t * 11.0))) * (1.0 if i == 0 else -1.0)
		return true
	if not one.scared and away.length() < SCARE:
		_startle(one, away)
	if one.scared:
		one.gone += delta
		if one.kind == &"bird":
			var speed: float = minf(one.gone * 9.0, 7.0)
			node.position += (one.way + Vector3.UP * 0.75) * speed * delta
			for i in 2:
				one.wings[i].rotation.z = sin(one.clock * 26.0) * 0.95 * (1.0 if i == 0 else -1.0)
			return one.gone < 3.2
		var next: Vector3 = node.position + one.way * 6.0 * delta
		if _hub.terrain.data.openness(Vector2(next.x, next.z)) < 0.3:
			# 수풀로 숨어든다.
			node.scale = node.scale.move_toward(Vector3.ONE * 0.01, delta * 4.0)
			return node.scale.x > 0.05
		node.position = next
		node.position.y = _hub.layout.height_at(next) + absf(sin(one.gone * 11.0)) * 0.32
		node.rotation.x = -cos(one.gone * 22.0) * 0.2
		return one.gone < 4.0
	# 평온할 때: 쪼거나 갸웃거리다가 가끔 폴짝 뛴다.
	one.next -= delta
	if one.next <= 0.0:
		one.next = randf_range(1.0, 3.4)
		one.hop = 0.3
		node.rotation.y += randf_range(-1.1, 1.1)
	if one.hop > 0.0:
		one.hop -= delta
		var step := node.position + node.basis.z.normalized() * delta * 1.1
		if _hub.terrain.data.openness(Vector2(step.x, step.z)) > 0.5:
			node.position = step
		node.rotation.x = 0.0
		node.position.y = _hub.layout.height_at(node.position) + sin(clampf(one.hop / 0.3, 0.0, 1.0) * PI) * 0.16
	elif one.kind == &"bird":
		node.rotation.x = maxf(0.0, sin(one.clock * 7.0)) * 0.6 if fmod(one.clock, 3.0) < 1.3 else 0.0
	return true


## 하나가 놀라면 곁의 것도 함께 달아난다.
func _startle(first: Dictionary, away: Vector3) -> void:
	for one in critters:
		if one.scared or one.kind != first.kind or one.node.position.distance_to(first.node.position) > 5.0:
			continue
		one.scared = true
		one.way = away.normalized().rotated(Vector3.UP, randf_range(-0.6, 0.6))
		one.node.rotation = Vector3(0, atan2(one.way.x, one.way.z), 0)
		for wing: MeshInstance3D in one.wings:
			wing.visible = true
