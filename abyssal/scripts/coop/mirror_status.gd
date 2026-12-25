class_name MirrorStatus
extends StatusEffects
## 비친 적의 상태이상. 여기서 건 것은 바로 보이고, 방을 연 쪽에 알려 진짜로 걸게 한다.
## 지속 피해는 방을 연 쪽만 셈한다.

## 알릴 수 있는 것. 참이면 첫 인자가 건 이다.
const SHARED := {"burn": true, "poison": true, "bleed": true, "corrode": false, "add_chill": false, "hold": false, "clear_chill": false, "consume_burn": false, "consume_bleed": false}

var _quiet := 0


func _tell(what: String, args: Array) -> void:
	if _quiet == 0:
		Coop.relay("ail", [(_owner as Enemy).net_id, what, args])


## 타격에 딸린 것은 타격과 함께 알려진다.
func apply(info: DamageInfo) -> void:
	_quiet += 1
	super(info)
	_quiet -= 1


func burn(source: Combatant, dps: float, seconds: float) -> void:
	if _is_shadow(source):
		return
	_tell("burn", [dps, seconds])
	super(source, dps, seconds)


func poison(source: Combatant, stacks: int) -> void:
	if _is_shadow(source):
		return
	_tell("poison", [stacks])
	super(source, stacks)


func bleed(source: Combatant, stacks: int) -> void:
	if _is_shadow(source):
		return
	_tell("bleed", [stacks])
	super(source, stacks)


func corrode(stacks: int) -> void:
	_tell("corrode", [stacks])
	super(stacks)


func add_chill(amount: float) -> void:
	_tell("add_chill", [amount])
	_quiet += 1
	super(amount)
	_quiet -= 1


func hold(seconds: float) -> void:
	_tell("hold", [seconds])
	super(seconds)


func clear_chill() -> void:
	_tell("clear_chill", [])
	super()


func consume_burn() -> float:
	_tell("consume_burn", [])
	return super()


func consume_bleed() -> float:
	_tell("consume_bleed", [])
	return super()


func advance(dt: float) -> float:
	_quiet += 1
	super(dt)
	_quiet -= 1
	return 0.0


## 방을 연 쪽이 알려 준 대로 맞춘다. news는 Coop._send_foes가 적은 차례다.
func mirror(news: PackedFloat32Array) -> void:
	chill = news[7]
	burn_left = news[8]
	poison_stacks = int(news[9])
	poison_left = 1.0 if poison_stacks else 0.0
	corrosion = int(news[10])
	corrosion_left = 1.0 if corrosion else 0.0
	bleed_stacks = int(news[11])
	bleed_left = 1.0 if bleed_stacks else 0.0
	var caught := held_left <= 0.0 and news[12] > 0.05
	held_left = news[12]
	frozen = news[13] > 0.5
	if caught:
		_owner.on_held()
	_refresh()


## 혼자 남아 적을 넘겨받을 때, 평범한 상태이상으로 되돌린다.
func inherit() -> StatusEffects:
	var plain := StatusEffects.new(_owner)
	for key in ["burn_dps", "burn_left", "bleed_stacks", "bleed_dps", "bleed_left", "chill", "poison_stacks", "poison_dps", "poison_left", "corrosion", "corrosion_left", "immunities", "held_left", "frozen", "resists_control", "immune_to_chill"]:
		plain.set(key, get(key))
	return plain
