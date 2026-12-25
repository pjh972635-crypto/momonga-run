class_name Companion
extends Node3D
## 이야기의 짝. 어깨 곁에 떠서 따라다니고, 말할 때 밝아지며 몸을 흔든다. 싸우거나 맞지 않는다.

const RATE := 5.0
const REST := Vector3(-0.72, 1.5, 0.12)

## 따라다니는 이: 주인공이나 동행
var player: Combatant
var subtitles: Subtitles
var _name := ""
var _tone := Color.WHITE
var _paint: ShaderMaterial
var _shape := MeshInstance3D.new()
var _halo := Sprite3D.new()
var _clock := randf() * 6.0
var _voice := 0.0
var _size := 1.0
var _ready_to_follow := false
var _look := 0.0
var _danger := false


static func create(story: StoryData, id: StringName, who: Combatant, voice: Subtitles) -> Companion:
	var node := Companion.new()
	node.name = "Companion"
	node.player = who
	node.subtitles = voice
	node._name = story.partner
	node._tone = story.partner_color
	node._shape.mesh = shape(id)
	node._paint = RegionProps.material(0.45, true)
	node._shape.material_override = node._paint
	node._shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## 제자리에 머무는 주인공 곁에 떠 있는 모습. 따라다니지 않는다.
static func idle(id: StringName) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape(id)
	node.material_override = RegionProps.material(0.45, true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.ready.connect(func() -> void:
		var bob := node.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		bob.tween_property(node, "position:y", 0.09, 1.1).as_relative()
		bob.tween_property(node, "position:y", -0.09, 1.1).as_relative())
	return node


static var _made := {}


static func shape(id: StringName) -> ArrayMesh:
	if not _made.has(id):
		var b := RegionProps.Brush.new(hash(id))
		_draw_shape(b, id)
		_made[id] = b.finish()
	return _made[id]


## 앞은 +Z. 한 변이 0.5m쯤인 작은 모습이다.
static func _draw_shape(b: RegionProps.Brush, id: StringName) -> void:
	match id:
		&"knight":
			# 토비: 작은 종자의 투구. 틈 사이로 눈빛이 샌다.
			var steel := Color(0.6, 0.68, 0.8)
			b.ball(Vector3(0, 0.06, 0), Vector3(0.2, 0.22, 0.21), steel.darkened(0.25), steel.lightened(0.2), 10, 6)
			b.shaft(Vector3(0, -0.2, 0), Vector3(0, 0.0, 0), 0.17, 0.2, 10, steel.darkened(0.4), steel)
			b.box(Vector3(0, 0.05, 0.19), Vector3(0.3, 0.09, 0.06), Color(0.05, 0.06, 0.1))
			for side in [-1.0, 1.0]:
				b.ball(Vector3(side * 0.065, 0.05, 0.225), Vector3(0.028, 0.034, 0.015), Color(0.75, 0.92, 1.0, 1.0), Color(0.9, 1.0, 1.0, 1.0), 6, 4)
			b.box(Vector3(0, 0.02, 0.215), Vector3(0.03, 0.2, 0.05), Color(0.85, 0.68, 0.3))
			b.limb([Vector3(0, 0.27, 0.06), Vector3(0, 0.4, -0.06), Vector3(0, 0.33, -0.24)] as Array[Vector3], [0.03, 0.06, 0.015] as Array[float], 6, Color(0.25, 0.4, 0.75), Color(0.5, 0.7, 1.0, 0.2))
		&"mage":
			# 오르도: 펼쳐진 책. 마지막 장이 비어 있다.
			for side in [-1.0, 1.0]:
				var fold := Basis(Vector3.BACK, side * 0.32)
				b.box(Vector3(side * 0.17, 0.045, 0), Vector3(0.34, 0.03, 0.44), Color(0.34, 0.2, 0.55), fold)
				b.box(Vector3(side * 0.16, 0.085, 0), Vector3(0.29, 0.05, 0.39), Color(0.93, 0.88, 0.76, 0.12), fold)
				for i in 4 if side < 0.0 else 0:
					b.box(Vector3(side * 0.16, 0.113, -0.12 + i * 0.075), Vector3(0.2 - (i % 2) * 0.05, 0.006, 0.018), Color(0.32, 0.2, 0.5), fold)
			b.box(Vector3(0.05, 0.02, 0.27), Vector3(0.035, 0.01, 0.16), Color(0.85, 0.65, 1.0, 0.8))
			b.crystal(Vector3(0, 0.2, 0), Vector3.UP, 0.13, 0.03, Color(0.7, 0.5, 1.0, 0.8), Color(0.9, 0.8, 1.0, 1.0))
		&"rogue":
			# 속삭임: 열린 은상자.
			var silver := Color(0.66, 0.72, 0.74)
			b.box(Vector3(0, -0.02, 0), Vector3(0.4, 0.2, 0.28), silver.darkened(0.2))
			b.box(Vector3(0, 0.082, 0), Vector3(0.33, 0.02, 0.21), Color(0.35, 1.0, 0.62, 1.0))
			b.box(Vector3(0, 0.22, -0.13), Vector3(0.4, 0.06, 0.27), silver, Basis(Vector3.RIGHT, -1.0))
			for side in [-1.0, 1.0]:
				b.box(Vector3(side * 0.17, -0.02, 0), Vector3(0.05, 0.22, 0.3), Color(0.8, 0.68, 0.36))
			b.box(Vector3(0, 0.0, 0.15), Vector3(0.09, 0.1, 0.03), Color(0.85, 0.7, 0.35))
			b.limb([Vector3(0, 0.08, 0), Vector3(0.06, 0.24, 0.02), Vector3(-0.03, 0.38, 0)] as Array[Vector3], [0.06, 0.05, 0.0] as Array[float], 6, Color(0.3, 0.9, 0.55, 0.9), Color(0.7, 1.0, 0.85, 1.0))
		&"ranger":
			# 바람: 늑대 넋의 머리.
			var fur := Color(0.5, 0.78, 0.76, 0.35)
			b.ball(Vector3(0, 0.05, -0.04), Vector3(0.18, 0.16, 0.2), fur.darkened(0.3), fur.lightened(0.25), 8, 6)
			b.shaft(Vector3(0, 0.0, 0.08), Vector3(0, -0.04, 0.32), 0.105, 0.05, 6, fur, fur.lightened(0.35))
			b.ball(Vector3(0, -0.015, 0.33), Vector3(0.035, 0.03, 0.03), Color(0.06, 0.1, 0.12), Color(0.1, 0.16, 0.18), 6, 4)
			for side in [-1.0, 1.0]:
				b.shaft(Vector3(side * 0.11, 0.15, -0.05), Vector3(side * 0.16, 0.36, -0.07), 0.07, 0.0, 4, fur, fur.lightened(0.3))
				b.ball(Vector3(side * 0.085, 0.08, 0.135), Vector3(0.028, 0.02, 0.02), Color(0.9, 1.0, 0.8, 1.0), Color(1.0, 1.0, 0.9, 1.0), 6, 4)
				b.shaft(Vector3(side * 0.13, -0.02, 0.0), Vector3(side * 0.27, -0.12, -0.1), 0.08, 0.0, 4, fur, Color(fur.lightened(0.3), 0.6))
			b.limb([Vector3(0, 0.02, -0.15), Vector3(0, -0.03, -0.36), Vector3(0, 0.05, -0.56)] as Array[Vector3], [0.14, 0.09, 0.0] as Array[float], 6, fur, Color(0.8, 1.0, 1.0, 0.9))
		&"cleric":
			# 아그네스: 종이 달린 묵주.
			for i in 14:
				var a := TAU * i / 14.0
				b.ball(Vector3(sin(a) * 0.2, 0.12 + cos(a) * 0.2, 0), Vector3.ONE * (0.034 if i % 2 else 0.028), Color(0.62, 0.42, 0.24), Color(1.0, 0.86, 0.5, 0.35), 6, 4)
			b.shaft(Vector3(0, -0.27, 0.01), Vector3(0, -0.11, 0.01), 0.1, 0.045, 8, Color(0.85, 0.65, 0.25, 0.2), Color(1.0, 0.88, 0.5, 0.4))
			b.ball(Vector3(0, -0.28, 0.01), Vector3.ONE * 0.034, Color(1.0, 0.95, 0.7, 1.0), Color(1.0, 0.95, 0.7, 1.0), 6, 4)
		&"berserker":
			# 가르: 이름이 새겨진 도끼.
			b.shaft(Vector3(0, -0.34, 0), Vector3(0, 0.26, 0), 0.026, 0.03, 6, Color(0.3, 0.18, 0.1), Color(0.42, 0.26, 0.15))
			for side in [-1.0, 1.0]:
				var wide := 0.24 if side > 0.0 else 0.13
				b.shaft(Vector3(side * 0.03, 0.14, 0), Vector3(side * wide, 0.14, 0), 0.06, 0.17 if side > 0.0 else 0.0, 4, Color(0.42, 0.42, 0.46), Color(0.75, 0.72, 0.72, 0.1), 0.0)
			for i in 3:
				b.box(Vector3(0.09 + i * 0.045, 0.14 + (i % 2) * 0.03, 0.1), Vector3(0.018, 0.1, 0.06), Color(1.0, 0.45, 0.2, 1.0), Basis(Vector3.BACK, 0.3 * (i - 1)))
		&"abyssal":
			# 누누: 눈이 큰 작은 촉수.
			var skin := Color(0.12, 0.5, 0.52)
			b.limb([Vector3(0, -0.24, -0.1), Vector3(0, -0.1, 0.0), Vector3(0, 0.06, 0.02), Vector3(0, 0.2, 0.0)] as Array[Vector3], [0.05, 0.12, 0.17, 0.12] as Array[float], 8, skin.darkened(0.3), skin.lightened(0.15))
			b.ball(Vector3(0, 0.2, 0.0), Vector3(0.13, 0.09, 0.13), skin, skin.lightened(0.3), 8, 5)
			for side in [-1.0, 1.0]:
				b.ball(Vector3(side * 0.075, 0.13, 0.125), Vector3(0.055, 0.065, 0.035), Color(0.92, 1.0, 1.0, 0.5), Color(1.0, 1.0, 1.0, 0.5), 8, 5)
				b.ball(Vector3(side * 0.07, 0.13, 0.155), Vector3(0.028, 0.036, 0.018), Color(0.02, 0.06, 0.1), Color(0.02, 0.06, 0.1), 6, 4)
				b.limb([Vector3(side * 0.13, 0.0, 0.03), Vector3(side * 0.25, -0.04, 0.06), Vector3(side * 0.3, 0.09, 0.05)] as Array[Vector3], [0.05, 0.035, 0.0] as Array[float], 6, skin, Color(0.4, 1.0, 0.95, 0.8))
			for i in 3:
				b.ball(Vector3(0, 0.02 - i * 0.09, 0.165 - i * 0.035), Vector3(0.03, 0.03, 0.015), Color(0.5, 1.0, 0.95, 0.9), Color(0.5, 1.0, 0.95, 0.9), 6, 4)
		&"shade":
			# 에코: 바닥에서 일어난 작은 그림자.
			var dark := Color(0.12, 0.08, 0.2)
			b.shaft(Vector3(0, -0.32, 0), Vector3(0, 0.06, 0), 0.02, 0.17, 8, Color(0.35, 0.2, 0.6, 0.5), dark)
			b.ball(Vector3(0, 0.17, 0), Vector3(0.15, 0.16, 0.15), dark, dark.lightened(0.15), 8, 6)
			for side in [-1.0, 1.0]:
				b.box(Vector3(side * 0.06, 0.18, 0.14), Vector3(0.055, 0.026, 0.03), Color(0.82, 0.6, 1.0, 1.0), Basis(Vector3.BACK, side * 0.25))
				b.shaft(Vector3(side * 0.09, 0.27, -0.02), Vector3(side * 0.13, 0.4, -0.05), 0.04, 0.0, 5, dark, Color(0.5, 0.3, 0.8, 0.5))
				b.limb([Vector3(side * 0.14, 0.02, 0), Vector3(side * 0.24, -0.08, 0.05), Vector3(side * 0.22, -0.2, 0.1)] as Array[Vector3], [0.05, 0.035, 0.0] as Array[float], 5, dark, Color(0.45, 0.28, 0.75, 0.4))
		&"warlock":
			# 모트: 배가 나온 작은 악마.
			var hide := Color(0.36, 0.42, 0.2)
			b.ball(Vector3(0, -0.1, 0), Vector3(0.14, 0.15, 0.13), hide.darkened(0.2), hide.lightened(0.15), 8, 5)
			b.ball(Vector3(0, 0.13, 0.02), Vector3(0.15, 0.13, 0.14), hide, hide.lightened(0.2), 8, 5)
			for side in [-1.0, 1.0]:
				b.limb([Vector3(side * 0.08, 0.22, 0), Vector3(side * 0.17, 0.33, -0.02), Vector3(side * 0.12, 0.42, 0.02)] as Array[Vector3], [0.04, 0.03, 0.0] as Array[float], 6, Color(0.55, 0.48, 0.36), Color(0.9, 0.84, 0.68))
				b.ball(Vector3(side * 0.06, 0.15, 0.145), Vector3(0.032, 0.026, 0.02), Color(0.75, 1.0, 0.35, 1.0), Color(0.9, 1.0, 0.6, 1.0), 6, 4)
				var tip := Vector3(side * 0.42, 0.14, -0.14)
				b.tri(Vector3(side * 0.08, 0.06, -0.1), tip, Vector3(side * 0.28, -0.1, -0.12), hide.darkened(0.4), hide.darkened(0.1), Color(0.55, 0.8, 0.25, 0.3))
				b.tri(Vector3(side * 0.08, 0.06, -0.1), Vector3(side * 0.28, -0.1, -0.12), Vector3(side * 0.08, -0.14, -0.1), hide.darkened(0.4), Color(0.55, 0.8, 0.25, 0.3), hide.darkened(0.4))
			b.limb([Vector3(0, -0.2, -0.08), Vector3(0.12, -0.32, -0.12), Vector3(0.24, -0.24, -0.1)] as Array[Vector3], [0.035, 0.025, 0.0] as Array[float], 5, hide, Color(0.7, 1.0, 0.4, 0.8))
		_:
			# 일곱째: 저편에서 당기는 빈 수갑과 사슬.
			var iron := Color(0.5, 0.5, 0.54)
			for i in 10:
				var a := TAU * i / 10.0
				var next := TAU * (i + 1) / 10.0
				b.shaft(Vector3(sin(a) * 0.15, 0.14 + cos(a) * 0.15, 0), Vector3(sin(next) * 0.15, 0.14 + cos(next) * 0.15, 0), 0.036, 0.036, 6, iron.darkened(0.2), iron.lightened(0.15))
			b.box(Vector3(0, -0.03, 0), Vector3(0.1, 0.08, 0.09), Color(0.7, 0.5, 0.3))
			for i in 4:
				var turn := Basis(Vector3.UP, PI * 0.5 * (i % 2))
				var y := -0.11 - i * 0.075
				for side in [-1.0, 1.0]:
					b.box(Vector3(0, y, 0) + turn * Vector3(side * 0.032, 0, 0), Vector3(0.018, 0.085, 0.018), Color(iron, 0.12 * i), turn)
			b.ball(Vector3(0, 0.14, 0), Vector3(0.06, 0.06, 0.03), Color(1.0, 0.85, 0.6, 0.8), Color(1.0, 0.92, 0.75, 1.0), 8, 5)


func _ready() -> void:
	add_child(_shape)
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.width = 48
	texture.height = 48
	texture.gradient = ramp
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	_halo.texture = texture
	_halo.pixel_size = 0.024
	_halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_halo.modulate = Color(_tone, 0.2)
	_halo.position.z = -0.1
	add_child(_halo)


func is_speaking() -> bool:
	return subtitles.is_talking() and subtitles._queue[0].who == _name


func _physics_process(delta: float) -> void:
	visible = not player.is_dead and player.visual != null and player.visual.visible
	if not visible:
		_ready_to_follow = false
		return
	_clock += delta
	# 카메라가 45도로 보므로 화면의 왼쪽 어깨에 둔다.
	var side := Basis(Vector3.UP, PI * 0.25)
	_look -= delta
	if _look <= 0.0:
		_look = 0.3
		_danger = get_tree().get_nodes_in_group(&"enemies").any(func(foe: Node3D) -> bool: return foe.is_visible_in_tree() and foe.global_position.distance_to(player.global_position) < 11.0)
	var busy := _danger
	var goal := player.visual.global_position + side * (REST * Vector3(1.25 if busy else 1.0, 1.0, 1.0))
	goal.y += sin(_clock * 1.9) * 0.07
	if not _ready_to_follow or global_position.distance_to(goal) > 9.0:
		global_position = goal
		_ready_to_follow = true
	global_position = global_position.lerp(goal, 1.0 - exp(-RATE * delta))
	_voice = move_toward(_voice, 1.0 if is_speaking() else 0.0, delta * 4.0)
	# 싸울 때는 작게 물러나 적과 공격 표시를 가리지 않는다.
	_size = lerpf(_size, 0.62 if busy and _voice < 0.1 else 1.0 + _voice * 0.18, 1.0 - exp(-6.0 * delta))
	scale = Vector3.ONE * _size
	var facing := player.visual.global_rotation.y
	# 말할 때는 카메라를 보며 고갯짓을 한다.
	rotation.y = lerp_angle(rotation.y, PI * 0.25 if _voice > 0.1 else facing, 1.0 - exp(-7.0 * delta))
	_shape.rotation = Vector3(sin(_clock * 11.0) * 0.1 * _voice, 0, sin(_clock * 1.3) * 0.08)
	_halo.modulate.a = 0.16 + 0.34 * _voice
	_paint.set_shader_parameter(&"enchant_glow", 0.25 * _voice)
