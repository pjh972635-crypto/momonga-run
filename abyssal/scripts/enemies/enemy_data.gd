class_name EnemyData
extends Resource
## 몬스터 정의. 새 몬스터는 이 리소스와 AttackData만으로 추가한다.

enum Rank { NORMAL, ENHANCED, ELITE, MINIBOSS, BOSS, FINAL_BOSS }

@export var id: StringName
@export var display_name := ""
@export var rank := Rank.NORMAL
@export var lore := ""
## 신성 속성에 약하다.
@export var undead := true

@export_group("Model")
@export var model: PackedScene
@export var model_scale := 1.0
@export var hidden_nodes: Array[String] = []
@export var right_hand: PackedScene
@export var left_hand: PackedScene
@export var projectile_model: PackedScene
@export var rim_color := Color(0.55, 0.2, 0.15)
@export var idle_anim: StringName = &"Idle_Combat"
@export var walk_anim: StringName = &"Walking_D_Skeletons"
@export var run_anim: StringName = &"Running_C"

@export_group("Stats")
@export var max_health := 60.0
@export var attack_power := 10.0
@export var defense := 0.0
@export var poise := 10.0
@export var move_speed := 3.6
@export var body_radius := 0.45
@export_range(0, 1) var health_orb_chance := 0.2

@export_group("Reward")
@export var xp := 10
@export var gold := 4
@export_range(0, 1) var item_chance := 0.05
@export var min_item_rarity := 0
@export var item_count := 1

@export_group("Behaviour")
@export var attacks: Array[AttackData] = []
## 공격 순번을 기다릴 때 유지하는 거리.
@export var hold_distance := 4.5
## 원거리형은 이보다 가까워지면 물러난다.
@export var retreat_distance := 0.0
@export var attack_pause := 1.2
@export var ranged := false
@export var sight := 8.0
## 체력 비율이 이 값 아래로 내려갈 때마다 페이즈가 오른다.
@export var phase_thresholds: Array[float] = []
@export var phase_summon: Array[EnemyData] = []
