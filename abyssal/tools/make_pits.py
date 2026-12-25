"""tools/pits.txt의 대사를 직업 이야기 파일의 [pit.지역] 장면으로 옮긴다. 이어서 make_stories.py를 돌린다."""
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
REGIONS = ["crypt", "frost", "sunken", "void", "ash", "grove", "origin", "ink"]

scenes = {}
for line in open(os.path.join(HERE, "pits.txt"), encoding="utf-8"):
    line = line.strip()
    if not line or line[0] == "#":
        continue
    head, *says = [x.strip() for x in line.split("|")]
    who, region = head.split()
    assert region in REGIONS and says and region not in scenes.setdefault(who, {}), line
    scenes[who][region] = says
for who, mine in scenes.items():
    assert list(mine) == REGIONS, who
    path = os.path.join(HERE, "stories", who + ".txt")
    text = open(path, encoding="utf-8").read()
    text = re.sub(r"\n*\[pit\.\w+\]\n(?:(?!\[).+\n?)*", "\n", text).rstrip("\n") + "\n"
    for region in REGIONS:
        text += "\n[pit.%s]\n%s\n" % (region, "\n".join(mine[region]))
    open(path, "w", encoding="utf-8").write(text)
print("직업", len(scenes), "장면", sum(len(m) for m in scenes.values()))
