class_name AbyssMaw
extends MeshInstance3D
## 바닥에 잠깐 열렸다 닫히는 소용돌이. 피해는 부른 쪽이 낸다.

var _paint := ShaderMaterial.new()


static func open(player: Player, pos: Vector3, radius: float, seconds: float, color: Color) -> AbyssMaw:
	var maw := AbyssMaw.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	plane.subdivide_width = 10
	plane.subdivide_depth = 10
	maw.mesh = plane
	maw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	maw._paint.shader = preload("res://shaders/zone.gdshader")
	maw._paint.set_shader_parameter(&"style", 3)
	maw._paint.set_shader_parameter(&"over", 0.11)
	maw._paint.set_shader_parameter(&"color", color)
	maw.material_override = maw._paint
	player.get_parent().add_child(maw)
	maw.global_position = pos * Vector3(1, 0, 1)
	maw.reset_physics_interpolation()
	var tween := maw.create_tween()
	Vfx.tween_param(tween, maw._paint, &"power", 0.0, 1.2, 0.12)
	tween.tween_interval(maxf(0.0, seconds - 0.37))
	Vfx.tween_param(tween, maw._paint, &"power", 1.2, -0.4, 0.25)
	tween.tween_callback(maw.queue_free)
	return maw
