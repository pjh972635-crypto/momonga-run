class_name SaveMove
## 열린 세계가 있던 저장본(2판 이하)을 야영지로 옮긴다. 세계에 쓴 것은 모두 돌려준다.

## 나의 터의 시설: [금화, 재료, 개수]
const WORKS := {"hearth": [300, "bone_ash", 3], "dummy": [500, "rime", 3], "garden": [900, "nacre", 3], "table": [1400, "rift_shard", 3]}
## 챙겨 두고 쓰지 않은 채비의 값
const FARES := {"ash_bread": 120, "bell_charm": 140, "bouquet": 90, "glow_tea": 140, "home_meal": 0, "incense": 120, "ink_charm": 160, "smoked_fish": 100, "snow_honey": 100}
## 맡아 두고 마치지 못한 부탁의 보수: [금화, 조각]
const REQUESTS := {
	"blank_portrait": [700, 12], "burn_spores": [520, 10], "dead_light": [260, 8], "empty_wagon": [220, 8], "first_bones": [120, 5], "fourth_stone": [280, 9],
	"grave_road": [160, 5], "ink_steps": [820, 12], "lamp_oil": [60, 4], "mirror_name": [240, 8], "rift_things": [460, 10], "sand_blades": [540, 10],
	"scarf": [90, 5], "sister_pearl": [320, 9], "spring_water": [110, 6], "star_iron": [760, 12], "star_wish": [80, 6], "trap_wolves": [260, 7],
	"turnip": [100, 5], "void_shards": [440, 10], "warm_embers": [520, 10], "wet_prints": [340, 8],
}
## 없어진 의뢰: [세던 것, 수, 금화, 조각]. 다 해 놓고 받지 않은 보상을 대신 받아 준다.
const GOALS := {
	"home_work_1": ["home_works", 1, 400, 10], "home_work_4": ["home_works", 4, 2500, 40], "lords_1": ["lords", 1, 300, 10], "lords_10": ["lords", 10, 1500, 40],
	"places_10": ["places", 10, 300, 12], "places_20": ["places", 20, 1500, 40], "request_3": ["requests", 3, 200, 10], "request_12": ["requests", 12, 900, 30],
	"request_22": ["requests", 22, 2500, 80], "ridden_5000": ["ridden", 5000, 500, 12], "roads_3": ["roads", 3, 200, 8], "roads_15": ["roads", 15, 900, 25],
	"sieges_1": ["sieges", 1, 600, 12], "sieges_8": ["sieges", 8, 1600, 30], "sieges_25": ["sieges", 25, 4000, 70], "steed_1": ["steeds", 1, 150, 5],
	"steeds_5": ["steeds", 5, 600, 15], "steeds_10": ["steeds", 10, 1500, 40], "wilds_10": ["wilds", 10, 400, 15], "wilds_60": ["wilds", 60, 2000, 60],
}
## 탈것 한 마리를 놓아 줄 때마다의 조각
const STEED := 20


## 옛 저장본을 보고 돌려줄 것을 셈한다: {gold, shards, materials, lines}
static func refund(data: Dictionary) -> Dictionary:
	var out := {"gold": 0, "shards": 0, "materials": {}, "lines": PackedStringArray()}
	var home := _map(data.get("home"))
	var works := 0
	for work: String in WORKS:
		if int(home.get(work, 0)) > 0:
			works += 1
			out.gold += WORKS[work][0]
			out.materials[WORKS[work][1]] = out.materials.get(WORKS[work][1], 0) + WORKS[work][2]
	if works:
		out.lines.append("나의 터에 놓았던 시설 %d가지의 금화와 재료" % works)
	var fare: int = FARES.get(str(data.get("fare", "")), 0)
	if fare:
		out.gold += fare
		out.lines.append("챙겨 두고 쓰지 않은 채비의 값")
	var asked := _map(data.get("requests"))
	var open := 0
	for id: String in asked:
		if int(asked[id]) >= 0 and REQUESTS.has(id):
			open += 1
			out.gold += REQUESTS[id][0]
			out.shards += REQUESTS[id][1]
	if open:
		out.lines.append("마치지 못한 부탁 %d가지의 보수" % open)
	var steeds := 0
	var told := _map(data.get("story"))
	for owner_class: String in told:
		steeds += int(int(_map(told[owner_class]).get("steed.tame", 0)) > 0)
	if steeds:
		out.shards += STEED * steeds
		out.lines.append("들로 돌아간 탈것 %d마리가 두고 간 조각" % steeds)
	var claimed: Array = data.get("claimed") if data.get("claimed") is Array else []
	var totals := _map(data.get("totals"))
	var counts := {"places": (data.get("found") as Array).size() if data.get("found") is Array else 0, "steeds": steeds, "requests": asked.values().filter(func(v: Variant) -> bool: return int(v) == -1).size()}
	var goals := 0
	for id: String in GOALS:
		var goal: Array = GOALS[id]
		if not claimed.has(id) and int(counts.get(goal[0], totals.get(goal[0], 0))) >= goal[1]:
			goals += 1
			out.gold += goal[2]
			out.shards += goal[3]
	if goals:
		out.lines.append("다 해 놓고 받지 않은 의뢰 %d가지의 보상" % goals)
	return out


## 야영지에 처음 닿은 날 하론이 하는 말. 세계를 걸은 적이 없으면 빈 글.
static func letter(back: Dictionary) -> String:
	if back.lines.is_empty():
		return ""
	var sums: PackedStringArray = []
	if back.gold:
		sums.append("금화 %d" % back.gold)
	if back.shards:
		sums.append("조각 %d" % back.shards)
	for id: String in back.materials:
		sums.append("%s %d" % [Database.table("materials")[StringName(id)].display_name, back.materials[id]])
	return "\n".join(PackedStringArray(["먼 길을 걸어왔군. 다섯 마을의 등불을 모두 이 절벽으로 옮겼네. 이제 여기가 우리 집일세.", "자네가 두고 온 것은 빠짐없이 챙겨 왔어. 세어 보게."])
		+ PackedStringArray(Array(back.lines).map(func(line: String) -> String: return "> · " + line))
		+ PackedStringArray(["> 모두 합쳐  " + "   ".join(sums), "장비와 숙련도, 이야기와 기록은 그대로일세. 준비가 되면 널빤지 끝에 서게."]))


static func _map(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}
