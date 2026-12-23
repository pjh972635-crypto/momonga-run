class_name AttackData
extends Resource
## 공격 하나의 데이터. 플레이어 콤보와 몬스터 패턴이 같은 규격을 쓴다.
## anim_hit_time은 원본 애니메이션에서 무기가 가장 빠른 시점이고,
## windup은 게임상의 타격 시점이다. 재생 속도는 두 값에서 자동 계산되므로
## 밸런스를 바꿔도 모션과 판정이 어긋나지 않는다.

enum Kind { MELEE, PROJECTILE, GROUND_AOE }

@export var id: StringName
@export var kind := Kind.MELEE

@export_group("Animation")
@export var anim: StringName
@export var anim_hit_time := 0.3
## 0이면 끝까지 재생.
@export var anim_end_time := 0.0

@export_group("Timing")
@export var windup := 0.15
@export var active := 0.08
## active 동안 같은 대상을 다시 때리는 횟수.
@export var hits := 1
@export var recovery := 0.3
## 타격 이후 이 시간이 지나면 다음 행동으로 캔슬 가능.
@export var cancel_after := 0.12
@export var cooldown := 0.0

@export_group("Damage")
@export var damage_mult := 1.0
@export var knockback := 3.0
@export var poise_damage := 10.0
@export var breaks_armor := false
@export var blockable := true
@export var stamina_cost := 0.0

@export_group("Shape")
@export var reach := 2.4
@export_range(5, 360) var arc_deg := 120.0
@export var lunge := 0.6
@export var projectile_speed := 13.0
@export var projectile_count := 1
@export var spread_deg := 0.0
@export var aoe_radius := 2.0
@export var aoe_count := 1
## 두 번째 장판부터 대상 주변 이 반경 안에 흩어진다.
@export var aoe_spread := 0.0
@export var aoe_interval := 0.0
@export var aoe_on_self := false

@export_group("AI")
@export var min_range := 0.0
@export var max_range := 2.2
@export var weight := 1.0
@export var super_armor := false
@export var min_phase := 0
## 끝나면 곧바로 이어지는 공격.
@export var follow_up: AttackData
@export var turn_speed := 4.0

@export_group("Feedback")
@export var hitstop := 0.05
@export var shake := 0.15
@export var trail_color := Color(0.75, 0.87, 1.0)
@export var trail_flip := false
@export var trail_tilt := 0.0
@export var swing_sound: StringName = &"swing"
@export var release_sound: StringName = &""


func total_time() -> float:
	return windup + active + recovery
