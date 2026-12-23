class_name SkillData
extends Resource
## 액티브 스킬. 판정과 모션은 AttackData를 재사용한다.

enum Kind { STRIKE, CHARGE, SLAM, WARCRY }

@export var id: StringName
@export var display_name := ""
@export_multiline var description := ""
@export var icon: Texture2D
@export var kind := Kind.STRIKE
@export var cooldown := 6.0
@export var stamina_cost := 20.0
## 던전 안에서 이 레벨이 되면 쓸 수 있다.
@export var unlock_level := 1
@export var attack: AttackData
## 돌진 거리 또는 강화 지속시간.
@export var magnitude := 0.0
