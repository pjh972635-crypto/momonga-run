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
		&"iai": _iai_aim(user, attack, target)
		&"line": _line(user, attack, target)
		&"lanes": _lanes(user, attack, target)
		&"in_out": _in_out(user, attack)
		&"checker": InkBoard.checker(user, attack, target, attack.special_count)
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
		&"iai": _iai_go(user, attack)
		&"cross": _cross(host, user, target, attack)
		&"shades": _shades(host, user, target, attack)
		&"serpents":
			for i in attack.special_count:
				InkSerpent.release(user, attack, target, user.forward().rotated(Vector3.UP, (i - (attack.special_count - 1) * 0.5) * 1.1))
		&"noose": _noose(user, attack, target)
		&"return": _return(host, user, attack)
		&"after": InkShade.strike(host, user, user.global_position, user.global_position + user.forward() * 7.0, 0.15, attack, 0.8)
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
		&"drain": user._drink(user.max_health * 0.05)


# --- 먹 ---

## 겨눈 줄을 먼저 긋고, 몸이 그 줄을 따라 지나간다.
static func _iai_aim(user: Enemy, attack: AttackData, target: Combatant) -> void:
	var from := user.global_position * Vector3(1, 0, 1)
	var way := ((target.global_position - from) * Vector3(1, 0, 1)).normalized()
	if way.length() < 0.5:
		way = user.forward()
	var long := clampf(from.distance_to(target.global_position) + 3.5, 6.0, 13.0)
	var end := from
	for i in range(1, ceili(long) + 1):
		var next := from + way * minf(i, long)
		if not MeleeQuery.has_line_of_sight(user.get_world_3d(), from, next) or not Ground.walkable(from, next):
			break
		end = next
	if end.distance_to(from) < 2.0:
		end = from + way * 2.0
	user.dash_to = end
	var stroke := InkStroke.draw(user.get_parent(), user, from, end, 1.9, attack.windup, attack)
	stroke.bound = attack
	stroke.cut.connect(func(result: int) -> void:
		# 지나가는 칼을 흘리면 주인이 비틀거린다.
		if result == DamageInfo.Result.PARRIED and is_instance_valid(user) and not user.is_dead:
			user._stagger(Enemy.PARRY_STAGGER_TIME))


static func _iai_go(user: Enemy, attack: AttackData) -> void:
	var spot := NavigationServer3D.map_get_closest_point(user.get_world_3d().navigation_map, user.dash_to) * Vector3(1, 0, 1)
	if spot.distance_to(user.dash_to) > 2.5:
		return
	user.create_tween().tween_property(user, "global_position", spot, 0.1)
	Vfx.dust(user.global_position, 12, Color(0.05, 0.05, 0.07, 0.8))


## 표적을 꿰뚫는 획 하나.
static func _line(user: Enemy, attack: AttackData, target: Combatant) -> void:
	var from := user.global_position * Vector3(1, 0, 1)
	var way := ((target.global_position - from) * Vector3(1, 0, 1)).normalized()
	InkStroke.draw(user.get_parent(), user, from + way * 0.6, from + way * 16.0, 1.5, attack.windup, attack).bound = attack


## 나란한 줄. 홀수 줄이 먼저 베이고 짝수 줄이 뒤따른다.
static func _lanes(user: Enemy, attack: AttackData, target: Combatant) -> void:
	var host := user.get_parent()
	var way := Vector3.FORWARD.rotated(Vector3.UP, (randi() % 4) * PI * 0.25 + 0.1)
	var side := way.cross(Vector3.UP)
	var mid := target.global_position * Vector3(1, 0, 1)
	const WIDE := 2.5
	for i in attack.special_count:
		var at := mid + side * (i - (attack.special_count - 1) * 0.5) * WIDE
		InkStroke.draw(host, user, at - way * 11.0, at + way * 11.0, WIDE * 0.94, attack.windup + (0.0 if i % 2 else 1.0), attack)


## 표적을 지나는 십자와, 이어지는 빗금 십자.
static func _cross(host: Node3D, user: Enemy, target: Combatant, attack: AttackData) -> void:
	var mid := (target.global_position + target.velocity * 0.25) * Vector3(1, 0, 1)
	var base := randf() * PI
	for i in attack.special_count:
		var way := Vector3.FORWARD.rotated(Vector3.UP, base + PI * 0.5 * i + (PI * 0.25 if i >= 2 else 0.0))
		InkStroke.draw(host, user, mid - way * 8.0, mid + way * 8.0, 1.6, 0.85 + (i / 2) * 0.6, attack)


## 쓰는 이가 아직 있을 때만 이어진다. 사라진 이를 붙든 채로는 부르지 않는다.
static func _later(user: Enemy, seconds: float, action: Callable) -> void:
	var tie := user.get_instance_id()
	user.get_tree().create_timer(seconds, false, true).timeout.connect(func() -> void:
		if is_instance_id_valid(tie):
			action.call())


## 안이 먼저 터지고 곧바로 바깥이 터진다. 밖으로 나갔다가 안으로 든다.
static func _in_out(user: Enemy, attack: AttackData) -> void:
	const INNER := 4.0
	const OUTER := 10.0
	var host := user.get_parent() as Node3D
	var center := user.global_position * Vector3(1, 0, 1)
	var color := attack.blast_color
	Vfx.telegraph(null, center, Vfx.GroundShape.CIRCLE, Vector2.ONE * INNER * 2.0, 360, attack.windup, color)
	Vfx.telegraph(null, center, Vfx.GroundShape.RING, Vector2.ONE * OUTER * 2.0, INNER / OUTER, attack.windup + 1.0, color)
	for ring in 2:
		_later(user, attack.windup + ring, func() -> void:
			if not is_instance_valid(user) or user.is_dead or not host.is_inside_tree():
				return
			Sfx.play(&"explosion", -1.0)
			Events.camera_shake.emit(0.45)
			Vfx.explosion(center, INNER if ring == 0 else OUTER * 0.8, color)
			var player := user.get_tree().get_first_node_in_group(&"player") as Player
			var far := center.distance_to(player.global_position * Vector3(1, 0, 1))
			if (far < INNER) if ring == 0 else (far >= INNER and far < OUTER):
				var info := DamageInfo.from_attack(attack, user, player.global_position)
				info.kind = DamageInfo.Kind.AREA
				player.receive_hit(info))


## 잔상 여럿이 둘러싸고 하나씩 베고 지나간다.
static func _shades(host: Node3D, user: Enemy, target: Combatant, attack: AttackData) -> void:
	var here := target.global_position * Vector3(1, 0, 1)
	var turn := randf() * TAU
	for i in attack.special_count:
		var out := Vector3.FORWARD.rotated(Vector3.UP, turn + i * 2.4)
		var from := here + out * 6.5
		if not MeleeQuery.has_line_of_sight(host.get_world_3d(), here, from):
			from = here + out * 3.5
		InkShade.strike(host, user, from, here - out * 6.0, i * 0.5, attack)


## 틈이 하나뿐인 고리가 차례로 조여든다. 다음 고리의 틈은 옆으로 돌아가 있다.
static func _noose(user: Enemy, attack: AttackData, target: Combatant) -> void:
	var here := target.global_position * Vector3(1, 0, 1)
	var away := here - user.global_position
	var turn := atan2(away.x, away.z) + randf_range(-0.8, 0.8)
	var side: float = [-1.0, 1.0].pick_random()
	for i in attack.special_count:
		InkBoard.noose(user, attack, here, turn + side * i * 1.25, i * 1.15)


## 부채처럼 나간 붓날이 멈칫했다가 주인에게 돌아온다.
static func _return(host: Node3D, user: Enemy, attack: AttackData) -> void:
	for i in attack.special_count:
		var way := user.forward().rotated(Vector3.UP, deg_to_rad(attack.spread_deg) * (float(i) / maxi(attack.special_count - 1, 1) - 0.5))
		var blade := Projectile.launch(host, user, attack, null, way, MeleeQuery.PLAYER)
		blade.make_piece("draft_blade", 1.5, 0.45)
		blade.come_back(1.05, 0.5)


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
	_later(user, attack.windup, func() -> void:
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
	_later(user, attack.windup, func() -> void:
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
	# 빈틈은 노린 이가 선 줄(3)을 비켜 난다. 가만히 서서 피해지면 읽을 까닭이 없다.
	var gap: int = [1, 2, 4, 5].pick_random()
	var vent := preload("res://scripts/regions/gimmicks/pressure_vent.gd")
	Sfx.play(&"water_rush", 0.0)
	for row in 5:
		for lane in 7:
			if lane == gap:
				continue
			var spot := user.global_position * Vector3(1, 0, 1) + dir * (2.5 + row * 3.0) + side * (lane - 3) * 2.7
			if MeleeQuery.has_line_of_sight(host.get_world_3d(), user.global_position, spot):
				vent.erupt(host, spot, 0.95 + row * 0.34, 0.12, 1.35)
