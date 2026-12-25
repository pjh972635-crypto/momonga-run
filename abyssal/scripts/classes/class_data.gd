class_name ClassData
extends Resource
## 플레이어블 직업 정의. 새 직업은 이 리소스, AttackData/SkillData, ClassKit 모듈 하나로 추가한다.

## 어느 직업이든 모을 수 있는 계열: 운을 다루는 증강.
static var LUCK: BuildData:
	get:
		return load("res://resources/builds/fate.tres")

@export var id: StringName
@export var display_name := ""
@export_multiline var description := ""
## 직업 선택 화면의 정렬 순서.
@export var order := 0
@export var playstyle := ""
@export var strength := ""
@export var weakness := ""
@export_range(1, 3) var difficulty := 1

@export_group("Kit")
## 고유 자원과 빌드 효과를 담당하는 ClassKit 스크립트.
@export var kit: Script
@export var power_name := ""
@export_multiline var power_note := ""
@export var power_max := 100.0
## 1칸씩 쌓이는 자원이면 true. 막대 대신 칸으로 표시한다.
@export var power_pips := false
@export var power_color := Color(0.4, 0.6, 1.0)
## 기술 문양, 회피 자취, 기술 입자에 쓰는 직업 색.
@export var fx_color := Color(0.6, 0.82, 1.0)
## 기술 문양의 꼭짓점 수.
@export var sigil_sides := 6.0
## 우클릭이 방어인가. 아니면 secondary 공격을 쓴다.
@export var guards := false
@export var secondary_note := ""
@export var start_items: Array[StringName] = []
@export var builds: Array[BuildData] = []

@export_group("Model")
@export var model: PackedScene
## 전용 옷까지 붙은 몸. 비우면 모델의 기본 몸을 쓴다.
@export var body: Mesh
## 뼈 이름 -> 크기. 체형을 직업마다 다르게 한다.
@export var build: Dictionary[String, float] = {}
@export var height := 1.0
@export var hidden_nodes: Array[String] = []
## 같은 몸체의 색을 바꿀 때 쓰는 텍스처.
@export var texture: Texture2D
## 모델 부위 -> 크기 배율. 위에서 내려다볼 때 몸을 가리는 모자를 줄인다.
@export var part_scale: Dictionary[String, float] = {}
## 뼈대 이름 -> 항상 붙어 있는 장식.
@export var attachments: Dictionary[String, PackedScene] = {}
@export var right_hand: PackedScene
@export var left_hand: PackedScene
@export var rim_color := Color(0.35, 0.5, 0.8)
@export var idle_anim: StringName = &"Idle"
@export var dodge_anim: StringName = &"m/dodge_roll"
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
## 터치 조작의 보조 버튼 그림.
@export var secondary_icon: Texture2D
@export var skills: Array[SkillData] = []
## 던전 레벨이 오를 때마다 더해지는 능력치.
@export var per_level: Dictionary[StringName, float] = {}


## 이 직업이 모을 수 있는 계열 모두: 직업의 것과 운명의 손.
func lines() -> Array[BuildData]:
	return builds + ([LUCK] as Array[BuildData])
