class_name AttackData
extends Resource
## 공격 하나의 데이터. 플레이어 콤보와 몬스터 패턴이 같은 규격을 쓴다.
## anim_hit_time은 원본 애니메이션에서 무기가 가장 빠른 시점이고,
## windup은 게임상의 타격 시점이다. 재생 속도는 두 값에서 자동 계산되므로
## 밸런스를 바꿔도 모션과 판정이 어긋나지 않는다.

## BEAM은 active 동안 arc_deg만큼 회전하며 쓸고, special_count개를 같은 간격으로 쏜다.
enum Kind { MELEE, PROJECTILE, GROUND_AOE, BEAM }
enum Element { NONE, FIRE, ICE, LIGHTNING, HOLY, BLEED, POISON, CORROSION }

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
@export var element := Element.NONE
## 상태이상의 세기. 화상/냉기는 1.0이 기준, 출혈은 중첩 수.
@export var status_power := 0.0

@export_group("Shape")
@export var reach := 2.4
@export_range(5, 360) var arc_deg := 120.0
@export var lunge := 0.6
@export var projectile_speed := 13.0
@export var projectile_count := 1
@export var spread_deg := 0.0
## 투사체 모델. 없으면 trail_color의 빛나는 구체.
@export var projectile_model: PackedScene
@export var projectile_radius := 0.35
## 이만큼의 적을 더 뚫고 지나간다.
@export var pierce := 0
## 0보다 크면 명중 지점에서 폭발한다.
@export var explode_radius := 0.0
## 공격 중 이동할 수 있는 속도 비율.
@export var move_factor := 0.0
@export var aoe_radius := 2.0
@export var aoe_count := 1
## 두 번째 장판부터 대상 주변 이 반경 안에 흩어진다.
@export var aoe_spread := 0.0
@export var aoe_interval := 0.0
@export var aoe_on_self := false
## 터진 자리에 남는 장판의 종류(LingerZone.KINDS)와 시간.
@export var linger: StringName
@export var linger_time := 4.0

@export_group("AI")
@export var min_range := 0.0
@export var max_range := 2.2
@export var weight := 1.0
@export var super_armor := false
@export var min_phase := 0
## 끝나면 곧바로 이어지는 공격.
@export var follow_up: AttackData
@export var turn_speed := 4.0

## 공격에 얹는 특수 능력. AttackPowers가 해석한다.
@export var special: StringName
## 준비 동작이 푸르게 빛난다. 그동안 앞에서 스킬이나 우클릭으로 맞받아치면 무너진다.
@export var counterable := false
@export var special_count := 0

@export_group("Feedback")
@export var hitstop := 0.05
@export var shake := 0.15
@export var trail_color := Color(0.75, 0.87, 1.0)
## 장판과 예고의 색.
@export var blast_color := Color(0.75, 0.2, 1.0)
@export var trail_flip := false
@export var trail_tilt := 0.0
@export var swing_sound: StringName = &"swing"
@export var release_sound: StringName = &""


func total_time() -> float:
	return windup + active + recovery
