"""5.8.0에서 더한 증강의 .tres를 표에서 만든다. 다른 증강은 건드리지 않는다.
실행: python3 tools/make_luck.py"""
import pathlib

BOONS = pathlib.Path("resources/boons")
COMMON, UNCOMMON, RARE, LEGENDARY, MYTHIC = range(5)

# id: (등급, 이름, 설명, 아이콘, 계열, 최대, 능력치, 직업, 살아 있어야 하는 규칙)
NEW = {
    # --- 운을 다루는 증강: 어느 직업이든 ---
    "f_purse": (COMMON, "두둑한 주머니", "", "coins", "fate", 3, {"souls": .08}, "", ""),
    "f_nerve": (COMMON, "떨리지 않는 손", "", "gloves", "fate", 3, {"bet": .03, "attack": 2.0}, "", "bets"),
    "f_spare": (UNCOMMON, "여벌 주사위", "싸움에서 이길 때마다 절반의 확률로 주사위를 하나 얻는다.", "dice", "fate", 2, {}, "", "dice"),
    "f_anvil": (UNCOMMON, "달군 모루", "", "anvil", "fate", 2, {"leap": .08, "attack_pct": .05}, "", "merge"),
    "f_hope": (UNCOMMON, "본전치기", "걸다 깨지면 부스러기 혼이 네 배로 남는다.", "cash", "fate", 1, {}, "", "bets"),
    "f_void": (RARE, "빈 주머니", "비어 있는 칸 하나마다 피해가 3% 늘어난다. 열둘까지 센다.", "knapsack", "fate", 1, {}, "", ""),
    "f_dice": (RARE, "던지는 주사위", "싸움이 시작되면 주사위를 던진다. 눈 하나마다 그 싸움의 피해가 4% 늘고, 여섯이면 주사위를 하나 얻는다.", "uncertainty", "fate", 2, {}, "", ""),
    "f_net": (RARE, "그물", "걸다 깨져도 절반은 건 장이 그대로 남는다.", "life-in-the-balance", "fate", 1, {}, "", "bets"),
    "f_mirror": (RARE, "흉내쟁이", "한 장을 가질 때 30% 확률로 남은 장 하나가 따라와, 다음 뽑기에 덤으로 나온다.", "shadow-follower", "fate", 1, {}, "", ""),
    "f_recycle": (RARE, "아껴 쓴 재료", "합성할 때 30% 확률로 재료 하나가 남는다.", "gear-hammer", "fate", 1, {}, "", "merge"),
    "f_crown": (LEGENDARY, "잭팟의 왕관", "이번 판에서 터뜨린 잭팟 하나마다 피해가 3% 늘어난다. 열다섯까지 센다.", "crown-coin", "fate", 1, {}, "", "jackpots"),
    "f_streak": (LEGENDARY, "걸기의 열", "이어서 이긴 걸기 하나마다 피해가 10% 늘어난다. 다섯까지 센다. 지면 처음부터.", "winged-sword", "fate", 1, {}, "", "bets"),
    "f_double": (LEGENDARY, "겹친 별", "잭팟을 터뜨리면 공짜로 한 번 더 뽑는다.", "star-swirl", "fate", 1, {}, "", "jackpots"),
    "f_upside": (MYTHIC, "거꾸로 된 왕관", "일반 증강의 능력치가 세 배가 된다.", "crown", "fate", 1, {}, "", ""),
    "f_wheel": (MYTHIC, "바퀴의 주인", "걸기 확률이 두 배가 된다. 95%까지.", "orbital", "fate", 1, {}, "", "bets"),
    "f_alive": (MYTHIC, "살아 있는 카드", "싸움에서 이길 때마다 가장 낮은 증강 하나가 한 등급 위의 것으로 자란다.", "spiral-bloom", "fate", 1, {}, "", ""),
    # --- 둘이서 내려갈 때만 나온다 ---
    "d_hand": (UNCOMMON, "맞잡은 손", "동료가 8m 안에 있으면 피해가 12% 늘어난다.", "life-in-the-balance", "", 2, {}, "", "pair"),
    "d_lift": (UNCOMMON, "일으키는 손", "쓰러진 동료를 두 배 빨리 일으키고, 동료는 체력 70%로 일어난다.", "heart-plus", "", 1, {}, "", "pair"),
    "d_follow": (RARE, "이어치기", "동료가 2초 안에 때린 적에게 주는 피해가 30% 늘어난다.", "crossed-swords", "", 2, {}, "", "pair"),
    "d_share": (RARE, "나눠 마시기", "내가 회복할 때마다 그 절반만큼 동료도 회복한다.", "holy-grail", "", 1, {}, "", "pair"),
    "d_echo": (LEGENDARY, "겹운", "동료가 잭팟을 터뜨릴 때마다 나도 공짜로 한 번 더 뽑는다.", "clover", "", 1, {}, "", "pair"),
    "d_fury": (LEGENDARY, "홀로 남은 분노", "동료가 쓰러져 있는 동안 피해가 80% 늘고 받는 피해가 40% 줄어든다.", "enrage", "", 1, {}, "", "pair"),
    "d_star": (MYTHIC, "쌍성", "동료가 기술을 쓸 때마다 내 곁의 적에게도 별이 떨어진다. 공격력의 200%.", "star-formation", "", 1, {}, "", "pair"),
    # --- 직업마다 전설 셋 이상 ---
    "kn_return": (LEGENDARY, "돌아온 방패", "반격력을 실은 반격이 적을 맞힐 때마다 반격력이 1씩 되돌아온다. 한 번에 2까지.", "shield-echoes", "counter charge", 1, {}, "knight", ""),
    "mg_twincast": (LEGENDARY, "쌍둥이 별", "스킬을 세 번 쓸 때마다 그 스킬이 저절로 한 번 더 나간다.", "ringed-planet", "frost fire", 1, {}, "mage", ""),
    "rg_knives": (LEGENDARY, "칼비", "공격을 회피로 흘려내면 단검 다섯 자루가 날아가 출혈을 일으킨다. 저마다 공격력의 70%.", "daggers", "phantom bleed", 1, {}, "rogue", ""),
    "ra_focus": (LEGENDARY, "멈춘 숨", "집중이 가득 차 있으면 조준 사격이 집중을 쓰지 않는다.", "bullseye", "pierce", 1, {}, "ranger", ""),
    "cl_bell": (LEGENDARY, "울리는 종", "심판의 고리가 1초 뒤 서 있는 자리에서 한 번 더 울린다. 피해는 60%.", "sun-radiations", "judgement", 1, {}, "cleric", ""),
    "ch_orbit": (LEGENDARY, "도는 사슬", "장력이 60 이상이면 사슬 날 둘이 몸을 돌며 3.4m 안의 적을 0.5초마다 친다. 공격력의 45%.", "tornado", "coil drag", 1, {}, "chainer", ""),
    "ab_mirror": (LEGENDARY, "마주 보는 심연", "응시당한 적의 공격은 절반만 닿고, 깎인 만큼 세 배로 되돌아간다.", "evil-eyes", "gaze", 1, {}, "abyssal", ""),
    "ab_tide": (LEGENDARY, "깊은 숨", "심도 때문에 더 아프지 않다. 심도가 60 이상이면 1초마다 최대 체력의 1%를 회복한다.", "lungs", "pressure", 1, {}, "abyssal", ""),
    "sh_blink": (LEGENDARY, "두 곳의 칼", "자리를 바꾼 뒤 2초 동안 그림자가 온전한 세기로 벤다.", "two-shadows", "twin devour", 1, {}, "shade", ""),
    "sh_moonrise": (LEGENDARY, "떠오르는 달", "어둠이 60 이상이면 마무리 칼질이 꿰뚫는 초승달을 날린다. 공격력의 120%.", "crescent-blade", "lunar", 1, {}, "shade", ""),
    "wl_echo": (LEGENDARY, "되돌아온 저주", "영혼 수확이 저주의 절반을 남긴다.", "echo-ripples", "hex", 1, {}, "warlock", ""),
    "wl_bloodpact": (LEGENDARY, "피의 계약서", "대가로 낸 체력의 1.5배만큼 보호막을 얻는다.", "bleeding-heart", "pact demon", 1, {}, "warlock", ""),
}


def names(words):
    return ", ".join('&"%s"' % w for w in words.split())


for key, (tier, title, note, icon, tags, top, mods, owner, asks) in NEW.items():
    assert pathlib.Path("assets/icons/%s.svg" % icon).exists(), icon
    lines = ['[gd_resource type="Resource" script_class="BoonData" load_steps=3 format=3]', "",
             '[ext_resource type="Script" path="res://scripts/skills/boon_data.gd" id="s"]',
             '[ext_resource type="Texture2D" path="res://assets/icons/%s.svg" id="i"]' % icon, "", "[resource]",
             'script = ExtResource("s")', 'id = &"%s"' % key, 'display_name = "%s"' % title, 'description = "%s"' % note,
             'icon = ExtResource("i")', "tags = Array[StringName]([%s])" % names(tags), "max_stacks = %d" % top, "weight = 1.0"]
    if asks:
        lines.append('asks = &"%s"' % asks)
    if owner:
        lines.append('classes = Array[StringName]([&"%s"])' % owner)
    if mods:
        lines.append("mods = Dictionary[StringName, float]({%s})" % ", ".join('&"%s": %s' % (k, float(v)) for k, v in mods.items()))
    else:
        lines.append('effect = &"%s"' % key)
    lines.append("tier = %d" % tier)
    (BOONS / (key + ".tres")).write_text("\n".join(lines) + "\n", encoding="utf-8")
print(len(NEW), "boons")
