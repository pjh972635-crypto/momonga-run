class_name Stats
## 능력치 이름, 합산, 표시 규칙. 장비/능력/숙련도가 모두 같은 키를 쓴다.

const INFO := {
	&"max_health": ["최대 체력", false],
	&"attack": ["공격력", false],
	&"attack_pct": ["공격력", true],
	&"defense": ["방어력", false],
	&"crit": ["치명타 확률", true],
	&"crit_dmg": ["치명타 피해", true],
	&"haste": ["공격 속도", true],
	&"move": ["이동 속도", true],
	&"stamina": ["최대 기력", false],
	&"stamina_regen": ["기력 회복", true],
	&"cdr": ["재사용 대기시간 감소", true],
	&"lifesteal": ["피해량 흡혈", true],
	&"resist": ["받는 피해 감소", true],
	&"resource": ["고유 자원 획득", true],
	&"skill": ["스킬 피해", true],
	# 아래 셋은 몸이 아니라 뽑기판이 쓴다 (Fortune.sum).
	&"souls": ["혼 획득", true],
	&"bet": ["걸기 확률", true],
	&"leap": ["합성 대박 확률", true],
}


static func merge(into: Dictionary, mods: Dictionary, scale := 1.0) -> void:
	for key: Variant in mods:
		var stat := StringName(key)
		into[stat] = into.get(stat, 0.0) + float(mods[key]) * scale


static func describe(stat: StringName, value: float) -> String:
	return "%s %s" % [INFO[stat][0], signed(stat, value)]


static func signed(stat: StringName, value: float) -> String:
	return "%+d%%" % roundi(value * 100.0) if INFO[stat][1] else "%+d" % roundi(value)
