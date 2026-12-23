class_name AbyssLaw
## 끝없는 심연의 법칙. 왕을 쓰러뜨릴 때마다 하나씩 늘고, 다 모이면 겹쳐진다.

const TABLE := {
	&"frenzy": {"name": "광란", "text": "적이 쉬지 않고 덤빈다", "icon": preload("res://assets/icons/enrage.svg"), "color": Color(1.0, 0.4, 0.3)},
	&"haste": {"name": "질주", "text": "적이 25% 빨라진다", "icon": preload("res://assets/icons/fire-dash.svg"), "color": Color(0.55, 1.0, 0.6)},
	&"stars": {"name": "추적하는 별", "text": "내가 선 자리로 별이 떨어진다", "icon": preload("res://assets/icons/eclipse.svg"), "color": Color(1.0, 0.85, 0.45)},
	&"ruin": {"name": "붕괴", "text": "쓰러진 적이 터진다", "icon": preload("res://assets/icons/powder-bag.svg"), "color": Color(1.0, 0.55, 0.2)},
	&"mending": {"name": "재생", "text": "적이 상처를 되돌린다", "icon": preload("res://assets/icons/seedling.svg"), "color": Color(0.5, 1.0, 0.45)},
	&"shell": {"name": "껍질", "text": "적이 받는 피해가 18% 줄어든다", "icon": preload("res://assets/icons/abdominal-armor.svg"), "color": Color(0.75, 0.8, 0.95)},
	&"thirst": {"name": "메마름", "text": "회복량이 40% 줄어든다", "icon": preload("res://assets/icons/droplets.svg"), "color": Color(0.9, 0.35, 0.5)},
	&"court": {"name": "근위대", "text": "물결마다 정예가 따라온다", "icon": preload("res://assets/icons/crown.svg"), "color": Color(0.9, 0.7, 1.0)},
}


static func pick(owned: Dictionary, rng: RandomNumberGenerator) -> StringName:
	var least := 999
	for id: StringName in TABLE:
		least = mini(least, owned.get(id, 0))
	var options := TABLE.keys().filter(func(id: StringName) -> bool: return owned.get(id, 0) == least)
	return options[rng.randi() % options.size()]
