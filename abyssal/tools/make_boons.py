"""새 능력과 융합 시너지의 .tres를 표에서 만들고, 기존 능력에는 등급만 적는다.
실행: python3 tools/make_boons.py"""
import pathlib
import re

BOONS = pathlib.Path("resources/boons")
FUSIONS = pathlib.Path("resources/fusions")
COMMON, UNCOMMON, RARE, LEGENDARY, MYTHIC = range(5)

# 규칙으로 정해지지 않는 기존 능력의 등급
GRADES = {
    "kill_heal": UNCOMMON, "burn": RARE, "chain": RARE, "crit_cdr": RARE, "dodge_blast": RARE, "combo_wave": RARE,
    "parry_nova": RARE, "rage": RARE, "riposte": RARE, "burn_explode": LEGENDARY, "be_undying": LEGENDARY,
    "ra_multi": LEGENDARY, "ra_alpha": LEGENDARY, "be_eruption": RARE, "kn_shock": RARE, "kn_counter": RARE, "rg_assassin": RARE,
}

# id: (등급, 이름, 설명, 아이콘, 계열, 최대, 능력치, 직업)
NEW = {
    "c_ward": (COMMON, "단단한 의지", "", "templar-shield", "bulwark sanctuary leech", 3, {"resist": .04}, ""),
    "c_brute": (COMMON, "비전 숙련", "", "orb-wand", "fire frost storm judgement blast", 4, {"skill": .1}, ""),
    "c_flow": (COMMON, "솟는 힘", "", "regeneration", "counter rampage life", 3, {"resource": .15}, ""),
    "c_edge": (COMMON, "사냥 본능", "", "broadhead-arrow", "beast bleed pierce phantom", 4, {"attack": 3.0}, ""),
    "u_duel": (UNCOMMON, "결투가의 눈", "", "eyeball", "assassin counter pierce", 2, {"crit": .07, "crit_dmg": .15}, ""),
    "u_bear": (UNCOMMON, "곰의 심장", "", "heart-plus", "bulwark leech life", 2, {"max_health": 35.0, "defense": 8.0}, ""),
    "u_wind": (UNCOMMON, "바람 걸음", "", "wingfoot", "phantom charge beast", 2, {"move": .06, "haste": .08}, ""),
    "u_sage": (UNCOMMON, "현자의 숨", "", "crystal-wand", "fire frost sanctuary", 2, {"cdr": .08, "skill": .12}, ""),
    "u_wolf": (UNCOMMON, "굶주린 칼", "", "dripping-blade", "bleed rampage judgement", 2, {"attack_pct": .12, "lifesteal": .01}, ""),
    "u_spark": (UNCOMMON, "번뜩임", "", "electric", "storm blast", 2, {"haste": .08, "crit": .06}, ""),
    "r_execute": (RARE, "마무리 일격", "체력이 25% 아래인 적에게 피해가 40% 늘어난다.", "scythe", "assassin rampage judgement", 2, {}, ""),
    "r_opener": (RARE, "기선 제압", "체력이 90%를 넘는 적에게 피해가 40% 늘어난다.", "sword-brandish", "charge pierce phantom", 2, {}, ""),
    "r_giant": (RARE, "거인 사냥꾼", "정예와 보스에게 피해가 18% 늘어난다.", "horned-skull", "counter beast pierce", 2, {}, ""),
    "r_thorns": (RARE, "가시 갑옷", "다치면 둘레 3m의 적에게 공격력의 120%를 돌려준다.", "crown-of-thorns", "bulwark leech rampage", 2, {}, ""),
    "r_venom": (RARE, "맹독", "기본 공격이 독을 1중첩 묻힌다.", "poison-bottle", "bleed beast", 2, {}, ""),
    "r_frost": (RARE, "서릿발", "스킬에 맞은 적에게 냉기가 크게 쌓인다.", "snowflake-2", "frost sanctuary phantom", 1, {}, ""),
    "r_crowd": (RARE, "난전의 대가", "5m 안의 적 하나마다 피해가 6% 늘어난다. 다섯까지 센다.", "sword-clash", "charge rampage storm", 2, {}, ""),
    "r_shell": (RARE, "전투 준비", "싸움이 시작될 때 최대 체력 15%의 보호막을 얻는다.", "magic-shield", "sanctuary bulwark frost", 2, {}, ""),
    "r_tempo": (RARE, "쉼 없는 칼", "적을 처치하면 4초 동안 공격 속도가 20% 늘어난다.", "quick-slash", "bleed storm assassin", 2, {}, ""),
    "r_shove": (RARE, "떠미는 손", "적을 밀어내는 힘이 60% 늘어난다. 벽에 부딪힌 적은 공격력의 110%만큼 더 다친다.", "magic-palm", "counter charge blast", 2, {}, ""),
    "l_glass": (LEGENDARY, "유리 대포", "주는 피해가 45% 늘어난다. 받는 피해도 25% 늘어난다.", "shard-sword", "fire blast assassin rampage", 1, {}, ""),
    "l_second": (LEGENDARY, "두 번째 심장", "체력이 35% 아래로 떨어지면 최대 체력의 35%를 바로 회복한다. 45초마다 한 번.", "heart-wings", "life leech bulwark", 1, {}, ""),
    "l_echo": (LEGENDARY, "메아리", "스킬을 쓰면 30% 확률로 대기시간 없이 바로 다시 쓸 수 있다.", "echo-ripples", "frost storm sanctuary charge", 1, {}, ""),
    "l_ninth": (LEGENDARY, "아홉 번째 파동", "아홉 번 맞힐 때마다 그 자리가 크게 터진다. 공격력의 220%.", "explosion-rays", "counter pierce blast judgement", 1, {}, ""),
    "l_reaper": (LEGENDARY, "수확자", "적을 처치할 때마다 8초 동안 피해가 5% 늘어난다. 열 번까지 겹친다.", "sickle", "bleed beast phantom", 1, {}, ""),
    "m_storm": (MYTHIC, "폭풍의 눈", "2초마다 9m 안의 적 넷에게 번개가 내리친다. 저마다 공격력의 90%.", "lightning-helix", "storm judgement charge", 1, {}, ""),
    "m_phoenix": (MYTHIC, "불사조", "쓰러질 피해를 받으면 불길 속에서 체력 60%로 되살아난다. 탐험마다 한 번.", "sun-radiations", "fire life blast", 1, {}, ""),
    "m_abyss": (MYTHIC, "심연의 화신", "적 열다섯을 처치할 때마다 10초 동안 화신이 된다. 피해 +60%, 공격 속도 +30%.", "evil-eyes", "rampage bleed assassin", 1, {}, ""),
    "m_void": (MYTHIC, "특이점", "치명타 여덟 번마다 6m 안의 적을 끌어모은 뒤 터뜨린다. 공격력의 320%.", "vortex", "assassin pierce frost counter", 1, {}, ""),
    "m_time": (MYTHIC, "멈춘 시간", "공격을 회피로 흘려내면 10m 안의 적이 2초 동안 멈춘다. 8초마다 한 번.", "stopwatch", "phantom beast bulwark sanctuary", 1, {}, ""),
    "kn_avatar": (MYTHIC, "성벽의 화신", "방패를 드는 동안 기력이 줄지 않고, 0.8초마다 둘레 4m를 내리찍는다.", "winged-shield", "bulwark counter charge", 1, {}, "knight"),
    "mg_trinity": (MYTHIC, "삼원소의 왕관", "스킬을 쓸 때마다 불, 얼음, 번개가 가까운 적 셋에게 하나씩 떨어진다. 저마다 공격력의 180%.", "star-formation", "fire frost storm", 1, {}, "mage"),
    "rg_thousand": (MYTHIC, "천 개의 그림자", "연계를 다 채운 급소 찌르기가 6m 안의 모든 적을 함께 찌른다. 저마다 공격력의 250%.", "two-shadows", "assassin bleed phantom", 1, {}, "rogue"),
    "ra_storm": (MYTHIC, "별의 화살비", "여섯 번째 기본 사격마다 화살 열두 발이 사방으로 퍼진다.", "split-arrows", "pierce blast beast", 1, {}, "ranger"),
    "cl_angel": (MYTHIC, "내려온 천사", "5초마다 하늘에서 빛이 내려 둘레 5m의 적을 치고 최대 체력의 4%를 회복한다.", "angel-wings", "sanctuary judgement life", 1, {}, "cleric"),
    "be_titan": (MYTHIC, "붉은 거신", "분노가 가득 차면 8초 동안 거신이 된다. 피해 +35%, 받는 피해 -30%. 20초마다 한 번.", "mighty-force", "rampage leech bleed", 1, {}, "berserker"),
}

# id: (직업, 첫 계열 파일, 둘째 계열 파일, 이름, 설명, 아이콘, 색)
FUSED = {
    "kn_mirror": ("knight", "bulwark", "counter", "가시 성벽", "막아 낸 공격의 힘을 둘레 3.2m에 되돌린다. 피해는 막은 피해의 1.5배, 공격력의 250%까지.", "shield-reflect", (.55, .8, 1)),
    "kn_lance": ("knight", "counter", "charge", "폭풍 반격", "반격력을 실은 방패 반격이 앞으로 뻗는 검기를 날린다. 실은 반격력만큼 강하다.", "wave-strike", (1, .78, .35)),
    "kn_ram": ("knight", "bulwark", "charge", "공성추", "방패 돌진에 맞은 적이 1초 동안 멎고, 맞힌 적마다 최대 체력 5%의 보호막을 얻는다.", "charging-bull", (.75, .7, 1)),
    "mg_steam": ("mage", "fire", "frost", "증기 폭발", "융해가 일어나면 뜨거운 김이 둘레 3m를 휩쓴다. 공격력의 120%.", "droplets", (.95, .75, .8)),
    "mg_plasma": ("mage", "fire", "storm", "뇌화", "번개에 맞은 적이 불타고, 과전이 작은 폭발을 일으킨다.", "power-lightning", (1, .55, .75)),
    "mg_super": ("mage", "frost", "storm", "초전도", "냉기에 걸린 적은 번개에 60% 더 다치고 냉기가 더 쌓인다.", "ice-bolt", (.5, .85, 1)),
    "rg_vein": ("rogue", "assassin", "rogue_bleed", "급소 절개", "치명타가 출혈을 2중첩 더하고, 피 흘리는 적에게 치명타 피해가 25% 늘어난다.", "bleeding-wound", (1, .25, .3)),
    "rg_ambush": ("rogue", "assassin", "phantom", "그림자 처형", "공격을 흘려낸 뒤 3초 안의 첫 타격이 반드시 치명타이고 피해가 80% 늘어난다.", "backstab", (.65, .4, 1)),
    "rg_mist": ("rogue", "rogue_bleed", "phantom", "피안개", "회피한 자리에 피안개가 터져 공격력의 80%와 출혈 2중첩을 준다.", "blood", (.85, .15, .4)),
    "ra_sear": ("ranger", "pierce", "blast", "작열 관통", "기본 화살이 적을 꿰뚫을 때마다 작은 폭발이 일어난다. 공격력의 40%.", "flaming-arrow", (1, .55, .2)),
    "ra_hunt": ("ranger", "pierce", "beast", "합동 사냥", "조준 사격이 맞으면 늑대의 이빨이 함께 문다. 공격력의 120%와 출혈 2중첩.", "wolf-head", (.45, .95, .6)),
    "ra_hound": ("ranger", "blast", "beast", "화염 사냥개", "늑대가 문 자리가 터지고 적에게 불이 붙는다.", "flaming-claw", (1, .45, .25)),
    "cl_pillar": ("cleric", "sanctuary", "judgement", "천벌의 성역", "성역 안의 적에게 1.5초마다 빛기둥이 떨어진다. 공격력의 110%.", "sunbeams", (1, .88, .45)),
    "cl_atone": ("cleric", "judgement", "life", "속죄", "신성 피해의 3%를 회복한다.", "holy-grail", (1, .75, .6)),
    "cl_ever": ("cleric", "sanctuary", "life", "영원의 빛", "보호막이 있는 동안 피해가 18% 늘고 1초마다 체력을 1% 회복한다.", "aura", (.6, 1, .8)),
    "be_carnage": ("berserker", "rampage", "leech", "피의 광란", "격노 이상일 때 준 피해의 3%를 더 회복한다.", "enrage", (1, .2, .2)),
    "be_butcher": ("berserker", "rampage", "berserker_bleed", "도륙", "분노 폭발이 맞은 적의 출혈을 한꺼번에 터뜨려 둘레까지 피해를 준다.", "meat-cleaver", (1, .35, .1)),
    "be_thirst": ("berserker", "leech", "berserker_bleed", "피의 갈증", "피 흘리는 적을 처치하면 체력을 5% 회복하고 4초 동안 피해가 20% 늘어난다.", "fangs", (.8, .1, .25)),
}


def grade(name, text):
    if name in GRADES:
        return GRADES[name]
    if name.startswith("relic_") or name.startswith("rank_"):
        return UNCOMMON
    if 'effect = &"' not in text:
        return COMMON if "classes" not in text else UNCOMMON
    if 'requires = &"' in text:
        return LEGENDARY
    return UNCOMMON if int(re.search(r"max_stacks = (\d+)", text).group(1)) > 1 else RARE


for path in sorted(BOONS.glob("*.tres")):
    if path.stem in NEW:
        continue
    text = re.sub(r"tier = \d\n", "", path.read_text(encoding="utf-8")).rstrip("\n") + "\n"
    path.write_text(text + "tier = %d\n" % grade(path.stem, text), encoding="utf-8")

names = lambda words: ", ".join('&"%s"' % w for w in words.split())
for key, (tier, title, note, icon, tags, top, mods, owner) in NEW.items():
    assert pathlib.Path("assets/icons/%s.svg" % icon).exists(), icon
    lines = ['[gd_resource type="Resource" script_class="BoonData" load_steps=3 format=3]', "",
             '[ext_resource type="Script" path="res://scripts/skills/boon_data.gd" id="s"]',
             '[ext_resource type="Texture2D" path="res://assets/icons/%s.svg" id="i"]' % icon, "", "[resource]",
             'script = ExtResource("s")', 'id = &"%s"' % key, 'display_name = "%s"' % title, 'description = "%s"' % note,
             'icon = ExtResource("i")', "tags = Array[StringName]([%s])" % names(tags), "max_stacks = %d" % top, "weight = 1.0"]
    if owner:
        lines.append('classes = Array[StringName]([&"%s"])' % owner)
    if mods:
        lines.append("mods = Dictionary[StringName, float]({%s})" % ", ".join('&"%s": %s' % (k, float(v)) for k, v in mods.items()))
    else:
        lines.append('effect = &"%s"' % key)
    lines.append("tier = %d" % tier)
    (BOONS / (key + ".tres")).write_text("\n".join(lines) + "\n", encoding="utf-8")

for key, (owner, first, second, title, note, icon, color) in FUSED.items():
    assert pathlib.Path("assets/icons/%s.svg" % icon).exists(), icon
    (FUSIONS / (key + ".tres")).write_text("""[gd_resource type="Resource" script_class="FusionData" load_steps=5 format=3]

[ext_resource type="Script" path="res://scripts/classes/fusion_data.gd" id="s"]
[ext_resource type="Texture2D" path="res://assets/icons/%s.svg" id="i"]
[ext_resource type="Resource" path="res://resources/builds/%s.tres" id="a"]
[ext_resource type="Resource" path="res://resources/builds/%s.tres" id="b"]

[resource]
script = ExtResource("s")
id = &"%s"
class_id = &"%s"
display_name = "%s"
description = "%s"
icon = ExtResource("i")
color = Color(%s, 1)
first = ExtResource("a")
second = ExtResource("b")
""" % (icon, first, second, key, owner, title, note, ", ".join(map(str, color))), encoding="utf-8")
print(len(NEW), "boons", len(FUSED), "fusions")
