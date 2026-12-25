class_name LegendEffects
extends Node
## 직업을 가리지 않는 전설 가운데 5.8.0에서 더한 것. 저마다 눈에 보이는 것을 하나씩 데리고 온다.

## 이 몫 아래로 내려간 적은 맞는 순간 쓰러진다.
const AXE_LINE := 0.15
const AXE_LINE_BIG := 0.05
## 베었는데도 서 있는 적은 이만큼 뒤에 다시 벤다 (프레임).
const AXE_AGAIN := 30
const DEBT := 0.4
const DEBT_TIME := 3.0
const DEBT_REACH := 3.0
const DOOR_WAIT := 8.0
const GOLD_STEP := 100
const GOLD := 0.02
const GOLD_MAX := 20
const BONES := 3
const BONE_POWER := 0.6
const BONE_REACH := 9.0
const BLOOD := 0.02
const STAR_REACH := 10.0

var player: Player
## 잠긴 문이 다시 잠기기까지 남은 시간.
var door_wait := 0.0

var _lights: LostLights
var _plates: MeshInstance3D
## 적의 번호 -> [적, 밀린 몫, 남은 시간]
var _debts: Dictionary[int, Array] = {}
## 베기로 한 적과 그때의 프레임
var _doomed: Dictionary[int, int] = {}


func _ready() -> void:
	player = get_parent()
	Events.hit_landed.connect(_on_hit)
	Events.combatant_died.connect(_on_death)


func fx(effect: StringName) -> int:
	return player.effects.get(effect, 0)


func _physics_process(delta: float) -> void:
	if player.is_dead:
		return
	if fx(&"l_lights") and not is_instance_valid(_lights):
		_lights = LostLights.light(player)
	elif is_instance_valid(_lights) and not fx(&"l_lights"):
		_lights.queue_free()
	_keep_door(delta)
	for id: int in _debts.keys():
		var debt: Array = _debts[id]
		debt[2] -= delta
		if not is_instance_valid(debt[0]) or debt[0].is_dead:
			_debts.erase(id)
		elif debt[2] <= 0.0:
			_debts.erase(id)
			_collect(debt[0], debt[1])


# --- 잠긴 문 ---

func _keep_door(delta: float) -> void:
	door_wait = maxf(0.0, door_wait - delta)
	var shut := fx(&"l_door") > 0 and door_wait <= 0.0
	if shut and _plates == null:
		_plates = RegionProps.node(RegionProps.PREFIX + "c_door", 1.0, 0.35)
		_plates.material_override = RegionProps.material(0.35, true)
		_plates.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		player.add_child(_plates)
	if _plates:
		_plates.visible = shut
		_plates.position.y = 1.0 + player.lift
		_plates.rotation.y += delta * 1.3


## 맞은 공격 하나를 통째로 막는다.
func absorb(dealt: float, info: DamageInfo) -> float:
	if not fx(&"l_door") or door_wait > 0.0 or dealt < 1.0:
		return dealt
	door_wait = DOOR_WAIT
	info.poise_damage = 0.0
	info.knockback *= 0.3
	Vfx.shatter(player.global_position + Vector3.UP * player.lift, Color(0.55, 0.68, 0.85), 14)
	Sfx.play(&"block", -2.0)
	return 0.0


# --- 배율과 회복 ---

func damage_multiplier() -> float:
	if not fx(&"l_gold") or not Run.active or player.echo:
		return 1.0
	return 1.0 + GOLD * _heaps()


func _heaps() -> int:
	return mini(Run.gold / GOLD_STEP, GOLD_MAX)


## 가득 찬 몸에서 넘친 회복.
func on_overheal(amount: float) -> void:
	if fx(&"l_blood") and player.health >= player.max_health:
		player.add_shield(amount)


# --- 사건 ---

func on_skill() -> void:
	if not fx(&"l_star") or player.is_dead:
		return
	var foes := _around(player.global_position, STAR_REACH)
	if foes:
		FallingStar.fall(player, foes[0].global_position)


## 가까운 적부터.
func _around(at: Vector3, reach: float) -> Array[Combatant]:
	var foes := MeleeQuery.targets_in_circle(player.get_world_3d(), at, reach, MeleeQuery.ENEMY)
	foes.sort_custom(func(a: Combatant, b: Combatant) -> bool: return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
	return foes


func _on_hit(info: DamageInfo, target: Combatant, result: int, dealt: float) -> void:
	if info.source != player or result != DamageInfo.Result.HIT or target is not Enemy or player.echo:
		return
	if fx(&"l_axe") and _is_doomed(target):
		_doomed[target.get_instance_id()] = Engine.get_physics_frames()
		_behead.call_deferred(target)
	if info.is_proc:
		return
	if fx(&"l_debt") and not target.is_dead:
		var id := target.get_instance_id()
		if not _debts.has(id):
			_debts[id] = [target, 0.0, DEBT_TIME]
			FoeMark.put(target, "c_debt", _mark_size.bind(id))
		_debts[id][1] += info.amount * DEBT
	if fx(&"l_blood"):
		player.heal(minf(dealt * BLOOD, player.max_health * Player.LEECH_CAP))


func _mark_size(id: int) -> float:
	return clampf(0.7 + 0.35 * _debts[id][1] / maxf(player.attack_power, 1.0), 0.7, 1.7) if _debts.has(id) else 0.0


func _is_doomed(target: Combatant) -> bool:
	if target.is_dead or target.is_structure:
		return false
	# 비친 적은 저쪽이 알려 줄 때까지 죽지 않는다. 표를 바로 지우면 같은 순간에 끝없이 다시 벤다.
	if Engine.get_physics_frames() - int(_doomed.get(target.get_instance_id(), -AXE_AGAIN)) < AXE_AGAIN:
		return false
	return target.health / target.max_health < (AXE_LINE_BIG if target.data.rank >= EnemyData.Rank.ELITE else AXE_LINE)


func _behead(target: Combatant) -> void:
	if not is_instance_valid(target) or target.is_dead:
		return
	var side := (target.global_position - player.global_position).slide(Vector3.UP).normalized().rotated(Vector3.UP, PI * 0.5)
	Vfx.ink_cut(player.get_parent(), target.global_position - side * 1.9, target.global_position + side * 1.9)
	Sfx.play(&"hit_heavy", -4.0)
	_smite(target, (target.health + 5.0) * 1.6 * (100.0 + maxf(target.defense, 0.0)) / 100.0, "집행", &"l_axe")


## 다른 증강을 부르지 않는 한 방. amount는 배율을 다 셈한 값이다.
func _smite(target: Combatant, amount: float, label: String, by: StringName) -> void:
	var info := DamageInfo.new()
	info.source = player
	info.is_proc = true
	info.kind = DamageInfo.Kind.AREA
	info.amount = amount
	info.direction = (target.global_position - player.global_position).slide(Vector3.UP).normalized()
	info.hit_position = target.global_position + Vector3.UP
	info.knockback = 3.0
	info.poise_damage = 25.0
	info.label = label
	info.by = by
	target.receive_hit(info)


func _collect(target: Combatant, owed: float) -> void:
	Vfx.shatter(target.global_position, CardProps.DEBT, 8)
	Sfx.play(&"hit_heavy", -7.0)
	_smite(target, owed, "밀린 셈", &"l_debt")


func _on_death(who: Combatant, info: DamageInfo) -> void:
	if who is not Enemy:
		return
	var id := who.get_instance_id()
	_doomed.erase(id)
	if _debts.has(id):
		# 받을 이가 없어진 몫은 주위의 적이 나눠 낸다.
		var owed: float = _debts[id][1]
		_debts.erase(id)
		_spill.call_deferred(who.global_position, owed)
	if info.source == player and fx(&"l_bones") and not player.is_dead:
		_scatter.call_deferred(who.global_position)


func _spill(at: Vector3, owed: float) -> void:
	if not is_inside_tree() or player.is_dead or owed <= 0.0:
		return
	Vfx.explosion(at, DEBT_REACH, CardProps.DEBT)
	Sfx.play(&"explosion", -9.0)
	for foe in _around(at, DEBT_REACH):
		_smite(foe, owed, "밀린 셈", &"l_debt")


func _scatter(at: Vector3) -> void:
	if not is_inside_tree() or player.is_dead:
		return
	var foes := _around(at, BONE_REACH).filter(func(foe: Combatant) -> bool: return not foe.is_dead)
	if foes.is_empty():
		return
	for i in BONES:
		Soul.fly(player, at, foes[i % foes.size()], BONE_POWER, "c_bone")


## 화면 왼쪽 아래의 상태 칸.
func status() -> Array:
	var list := []
	if fx(&"l_door"):
		list.append([Database.boon(&"l_door").icon, Color(0.65, 0.8, 1.0) if door_wait <= 0.0 else UiStyle.TEXT_DIM, -1.0 if door_wait <= 0.0 else door_wait, "잠김"])
	if fx(&"l_gold") and Run.active and _heaps() > 0:
		list.append([Database.boon(&"l_gold").icon, Color(1.0, 0.8, 0.35), -1.0, "+%d%%" % roundi(GOLD * _heaps() * 100.0)])
	return list
