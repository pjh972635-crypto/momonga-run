class_name SunShade
extends StaticBody3D
## 태양을 가려 주는 돌기둥. 보스의 섬광 때 잠깐 솟거나, 방에 늘 서 있다.

const RADIUS := 0.85


static func raise(host: Node3D, spot: Vector3, seconds: float) -> SunShade:
	var shade := build()
	shade.position = spot * Vector3(1, 0, 1)
	host.add_child(shade)
	var mesh: Node3D = shade.get_child(0)
	mesh.position.y = -3.4
	var tween := shade.create_tween()
	tween.tween_property(mesh, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(maxf(seconds - 0.45, 0.1))
	tween.tween_property(mesh, "position:y", -3.6, 0.5)
	tween.tween_callback(shade.queue_free)
	Vfx.dust(spot, 14, Color(0.6, 0.45, 0.35, 0.5))
	return shade


static func build() -> SunShade:
	var shade := SunShade.new()
	shade.collision_layer = MeleeQuery.WORLD
	shade.collision_mask = 0
	shade.add_child(RegionProps.node("gen_monolith", 1.0, 0.9))
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = RADIUS
	cylinder.height = 3.0
	shape.shape = cylinder
	shape.position.y = 1.5
	shade.add_child(shape)
	return shade


## 빛이 닿는가. 몸 양옆까지 가려져야 안전하다.
static func exposed(world: World3D, sun: Vector3, pos: Vector3) -> bool:
	return MeleeQuery.has_line_of_sight(world, sun, pos)
