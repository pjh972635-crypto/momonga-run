class_name StrawMan
extends Enemy
## 나의 터의 허수아비. 쓰러지지 않고 맞은 만큼을 센다. 익힌 기술과 새 무기를 여기서 시험한다.

const HEALTH := 1e7
## 이만큼 맞지 않으면 셈을 마친다.
const BREAK := 3.0

## 마지막으로 센 것: 합계, 걸린 시간, 가장 센 한 방, 횟수
var total := 0.0
var span := 0.0
var best := 0.0
var hits := 0
var tag := {}
var home := Vector3.ZERO

var _straw: MeshInstance3D
var _idle := BREAK
var _sway := 0.0


static func stand(pos: Vector3) -> StrawMan:
	var node: Node = CombatRoom.ENEMY_SCENE.instantiate()
	node.set_script(preload("res://scripts/world/straw_man.gd"))
	var man := node as StrawMan
	var bones: EnemyData = Database.table("enemies")[&"skeleton_minion"].duplicate()
	bones.id = &"straw_man"
	bones.display_name = "허수아비"
	bones.move_speed = 0.0
	bones.defense = 0.0
	bones.attacks = []
	man.home = pos
	man.position = pos
	man.setup(bones, CombatDirector.new())
	return man


func _ready() -> void:
	add_child(director)
	state = State.PATROL
	super()
	max_health = HEALTH
	health = HEALTH
	visual.hide()
	_straw = RegionProps.outdoor("gen_straw_man")
	add_child(_straw)
	rotation.y = PI * 0.25


func title() -> String:
	return "허수아비"


func per_second() -> float:
	return total / maxf(span, 1.0)


func _physics_process(delta: float) -> void:
	_tick_status(delta)
	health = HEALTH
	# 밀리거나 끌려가도 제자리로 돌아온다.
	move_with((home - global_position) * Vector3(4, 0, 4), delta)
	_idle += delta
	if _idle < BREAK:
		span += delta
	_sway = maxf(0.0, _sway - delta * 2.4)
	_straw.rotation.x = sin(_idle * 26.0) * 0.2 * _sway
	_straw.rotation.z = cos(_idle * 21.0) * 0.14 * _sway
	tag.pos = home + Vector3.UP * 2.7
	tag.text = "허수아비   때려 보기" if hits == 0 else "초당 %s   합계 %s   가장 센 한 방 %s" % [_short(per_second()), _short(total), _short(best)]
	tag.color = Color(1.0, 0.86, 0.5) if _idle < BREAK else Color(0.86, 0.84, 0.78)


static func _short(amount: float) -> String:
	return "%.1f만" % (amount / 10000.0) if amount >= 10000.0 else str(roundi(amount))


func receive_hit(info: DamageInfo) -> int:
	var before := health
	var result := super(info)
	_count(before - health)
	return result


func drain(amount: float, source: Combatant = null) -> void:
	var before := health
	super(amount, source)
	_count(before - health)


func _count(dealt: float) -> void:
	if dealt <= 0.0:
		return
	if _idle >= BREAK:
		total = 0.0
		span = 0.0
		best = 0.0
		hits = 0
	_idle = 0.0
	hits += 1
	total += dealt
	best = maxf(best, dealt)
	_sway = 1.0


func _on_hurt(_info: DamageInfo) -> void:
	pass
