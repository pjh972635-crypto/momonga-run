class_name RunawayChest
extends Breakable
## 다리 달린 상자. 때리지 않고 달아나기만 한다. 뚜껑 위의 그림이 차례로 바뀌고,
## 마지막 한 대를 맞은 순간에 떠 있던 것을 준다. 몇 번 때렸는지만 세므로 어느 직업이든 똑같다.

signal opened(face: StringName)
signal escaped()

const HITS := 5
## 잇따라 맞아도 이 사이에는 한 번으로 센다. 마지막 한 대를 고를 틈이 된다.
const GAP := 0.22
const FLIP := 0.8
const STAY := 16.0
## 싸움이 끝난 뒤에는 이만큼만 더 머문다.
const LINGER := 4.0
const SPEED := 5.4
const RUN := 1.5
const PANT := 1.1
const TELL := 0.1
const COLOR := Color(1.0, 0.78, 0.35)
const FACES: Array[StringName] = [&"souls", &"dice", &"blank", &"luck", &"souls", &"draw"]
const TABLE := {
	&"souls": {"name": "혼", "icon": preload("res://assets/icons/soul.svg"), "color": Color(0.5, 0.76, 1.0)},
	&"dice": {"name": "주사위", "icon": preload("res://assets/icons/dice.svg"), "color": Color(0.86, 0.88, 0.98)},
	&"blank": {"name": "꽝", "icon": preload("res://assets/icons/skull-crossed-bones.svg"), "color": Color(0.62, 0.55, 0.58)},
	&"luck": {"name": "운", "icon": preload("res://assets/icons/clover.svg"), "color": Color(0.5, 0.88, 0.55)},
	&"draw": {"name": "공짜 뽑기", "icon": preload("res://assets/icons/magic-palm.svg"), "color": Color(0.95, 0.88, 0.62)},
}

var room: CombatRoom
## 방을 연 쪽의 상자를 비추기만 한다.
var followed := false

var _age := 0.0
var _until := STAY
var _reel := 0.0
var _guard := 0.0
var _pace := 0.0
var _running := true
var _goal := Vector3.INF
var _path: PackedVector3Array = []
var _path_wait := 0.0
var _tell := 0.0
var _told := Vector3.INF
var _told_way := 0.0
var _hop := 0.0
var _swing := 0.0
var _last := false
var _body := Node3D.new()
var _lid: Node3D
var _legs: Array[Node3D] = []
var _face := Sprite3D.new()
var _ring: MeshInstance3D
var _ring_paint := ShaderMaterial.new()


static func release(host: Node3D, where: CombatRoom, spot: Vector3, first_face: int, mirrored := false) -> RunawayChest:
	var chest := RunawayChest.new()
	chest.room = where
	chest.followed = mirrored
	chest._reel = first_face * FLIP
	chest.shared = false
	chest.sound = &"block"
	chest._mesh = chest._body
	chest._assemble(Vector3(1.0, 1.1, 0.7), HITS, COLOR, false)
	chest.position = spot * Vector3(1, 0, 1)
	host.add_child(chest)
	return chest


func _ready() -> void:
	super()
	add_to_group(&"wards")
	add_to_group(&"runaway")
	collision_mask = MeleeQuery.WORLD
	body_radius = 0.5
	var chest: Node3D = load("res://assets/dungeon/chest_gold.glb").instantiate()
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = DungeonBuilder.TEXTURE
	paint.emission_enabled = true
	paint.emission = Color(0.3, 0.19, 0.05)
	for mesh: MeshInstance3D in chest.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = paint
	chest.scale = Vector3.ONE * 0.72
	chest.position.y = 0.6
	_body.add_child(chest)
	_lid = chest.find_child("chest_gold_lid", true, false)
	for side in [-1.0, 1.0]:
		_legs.append(_limb(Vector3(side * 0.34, 0.66, 0.0)))
	_eyes()
	_face.pixel_size = 0.0
	_face.shaded = false
	_face.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_face.no_depth_test = true
	_face.render_priority = 4
	_face.position.y = 2.3
	add_child(_face)
	_ring_paint.shader = Vfx.GROUND
	_ring_paint.render_priority = -2
	_ring_paint.set_shader_parameter(&"shape", Vfx.GroundShape.RING)
	_ring_paint.set_shader_parameter(&"arc", 0.78)
	_ring = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 2.0
	_ring.mesh = plane
	_ring.material_override = _ring_paint
	_ring.position.y = 0.06
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_show_face()
	Vfx.dust(position, 14)
	Sfx.play(&"chest", -4.0)


## 다리 하나: 긴 정강이와 커다란 장화. 위에서 내려다봐도 발이 상자 밖으로 나온다.
func _limb(at: Vector3) -> Node3D:
	var hip := MeshInstance3D.new()
	hip.position = at
	var bone := CapsuleMesh.new()
	bone.radius = 0.08
	bone.height = 0.6
	bone.radial_segments = 8
	bone.rings = 2
	var boot := SphereMesh.new()
	boot.radius = 0.19
	boot.height = 0.26
	boot.radial_segments = 10
	boot.rings = 5
	hip.mesh = _merge([[bone, Transform3D(Basis.IDENTITY, Vector3(0, -0.28, 0)), Color(0.62, 0.5, 0.4)], [boot, Transform3D(Basis.IDENTITY.scaled(Vector3(0.9, 1.0, 1.45)), Vector3(0, -0.56, 0.1)), Color(0.5, 0.2, 0.18)]])
	_body.add_child(hip)
	return hip


func _eyes() -> void:
	var white := SphereMesh.new()
	white.radius = 0.15
	white.height = 0.3
	white.radial_segments = 10
	white.rings = 6
	var pupil := SphereMesh.new()
	pupil.radius = 0.065
	pupil.height = 0.13
	pupil.radial_segments = 8
	pupil.rings = 4
	var parts := []
	for side in [-1.0, 1.0]:
		parts.append([white, Transform3D(Basis.IDENTITY, Vector3(side * 0.21, 1.24, 0.3)), Color(1.0, 0.97, 0.88)])
		parts.append([pupil, Transform3D(Basis.IDENTITY, Vector3(side * 0.21, 1.27, 0.43)), Color(0.05, 0.04, 0.06)])
	var eyes := MeshInstance3D.new()
	eyes.mesh = _merge(parts)
	eyes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.add_child(eyes)


## 조각들을 한 번에 그리는 덩어리로 묶는다: [도형, 자리, 빛깔]
static func _merge(parts: Array) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Array in parts:
		var shape: Mesh = part[0]
		var at: Transform3D = part[1]
		var arrays := shape.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var turn := at.basis.inverse().transposed()
		for index: int in arrays[Mesh.ARRAY_INDEX]:
			tool.set_color(part[2])
			tool.set_normal((turn * normals[index]).normalized())
			tool.add_vertex(at * points[index])
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.85
	tool.set_material(paint)
	return tool.commit()


## 지금 떠 있는 그림.
func face() -> StringName:
	return FACES[int(_reel / FLIP) % FACES.size()]


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_age += delta
	_guard = maxf(0.0, _guard - delta)
	var before := face()
	_reel += delta
	if face() != before:
		_show_face()
	if followed:
		_follow(delta)
	else:
		_flee(delta)
		_tell -= delta
		if _tell <= 0.0 and Coop.is_on():
			_tell = TELL
			Coop.tell("luck", ["chest", [global_position, rotation.y, _reel]], false)
		if _age > _until:
			leave()
	_animate(delta)


# --- 달아나기 ---

func _flee(delta: float) -> void:
	_pace -= delta
	if _pace <= 0.0:
		_running = not _running
		_pace = RUN if _running else PANT
		_goal = Vector3.INF
	if not _running:
		move_with(Vector3.ZERO, delta)
		return
	if _goal == Vector3.INF or global_position.distance_to(_goal) < 0.8:
		_goal = _refuge()
		_path_wait = 0.0
	_path_wait -= delta
	if _path_wait <= 0.0:
		_path_wait = 0.3
		_path = NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, _goal, true)
	var way := (_goal - global_position) * Vector3(1, 0, 1)
	for point in _path:
		var to := (point - global_position) * Vector3(1, 0, 1)
		if to.length() > 0.5:
			way = to
			break
	var was := global_position
	move_with(way.normalized() * SPEED, delta)
	_turn(way, delta)
	# 막혔으면 다른 곳으로.
	if was.distance_to(global_position) < SPEED * delta * 0.2:
		_goal = Vector3.INF


## 모험가에게서 멀고, 그 곁을 지나지 않아도 되는 자리.
func _refuge() -> Vector3:
	var best := global_position
	var high := -INF
	var heroes := Coop.heroes()
	for point in room._spawn_points:
		var gap := INF
		var cross := 0.0
		for who in heroes:
			var near := (who.global_position - global_position) * Vector3(1, 0, 1)
			gap = minf(gap, who.global_position.distance_to(point))
			cross = maxf(cross, near.normalized().dot(((point - global_position) * Vector3(1, 0, 1)).normalized()) * clampf(6.0 - near.length(), 0.0, 6.0))
		var score := gap - cross * 1.5 - global_position.distance_to(point) * 0.25 + randf() * 3.0
		if score > high:
			high = score
			best = point
	return best


func _turn(way: Vector3, delta: float) -> void:
	if way.length_squared() > 0.01:
		rotation.y = rotate_toward(rotation.y, atan2(way.x, way.z), delta * 12.0)


func _follow(delta: float) -> void:
	if _told == Vector3.INF:
		return
	_running = global_position.distance_to(_told) > 0.12
	global_position = global_position.lerp(_told, 1.0 - exp(-12.0 * delta))
	rotation.y = lerp_angle(rotation.y, _told_way, 1.0 - exp(-12.0 * delta))
	_follow_ground(delta)
	if _age > STAY + 6.0:
		leave()


## 방을 연 쪽의 상자가 있는 곳.
func mirror(at: Vector3, way: float, reel: float) -> void:
	_told = at * Vector3(1, 0, 1)
	_told_way = way
	if absf(reel - _reel) > 0.12:
		_reel = reel
		_show_face()


# --- 맞기 ---

func receive_hit(info: DamageInfo) -> int:
	if is_dead or info.is_proc or _guard > 0.0 or info.source is not Player:
		return DamageInfo.Result.EVADED
	if info.source.echo:
		return DamageInfo.Result.ECHO
	if followed:
		_guard = GAP
		_flinch()
		Coop.tell("luck", ["tap", [String(face())]])
		return DamageInfo.Result.HIT
	tap(face())
	return DamageInfo.Result.HIT


## 한 대. 마지막 한 대면 그때 떠 있던 것이 나온다.
func tap(shown: StringName) -> void:
	if is_dead or _guard > 0.0:
		return
	_guard = GAP
	health -= 1.0
	_flinch()
	Coop.tell("luck", ["tapped", [health]])
	if health <= 0.0:
		open(shown)
		return
	# 놀라서 다시 뛴다.
	_running = true
	_pace = RUN
	_goal = Vector3.INF
	mark_last()


## 동료의 화면에서도 남은 횟수가 같다.
func mirror_tap(rest: float) -> void:
	health = rest
	_flinch()
	mark_last()


## 마지막 한 대만 남았는데 꽝이 떠 있다.
func shy() -> bool:
	return _last and face() == &"blank"


func mark_last() -> void:
	if health <= 1.0 and not _last:
		_last = true
		_show_face()


func _flinch() -> void:
	_hop = 1.0
	Sfx.play(sound, -7.0, 0.06)
	Vfx.shatter(global_position + Vector3.UP * 0.7, COLOR, 7)


func open(what: StringName) -> void:
	if is_dead:
		return
	is_dead = true
	if not followed:
		Coop.tell("luck", ["opened", [String(what)]])
	remove_from_group(&"wards")
	collision_layer = 0
	_ring.hide()
	Sfx.play(&"chest", 0.0)
	Vfx.explosion(global_position, 1.8, TABLE[what].color)
	Events.camera_shake.emit(0.25)
	if _lid:
		create_tween().tween_property(_lid, "rotation:x", deg_to_rad(-115.0), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_face.texture = TABLE[what].icon
	_face.modulate = Color(TABLE[what].color).lightened(0.4)
	_face.pixel_size = 1.05 / _face.texture.get_width()
	var rise := create_tween()
	rise.tween_property(_face, "position:y", _face.position.y + 1.1, 1.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	rise.parallel().tween_property(_body, "scale", Vector3(1.1, 0.8, 1.1), 0.12)
	rise.tween_property(_face, "modulate:a", 0.0, 0.35)
	rise.parallel().tween_property(_body, "scale", Vector3.ZERO, 0.35).set_ease(Tween.EASE_IN)
	rise.tween_callback(queue_free)
	opened.emit(what)


## 땅속으로 달아난다.
func leave() -> void:
	if is_dead:
		return
	is_dead = true
	if not followed:
		Coop.tell("luck", ["left", []])
	remove_from_group(&"wards")
	collision_layer = 0
	_face.hide()
	_ring.hide()
	Vfx.dust(global_position, 18)
	Sfx.play(&"burrow", -4.0)
	var sink := create_tween()
	sink.tween_property(_body, "position:y", _body.position.y - 1.8, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	sink.tween_callback(queue_free)
	escaped.emit()


## 싸움이 끝났다. 조금만 더 머문다.
func hurry() -> void:
	_until = minf(_until, _age + LINGER)


# --- 모습 ---

func _show_face() -> void:
	var now: Dictionary = TABLE[face()]
	_face.texture = now.icon
	_face.pixel_size = (0.95 if _last else 0.72) / _face.texture.get_width()
	_face.modulate = Color(now.color).lightened(0.3)
	_ring_paint.set_shader_parameter(&"color", Color(COLOR if _last else now.color, 0.95 if _last else 0.45))
	_ring_paint.set_shader_parameter(&"progress", 1.0 if _last else 0.0)


func _animate(delta: float) -> void:
	_hop = maxf(0.0, _hop - delta * 3.2)
	_swing += delta * (17.0 if _running else 3.0)
	var stride := 0.95 if _running else 0.05
	for i in _legs.size():
		_legs[i].rotation.x = sin(_swing + PI * i) * stride
	var bounce := absf(sin(_swing)) * (0.13 if _running else 0.02)
	_body.position.y = lift + bounce + sin(_hop * PI) * 0.55
	_body.rotation.z = sin(_swing) * (0.07 if _running else 0.015)
	_body.scale = Vector3.ONE * (1.0 + 0.12 * _hop)
	if _lid:
		_lid.rotation.x = -deg_to_rad(8.0 + 16.0 * absf(sin(_swing * 0.5)) if _running else 6.0 + 10.0 * absf(sin(_age * 5.0)))
	# 그림이 바뀔 때마다 톡 튀어 오른다.
	var turn := fposmod(_reel, FLIP) / FLIP
	_face.scale = Vector3.ONE * (1.0 + 0.35 * maxf(0.0, 1.0 - turn * 6.0))
