class_name TrailMark
extends Node3D
## 직업마다의 발자취가 남은 자리. 짝의 문양이 떠 있고 옅은 빛이 솟는다.

var _face := Sprite3D.new()
var _clock := 0.0


static func create(story: StoryData) -> TrailMark:
	var mark := TrailMark.new()
	mark._face.texture = story.partner_icon
	mark._face.modulate = story.partner_color.lightened(0.25)
	var beam := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.9, 3.6)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	material.albedo_color = Color(story.partner_color, 0.5)
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = ramp
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	material.albedo_texture = texture
	quad.material = material
	beam.mesh = quad
	beam.position.y = 1.7
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.add_child(beam)
	return mark


func _ready() -> void:
	_face.pixel_size = 0.95 / _face.texture.get_width()
	_face.shaded = false
	_face.no_depth_test = true
	_face.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_face.position.y = 1.5
	add_child(_face)


func _process(delta: float) -> void:
	_clock += delta
	_face.position.y = 1.5 + sin(_clock * 1.6) * 0.12


func take() -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(_face, "position:y", 3.2, 0.7).set_ease(Tween.EASE_OUT)
	tween.tween_property(_face, "modulate:a", 0.0, 0.7)
	tween.chain().tween_callback(queue_free)
