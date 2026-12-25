class_name LuckEffects
extends Node
## 운을 다루는 증강 가운데 싸움에 닿는 것. 뽑기판의 규칙을 바꾸는 것은 Fortune이 스스로 묻는다.

const PIP := 0.04
const HOLLOW := 0.03
const HOLLOW_MAX := 12
const CROWN := 0.03
const CROWN_MAX := 15
const STREAK := 0.1
const STREAK_MAX := 5
const SPARE_CHANCE := 0.5

var player: Player
## 이번 싸움에 던져 나온 눈. 던지지 않았으면 0
var pips := 0


func _ready() -> void:
	player = get_parent()
	if player.echo:
		return
	Events.room_locked.connect(_on_fight)
	Events.room_cleared.connect(_on_won)


func _has(id: StringName) -> int:
	return Run.fortune.has(id) if Run.active and not player.echo else 0


func damage_multiplier() -> float:
	if not Run.active or player.echo:
		return 1.0
	var fate := Run.fortune
	var bonus := PIP * pips * _has(&"f_dice")
	if _has(&"f_void"):
		bonus += HOLLOW * hollow()
	if _has(&"f_crown"):
		bonus += CROWN * mini(fate.tally.jackpots, CROWN_MAX)
	if _has(&"f_streak"):
		bonus += STREAK * mini(fate.streak, STREAK_MAX)
	return 1.0 + bonus


## 세어 주는 빈 칸의 수.
func hollow() -> int:
	return clampi(Run.fortune.room - Run.fortune.used(), 0, HOLLOW_MAX)


func _on_fight(_room: DungeonLayout.Room) -> void:
	pips = 0
	if player.is_dead or not _has(&"f_dice"):
		return
	pips = randi_range(1, 6)
	Die.toss(player, pips)
	if pips == 6:
		Run.fortune.dice += 1
		Run.fortune.changed.emit()
		Events.toast.emit("여섯!   주사위 +1", preload("res://assets/icons/dice.svg"), UiStyle.GOLD_BRIGHT)


func _on_won(_room: DungeonLayout.Room) -> void:
	pips = 0
	if not Run.active or player.echo:
		return
	for i in _has(&"f_spare"):
		if Run.fortune.grants(&"dice") and randf() < SPARE_CHANCE:
			Run.fortune.dice += 1
			Run.fortune.changed.emit()
			Events.toast.emit("여벌 주사위 +1", preload("res://assets/icons/dice.svg"), Color(0.86, 0.9, 1.0))
	if _has(&"f_alive"):
		_ripen()


## 카드 하나가 자란다. 무엇이 무엇이 되었는지 알린다.
func _ripen() -> void:
	var grown := Run.fortune.ripen(player.effects, player.class_data.id)
	if grown.is_empty():
		return
	Vfx.beam(player.global_position, grown[1].color(), 1.4)
	Sfx.play(&"upgrade", -4.0)
	Events.toast.emit("%s  →  %s" % [grown[0].display_name, grown[1].display_name], grown[1].icon, grown[1].color())


## 화면 왼쪽 아래의 상태 칸: [그림, 색, 남은 시간, 글]. 지금 피해에 더해지는 몫을 적는다.
func status() -> Array:
	var list := []
	if not Run.active or player.echo:
		return list
	if pips > 0:
		list.append([preload("res://assets/icons/dice.svg"), UiStyle.GOLD_BRIGHT if pips == 6 else Color(0.86, 0.9, 1.0), -1.0, "+%d%%" % roundi(PIP * pips * _has(&"f_dice") * 100.0)])
	if _has(&"f_void") and hollow() > 0:
		list.append([preload("res://assets/icons/knapsack.svg"), Color(0.75, 0.7, 0.95), -1.0, "+%d%%" % roundi(HOLLOW * hollow() * 100.0)])
	if _has(&"f_crown") and Run.fortune.tally.jackpots > 0:
		list.append([preload("res://assets/icons/crown-coin.svg"), Color(1.0, 0.78, 0.3), -1.0, "+%d%%" % roundi(CROWN * mini(Run.fortune.tally.jackpots, CROWN_MAX) * 100.0)])
	if _has(&"f_streak") and Run.fortune.streak > 0:
		list.append([preload("res://assets/icons/winged-sword.svg"), Color(1.0, 0.5, 0.45), -1.0, "+%d%%" % roundi(STREAK * mini(Run.fortune.streak, STREAK_MAX) * 100.0)])
	return list
