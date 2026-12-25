#!/usr/bin/env python3
"""tools/answers.txt 를 resources/answers/<직업>.tres 와 이야기의 [answer.*] 장면으로 옮긴다. 뒤에 make_stories.py를 돌린다."""
import os, re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ORDER = ["knight", "mage", "rogue", "cleric", "ranger", "berserker", "abyssal", "shade", "warlock", "chainer"]
STATS = dict(re.findall(r'&"(\w+)": \["([^"]+)", (?:true|false)\]', open(os.path.join(ROOT, "scripts/systems/stats.gd"), encoding="utf-8").read()))
PERCENT = dict(re.findall(r'&"(\w+)": \["[^"]+", (true|false)\]', open(os.path.join(ROOT, "scripts/systems/stats.gd"), encoding="utf-8").read()))
RARITY = {"2": "희귀", "3": "영웅"}


def quote(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


def result(code, where):
    data, gains, costs, marks = {}, [], [], code
    if "m:" in code:
        marks, _, rest = code.partition("m:")
        mods, name = rest.split("@")
        data["pact"] = quote(name.strip())
        table = []
        for pair in mods.split(","):
            key, value = re.match(r"(\w+)([+-][\d.]+)$", pair.strip()).groups()
            assert key in STATS, (where, key)
            table.append(f'"{key}": {float(value)}')
            gains.append(f"{STATS[key]} {value[0]}{round(float(value[1:]) * 100)}%" if PERCENT[key] == "true" else f"{STATS[key]} {value}")
        data["mods"] = "{" + ", ".join(table) + "}"
    for mark in marks.split():
        kind, number = re.match(r"([a-z]+)([+-]?\d*)$", mark).groups()
        if kind == "h" and int(number) > 0:
            data["heal"] = int(number) / 100
            gains.append("체력을 모두 회복" if int(number) >= 100 else f"체력 {int(number)}% 회복")
        elif kind == "h":
            data["hp"] = -int(number) / 100
            costs.append(f"체력 {-int(number)}%를 잃는다")
        elif kind == "g":
            data["gold"] = int(number)
            gains.append(f"금화 {number}")
        elif kind == "i":
            data["item"] = int(number)
            gains.append(f"{RARITY[number]} 등급 이상의 장비")
        elif kind == "b":
            data["boon"] = int(number)
            gains.append("능력 하나를 고른다")
        elif kind == "p":
            data["page"] = "true"
            gains.append("기록 조각")
        elif kind == "amb":
            data["ambush"] = "true"
            costs.append("특수 정예와 싸운다")
        else:
            raise SystemExit((where, mark))
    return data, ", ".join(gains) + ("" if not costs else ". 대신 " + ", ".join(costs))


events = sorted(f[:-5] for f in os.listdir(os.path.join(ROOT, "resources/events")) if f.endswith(".tres"))
answers = {who: {} for who in ORDER}
event = None
for line in open(os.path.join(ROOT, "tools/answers.txt"), encoding="utf-8"):
    line = line.strip()
    if not line or line.startswith("#"):
        continue
    if line.startswith("["):
        event = line[1:-1]
        assert event in events, event
        continue
    who, label, code, say, mine, other = [x.strip() for x in line.split("|")]
    assert event not in answers[who], (event, who)
    data, note = result(code, (event, who))
    data = {"label": quote(label), "note": quote(note), "say": quote(say), **data}
    talk = ["나: " + mine, "짝: " + other]
    if other.startswith("<"):
        talk = ["짝: " + other[1:].strip(), "나: " + mine]
    answers[who][event] = (data, "\n".join(talk))

os.makedirs(os.path.join(ROOT, "resources/answers"), exist_ok=True)
for who, table in answers.items():
    assert sorted(table) == events, (who, set(events) - set(table))
    rows = ",\n".join('&"%s": {%s}' % (e, ", ".join(f'"{k}": {v}' for k, v in table[e][0].items())) for e in events)
    with open(os.path.join(ROOT, "resources/answers", who + ".tres"), "w", encoding="utf-8") as file:
        file.write('[gd_resource type="Resource" script_class="AnswerData" load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://scripts/regions/answer_data.gd" id="1"]\n\n[resource]\nscript = ExtResource("1")\nid = &"%s"\ntable = Dictionary[StringName, Dictionary]({\n%s\n})\n' % (who, rows))
    path = os.path.join(ROOT, "tools/stories", who + ".txt")
    text = re.sub(r"^\[answer\.\w+\]\n(?:(?!\[).+\n?)+", "", open(path, encoding="utf-8").read(), flags=re.M).rstrip() + "\n"
    text += "".join(f"[answer.{e}]\n{table[e][1]}\n" for e in events)
    open(path, "w", encoding="utf-8").write(text)
print("답", sum(len(t) for t in answers.values()))
