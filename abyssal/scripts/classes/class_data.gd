class_name ClassData
extends Resource
## 플레이어블 직업 정의. 새 직업은 이 리소스와 AttackData만으로 추가한다.

@export var id: StringName
@export var display_name := ""
@export_multiline var description := ""

@export_group("Model")
@export var model: PackedScene
@export var hidden_nodes: Array[String] = []
@export var right_hand: PackedScene
@export var left_hand: PackedScene
@export var rim_color := Color(0.35, 0.5, 0.8)
@export var idle_anim: StringName = &"Idle"
@export var run_anim: StringName = &"Running_A"
@export var walk_anim: StringName = &"Walking_A"

@export_group("Stats")
@export var max_health := 120.0
@export var max_stamina := 100.0
@export var stamina_regen := 32.0
@export var attack_power := 20.0
@export var defense := 10.0
@export var crit_chance := 0.12
@export var crit_mult := 1.7
@export var poise := 20.0
@export var move_speed := 6.0

@export_group("Dodge")
@export var dodge_distance := 4.6
@export var dodge_time := 0.4
@export var dodge_iframes := 0.3
@export var dodge_cost := 24.0

@export_group("Combat")
@export var combo: Array[AttackData] = []
@export var secondary: AttackData
@export var skills: Array[SkillData] = []
## 던전 레벨이 오를 때마다 더해지는 능력치.
@export var per_level: Dictionary[StringName, float] = {}
