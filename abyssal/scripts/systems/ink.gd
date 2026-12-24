class_name Ink
extends MeshInstance3D
## 카메라 앞에 두는 먹선 한 장. 벽, 계단, 캐릭터의 경계를 한 번에 긋는다.
## 투명한 것 가운데 가장 먼저 그려져, 바닥 예고와 효과 위에는 선이 얹히지 않는다.

const SHADER := preload("res://shaders/ink.gdshader")

var _material := ShaderMaterial.new()


static func add_to(camera: Camera3D) -> Ink:
	var ink := Ink.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	ink._material.shader = SHADER
	ink._material.render_priority = Material.RENDER_PRIORITY_MIN
	quad.material = ink._material
	ink.mesh = quad
	ink.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ink.extra_cull_margin = 16384.0
	camera.add_child(ink)
	ink.position.z = -1.0
	return ink


func _ready() -> void:
	Settings.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	visible = Settings.values.ink > 0.01
	_material.set_shader_parameter(&"strength", Settings.values.ink)
