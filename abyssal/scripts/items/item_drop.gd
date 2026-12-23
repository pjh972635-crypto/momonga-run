class_name ItemDrop
extends Node3D
## 바닥에 떨어진 장비. 등급 색 빛기둥이 솟고, 가까이 가면 줍는다.

const PICKUP := 1.2
## 자동 줍기가 켜져 있을 때 이 거리 안의 장비가 날아온다.
const PULL := 16.0
const PULL_WAIT := 0.8
const NAME_RANGE := 5.0

var item: Dictionary

var _age := 0.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _full_warned := false
var _pull := 0.0
## 가까이 가면 뜨는 이름과 주요 옵션.
var _name: Label3D


static func drop(host: Node, data: Dictionary, from: Vector3, to: Vector3) -> ItemDrop:
	var node := ItemDrop.new()
	node.item = data
	node._from = from
	node._to = to
	node.position = from
	host.add_child.call_deferred(node)
	return node


func _ready() -> void:
	var color := ItemFactory.color(item)
	var sprite := Sprite3D.new()
	sprite.texture = ItemFactory.data(item).icon
	sprite.pixel_size = 0.0065
	sprite.modulate = color
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.position.y = 0.8
	add_child(sprite)
	var beam := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.5, 2.0 + item.rarity * 0.7)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	material.albedo_color = color * Color(1, 1, 1, 0.5)
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 0))
	gradient.set_color(1, Color.WHITE)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0, 0)
	texture.fill_to = Vector2(0, 1)
	material.albedo_texture = texture
	quad.material = material
	beam.mesh = quad
	beam.position.y = quad.size.y * 0.5
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 1.4
	light.omni_range = 3.0
	light.position.y = 0.8
	add_child(light)
	add_to_group(&"drops")
	set_meta(&"map_color", color)
	_name = Label3D.new()
	_name.text = "%s %s\n%s" % [ItemFactory.RARITY_NAMES[item.rarity], ItemFactory.title(item), ItemFactory.summary(item)]
	_name.font = UiStyle.HEAD_FONT
	_name.font_size = 40
	_name.pixel_size = 0.0066
	_name.outline_size = 12
	_name.modulate = color
	_name.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name.no_depth_test = true
	_name.position.y = 1.75
	_name.hide()
	add_child(_name)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_age += delta
	var t := minf(_age / 0.45, 1.0)
	position = _from.lerp(_to, t) + Vector3.UP * sin(t * PI) * 1.6
	if t < 1.0:
		return
	_fly(delta)
	var player: Player = get_tree().get_first_node_in_group(&"player")
	_name.visible = player != null and player.global_position.distance_to(global_position) < NAME_RANGE
	if player == null or player.is_dead or player.global_position.distance_to(global_position) > PICKUP:
		_full_warned = false
		return
	if Run.add_item(item):
		Sfx.play(&"pickup", -4.0)
		queue_free()
	elif not _full_warned:
		_full_warned = true
		Events.toast.emit("가방이 가득 찼다", null, Color(1.0, 0.5, 0.45))


## 자동 줍기: 전투가 끝나면 점점 빨라지며 플레이어에게 날아온다. 가방이 차면 제자리에 남는다.
func _fly(delta: float) -> void:
	var stage := get_tree().current_scene as DungeonStage
	if stage == null or not Settings.values.auto_pickup or stage.in_combat or _age < PULL_WAIT or Profile.bag.size() >= Profile.BAG_SIZE:
		_pull = 0.0
		return
	var target := stage.player.global_position
	if stage.player.is_dead or target.distance_to(global_position) > PULL:
		return
	_pull = minf(_pull + delta * 22.0, 20.0)
	_to = _to.move_toward(target, _pull * delta)
	position = _to
