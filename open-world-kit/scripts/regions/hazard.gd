class_name Hazard
## 환경 장치가 주는 피해와 밀기. 시전자가 없으므로 플레이어와 적 모두에게 통한다.

## 적은 자기 최대 체력의 이만큼을 잃는다. 장치로 적을 유인하면 이득이 되게 한다.
const ENEMY_RATIO := 0.14
const ELITE_RATIO := 0.045
const BOSS_RATIO := 0.012


static func info(target: Combatant, player_ratio: float, from: Vector3, knockback := 5.0, element := AttackData.Element.NONE, power := 0.0) -> DamageInfo:
	var hit := DamageInfo.new()
	hit.kind = DamageInfo.Kind.AREA
	hit.is_proc = true
	hit.blockable = false
	var ratio := player_ratio * float(Run.rules().attack)
	if target is Enemy:
		ratio = ENEMY_RATIO
		if target.data.rank >= EnemyData.Rank.BOSS:
			ratio = BOSS_RATIO
		elif target.data.rank >= EnemyData.Rank.ELITE:
			ratio = ELITE_RATIO
	# 방어력과 상관없이 정해진 비율이 들어가도록 되돌려 곱한다.
	hit.amount = target.max_health * ratio * (100.0 + target.defense) / 100.0
	var away := (target.global_position - from) * Vector3(1, 0, 1)
	hit.direction = away.normalized() if away.length() > 0.05 else Vector3.FORWARD
	hit.hit_position = target.global_position + Vector3.UP
	hit.knockback = knockback
	hit.poise_damage = 22.0
	hit.shake = 0.25
	hit.element = element
	hit.status_power = power
	return hit


static func blast(host: Node3D, center: Vector3, radius: float, player_ratio: float, color: Color, knockback := 5.0, element := AttackData.Element.NONE, power := 0.0) -> void:
	Vfx.explosion(center, radius, color)
	for target in MeleeQuery.targets_in_circle(host.get_world_3d(), center, radius, MeleeQuery.PLAYER | MeleeQuery.ENEMY):
		target.receive_hit(info(target, player_ratio, center, knockback, element, power))
