class_name RoomGimmick
extends Node3D
## 전투방 환경 장치의 공통 틀. 전투 중에만 위험해진다.

const KINDS := {
	&"slippery_ice": preload("res://scripts/regions/gimmicks/slippery_ice.gd"),
	&"cold_wave": preload("res://scripts/regions/gimmicks/cold_wave.gd"),
	&"icicle_fall": preload("res://scripts/regions/gimmicks/icicle_fall.gd"),
	&"current": preload("res://scripts/regions/gimmicks/current.gd"),
	&"pressure_vent": preload("res://scripts/regions/gimmicks/pressure_vent.gd"),
	&"flood": preload("res://scripts/regions/gimmicks/flood.gd"),
	&"warp_pads": preload("res://scripts/regions/gimmicks/warp_pads.gd"),
	&"gravity_well": preload("res://scripts/regions/gimmicks/gravity_well.gd"),
	&"rift_burst": preload("res://scripts/regions/gimmicks/rift_burst.gd"),
	&"scorch": preload("res://scripts/regions/gimmicks/scorch.gd"),
	&"lava_flow": preload("res://scripts/regions/gimmicks/lava_flow.gd"),
	&"ash_storm": preload("res://scripts/regions/gimmicks/ash_storm.gd"),
	&"spore_pods": preload("res://scripts/regions/gimmicks/spore_pods.gd"),
	&"grasping_vines": preload("res://scripts/regions/gimmicks/grasping_vines.gd"),
	&"living_ground": preload("res://scripts/regions/gimmicks/living_ground.gd"),
	&"orbit_rifts": preload("res://scripts/regions/gimmicks/orbit_rifts.gd"),
	&"elemental_tide": preload("res://scripts/regions/gimmicks/elemental_tide.gd"),
}
## 처음 만났을 때 한 번 알려 주는 문구.
const HINTS := {
	&"slippery_ice": "빙판에서는 멈추기 어렵다",
	&"cold_wave": "한파가 온다. 화로 곁으로",
	&"icicle_fall": "천장의 고드름은 적도 가리지 않는다",
	&"current": "해류를 타면 빠르고, 거스르면 느리다",
	&"pressure_vent": "분출구로 적을 유인할 수 있다",
	&"flood": "물이 차오르면 몸이 무거워진다",
	&"warp_pads": "균열 발판은 서로 이어져 있다",
	&"gravity_well": "중력이 모든 것을 끌어당긴다",
	&"rift_burst": "균열이 커지면 곧 터진다",
	&"scorch": "햇볕 아래에서 열기가 쌓인다. 그늘에서 식혀라",
	&"lava_flow": "용암은 부풀었다 가라앉는다. 적을 밀어 넣어라",
	&"ash_storm": "재폭풍이 불면 바람을 등진 기둥 뒤로",
	&"spore_pods": "포자 주머니는 적 곁에서 터뜨려라",
	&"grasping_vines": "덩굴이 뻗는 줄에서 비켜라. 적도 묶인다",
	&"living_ground": "땅이 살아 움직인다. 솟은 자리에 숨어라",
	&"orbit_rifts": "빛의 사슬을 따라 돌거나 굴러 넘어라",
	&"elemental_tide": "고리는 회피로 뚫을 수 있다",
}
## 네모난 바닥 전체를 쓰는 장치. 윤곽이 잘린 방에는 놓지 않는다.
const NEEDS_BOX: Array[StringName] = [&"flood", &"grasping_vines"]
## 방 하나에 놓는 최대 개수.
const PER_ROOM := 2

static var _told := {}

var kind: StringName
var player: Player
var combat: CombatRoom
var layout: DungeonLayout
var room: DungeonLayout.Room
var rng := RandomNumberGenerator.new()


## 방에 어울리는 장치를 확률대로 고른다.
static func place(host: Node3D, region: RegionData, target: CombatRoom, dungeon_layout: DungeonLayout, target_player: Player, place_rng: RandomNumberGenerator) -> Array[RoomGimmick]:
	var placed: Array[RoomGimmick] = []
	var table := region.gimmicks_of(target.room.stage)
	var kinds := table.keys()
	for i in range(kinds.size() - 1, 0, -1):
		var j := place_rng.randi() % (i + 1)
		var swap: StringName = kinds[i]
		kinds[i] = kinds[j]
		kinds[j] = swap
	for id: StringName in kinds:
		if placed.size() >= PER_ROOM:
			break
		if target.room.cut and NEEDS_BOX.has(id):
			continue
		if place_rng.randf() < table[id]:
			placed.append(create(id, host, target, dungeon_layout, target_player, place_rng.randi()))
	return placed


static func create(id: StringName, host: Node3D, target: CombatRoom, dungeon_layout: DungeonLayout, target_player: Player, gimmick_seed := 1) -> RoomGimmick:
	var gimmick: RoomGimmick = KINDS[id].new()
	gimmick.kind = id
	gimmick.name = String(id).to_pascal_case()
	gimmick.player = target_player
	gimmick.combat = target
	gimmick.room = target.room
	gimmick.layout = dungeon_layout
	gimmick.rng.seed = gimmick_seed
	host.add_child(gimmick)
	gimmick._build()
	return gimmick


func is_live() -> bool:
	return combat.state == CombatRoom.State.FIGHTING


func _physics_process(delta: float) -> void:
	if not is_live():
		_idle(delta)
		return
	if not _told.has(kind):
		_told[kind] = true
		Events.toast.emit(HINTS[kind], null, Color(0.8, 0.9, 1.0))
	_run(delta)


# --- 하위 클래스가 재정의 ---

func _build() -> void:
	pass


## 전투 중 매 틱.
func _run(_delta: float) -> void:
	pass


## 전투 전후의 배경 상태.
func _idle(_delta: float) -> void:
	pass


# --- 도구 ---

## 기둥과 문 앞 중심선을 피한 칸. gap은 서로의 최소 거리, off_path면 문을 잇는 중심선도 피한다.
func spots(count: int, gap := 3.5, edge := 0, off_path := false) -> Array[Vector3]:
	var inner := room.rect.grow(-edge)
	var middle := room.macro * DungeonLayout.PITCH
	var cells := layout.cells_of(room).filter(func(cell: Vector2i) -> bool: return inner.has_point(cell) and not layout.ramps.has(cell) and cell != middle and not _is_corner(cell) and not _is_doorway(cell) and not (off_path and (cell.x == middle.x or cell.y == middle.y)))
	var found: Array[Vector3] = []
	for i in 60:
		if found.size() >= count or cells.is_empty():
			break
		var cell: Vector2i = cells[rng.randi() % cells.size()]
		var pos := DungeonLayout.to_world(cell) + _clear_of_walls(cell, Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8)))
		if found.all(func(other: Vector3) -> bool: return other.distance_to(pos) >= gap):
			found.append(pos)
	return found


## 벽이나 낭떠러지에 가까우면 그 사이에 몸이 끼는 틈이 생긴다. 막힌 쪽에서 물러난다.
func _clear_of_walls(cell: Vector2i, offset: Vector3) -> Vector3:
	for dir in DungeonLayout.NEIGHBORS:
		if layout.cells.has(cell + dir) and layout.passable(cell, dir):
			continue
		if dir.x:
			offset.x = -0.7 * dir.x
		else:
			offset.z = -0.7 * dir.y
	return offset


## 문이나 통로와 맞닿은 칸. 여기에 단단한 것이 서면 좁은 입구가 막힌다.
func _is_doorway(cell: Vector2i) -> bool:
	return DungeonLayout.NEIGHBORS.any(func(dir: Vector2i) -> bool: return layout.cells.has(cell + dir) and not room.has(cell + dir)) or _is_neck(cell)


## 마주 보는 두 쪽이 다 막힌 한 칸짜리 목.
func _is_neck(cell: Vector2i) -> bool:
	return [Vector2i.RIGHT, Vector2i.DOWN].any(func(dir: Vector2i) -> bool:
		return [dir, -dir].all(func(way: Vector2i) -> bool: return not layout.cells.has(cell + way) or not layout.passable(cell, way)))


## 구석에는 부딪히는 소품이 있다.
func _is_corner(cell: Vector2i) -> bool:
	return layout.is_corner(cell)


## 이 방에서 싸우는 모두.
func bodies() -> Array[Combatant]:
	var all: Array[Combatant] = []
	if not player.is_dead:
		all.append(player)
	for enemy in combat.members():
		if enemy.is_targetable():
			all.append(enemy)
	return all


func flat_mesh(pos: Vector3, size: Vector2, material: Material, height := 0.07) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	mesh.mesh = plane
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.position = pos + Vector3.UP * height
	add_child(mesh)
	return mesh


static func zone_material(style: int, color: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/zone.gdshader")
	material.set_shader_parameter(&"style", style)
	material.set_shader_parameter(&"color", color)
	return material
