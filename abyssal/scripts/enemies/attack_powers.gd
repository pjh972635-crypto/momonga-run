class_name AttackPowers
## 공격에 얹히는 특수 능력: 순간이동, 얼음벽, 광역 빙결, 해일, 소용돌이, 균열.
## 모두 예고가 있고, 피할 자리가 반드시 남는다.

const WALL_TIME := 7.0
const SAFE_RADIUS := 2.6


## 준비 동작이 시작될 때.
static func begin(user: Enemy, attack: AttackData, target: Combatant) -> void:
	match attack.special:
		&"blink": _blink(user, target)
		&"deep_freeze": _deep_freeze(user, attack)
		&"whirlpool": user.get_parent().add_child(PullField.create(user, 9.0, 3.3, attack.windup, Color(0.3, 0.9, 0.9)))
		&"collapse": user.get_parent().add_child(PullField.create(user, 9.0, 3.6, attack.windup, Color(0.7, 0.3, 1.0)))


## 타격 시점.
static func release(user: Enemy, attack: AttackData, target: Combatant) -> void:
	if not is_instance_valid(target):
		return
	var host := user.get_parent() as Node3D
	match attack.special:
		&"ice_walls": _ice_walls(host, user, target, attack.special_count)
		&"icicles":
			var fall := preload("res://scripts/regions/gimmicks/icicle_fall.gd")
			for i in attack.special_count:
				fall.drop(host, _near(target.global_position, 6.5 if i > 0 else 0.4), 1.0 + i * 0.16, 0.12)
		&"vents":
			var vent := preload("res://scripts/regions/gimmicks/pressure_vent.gd")
			for i in attack.special_count:
				vent.erupt(host, _near(target.global_position, 6.5 if i > 0 else 0.4), 1.1 + i * 0.2, 0.13)
		&"tide": _tide(host, user, target)
		&"rift_lines":
			var rift := preload("res://scripts/regions/gimmicks/rift_burst.gd")
			for i in attack.special_count:
				var from := target.global_position - Vector3.FORWARD.rotated(Vector3.UP, PI * i / attack.special_count + user.phase) * 7.8
				rift.line(host, from, target.global_position, 7, 0.12, 0.9 + i * 0.45)


static func _near(center: Vector3, spread: float) -> Vector3:
	return (center + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(0.3, 1.0) * spread) * Vector3(1, 0, 1)


static func _blink(user: Enemy, target: Combatant) -> void:
	var spot := target.global_position - target.forward() * 2.0
	var map := user.get_world_3d().navigation_map
	spot = NavigationServer3D.map_get_closest_point(map, spot)
	if not MeleeQuery.has_line_of_sight(user.get_world_3d(), target.global_position, spot):
		return
	Vfx.explosion(user.global_position, 0.9, user.data.rim_color)
	user.global_position = spot * Vector3(1, 0, 1)
	user.reset_physics_interpolation()
	Vfx.explosion(user.global_position, 0.9, user.data.rim_color)
	Sfx.play(&"warp", -8.0)


## 목표를 반원으로 둘러싸는 얼음벽. 부수거나 열린 쪽으로 나간다.
static func _ice_walls(host: Node3D, user: Enemy, target: Combatant, count: int) -> void:
	var away := ((target.global_position - user.global_position) * Vector3(1, 0, 1)).normalized()
	Sfx.play(&"ice_break", -2.0)
	for i in count:
		var angle := deg_to_rad(-75.0 + 150.0 * i / maxi(count - 1, 1))
		var out := away.rotated(Vector3.UP, angle)
		var spot := target.global_position * Vector3(1, 0, 1) + out * 3.4
		if not MeleeQuery.has_line_of_sight(host.get_world_3d(), target.global_position, spot):
			continue
		var mesh := RegionProps.node("gen_ice_wall", 0.62)
		var wall := Breakable.create(mesh, Vector3(1.8, 2.0, 0.7), 2, Color(0.62, 0.88, 1.0))
		wall.position = spot
		wall.rotation.y = atan2(out.x, out.z)
		host.add_child(wall)
		mesh.scale.y = 0.05
		wall.create_tween().tween_property(mesh, "scale:y", 0.62, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		wall.create_tween().tween_callback(wall.shatter).set_delay(WALL_TIME + randf() * 0.6)
		user.breaks_walls = true


## 안전한 원 몇 곳을 빼고 방 전체를 얼린다.
static func _deep_freeze(user: Enemy, attack: AttackData) -> void:
	var host := user.get_parent() as Node3D
	var center := user.global_position * Vector3(1, 0, 1)
	var player: Combatant = user.get_tree().get_first_node_in_group(&"player")
	var refuges: Array[Vector3] = []
	var map := user.get_world_3d().navigation_map
	for i in attack.special_count:
		var spot := player.global_position + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / attack.special_count + randf()) * randf_range(3.0, 5.0)
		spot = NavigationServer3D.map_get_closest_point(map, spot) * Vector3(1, 0, 1)
		refuges.append(spot)
		Vfx.telegraph(null, spot, Vfx.GroundShape.CIRCLE, Vector2.ONE * SAFE_RADIUS * 2.0, 360, attack.windup, Color(1.0, 0.6, 0.25))
	Events.region_warning.emit("광역 빙결", "주황색 원 안으로", attack.windup, Color(0.6, 0.86, 1.0))
	Sfx.play(&"cold_wind", 0.0)
	host.get_tree().create_timer(attack.windup, false, true).timeout.connect(func() -> void:
		if not is_instance_valid(user) or user.is_dead or not is_instance_valid(player) or not host.is_inside_tree():
			return
		Sfx.play(&"ice_break", 2.0)
		Vfx.gust(center, Vector2(26, 26), Color(0.75, 0.92, 1.0))
		Events.camera_shake.emit(0.6)
		if not refuges.any(func(spot: Vector3) -> bool: return spot.distance_to(player.global_position) < SAFE_RADIUS):
			player.receive_hit(Hazard.info(player, 0.2, center, 2.0, AttackData.Element.ICE, 1.0)))


## 방을 쓸고 지나가는 물벽. 한 칸은 비어 있다.
static func _tide(host: Node3D, user: Enemy, target: Combatant) -> void:
	var dir := ((target.global_position - user.global_position) * Vector3(1, 0, 1)).normalized()
	if dir.length() < 0.5:
		dir = user.forward()
	var side := dir.cross(Vector3.UP)
	var gap := randi_range(1, 5)
	var vent := preload("res://scripts/regions/gimmicks/pressure_vent.gd")
	Sfx.play(&"water_rush", 0.0)
	for row in 5:
		for lane in 7:
			if lane == gap:
				continue
			var spot := user.global_position * Vector3(1, 0, 1) + dir * (2.5 + row * 3.0) + side * (lane - 3) * 2.7
			if MeleeQuery.has_line_of_sight(host.get_world_3d(), user.global_position, spot):
				vent.erupt(host, spot, 0.95 + row * 0.34, 0.12, 1.35)
