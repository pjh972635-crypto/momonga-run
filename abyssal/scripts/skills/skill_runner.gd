class_name SkillRunner
## 스킬이 발동하는 순간의 처리. 근접/돌진 판정은 Player가, 나머지는 여기서 만든다.

const GROUND_SNAP := 2.6


static func release(player: Player, skill: SkillData, attack: AttackData) -> void:
	match skill.kind:
		SkillData.Kind.SLAM:
			slam(player, attack)
		SkillData.Kind.WARCRY:
			player.warcry_left = skill.magnitude
			player.heal(player.max_health * Player.WARCRY_HEAL)
			_burst(player, attack)
		SkillData.Kind.SHOOT:
			shoot(player, attack)
		SkillData.Kind.CHAIN:
			_chain(player, skill, attack)
		SkillData.Kind.GROUND:
			_bombard(player, skill, attack)
		SkillData.Kind.ZONE:
			var at := player.global_position if attack.aoe_on_self else ground_point(player, attack)
			var zone := SkillZone.place(player, skill, attack, at)
			if skill.heal_ratio > 0.0:
				player.kit.set(&"zone", zone)
		SkillData.Kind.BUFF:
			if skill.health_cost > 0.0:
				player.pay_health(player.max_health * skill.health_cost)
			player.add_buff(skill.id, skill.display_name, skill.magnitude, skill.buff_mods)
			_burst(player, attack)
		SkillData.Kind.HEAL:
			player.heal(player.max_health * skill.heal_ratio)
			player.add_buff(skill.id, skill.display_name, skill.magnitude, skill.buff_mods, skill.heal_ratio * 0.1)
			_burst(player, attack)
		SkillData.Kind.DECOY:
			Decoy.spawn(player, player.global_position, skill.magnitude)
			player.add_buff(skill.id, skill.display_name, skill.magnitude, skill.buff_mods)
		SkillData.Kind.TRAP:
			SnareTrap.place(player, attack, ground_point(player, attack))
		SkillData.Kind.SUMMON:
			_summon(player, skill, attack)
		SkillData.Kind.KIT:
			player.kit.cast(skill, attack)
		_:
			Vfx.slash(player.visual, attack, attack.reach + 0.2)


static func _burst(player: Player, attack: AttackData) -> void:
	player.visual.flash(attack.trail_color, 0.9)
	Vfx.explosion(player.global_position, 2.0, attack.trail_color)


## 앞쪽(또는 자기 발밑) 원형 충격.
static func slam(player: Player, attack: AttackData) -> void:
	if attack.aoe_radius <= 0.0:
		return # 판정을 직업 모듈이 직접 낸다.
	var center := player.global_position + (Vector3.ZERO if attack.aoe_on_self else player.forward() * 1.4)
	Vfx.explosion(center, attack.aoe_radius, attack.trail_color)
	Events.camera_shake.emit(attack.shake)
	for target in MeleeQuery.targets_in_circle(player.get_world_3d(), center, attack.aoe_radius, MeleeQuery.ENEMY):
		target.receive_hit(DamageInfo.from_attack(attack, player, target.global_position))


static func shoot(player: Player, attack: AttackData) -> void:
	for i in attack.projectile_count:
		var angle := 0.0
		if attack.projectile_count > 1:
			angle = deg_to_rad(attack.spread_deg) * (float(i) / (attack.projectile_count - 1) - 0.5)
		var shot := Projectile.launch(player.get_parent(), player, attack, attack.projectile_model, player.forward().rotated(Vector3.UP, angle), MeleeQuery.ENEMY)
		if attack.projectile_model == null:
			player.kit.paint_shot(shot, attack)
		player.kit.on_projectile(shot, attack)


static func _chain(player: Player, skill: SkillData, attack: AttackData) -> void:
	var first := _nearest_to_aim(player, attack.max_range)
	if first == null:
		var tip := player.global_position + player.forward() * 5.0
		Vfx.lightning(player.global_position + Vector3.UP * 1.2, tip + Vector3.UP * 0.3)
		return
	var bonus: int = player.kit.call(&"chain_bonus") if player.kit.has_method(&"chain_bonus") else 0
	player.boon_effects.arc_from(player.global_position, first, int(skill.magnitude) + bonus, attack.damage_mult, &"skill")


static func _bombard(player: Player, skill: SkillData, attack: AttackData) -> void:
	var first := ground_point(player, attack)
	var foes := MeleeQuery.targets_in_circle(player.get_world_3d(), first, 9.0, MeleeQuery.ENEMY)
	foes.sort_custom(func(a: Combatant, b: Combatant) -> bool:
		return a.global_position.distance_squared_to(first) < b.global_position.distance_squared_to(first))
	for i in attack.aoe_count:
		var spot := first
		if i > 0:
			# 여러 발이면 주변 적을 차례로 노린다.
			spot = foes[i % foes.size()].global_position if foes else first + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / attack.aoe_count) * attack.aoe_spread
		GroundBlast.place(player.get_parent(), player, attack, spot * Vector3(1, 0, 1), skill.magnitude + attack.aoe_interval * i, MeleeQuery.ENEMY, attack.trail_color)


static func _summon(player: Player, skill: SkillData, attack: AttackData) -> void:
	for old: Node in player.get_tree().get_nodes_in_group(&"companions"):
		old.queue_free()
	var pack := player.kit.fx(&"ra_pack")
	attack.damage_mult *= 1.0 + 0.5 * pack
	for i in 1 + player.kit.fx(&"ra_alpha"):
		SpiritWolf.summon(player, attack, skill.magnitude * (1.0 + 0.3 * pack), 1.0 if i % 2 == 0 else -1.0)


## 조준 지점. 사거리로 자르고 가까운 적이 있으면 그 발밑으로 맞춘다. 벽 너머는 노릴 수 없다.
static func ground_point(player: Player, attack: AttackData) -> Vector3:
	var here := player.global_position
	var offset := ((player.input.aim_point - here) * Vector3(1, 0, 1)).limit_length(attack.max_range)
	var point := here + offset
	var best := GROUND_SNAP
	var snapped_point := point
	for target in MeleeQuery.targets_in_circle(player.get_world_3d(), point, GROUND_SNAP, MeleeQuery.ENEMY):
		var gap := target.global_position.distance_to(point)
		if gap < best:
			best = gap
			snapped_point = target.global_position + target.velocity * 0.2
	point = snapped_point * Vector3(1, 0, 1)
	return point if MeleeQuery.has_line_of_sight(player.get_world_3d(), here, point) else here + player.forward() * 1.2


static func _nearest_to_aim(player: Player, reach: float) -> Combatant:
	var best: Combatant = null
	var best_score := INF
	for target in MeleeQuery.targets_in_circle(player.get_world_3d(), player.global_position, reach, MeleeQuery.ENEMY):
		if not MeleeQuery.has_line_of_sight(player.get_world_3d(), player.global_position, target.global_position):
			continue
		var score := target.global_position.distance_to(player.input.aim_point * Vector3(1, 0, 1))
		if score < best_score:
			best_score = score
			best = target
	return best
