class_name FallingStar
extends Node3D
## 떨어지는 별: 기울어진 길로 떨어져 닿은 자리를 터뜨린다.

const HEIGHT := 9.0
const LEAN := 4.5
const TIME := 0.7
const RADIUS := 3.0
const POWER := 1.8
const COLOR := Color(0.62, 0.74, 1.0)

var _player: Player
var _by: StringName
var _at: Vector3
var _from: Vector3
var _age := 0.0


## by는 무엇이 부른 별인가. 카드가 아니면 빈 이름.
static func fall(player: Player, at: Vector3, by := &"l_star") -> void:
	var star := FallingStar.new()
	star._player = player
	star._by = by
	star._at = at * Vector3(1, 0, 1)
	var way := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	star._from = star._at + way * LEAN + Vector3.UP * HEIGHT
	player.get_parent().add_child(star)
	star.global_position = star._from
	# 꼬리(+Y)가 온 길을 가리킨다.
	star.quaternion = Quaternion(Vector3.UP, (star._from - star._at).normalized())
	star.reset_physics_interpolation()
	Vfx.telegraph(null, star._at, Vfx.GroundShape.RUNE, Vector2.ONE * RADIUS, 360, TIME, COLOR)


func _ready() -> void:
	var body := RegionProps.node(RegionProps.PREFIX + "c_star", 1.15)
	body.material_override = RegionProps.material(0.3, true)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(body)


func _physics_process(delta: float) -> void:
	_age += delta
	var t := minf(_age / TIME, 1.0)
	global_position = _from.lerp(_at, t * t)
	if t < 1.0:
		return
	if is_instance_valid(_player) and not _player.is_dead:
		_player.boon_effects.blast(_at, RADIUS, POWER, COLOR, AttackData.Element.NONE, 0.0, 45.0, _by)
		Vfx.shatter(_at + Vector3.DOWN * 0.8, COLOR, 10)
	queue_free()
