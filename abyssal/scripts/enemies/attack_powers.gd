class_name AttackPowers
## 공격에 얹히는 특수 능력: 순간이동, 얼음벽, 광역 빙결, 해일, 소용돌이, 균열.
## 모두 예고가 있고, 피할 자리가 반드시 남는다.

const WALL_TIME := 7.0
const SAFE_RADIUS := 2.6


## 준비 동작이 시작될 때.
static func begin(user: Enemy, attack: AttackData, target: Combatant) -> void:
	match attack.special:
		&"blink": _blink(user, target)
		&"burrow": _burrow(user, attack)
		&"solar_flare": _solar_flare(user, attack)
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
		&"burrow":
			# 표적이 벽에 붙어 있으면 솟을 자리가 벽 너머일 수 있다. 걸을 수 있는 곳으로 당긴다.
			var way_out := NavigationServer3D.map_get_closest_point(user.get_world_3d().navigation_map, user.blast_spot)
			if way_out.distance_to(user.blast_spot * Vector3(1, 0, 1)) < 6.0:
				user.blast_spot = way_out * Vector3(1, 0, 1)
			user.global_position = Vector3(user.blast_spot.x, user.global_position.y, user.blast_spot.z)
			user.reset_physics_interpolation()
			surface(user)
		&"detonate": user.create_tween().tween_callback(user.collapse).set_delay(0.08)
		&"lava_lines": _lines(host, user, target, attack, &"lava")
		&"thorn_lines": _lines(host, user, target, attack, &"")
		&"fire_trail":
			for i in 4:
				LingerZone.place(host, attack.linger if attack.linger else &"lava", user.global_position - user.forward() * attack.lunge * (i / 3.0), 0.95, attack.linger_time)
		&"fire_rings":
			for i in attack.special_count:
				RingWave.launch(host, user.global_position, 12.0, 7.5, attack.blast_color, i * 0.95, attack, user)
			Sfx.play(&"explosion", -4.0)
		&"spiral": _spiral(host, user, attack)
		&"echo": GroundBlast.place(host, user, attack, target.global_position * Vector3(1, 0, 1), 0.85, MeleeQuery.PLAYER, attack.blast_color)
		&"eggs": _eggs(host, user, attack.special_count)
		&"clouds":
			for i in attack.special_count:
				_cloud(host, _near(target.global_position, 5.0 if i > 0 else 0.3), 0.8 + i * 0.15, attack.linger)
		&"elements": _elements(host, user, target, attack)
		&"rift_lines":
			var rift := preload("res://scripts/regions/gimmicks/rift_burst.gd")
			for i in attack.special_count:
				var from := target.global_position - Vector3.FORWARD.rotated(Vector3.UP, PI * i / attack.special_count + user.phase) * 7.8
				rift.line(host, from, target.global_position, 7, 0.12, 0.9 + i * 0.45)


## 공격이 실제로 들어갔을 때.
static func landed(user: Enemy, attack: AttackData, target: Combatant) -> void:
	match attack.special:
		&"pull": target.shove(((user.global_position - target.global_position) * Vector3(1, 0, 1)).normalized() * 17.0)
		&"root":
			target.statuses.hold(0.75)
			Vfx.shatter(target.global_position, Color(0.4, 0.6, 0.2), 8)
		&"drain": user.heal(user.max_health * 0.05)


# --- 땅속으로 ---

static func _burrow(user: Enemy, attack: AttackData) -> void:
	user.buried = true
	user.collision_layer = 0
	Vfx.dust(user.global_position, 16)
	Sfx.play(&"burrow", -4.0)
	var tween := user.create_tween()
	tween.tween_property(user.visual, "position:y", -2.6 * user.data.model_scale, minf(0.35, attack.windup * 0.4))


static func surface(user: Enemy) -> void:
	user.buried = false
	if not user.is_dead:
		user.collision_layer = MeleeQuery.ENEMY
	Vfx.dust(user.global_position, 18)
	user.create_tween().tween_property(user.visual, "position:y", 0.0, 0.12)


# --- 태양 ---

## 돌기둥이 솟는다. 폭발하는 순간 기둥이 빛을 막아 주면 산다.
static func _solar_flare(user: Enemy, attack: AttackData) -> void:
	var host := user.get_parent() as Node3D
	var player: Combatant = user.get_tree().get_first_node_in_group(&"player")
	var map := user.get_world_3d().navigation_map
	for i in attack.special_count:
		var out := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / attack.special_count + randf_range(-0.3, 0.3))
		var spot := NavigationServer3D.map_get_closest_point(map, user.global_position + out * randf_range(4.5, 6.5)) * Vector3(1, 0, 1)
		if spot.distance_to(player.global_position) < 1.6:
			spot += out * 1.8
		SunShade.raise(host, spot, attack.windup + 0.8)
	Events.region_warning.emit("태양의 분노", "기둥 그늘 뒤로", attack.windup, Color(1.0, 0.55, 0.2))
	Sfx.play(&"gravity", 0.0)
	Vfx.telegraph(null, user.global_position, Vfx.GroundShape.CIRCLE, Vector2.ONE * 24.0, 360, attack.windup, Color(1.0, 0.4, 0.1))
	host.get_tree().create_timer(attack.windup, false, true).timeout.connect(func() -> void:
		if not is_instance_valid(user) or user.is_dead or not is_instance_valid(player) or not host.is_inside_tree():
			return
		Sfx.play(&"explosion", 3.0)
		Vfx.gust(user.global_position, Vector2(26, 26), Color(1.0, 0.6, 0.25))
		Vfx.explosion(user.global_position, 6.0, Color(1.0, 0.55, 0.2))
		Events.camera_shake.emit(0.8)
		if SunShade.exposed(user.get_world_3d(), user.global_position, player.global_position):
			player.receive_hit(Hazard.info(player, 0.34, user.global_position, 9.0, AttackData.Element.FIRE, 1.5)))


## 바닥을 가르며 뻗는 줄. zone이 있으면 터진 자리에 남는다.
static func _lines(host: Node3D, user: Enemy, target: Combatant, attack: AttackData, zone: StringName) -> void:
	var rift := preload("res://scripts/regions/gimmicks/rift_burst.gd")
	var dir := ((target.global_position - user.global_position) * Vector3(1, 0, 1)).normalized()
	if dir.length() < 0.5:
		dir = user.forward()
	for i in attack.special_count:
		var turned := dir.rotated(Vector3.UP, deg_to_rad(attack.spread_deg) * (i - (attack.special_count - 1) * 0.5))
		var from := user.global_position + turned * (user.body_radius + 1.6)
		rift.line(host, from, from + turned, 5, 0.11, 0.65, attack.blast_color, attack.element, 0.6, zone, &"ice_break" if zone == &"" else &"explosion")


static func _spiral(host: Node3D, user: Enemy, attack: AttackData) -> void:
	var base := atan2(user.forward().x, user.forward().z)
	var tween := user.create_tween()
	for step in attack.special_count:
		tween.tween_callback(func() -> void:
			if user.is_dead or user._attack != attack:
				return
			for arm in attack.projectile_count:
				var dir := Vector3.BACK.rotated(Vector3.UP, base + TAU * arm / attack.projectile_count + step * 0.27)
				Projectile.launch(host, user, attack, null, dir, MeleeQuery.PLAYER).make_orb(attack.trail_color, 0.26)
			Sfx.play(&"zap", -14.0))
		tween.tween_interval(0.13)


static func _eggs(host: Node3D, user: Enemy, count: int) -> void:
	if user.data.death_spawn.is_empty() or host.get_tree().get_nodes_in_group(&"eggs").size() >= 6:
		return
	for i in count:
		var out := -user.forward().rotated(Vector3.UP, (i - (count - 1) * 0.5) * 0.9)
		var spot := NavigationServer3D.map_get_closest_point(user.get_world_3d().navigation_map, user.global_position + out * 2.6)
		BroodEgg.lay(host, user.data.death_spawn[0], user.room, spot)
	Sfx.play(&"splat", -2.0)


## 잠시 뒤 피어오르는 구름.
static func _cloud(host: Node3D, spot: Vector3, delay: float, zone: StringName) -> void:
	var kind: StringName = zone if zone else &"poison"
	Vfx.telegraph(null, spot, Vfx.GroundShape.CIRCLE, Vector2.ONE * 4.2, 360, delay, LingerZone.KINDS[kind].color)
	host.create_tween().tween_callback(func() -> void:
		Sfx.play(&"splat", -8.0)
		LingerZone.place(host, kind, spot, 2.1, 5.0)).set_delay(delay)


## 앞선 지역의 재앙을 차례로 되풀이한다.
static func _elements(host: Node3D, user: Enemy, target: Combatant, attack: AttackData) -> void:
	user.cycle += 1
	var fall := preload("res://scripts/regions/gimmicks/icicle_fall.gd")
	var vent := preload("res://scripts/regions/gimmicks/pressure_vent.gd")
	var rift := preload("res://scripts/regions/gimmicks/rift_burst.gd")
	for i in attack.special_count:
		var spot := _near(target.global_position, 5.5 if i > 0 else 0.4)
		var delay := 1.0 + i * 0.18
		match user.cycle % 4:
			0: fall.drop(host, spot, delay, 0.12)
			1: vent.erupt(host, spot, delay, 0.12)
			2: rift.line(host, spot - Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * 5.2, spot, 5, 0.11, delay, Color(1.0, 0.45, 0.12), AttackData.Element.FIRE, 0.6, &"lava" if i < 2 else &"")
			3: _cloud(host, spot, delay, &"poison")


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
