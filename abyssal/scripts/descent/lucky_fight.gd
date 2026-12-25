class_name LuckyFight
extends Node
## 싸움 하나에 끼어드는 운을 한데 맡는다: 문에 걸린 내기, 도망치는 상자, 운명의 바퀴.
## 무엇이 언제 오는지는 시드와 걸음이 정한다. 둘이 내려가면 방을 연 쪽이 셈하고 결과는 둘이 나눈다.

const CHEST_AFTER := 3.0
const CHEST_AFTER_MAX := 5.0
## 막마다 상자와 바퀴가 한 번씩 올 수 있다. 서로 다른 걸음에 온다.
const CHEST_CHANCE := 0.8
const WHEEL_CHANCE := 0.75
## 상자에서 나오는 혼은 혼의 문의 이만큼이다.
const CHEST_SOULS := 0.8

var stage: DescentStage
var step := 0
var wager: Wager
var chest: RunawayChest
var wheel: FloorWheel
var _chest_in := -1.0
var _rng := RandomNumberGenerator.new()
var _told := []


static func create(host: DescentStage) -> LuckyFight:
	var made := LuckyFight.new()
	made.stage = host
	made.name = "Lucky"
	host.add_child(made)
	return made


func _ready() -> void:
	Events.hit_landed.connect(_on_hit)
	Events.combatant_died.connect(_on_died)


## 이 걸음에 찾아오는 것: 상자, 바퀴, 없음.
static func visitor(number: int, run_seed: int) -> StringName:
	if number <= 1 or DescentPlan.is_lord(number):
		return &""
	var act := DescentPlan.act_of(number)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, "visit", act])
	var first := 2 if act == 0 else 1
	var box := rng.randi_range(first, DescentPlan.FIGHTS)
	var disc := rng.randi_range(first, DescentPlan.FIGHTS - 1)
	if disc >= box:
		disc += 1
	# 첫 막에서는 상자를 반드시 한 번 만난다.
	var boxed := rng.randf() < CHEST_CHANCE or act == 0
	var wheeled := rng.randf() < WHEEL_CHANCE
	var place := DescentPlan.place_of(number)
	return &"chest" if boxed and place == box else &"wheel" if wheeled and place == disc else &""


# --- 싸움의 처음과 끝 ---

func open(plan: DescentPlan, dare: StringName) -> void:
	clear()
	step = plan.number
	_told = []
	_rng.seed = hash([Run.run_seed, "lucky", step])
	if dare and Wager.TABLE.has(dare):
		wager = Wager.open(dare, plan, Coop.is_on())
	if plan.shade:
		return
	match visitor(step, Run.run_seed):
		&"chest":
			_chest_in = _rng.randf_range(CHEST_AFTER, CHEST_AFTER_MAX)
		&"wheel":
			wheel = FloorWheel.lay(stage, _spot(5.0), step, stage.player)
			wheel.wished.connect(_on_wished)
			wheel.landed.connect(_on_landed)
			_teach("wheel", "운명의 바퀴", "그 위에 잠깐 서면 돈다. 여섯 칸의 확률은 모두 같다")


## 싸움이 끝났다. 문의 보상을 몇 배로 받는가: 내기가 없으면 1, 지켰으면 2, 어겼으면 0.
func close() -> int:
	_chest_in = -1.0
	if is_instance_valid(chest):
		chest.hurry()
	if is_instance_valid(wheel):
		wheel.close()
	if wager == null:
		return 1
	var kept := wager.settle()
	Run.stats.wagers = Run.stats.get("wagers", 0) + 1
	Run.stats.wagers_won = Run.stats.get("wagers_won", 0) + int(kept)
	return 2 if kept else 0


## 다음 무대로 떨어진다.
func clear() -> void:
	wager = null
	_chest_in = -1.0
	if is_instance_valid(chest):
		chest.queue_free()
	if is_instance_valid(wheel):
		wheel.queue_free()
	chest = null
	wheel = null


func _physics_process(delta: float) -> void:
	if not stage.in_combat or stage.player.is_dead:
		return
	if wager and not Coop.follows():
		wager.tick(delta)
		_report()
	elif wager and wager.id == &"swift":
		wager.left = maxf(0.0, wager.left - delta)
	if _chest_in > 0.0 and not Coop.follows():
		_chest_in -= delta
		if _chest_in <= 0.0:
			_send_chest()


## 바퀴와 상자가 서는 자리. 두 화면에서 같아야 하므로 시드로만 고른다.
func _spot(gap: float) -> Vector3:
	var cells := stage.arena._spawn_points.filter(func(at: Vector3) -> bool: return not Ground.is_raised(at) and at.length() > 3.5)
	if cells.is_empty():
		cells = stage.arena._spawn_points
	var best: Vector3 = cells[0]
	for i in 12:
		best = cells[_rng.randi() % cells.size()]
		# 막힌 구석이 아니라 둘레가 트인 자리
		if cells.filter(func(at: Vector3) -> bool: return at.distance_to(best) < gap).size() >= 5:
			break
	return best


func _teach(id: String, title: String, line: String) -> void:
	if Profile.has_seen("tip." + id):
		Events.toast.emit(title, {"chest": RunawayChest.TABLE[&"draw"].icon, "wheel": FloorWheel.TABLE[&"stars"].icon}[id], Color(1.0, 0.84, 0.5))
		return
	Profile.see("tip." + id)
	stage.ui.hud.show_banner(title, line)


# --- 내기 ---

## 화면에 띄울 것: [그림, 이름, 셈, 빛깔]. 내기가 없으면 빈 것.
func line() -> Array:
	if wager == null:
		return []
	var tone := Wager.LOST if wager.state == Wager.State.BROKEN else Wager.COLOR
	return [Wager.TABLE[wager.id].icon, Wager.TABLE[wager.id].name, wager.progress(), tone]


func _on_hit(info: DamageInfo, target: Combatant, result: int, dealt: float) -> void:
	if wager == null or wager.id != &"clean" or not stage.in_combat or target != stage.player or result != DamageInfo.Result.HIT or dealt <= 0.0 or info.is_proc:
		return
	if Coop.follows():
		Coop.tell("luck", ["hurt", []])
	else:
		wager.hurt()
		_report()


func _on_died(who: Combatant, _info: DamageInfo) -> void:
	if wager and stage.in_combat and who is Enemy and not Coop.follows():
		wager.fell()
		_report()


## 셈이 바뀌었으면 소리로 알리고, 둘이면 동료에게도 전한다.
func _report() -> void:
	var now := [wager.state, wager.count]
	if now == _told:
		return
	var before: int = _told[0] if _told else Wager.State.OPEN
	_told = now
	if Coop.leads():
		Coop.tell("luck", ["wager", now])
	_cry(before)


func _cry(before: int) -> void:
	if wager.state == before or wager.state == Wager.State.OPEN:
		return
	var kept := wager.state == Wager.State.KEPT
	Sfx.play(&"achievement" if kept else &"deny", -6.0)
	Events.toast.emit("내기를 지켰다" if kept else "내기가 깨졌다", Wager.TABLE[wager.id].icon, Wager.COLOR if kept else Wager.LOST)


# --- 상자 ---

func _send_chest() -> void:
	var at := _spot(5.0)
	var first := _rng.randi() % RunawayChest.FACES.size()
	Coop.tell("luck", ["release", [at, first]])
	_release(at, first, false)


func _release(at: Vector3, first: int, mirrored: bool) -> void:
	chest = RunawayChest.release(stage, stage.arena, at, first, mirrored)
	chest.opened.connect(_on_opened)
	_teach("chest", "도망치는 상자", "다섯 번 때리면 열린다. 마지막 한 대를 때린 순간의 그림을 준다")


func _on_opened(face: StringName) -> void:
	var fate := Run.fortune
	var note := ""
	match face:
		&"souls":
			var amount := roundi(Doors.souls_at(step) * CHEST_SOULS)
			fate.gain(amount)
			note = "혼 +%d" % amount
		&"dice":
			fate.dice += 1
			fate.changed.emit()
			note = "주사위 +1"
		&"luck":
			if fate.luck >= Fate.LUCK_MAX:
				fate.gain(roundi(Doors.souls_at(step) * CHEST_SOULS))
				note = "운이 가득 차 혼이 되었다"
			else:
				fate.luck += 1
				fate.changed.emit()
				note = "운 +1"
		&"draw":
			fate.gift(1)
			note = "공짜 뽑기 1번"
		_:
			note = "꽝.  먼지만 날린다"
	Run.stats.chests = Run.stats.get("chests", 0) + 1
	Events.toast.emit(note, RunawayChest.TABLE[face].icon, RunawayChest.TABLE[face].color)


# --- 바퀴 ---

func _on_wished() -> void:
	if not is_instance_valid(wheel) or wheel.spent or wheel.spinning:
		return
	if Coop.follows():
		Coop.tell("luck", ["wish", []])
		return
	Coop.tell("luck", ["spin", []])
	wheel.spin()


func _on_landed(slot: StringName) -> void:
	var got: Dictionary = FloorWheel.TABLE[slot]
	Run.stats.wheels = Run.stats.get("wheels", 0) + 1
	Events.toast.emit("%s   %s" % [got.name, got.text], got.icon, got.color)
	var player := stage.player
	if player.is_dead:
		return
	var foes := stage.arena.members().filter(func(e: Enemy) -> bool: return not e.is_dead)
	match slot:
		&"frost":
			if not Coop.follows():
				for foe: Enemy in foes:
					freeze(foe, FloorWheel.FROST)
		&"souls":
			Run.fortune.gain(roundi(Doors.souls_at(step) * FloorWheel.SOULS))
		&"guest":
			if not Coop.follows() and stage.in_combat:
				_invite()
		&"stars":
			for foe: Enemy in foes:
				FallingStar.fall(player, foe.global_position, &"")
		&"cup":
			player.heal(player.max_health * FloorWheel.CUP)
			Vfx.explosion(player.global_position, 1.4, got.color)
		&"blood":
			player.add_buff(&"wheel_blood", got.name, FloorWheel.BUFF, {&"attack_pct": FloorWheel.ANGER, &"resist": -FloorWheel.ANGER})


## 냉기에 강한 적도 잠깐은 멎는다. 바퀴가 멈춘 것은 바퀴의 뜻이다.
static func freeze(foe: Enemy, seconds: float) -> void:
	var held := foe.statuses
	if not held.immune_to_chill and not held.resists_control:
		held.chill = 1.0
		held.frozen = true
		held._refresh()
	held.hold(seconds)


func _invite() -> void:
	var elites := WavePlan.monsters(stage.region.id, EnemyData.Rank.ELITE, EnemyData.Rank.ELITE)
	if elites.is_empty():
		elites = WavePlan.monsters(&"", EnemyData.Rank.ELITE, EnemyData.Rank.ELITE)
	stage.arena.join(elites[_rng.randi() % elites.size()], _spot(4.0))


# --- 협동 ---

## 동료가 알려 온 소식. 방을 연 쪽만 셈하고, 다른 쪽은 그대로 비춘다.
func hear(what: String, args: Array) -> void:
	match what:
		"hurt":
			if wager and Coop.leads():
				wager.hurt()
				_report()
		"wager":
			if wager and Coop.follows():
				var before := wager.state
				wager.mirror(args[0], args[1])
				_cry(before)
		"release":
			if Coop.follows() and not is_instance_valid(chest):
				_release(args[0], args[1], true)
		"chest":
			if Coop.follows() and is_instance_valid(chest):
				chest.mirror(args[0], args[1], args[2])
		"tap":
			if Coop.leads() and is_instance_valid(chest) and RunawayChest.TABLE.has(StringName(args[0])):
				chest.tap(StringName(args[0]))
		"tapped":
			if Coop.follows() and is_instance_valid(chest):
				chest.mirror_tap(args[0])
		"opened":
			if Coop.follows() and is_instance_valid(chest) and RunawayChest.TABLE.has(StringName(args[0])):
				chest.open(StringName(args[0]))
		"left":
			if Coop.follows() and is_instance_valid(chest):
				chest.leave()
		"wish":
			if Coop.leads():
				_on_wished()
		"spin":
			if Coop.follows() and is_instance_valid(wheel):
				wheel.spin()


## 혼자 남았다. 비추던 상자를 넘겨받는다.
func adopt() -> void:
	if is_instance_valid(chest):
		chest.followed = false
