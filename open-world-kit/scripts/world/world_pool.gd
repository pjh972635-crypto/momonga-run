class_name WorldPool
extends MeshInstance3D
## 명소의 물: 얼어붙은 거울 호수와 꽃샘. 꽃샘에 발을 담그면 상처가 아문다.

const SIGHT := 45.0
const MEND := 0.12
## 얼음과 샘물은 발밑에서 이만큼 위에 깔린다.
const LIFT := 0.05

var stage: HubStage
var radius := 5.0
var frozen := false

var _paint := ShaderMaterial.new()
var _stir := 0.0
var _tick := 0.0


static func create(hub: HubStage, id: StringName) -> WorldPool:
	var plan := WorldPlan.POOLS[id]
	var node := WorldPool.new()
	node.stage = hub
	node.radius = plan.radius
	node.frozen = plan.frozen
	var at: Vector2 = WorldPlan.PLACES[id].pos + plan.at
	node.position = WorldPlan.flat(at)
	node.position.y = node._highest(hub.layout) + LIFT
	node.set_meta(&"grounded", true)
	return node


## 물낯은 수평이라 그 아래 땅에서 가장 높은 곳에 맞춘다.
func _highest(layout: DungeonLayout) -> float:
	var top := -INF
	for i in 24:
		var out := Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * radius * sqrt(i / 24.0)
		top = maxf(top, layout.height_at(position + out))
	return top


func _ready() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.5
	mesh = plane
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paint.shader = preload("res://shaders/pool.gdshader")
	_paint.set_shader_parameter(&"ice", 1.0 if frozen else 0.0)
	_paint.set_shader_parameter(&"radius", radius)
	material_override = _paint


func holds(pos: Vector3) -> bool:
	return Vector2(pos.x - position.x, pos.z - position.z).length() < radius * 0.92


func _process(delta: float) -> void:
	var player := stage.player
	visible = player.global_position.distance_to(position) < SIGHT
	if not visible:
		return
	var wet := holds(player.global_position)
	var moving := player.velocity.length() > 0.6
	_stir = move_toward(_stir, (1.0 if moving else 0.3) if wet else 0.0, delta * 2.5)
	_paint.set_shader_parameter(&"walker", Vector3(player.global_position.x, player.global_position.z, _stir))
	if wet and not frozen and not player.is_dead and player.health < player.max_health:
		_tick -= delta
		if _tick <= 0.0:
			_tick = 0.5
			player.heal(player.max_health * MEND * 0.5)
			if player.health >= player.max_health:
				Events.toast.emit("샘물에 상처가 아물었다", null, Color(0.55, 0.9, 0.8))
