class_name BossTrial
extends Node3D
## 보스가 페이즈를 넘기며 여는 시련의 공통 틀.
## 풀면 보스가 잠시 무방비가 되고, 못 풀면 방 전체가 다친다. 규칙은 언제나 화면에 먼저 보인다.

const KINDS := {
	&"break": preload("res://scripts/bosses/trials/break_trial.gd"),
	&"wards": preload("res://scripts/bosses/trials/ward_trial.gd"),
	&"orbs": preload("res://scripts/bosses/trials/orb_trial.gd"),
	&"dance": preload("res://scripts/bosses/trials/dance_trial.gd"),
	&"tether": preload("res://scripts/bosses/trials/tether_trial.gd"),
	&"clones": preload("res://scripts/bosses/trials/clone_trial.gd"),
	&"strokes": preload("res://scripts/bosses/trials/stroke_trial.gd"),
	&"duel": preload("res://scripts/bosses/trials/duel_trial.gd"),
	&"blank": preload("res://scripts/bosses/trials/blank_trial.gd"),
	&"halves": preload("res://scripts/bosses/trials/halves_trial.gd"),
	&"trail": preload("res://scripts/bosses/trials/trail_trial.gd"),
	&"cards": preload("res://scripts/bosses/trials/card_trial.gd"),
	&"mirror": preload("res://scripts/bosses/trials/mirror_trial.gd"),
}
const REACH := 13.0
## 협동에서 내가 쓰러진 동안 동료를 기다리는 시간.
const PATIENCE := 32.0

var boss: Boss
var player: Player
var center := Vector3.ZERO
var color := Color.WHITE
## 보스가 시련에만 매달리는가. 아니면 싸움을 이어 간다.
var holds := true
var age := 0.0
## 보스 체력 막대 밑에 그리는 진행도. 음수면 그리지 않는다.
var gauge := -1.0
var gauge_color := Color(0.45, 0.75, 1.0)
var title := ""
var advice := ""
var over := false
## 시련에 매달린 보스의 몸짓.
var pose := &"Spellcasting"


static func open(kind: StringName, user: Boss) -> BossTrial:
	var trial: BossTrial = KINDS[kind].new()
	trial.boss = user
	trial.player = user.get_tree().get_first_node_in_group(&"player")
	trial.color = user.data.boss_color
	trial.center = (user.room.room.center() if user.room and user.room.room else user.global_position) * Vector3(1, 0, 1)
	trial.name = "BossTrial"
	# 시련의 조각은 저마다 제자리의 높이에 놓는다(Ground.lifted).
	trial.set_meta(&"grounded", true)
	user.get_parent().add_child(trial)
	trial._begin()
	Sfx.play(&"gravity", -2.0)
	return trial


func _physics_process(delta: float) -> void:
	if over:
		return
	if not is_instance_valid(boss) or boss.is_dead or not is_instance_valid(player):
		_close()
		return
	if player.is_dead:
		# 쓰러져 있어도 동료의 시련이 끝날 때까지 보스를 붙들어 둔다.
		age += delta
		if boss.echo or not Coop.mate_stands() or age > PATIENCE:
			_close()
		return
	age += delta
	_run(delta)


# --- 하위 클래스가 재정의 ---

func _begin() -> void:
	pass


func _run(_delta: float) -> void:
	pass


func _clear() -> void:
	pass


func on_boss_hit(_info: DamageInfo, _dealt: float) -> void:
	pass


## 시련 동안 보스가 받는 피해의 배율.
func taken() -> float:
	return 1.0


## 화면을 보고 알 수 있는 할 일. {"go": 갈 곳} 또는 {"hit": 칠 것}. 자동 시험이 쓴다.
func task() -> Dictionary:
	return {}


## 앞으로 떨어질 무늬. 1은 해, -1은 달. 체력 막대 밑에 차례대로 그린다.
func omens() -> Array[int]:
	return []


# --- 끝맺기 ---

func succeed(reward: float) -> void:
	if over:
		return
	Events.toast.emit("시련을 넘었다", null, Color(0.6, 0.85, 1.0))
	Sfx.play(&"parry", 0.0)
	Events.camera_shake.emit(0.5)
	Vfx.explosion(boss.global_position, 3.4, Color(0.6, 0.85, 1.0))
	if Run.active:
		Run.stats.trials += 1
	var user := boss
	_close()
	user.expose(reward, true)


## 동료가 먼저 풀었다.
func share_win() -> void:
	if over:
		return
	Events.toast.emit("동료가 시련을 넘었다", null, Color(0.6, 0.85, 1.0))
	Sfx.play(&"parry", 0.0)
	Vfx.explosion(boss.global_position, 3.4, Color(0.6, 0.85, 1.0))
	if Run.active:
		Run.stats.trials += 1
	_close()


func fail(ratio: float) -> void:
	if over:
		return
	burst()
	hurt(ratio)
	_close()


func _close() -> void:
	if over:
		return
	over = true
	get_tree().call_group(&"camera_rig", &"let_go")
	_clear()
	if is_instance_valid(boss):
		boss.end_trial(self)
	queue_free()


# --- 도구 ---

func hurt(ratio: float, from := Vector3.INF) -> void:
	var info := Hazard.info(player, ratio, boss.global_position if from == Vector3.INF else from, 6.0)
	info.unavoidable = true
	player.receive_hit(info)


func burst() -> void:
	Sfx.play(&"explosion", 1.0)
	Vfx.gust(center, Vector2(26, 26), color)
	Vfx.explosion(boss.global_position, 6.0, color)
	Events.camera_shake.emit(0.8)


## 자리 전체가 보이도록 카메라를 한가운데에 붙든다.
func behold(breadth := 1.2) -> void:
	get_tree().call_group(&"camera_rig", &"hold", center, breadth)


func floor_mark(mode: int, tint: Color, second := Color(0.45, 0.9, 1.0), reach := REACH) -> ShaderMaterial:
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * reach * 2.0
	plane.subdivide_width = 25
	plane.subdivide_depth = 25
	mesh.mesh = plane
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/trial_floor.gdshader")
	paint.set_shader_parameter(&"mode", mode)
	paint.set_shader_parameter(&"reach", reach)
	paint.set_shader_parameter(&"color", tint)
	paint.set_shader_parameter(&"other", second)
	mesh.material_override = paint
	mesh.set_meta(&"grounded", true)
	add_child(mesh)
	mesh.global_position = center + Vector3.UP * 0.05
	return paint


## from에서 way 쪽으로 걸어서 닿는 가장 먼 자리. far를 넘지 않는다.
func walk_to(from: Vector3, way: Vector3, far: float) -> Vector3:
	var best := from
	for i in range(1, ceili(far) + 1):
		var next := from + way * minf(i, far)
		var near := NavigationServer3D.map_get_closest_point(boss.get_world_3d().navigation_map, next)
		if (near - next).slide(Vector3.UP).length() > 0.35 or not Ground.walkable(from, next):
			break
		best = next
	return best * Vector3(1, 0, 1)


func piece(id: String, size := 1.0) -> MeshInstance3D:
	var mesh := RegionProps.node(RegionProps.PREFIX + id, size)
	mesh.material_override = RegionProps.material(0.35, true)
	return mesh
