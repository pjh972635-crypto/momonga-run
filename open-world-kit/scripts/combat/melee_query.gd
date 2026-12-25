class_name MeleeQuery
## 부채꼴 근접 판정과 시야 검사.

const WORLD := 1
const PLAYER := 2
const ENEMY := 4
## 낮은 쪽에서만 막히는 낭떠러지.
const LEDGE := 8


static func targets_in_arc(attacker: Combatant, reach: float, arc_deg: float, mask: int) -> Array[Combatant]:
	var found: Array[Combatant] = []
	for target in targets_in_circle(attacker.get_world_3d(), attacker.global_position, reach, mask):
		if target == attacker:
			continue
		var offset := (target.global_position - attacker.global_position) * Vector3(1, 0, 1)
		var distance := offset.length()
		if distance > attacker.body_radius + target.body_radius:
			# 대상의 몸통 폭만큼 부채꼴을 넓혀, 보이는 대로 맞게 한다.
			var slack := asin(clampf(target.body_radius / distance, 0.0, 1.0))
			if attacker.forward().angle_to(offset) > deg_to_rad(arc_deg * 0.5) + slack:
				continue
		elif arc_deg < 359.0 and attacker.forward().dot(offset) < -0.2:
			continue
		if not target.is_structure and not has_line_of_sight(attacker.get_world_3d(), attacker.global_position, target.global_position):
			continue
		# 한 층 차이가 나면 칼이 닿지 않는다.
		if Ground.apart(attacker.global_position, target.global_position):
			continue
		found.append(target)
	return found


static func targets_in_circle(world: World3D, center: Vector3, radius: float, mask: int) -> Array[Combatant]:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 2.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, center + Vector3.UP)
	query.collision_mask = mask
	var found: Array[Combatant] = []
	for hit in world.direct_space_state.intersect_shape(query, 32):
		var target := hit.collider as Combatant
		if target and not target.is_dead and not found.has(target):
			found.append(target)
	return found


static func has_line_of_sight(world: World3D, from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from + Vector3.UP, to + Vector3.UP, WORLD)
	return world.direct_space_state.intersect_ray(query).is_empty()
