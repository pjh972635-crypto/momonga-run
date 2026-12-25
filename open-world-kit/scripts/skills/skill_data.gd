class_name SkillData
extends Resource
## 액티브 스킬. 판정과 모션은 AttackData를 재사용한다.

## STRIKE 근접, CHARGE 돌진, SLAM 내려찍기, WARCRY 함성, SHOOT 투사체, CHAIN 연쇄,
## GROUND 지점 폭격, ZONE 지속 장판, BUFF 강화, HEAL 회복, DECOY 분신, TRAP 덫, SUMMON 소환,
## KIT 직업 모듈의 cast()가 직접 처리
enum Kind { STRIKE, CHARGE, SLAM, WARCRY, SHOOT, CHAIN, GROUND, ZONE, BUFF, HEAL, DECOY, TRAP, SUMMON, KIT }

@export var id: StringName
@export var display_name := ""
@export_multiline var description := ""
@export var icon: Texture2D
@export var kind := Kind.STRIKE
@export var cooldown := 6.0
@export var stamina_cost := 20.0
## 직업 고유 자원 소모량.
@export var resource_cost := 0.0
## 던전 안에서 이 레벨이 되면 쓸 수 있다.
@export var unlock_level := 1
@export var attack: AttackData
## 돌진 거리, 지속시간, 연쇄 수, 회복 비율 등 종류별 주 수치.
@export var magnitude := 0.0
## 최대 체력 대비 소모 비율.
@export var health_cost := 0.0
## 돌진이 적을 통과하는가.
@export var pass_through := false
@export var buff_mods: Dictionary[StringName, float] = {}
## 최대 체력 대비 회복 비율 (HEAL은 즉시, ZONE은 초당).
@export var heal_ratio := 0.0

const RANK_POWER := 0.25
const RANK_COOLDOWN := 0.08


## 강화 단계가 반영된 공격. 원본 리소스는 바꾸지 않는다.
func scaled_attack(rank: int) -> AttackData:
	if rank <= 0:
		return attack
	var copy: AttackData = attack.duplicate()
	copy.damage_mult *= 1.0 + RANK_POWER * rank
	return copy


func scaled_cooldown(rank: int) -> float:
	return cooldown * (1.0 - RANK_COOLDOWN * rank)
