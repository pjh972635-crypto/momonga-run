class_name Unlocks
## 잠겨 있다가 하나씩 열리는 것: 운명 일곱, 운을 다루는 증강 여섯, 직업마다의 전설 하나씩.
## 열렸는지는 따로 저장하지 않는다. 이미 저장된 기록(누계, 패첩, 걸음)만 보고 셈하므로 예전 저장본도 해 온 만큼 열려 있다.
## 진 판도 모두 센다. 이겨야만 열리는 것은 없다.

const LOCK := preload("res://assets/icons/padlock.svg")
## 직업의 전설은 그 직업으로 이만큼 내려가면 열린다. 둘째 막의 첫걸음이다.
const DEEP := 6
const FATES := {
	&"debtor": [&"draws", 40],
	&"giant": [&"forges", 20],
	&"dice": [&"redraws", 8],
	&"gambler": [&"bets", 10],
	&"keeper": [&"legends", 8],
	&"blind": [&"cards", 60],
	&"pact": [&"depth", 11],
}
const CARDS := {
	&"f_mirror": [&"jackpots", 8],
	&"f_net": [&"bets_lost", 5],
	&"f_streak": [&"bets_won", 8],
	&"f_alive": [&"descents", 8],
	&"f_upside": [&"silver", 8],
	&"f_wheel": [&"bets", 40],
	&"ab_mirror": [&"class_depth", DEEP, &"abyssal"],
	&"be_slaughter": [&"class_depth", DEEP, &"berserker"],
	&"ch_orbit": [&"class_depth", DEEP, &"chainer"],
	&"cl_bell": [&"class_depth", DEEP, &"cleric"],
	&"kn_return": [&"class_depth", DEEP, &"knight"],
	&"mg_twincast": [&"class_depth", DEEP, &"mage"],
	&"ra_focus": [&"class_depth", DEEP, &"ranger"],
	&"rg_knives": [&"class_depth", DEEP, &"rogue"],
	&"sh_blink": [&"class_depth", DEEP, &"shade"],
	&"wl_bloodpact": [&"class_depth", DEEP, &"warlock"],
}


static func rule(id: StringName) -> Array:
	return FATES.get(id, CARDS.get(id, []))


static func progress(id: StringName) -> int:
	var one := rule(id)
	return Goals.progress(one[0], one[2] if one.size() > 2 else &"") if one else 1


static func need(id: StringName) -> int:
	var one := rule(id)
	return one[1] if one else 1


static func is_open(id: StringName) -> bool:
	return progress(id) >= need(id)


## 여는 법을 한 줄로.
static func how(id: StringName) -> String:
	var one := rule(id)
	return Goals.describe(one[0], one[1], one[2] if one.size() > 2 else &"") if one else ""


## 아직 잠긴 것: 이름 -> true
static func sealed() -> Dictionary[StringName, bool]:
	var out: Dictionary[StringName, bool] = {}
	for id: StringName in FATES.keys() + CARDS.keys():
		if not is_open(id):
			out[id] = true
	return out


## 고를 수 있는 운명. 표의 차례 그대로다.
static func fates() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in Destiny.TABLE:
		if is_open(id):
			out.append(id)
	return out


## 가장 가까워진 것부터. 다른 직업의 전설은 뺀다.
static func nearest(count: int, who: StringName, among: Array = FATES.keys() + CARDS.keys()) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in among:
		var one := rule(id)
		if not is_open(id) and (one.size() < 3 or one[2] == who):
			out.append(id)
	var close := func(id: StringName) -> float: return float(progress(id)) / need(id)
	out.sort_custom(func(a: StringName, b: StringName) -> bool: return close.call(a) > close.call(b))
	return out.slice(0, count)


static func is_fate(id: StringName) -> bool:
	return FATES.has(id)


static func title(id: StringName) -> String:
	return Destiny.TABLE[id].name if is_fate(id) else Database.boon(id).display_name


static func icon(id: StringName) -> Texture2D:
	return Destiny.TABLE[id].icon if is_fate(id) else Database.boon(id).icon


static func tone(id: StringName) -> Color:
	return Destiny.TABLE[id].color if is_fate(id) else Database.boon(id).color()


## 무엇인지: "운명", "전설 카드" …
static func kind(id: StringName) -> String:
	return "운명" if is_fate(id) else BoonData.TIER_NAMES[Database.boon(id).tier] + " 카드"
