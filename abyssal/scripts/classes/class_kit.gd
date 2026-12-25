class_name ClassKit
extends Node
## 직업 모듈의 공통 틀: 고유 자원 하나와, 전투 사건에 반응하는 훅들.
## 직업별 규칙은 scripts/classes/kits/ 의 하위 클래스에만 둔다.

signal changed()

var player: Player
var data: ClassData
var value := 0.0
var maximum := 100.0


func setup(owner_player: Player) -> void:
	player = owner_player
	data = player.class_data
	maximum = data.power_max
	value = start_value()


# --- 자원 ---

func start_value() -> float:
	return 0.0


func gain(amount: float) -> void:
	value = clampf(value + amount * (1.0 + player.stat(&"resource")), 0.0, maximum)
	changed.emit()


func spend(amount: float) -> void:
	value = maxf(0.0, value - amount)
	changed.emit()


func can_pay(amount: float) -> bool:
	return value >= amount


## 보유한 능력의 중첩 수.
func fx(effect: StringName) -> int:
	return player.effects.get(effect, 0)


## 두 계열을 섞은 융합 시너지가 깨어났는가.
func fused(id: StringName) -> bool:
	return player.fusions.has(id)


## HUD 자원 막대 옆에 띄우는 짧은 상태.
func status_text() -> String:
	return ""


# --- 보조 공격 (방어 직업은 방어 중 좌클릭, 나머지는 우클릭) ---

## 지금 쓸 수 있으면 자원을 소모하고 실제로 쓸 공격을 돌려준다. 못 쓰면 null.
func begin_secondary() -> AttackData:
	return data.secondary


func can_secondary() -> bool:
	return true


func on_secondary(_attack: AttackData) -> void:
	pass


# --- 배율 ---

func damage_multiplier() -> float:
	return 1.0


## 때린 상대에 따라 피해를 줄인다.
func soften(dealt: float, _info: DamageInfo) -> float:
	return dealt


func taken_multiplier() -> float:
	return 1.0


func haste_bonus() -> float:
	return 0.0


func dodge_cost_multiplier() -> float:
	return 1.0


# --- 사건 ---

func tick(_dt: float) -> void:
	pass


## 지키는 동료가 맞을 공격을 대신 막았을 때.
func on_covered(_ally: Combatant) -> void:
	pass


func modify_hit(_info: DamageInfo, _target: Combatant) -> void:
	pass


## 내 타격이 실제로 맞은 뒤. 부가 피해(info.is_proc)도 들어온다.
func on_hit(_info: DamageInfo, _target: Combatant, _dealt: float) -> void:
	pass


func on_kill(_who: Enemy, _info: DamageInfo) -> void:
	pass


## 부린 늑대가 물었을 때.
func on_bite(_target: Combatant) -> void:
	pass


func on_hurt(_info: DamageInfo) -> void:
	pass


func on_guarded(_info: DamageInfo, _perfect: bool) -> void:
	pass


func on_dodge(_from: Vector3) -> void:
	pass


## 회피 무적으로 공격을 흘려냈을 때. 회피 한 번에 최대 한 번.
func on_evade(_info: DamageInfo) -> void:
	pass


func on_swing(_attack: AttackData, _finisher: bool) -> void:
	pass


## 투사체가 만들어진 직후 성질을 바꾼다.
func on_projectile(_shot: Projectile, _attack: AttackData) -> void:
	pass


## 전용 모델이 없는 투사체의 모습.
func paint_shot(shot: Projectile, attack: AttackData) -> void:
	shot.make_orb(attack.trail_color, attack.projectile_radius * 0.75)


## 스킬 공격을 쓰기 직전에 변형한다. attack은 복사본이므로 마음대로 바꿔도 된다.
func tune_skill(_skill: SkillData, _attack: AttackData) -> void:
	pass


func on_skill(_skill: SkillData) -> void:
	pass


## 종류가 KIT인 스킬이 나가는 순간.
func cast(_skill: SkillData, _attack: AttackData) -> void:
	pass


func on_overheal(_amount: float) -> void:
	pass


func on_heal(_amount: float) -> void:
	pass


func on_shield_broken() -> void:
	pass


## 스킬 대가로 체력을 냈을 때. 실제로 낸 만큼.
func on_pay(_amount: float) -> void:
	pass


## 치명적인 피해를 버텼으면 true.
func cheat_death() -> bool:
	return false


## 레벨과 무관하게 미리 해금되는 스킬.
func unlocks(_skill: SkillData) -> bool:
	return false


func guard_cost_multiplier() -> float:
	return 1.0


func leech_multiplier() -> float:
	return 1.0


## 기본 사격을 쏘기 직전에 변형한다.
func shape_shot(attack: AttackData) -> AttackData:
	return attack


# --- 공용 도구 ---

func enemies_near(center: Vector3, radius: float) -> Array[Combatant]:
	return MeleeQuery.targets_in_circle(player.get_world_3d(), center, radius, MeleeQuery.ENEMY)


## by는 이 피해를 낸 증강이나 융합 (CardBook의 이름).
func blast(by: StringName, center: Vector3, radius: float, ratio: float, color: Color, element := AttackData.Element.NONE, power := 0.0) -> void:
	player.boon_effects.blast.call_deferred(center, radius, ratio, color, element, power, 20.0, by)


## 스킬의 남은 대기시간을 줄인다.
func refund(skill_id: StringName, seconds: float) -> void:
	for i in data.skills.size():
		if data.skills[i].id == skill_id:
			player.cooldowns[i] = maxf(0.0, player.cooldowns[i] - seconds)
