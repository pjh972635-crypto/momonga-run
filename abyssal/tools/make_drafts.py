#!/usr/bin/env python3
"""지워진 초고 여덟의 자료(공격, 보스, 조우)와, tools/drafts.txt의 대사를 이야기의 [draft.*] 장면으로 만든다. 뒤에 make_stories.py를 돌린다."""
import os, re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(ROOT, "resources")
CLASSES = ["knight", "mage", "rogue", "cleric", "ranger", "berserker", "abyssal", "shade", "warlock", "chainer"]

# 초고끼리 나눠 쓰는 공격. 먹과 낙관의 빛깔로 통일한다.
RAISE, SHOOT = ("Spellcast_Raise", 0.5), ("Spellcast_Shoot", 0.27)
ATTACKS = {
    # id: (동작, 준비, 회복, 배율, 특수, 개수, 재사용, 최소 페이즈, 더 적을 것)
    "draft_board": (RAISE, 1.3, 1.6, 0.85, "checker", 3, 11, 0, ""),
    "draft_board_long": (RAISE, 1.2, 1.4, 0.85, "checker", 6, 14, 1, ""),
    "draft_serpents": (SHOOT, 0.9, 0.9, 0.55, "serpents", 2, 11, 0, "aoe_radius = 1.25\n"),
    "draft_serpents_three": (SHOOT, 0.9, 0.9, 0.55, "serpents", 3, 14, 1, "aoe_radius = 1.25\n"),
    "draft_noose": (RAISE, 0.8, 1.2, 0.95, "noose", 2, 10, 0, ""),
    "draft_noose_three": (RAISE, 0.8, 1.2, 0.95, "noose", 3, 13, 1, ""),
    "draft_return": (SHOOT, 0.8, 1.0, 0.55, "return", 5, 8, 0, "spread_deg = 105.0\nprojectile_speed = 9.0\n"),
    "draft_return_wide": (SHOOT, 0.95, 1.2, 0.5, "return", 11, 11, 1, "spread_deg = 327.0\nprojectile_speed = 8.5\n"),
}
ENEMIES = {
    # 지역: (바탕이 되는 주인, 이름, 설명, 공격, 시련, 페이즈 글, 바꿀 값)
    "crypt": ("crypt_king", "초고 모르그란", "왕관을 내려놓은 왕. 묵영은 이쪽이 덜 슬프다며 지웠다. 되돌아오는 붓날은 부채의 바깥으로 비켜라.",
              "king_slash king_leap king_spin draft_return draft_board draft_serpents", "cards trail", ["왕관이 없어도", "마지막 붓질"], {}),
    "frost": ("frost_guardian", "초고 이스카르", "봄을 들여보낸 파수꾼. 조여드는 고리에는 틈이 하나 있다. 푸른 화살을 따라 나가라.",
              "glacier_swing glacier_slam glacier_walls draft_noose draft_return draft_board", "mirror cards", ["얼음이 풀린다", "늦은 봄"], {}),
    "sunken": ("sunken_guardian", "초고 탈라손", "왕국을 물 위에 띄우려 한 수호자. 먹뱀은 급히 꺾지 못한다. 크게 돌아라.",
               "tide_thrust tide_slam tide_vortex draft_serpents draft_noose draft_return_wide", "trail mirror", ["물 위의 왕국", "마른 파도"], {}),
    "ash": ("sun_tyrant", "초고 솔라크", "한 번도 떠 보지 못한 해. 바둑판은 붉은 칸이 먼저 탄다. 한 칸씩 옮겨 디뎌라.",
            "tyrant_crush tyrant_sweep tyrant_beam draft_board draft_board_long draft_serpents draft_noose_three", "cards trail", ["첫 새벽", "그리다 만 정오"], {}),
    "grove": ("parasite_king", "초고 벨제크", "어머니를 먹지 않은 기생충. 그래서 굶주렸고, 그래서 빠르다.",
              "para_cut para_leap para_frenzy draft_serpents draft_serpents_three draft_return draft_board", "trail mirror", ["굶주린 발", "비어 있는 배"], {"max_health": "2150.0", "phase_thresholds": "Array[float]([0.65, 0.3])", "xp": "520", "gold": "340", "item_count": "3"}),
    "void": ("void_gatekeeper", "초고 네메론", "문을 열어 둔 문지기. 아무도 돌아오지 않은 문턱에서 아직 기다린다.",
             "gate_slash gate_spin gate_blink draft_noose_three draft_noose draft_board draft_return_wide draft_return", "mirror trail", ["문은 열려 있다", "돌아온 이가 없다"], {}),
    "origin": ("first_voice", "초고 첫 목소리", "아무것도 부르지 않기로 한 목소리. 조용해서, 그려지지 않았다.",
               "voice_cut voice_step voice_beams draft_noose draft_board draft_board_long draft_serpents_three draft_return", "cards mirror trail", ["부르지 않은 이름", "쓰지 않은 첫 글자", "고요"], {}),
    "ink": ("ink_painter", "초고 묵영", "붓을 들기 전의 묵영. 아직 아무것도 망치지 않은 손이 너를 향한다.",
            "mk_cut mk_iai draft_board draft_board_long draft_serpents_three draft_noose_three draft_return_wide draft_return", "trail cards mirror", ["망치지 않은 손", "아직 비어 있는 종이", "첫 획"], {}),
}


def write(path, text):
    with open(path, "w", encoding="utf-8") as file:
        file.write(text)


for name, ((anim, hit), windup, recovery, mult, special, count, cooldown, phase, more) in ATTACKS.items():
    write(f"{RES}/attacks/{name}.tres", f'''[gd_resource type="Resource" script_class="AttackData" load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/combat/attack_data.gd" id="s"]

[resource]
script = ExtResource("s")
id = &"{name}"
kind = 2
anim = &"{anim}"
anim_hit_time = {hit}
windup = {windup}
recovery = {recovery}
damage_mult = {mult}
aoe_count = 0
lunge = 0.0
max_range = 18.0
cooldown = {cooldown}.0
min_phase = {phase}
weight = 1.3
special = &"{special}"
special_count = {count}
poise_damage = 20.0
super_armor = true
swing_sound = &""
release_sound = &"cast"
trail_color = Color(0.95, 0.88, 0.76, 1)
blast_color = Color(0.88, 0.22, 0.14, 1)
{more}''')

for region, (base, title, lore, attacks, trials, phases, changes) in ENEMIES.items():
    text = open(f"{RES}/enemies/{base}.tres", encoding="utf-8").read()
    head, body = text.split("[resource]\n")
    # 공격은 새로 고르고, 나머지 자료는 바탕의 것을 그대로 쓴다.
    head = "\n".join(l for l in head.split("\n") if "/resources/attacks/" not in l or "_phase.tres" in l)
    attack_script = re.search(r'attack_data\.gd" id="(\w+)"', head).group(1)
    names = attacks.split()
    head = head.rstrip() + "\n" + "".join(f'[ext_resource type="Resource" path="res://resources/attacks/{a}.tres" id="d{i}"]\n' for i, a in enumerate(names)) + "\n"
    head = re.sub(r"load_steps=\d+", f"load_steps={head.count('[ext_resource') + 1}", head)
    values = {
        "id": f'&"draft_{region}"', "display_name": f'"{title}"', "lore": f'"{lore}"', "sketch": "true",
        "attacks": f'Array[ExtResource("{attack_script}")]([' + ", ".join(f'ExtResource("d{i}")' for i in range(len(names))) + "])",
        "trials": "Array[StringName]([" + ", ".join(f'&"{t}"' for t in trials.split()) + "])",
        "phase_titles": "Array[String]([" + ", ".join(f'"{p}"' for p in phases) + "])", "undead": "false", **changes}
    for key, value in values.items():
        body, found = re.subn(rf"^{key} = .*$", lambda _: f"{key} = {value}", body, flags=re.M)
        if not found:
            body = body.rstrip() + f"\n{key} = {value}\n"
    write(f"{RES}/enemies/draft_{region}.tres", head + "[resource]\n" + body)
    write(f"{RES}/encounters/draft_{region}.tres", f'''[gd_resource type="Resource" script_class="EncounterData" load_steps=4 format=3]

[ext_resource type="Script" path="res://scripts/dungeons/encounter_data.gd" id="s"]
[ext_resource type="Script" path="res://scripts/enemies/enemy_data.gd" id="t"]
[ext_resource type="Resource" path="res://resources/enemies/draft_{region}.tres" id="e"]

[resource]
script = ExtResource("s")
id = &"draft_{region}"
region = &"{region}"
kind = "draft"
wave_1 = Array[ExtResource("t")]([ExtResource("e")])
''')

scenes = {who: {} for who in CLASSES}
moment, opening = "", []
for line in open(f"{ROOT}/tools/drafts.txt", encoding="utf-8"):
    line = line.strip()
    if not line or line.startswith("#"):
        continue
    if line.startswith("["):
        moment, opening = line[1:-1], []
    elif " | " not in line:
        opening.append(line)
    else:
        who, mine, other = [x.strip() for x in line.split("|")]
        scenes[who][moment] = "\n".join(opening + ["나: " + mine, "짝: " + other])
for who, table in scenes.items():
    assert list(table) == ["first"] + list(ENEMIES) + ["full"], (who, list(table))
    path = f"{ROOT}/tools/stories/{who}.txt"
    text = re.sub(r"^\[draft\.\w+\]\n(?:(?!\[).+\n?)+", "", open(path, encoding="utf-8").read(), flags=re.M).rstrip() + "\n"
    write(path, text + "".join(f"[draft.{m}]\n{t}\n" for m, t in table.items()))
print("초고", len(ENEMIES), "공격", len(ATTACKS), "장면", sum(len(t) for t in scenes.values()))
