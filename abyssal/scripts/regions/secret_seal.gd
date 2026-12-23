class_name SecretSeal
extends Node3D
## 숨겨진 방의 입구. 지역마다 여는 방법이 다르다:
## 금 간 벽과 얼음은 부수고, 수문은 밸브를 돌리고, 공허의 환영은 그냥 걸어 들어간다.

signal opened()

const HITS := 4
const ILLUSION_RANGE := 2.6

var kind := RegionData.Seal.RUBBLE
var is_open := false
## 수문일 때 돌려야 하는 밸브.
var valve: SluiceValve

var _doorway: MeshInstance3D
var _cover: Node3D
var _gate: Gate


static func create(edge: DungeonLayout.Edge, builder: DungeonBuilder, seal: RegionData.Seal) -> SecretSeal:
	var node := SecretSeal.new()
	node.kind = seal
	node.name = "SecretSeal"
	node.position = edge.position()
	node.rotation.y = edge.angle()
	node._doorway = builder.single(builder.region.doorway)
	node.add_child(node._doorway)
	match seal:
		RegionData.Seal.RUBBLE:
			node._doorway.visible = false
			node._add_breakable(builder.single("wall_cracked"), Vector3(4.0, 4.0, 1.0), Color(0.45, 0.44, 0.48), &"hit_heavy")
		RegionData.Seal.ICE:
			node._add_breakable(RegionProps.node("gen_ice_wall", 0.8), Vector3(2.4, 3.0, 0.8), Color(0.62, 0.88, 1.0), &"ice_break")
		RegionData.Seal.SUNSTONE:
			node._add_breakable(RegionProps.node("gen_sun_seal", 1.0, 0.8), Vector3(2.6, 3.0, 0.9), Color(0.62, 0.45, 0.34), &"hit_heavy")
		RegionData.Seal.VINES:
			node._add_breakable(RegionProps.node("gen_vine_wall", 1.0, 0.7), Vector3(2.6, 3.0, 0.9), Color(0.35, 0.5, 0.2), &"vine")
		RegionData.Seal.FLOODGATE:
			node._gate = Gate.new()
			node.add_child(node._gate)
		RegionData.Seal.ILLUSION:
			node._doorway.visible = false
			node._cover = builder.single(builder.region.walls.keys()[0])
			node.add_child(node._cover)
	return node


func _ready() -> void:
	if _gate:
		_gate.set_closed(true)


func _add_breakable(mesh: Node3D, size: Vector3, color: Color, sound: StringName) -> void:
	var wall := Breakable.create(mesh, size, HITS, color)
	wall.sound = sound
	wall.broken.connect(open)
	add_child(wall)


func _physics_process(_delta: float) -> void:
	if kind != RegionData.Seal.ILLUSION or is_open:
		return
	var player: Player = get_tree().get_first_node_in_group(&"player")
	if player and player.global_position.distance_to(global_position) < ILLUSION_RANGE:
		open()


func open() -> void:
	if is_open:
		return
	is_open = true
	if _gate:
		_gate.set_closed(false)
	if _cover:
		Vfx.explosion(global_position, 1.8, Color(0.7, 0.35, 1.0))
		_cover.queue_free()
	_doorway.visible = true
	Sfx.play(&"secret", -2.0)
	opened.emit()
