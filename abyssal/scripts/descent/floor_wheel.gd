class_name FloorWheel
extends Node3D
## 싸움터 바닥의 운명의 바퀴. 위에 잠깐 서면 돌고, 멈춘 칸의 일이 벌어진다. 한 싸움에 한 번이다.
## 여섯 칸은 똑같은 확률이고, 무엇이 나올 수 있는지는 바닥에 그대로 그려져 있다.

signal wished()
signal landed(slot: StringName)

const RADIUS := 1.9
const REACH := 1.25
const HOLD := 0.8
const TURNS := 3
const SHADER := preload("res://shaders/fate_wheel.gdshader")
const BUFF := 12.0
const ANGER := 0.3
const CUP := 0.25
## 혼 칸은 혼의 문의 이만큼이다.
const SOULS := 0.6
const FROST := 4.0
const SLOTS: Array[StringName] = [&"frost", &"souls", &"guest", &"stars", &"cup", &"blood"]
const TABLE := {
	&"frost": {"name": "서리", "text": "적이 모두 얼어붙는다", "icon": preload("res://assets/icons/snowflake-2.svg"), "color": Color(0.5, 0.8, 1.0)},
	&"souls": {"name": "혼", "text": "혼이 쏟아진다", "icon": preload("res://assets/icons/soul.svg"), "color": Color(0.45, 0.62, 1.0)},
	&"guest": {"name": "불청객", "text": "정예 하나가 끼어든다", "icon": preload("res://assets/icons/horned-helm.svg"), "color": Color(0.95, 0.36, 0.3)},
	&"stars": {"name": "별비", "text": "적마다 머리 위로 별이 떨어진다", "icon": preload("res://assets/icons/falling-star.svg"), "color": Color(0.72, 0.66, 1.0)},
	&"cup": {"name": "잔", "text": "체력 25% 회복", "icon": preload("res://assets/icons/holy-grail.svg"), "color": Color(0.5, 0.86, 0.6)},
	&"blood": {"name": "핏빛", "text": "12초 동안 주고받는 피해 +30%", "icon": preload("res://assets/icons/blood.svg"), "color": Color(0.86, 0.2, 0.32)},
}

static var _art: ImageTexture

## 멈출 칸. 시드와 걸음이 정한다.
var fated := 0
var spent := false
var spinning := false
var held := 0.0
var player: Player

var _paint := ShaderMaterial.new()
var _light := OmniLight3D.new()
var _name := Label3D.new()
var _closing := false


static func slot_of(step: int, run_seed: int) -> int:
	return hash([run_seed, "wheel", step]) % SLOTS.size()


static func lay(host: Node3D, spot: Vector3, step: int, who: Player) -> FloorWheel:
	var wheel := FloorWheel.new()
	wheel.fated = slot_of(step, Run.run_seed)
	wheel.player = who
	wheel.position = spot * Vector3(1, 0, 1)
	host.add_child(wheel)
	return wheel


func _ready() -> void:
	add_to_group(&"wheels")
	set_meta(&"map_color", Color(1.0, 0.8, 0.4))
	var disc := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * RADIUS * 2.0
	plane.subdivide_width = 6
	plane.subdivide_depth = 6
	disc.mesh = plane
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 그림이 화면에서 바로 서게 카메라 쪽으로 돌려 둔다.
	disc.rotation.y = PI * 0.25
	_paint.shader = SHADER
	_paint.set_shader_parameter(&"marks", _marks())
	_paint.set_shader_parameter(&"tones", PackedColorArray(SLOTS.map(func(id: StringName) -> Color: return TABLE[id].color)))
	_paint.set_shader_parameter(&"fade", 0.0)
	# 적의 공격 예고가 언제나 바퀴 위에 그려진다.
	_paint.render_priority = -3
	disc.material_override = _paint
	add_child(disc)
	_light.light_color = Color(1.0, 0.82, 0.5)
	_light.light_energy = 0.9
	_light.omni_range = 4.0
	_light.position.y = Ground.height(global_position) + 1.2
	add_child(_light)
	_name.font = UiStyle.HEAD_FONT
	_name.font_size = 52 if Controls.touch else 42
	_name.pixel_size = 0.0066
	_name.outline_size = 12
	_name.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name.no_depth_test = true
	_name.render_priority = 3
	_name.outline_render_priority = 2
	_name.modulate = Color(1.0, 0.86, 0.56)
	_name.text = "운명의 바퀴"
	# 바퀴의 그림을 덮지 않게 화면 위쪽 가장자리에 띄운다.
	_name.position = Vector3(-1, 0, -1).normalized() * (RADIUS + 0.35) + Vector3.UP * (Ground.height(global_position) + 0.35)
	add_child(_name)
	create_tween().tween_method(func(v: float) -> void: _paint.set_shader_parameter(&"fade", v), 0.0, 1.0, 0.6)


## 여섯 그림을 한 장에 모아 둔다. 바퀴는 몇 번을 놓아도 그리기 한 번이면 된다.
static func _marks() -> ImageTexture:
	if _art:
		return _art
	const SIZE := 512
	const MARK := 124
	var sheet := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for i in SLOTS.size():
		var icon: Image = (TABLE[SLOTS[i]].icon as Texture2D).get_image()
		if icon.is_compressed():
			icon.decompress()
		icon.convert(Image.FORMAT_RGBA8)
		icon.resize(MARK, MARK, Image.INTERPOLATE_LANCZOS)
		var angle := TAU * i / SLOTS.size()
		var at := Vector2(sin(angle), -cos(angle)) * SIZE * 0.29 + Vector2.ONE * (SIZE - MARK) * 0.5
		sheet.blend_rect(icon, Rect2i(0, 0, MARK, MARK), Vector2i(at))
	sheet.generate_mipmaps()
	_art = ImageTexture.create_from_image(sheet)
	return _art


func near(who: Node3D) -> bool:
	return ((who.global_position - global_position) * Vector3(1, 0, 1)).length() < REACH


func _physics_process(delta: float) -> void:
	if spent or spinning or _closing or not is_instance_valid(player):
		return
	var on := near(player) and not player.is_dead
	held = clampf(held + (delta if on else -delta * 2.0), 0.0, HOLD)
	_paint.set_shader_parameter(&"progress", held / HOLD)
	if held >= HOLD:
		held = 0.0
		wished.emit()


## 돈다. 빛이 칸을 돌다가 점점 느려져 정해진 칸에서 멈춘다.
func spin() -> void:
	if spent or spinning:
		return
	spinning = true
	_paint.set_shader_parameter(&"progress", 1.0)
	var count := TURNS * SLOTS.size() + fated
	for i in count + 1:
		_paint.set_shader_parameter(&"lit", float(i % SLOTS.size()))
		Sfx.play(&"card_flip", -9.0, 0.05)
		var t := float(i) / count
		await get_tree().create_timer(0.035 + 0.2 * t * t * t, false).timeout
		if not is_inside_tree():
			return
	spinning = false
	spent = true
	var got: Dictionary = TABLE[SLOTS[fated]]
	_paint.set_shader_parameter(&"progress", 0.0)
	_name.text = got.name
	_name.modulate = Color(got.color).lightened(0.35)
	_light.light_color = got.color
	Sfx.play(&"jackpot", -8.0)
	Vfx.explosion(global_position, RADIUS, got.color)
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void: _paint.set_shader_parameter(&"settled", v), 0.0, 1.0, 0.4)
	landed.emit(SLOTS[fated])
	if _closing:
		_sink()
	else:
		tween.tween_interval(2.5)
		tween.tween_callback(_sink)


## 싸움이 끝났다. 도는 중이면 멈출 때까지 기다린다.
func close() -> void:
	_closing = true
	if not spinning:
		_sink()


func _sink() -> void:
	if not is_inside_tree():
		return
	_closing = true
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void: _paint.set_shader_parameter(&"fade", v), 1.0, 0.0, 0.5)
	tween.parallel().tween_property(_name, "modulate:a", 0.0, 0.4)
	tween.parallel().tween_property(_light, "light_energy", 0.0, 0.4)
	tween.tween_callback(queue_free)
