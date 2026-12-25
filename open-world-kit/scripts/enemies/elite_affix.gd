class_name EliteAffix
## 일반 몬스터를 특수 정예로 바꾸는 수식어. 한 전투방에 많아야 하나 나온다.

const CHANCE := 0.2
const TABLE := {
	&"swift": {"name": "재빠른", "color": Color(0.5, 1.0, 0.6), "health": 1.5, "attack": 1.0, "speed": 1.4, "pause": 0.6},
	&"stout": {"name": "거대한", "color": Color(1.0, 0.7, 0.35), "health": 2.3, "attack": 1.15, "speed": 0.9, "size": 1.28, "poise": 3.0},
	&"vampiric": {"name": "피에 굶주린", "color": Color(1.0, 0.25, 0.35), "health": 1.7, "attack": 1.1, "leech": 0.35},
	&"volatile": {"name": "불안정한", "color": Color(1.0, 0.5, 0.15), "health": 1.5, "attack": 1.0, "burst": 0.16},
	&"frigid": {"name": "서리 어린", "color": Color(0.45, 0.85, 1.0), "health": 1.6, "attack": 1.0, "chill": 0.35},
}
const XP_MULT := 2.5
const GOLD_MULT := 4.0


static func pick() -> StringName:
	return TABLE.keys().pick_random()
