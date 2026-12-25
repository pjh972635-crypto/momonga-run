class_name DescentRoom
extends EndlessRoom
## 이어지는 한 판의 싸움터. 소리는 그 막의 지역을 따르고, 적의 세기는 걸음과 가지고 온 장비를 따른다.

## 장비로 앞선 만큼을 덜어 내는 배율: x 체력, y 공격
var edge := Vector2.ONE
var stage: DescentStage


func theme() -> RegionData:
	return plan.theme if plan else Run.region()


func start(next: WavePlan) -> void:
	super(next)
	if Night.has(&"fierce"):
		_director.melee_slots += 1
		_director.ranged_slots += 1


func _empower(enemy: Enemy) -> void:
	super(enemy)
	if plan.shade:
		enemy.epithet = plan.title()
	enemy.empower(edge.x * Run.rules().health, edge.y * Run.rules().attack)
	var night := Night.might(enemy.data.rank >= EnemyData.Rank.BOSS, Run.night, plan.number)
	enemy.empower(night.x, night.y)
	if Night.has(&"swift"):
		enemy.stride *= Night.SWIFT
	if enemy is Boss and plan.number == DescentPlan.LAST and Night.has(&"rise"):
		enemy.breaths = 1
	if Coop.is_on():
		enemy.empower(Coop.TOUGH, 1.0)


## 그늘은 서 있던 자리에서 몸을 얻는다.
func _spawn(group: Array, patrolling: bool) -> void:
	if plan.shade == &"":
		super(group, patrolling)
		return
	FoilBody.whose = plan.shade
	var spot: Vector3 = stage.foil.global_position if stage and is_instance_valid(stage.foil) else Foil.SPOT
	var body := _place(group[0], spot)
	if stage and is_instance_valid(stage.foil):
		stage.foil.rise(body)
