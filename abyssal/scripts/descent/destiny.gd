class_name Destiny
## 오늘의 운명: 판을 시작할 때 고르는, 뽑기의 규칙을 바꾸는 하나. 얻는 것과 잃는 것이 늘 함께 있다.
## set은 Fortune의 값을 그대로 바꾼다.

const TABLE := {
	&"clover": {"name": "네잎의 아이", "gain": "운 3으로 시작한다", "cost": "뽑기 값이 더 빨리 오른다", "icon": preload("res://assets/icons/clover.svg"), "color": Color(0.55, 0.92, 0.6), "set": {"luck": 3, "step": 15}},
	&"single": {"name": "외길", "gain": "뽑기 값이 절반이고 고급 이상만 나온다", "cost": "한 장씩만 나온다. 잭팟이 없다", "icon": preload("res://assets/icons/arrow-cluster.svg"), "color": Color(0.8, 0.85, 0.95), "set": {"seats": 1, "rate": 0.5, "bar": 1, "jackpots": false}},
	&"gambler": {"name": "도박꾼", "gain": "걸기 확률 +15%", "cost": "주사위와 맡기기가 없다", "icon": preload("res://assets/icons/crown-coin.svg"), "color": Color(1.0, 0.45, 0.55), "set": {"edge": 0.15, "dice": 0, "keeps": 0}},
	&"twins": {"name": "쌍둥이", "gain": "고급 이상은 두 장만 같아도 모두 가진다", "cost": "칸이 10으로 시작한다", "icon": preload("res://assets/icons/hearts.svg"), "color": Color(1.0, 0.7, 0.85), "set": {"twins": true, "room": 10}},
	&"smith": {"name": "대장장이", "gain": "셋이 아니라 둘로 합친다", "cost": "잭팟이 없다", "icon": preload("res://assets/icons/anvil.svg"), "color": Color(1.0, 0.7, 0.35), "set": {"merge": 2, "jackpots": false}},
	&"debtor": {"name": "빚쟁이", "gain": "혼 300을 안고 시작한다", "cost": "400을 갚을 때까지 혼이 절반만 들어온다", "icon": preload("res://assets/icons/coins.svg"), "color": Color(0.95, 0.82, 0.45), "set": {"souls": 300, "debt": 400}},
	&"dice": {"name": "주사위 왕", "gain": "주사위가 뽑을 때마다 세 개씩 새로 생긴다", "cost": "걸기를 할 수 없다", "icon": preload("res://assets/icons/dice.svg"), "color": Color(0.9, 0.92, 1.0), "set": {"rolls": 3, "dice": 0, "bets": false}},
	&"blind": {"name": "눈먼 별", "gain": "모든 장이 한 등급 높다", "cost": "뒤집지 않은 채로 고른다. 걸거나 맡길 수 없다", "icon": preload("res://assets/icons/evil-eyes.svg"), "color": Color(0.75, 0.6, 1.0), "set": {"blind": true, "lift": 1}},
	&"keeper": {"name": "천장지기", "gain": "전설 없이 네 번이면 전설이 확정된다", "cost": "운을 살 수 없다", "icon": preload("res://assets/icons/hourglass.svg"), "color": Color(1.0, 0.65, 0.25), "set": {"pity": 4, "sells_luck": false}},
	&"collector": {"name": "수집가", "gain": "칸이 24", "cost": "합성이 없다", "icon": preload("res://assets/icons/backpack.svg"), "color": Color(0.6, 0.85, 0.8), "set": {"room": 24, "merge": 0}},
	&"giant": {"name": "거인의 손", "gain": "모든 장이 한 등급 높다", "cost": "칸이 8에서 늘지 않고, 뽑기 값이 1.5배", "icon": preload("res://assets/icons/gauntlet.svg"), "color": Color(0.95, 0.5, 0.35), "set": {"lift": 1, "room": 8, "tight": true, "rate": 1.5}},
	&"pact": {"name": "심연의 계약", "gain": "신화 하나를 안고 시작한다", "cost": "최대 체력 -30%, 회복 절반", "icon": preload("res://assets/icons/horned-skull.svg"), "color": Color(1.0, 0.3, 0.45), "set": {}},
}
const PACT_HEALTH := 0.3
const PACT_MEND := 0.5


## 시드가 정하는 셋. 같은 판이면 같은 셋이 놓인다. among은 고를 수 있는 운명, seen은 방금 본 것이라 뒤로 민다.
static func offer(run_seed: int, salt := 0, count := 3, among: Array[StringName] = [], seen: Array[StringName] = []) -> Array[StringName]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, "destiny", salt])
	var left: Array = among.duplicate() if among else TABLE.keys()
	var three: Array[StringName] = []
	while three.size() < count and left:
		var fresh := left.filter(func(id: StringName) -> bool: return not seen.has(id))
		var next: StringName = fresh[rng.randi() % fresh.size()] if fresh else left[rng.randi() % left.size()]
		left.erase(next)
		three.append(next)
	return three


## 이 운명으로 이긴 횟수. 직업을 가리지 않는다.
static func wins(id: StringName) -> int:
	var sum := 0
	for one: Dictionary in Profile.descent.values():
		sum += int(one.get("fate:" + String(id), 0))
	return sum


static func apply(id: StringName, player: Player) -> void:
	var fate := Run.fortune
	Run.destiny = id
	for key: String in TABLE[id].set:
		fate.set(key, TABLE[id].set[key])
	if id == &"pact":
		var gift := Fate.roll(Fate.pool(Run.boons, player.effects, player.class_data.id), Run.boons, PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 1.0]), Run.rng, BoonData.Tier.MYTHIC)
		Run.add_boon(gift.id)
		Run.add_pact(TABLE[id].name, {&"max_health": -roundf(player.max_health * PACT_HEALTH)})
		player.mending *= PACT_MEND
		player.health = player.max_health
	fate.changed.emit()
