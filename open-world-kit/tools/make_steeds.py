"""tools/steeds.txt의 대사를 직업 이야기 파일의 [steed.*] 장면으로 옮긴다. 이어서 make_stories.py를 돌린다."""
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
MOMENTS = ["meet", "tame", "ride", "pet"]

scenes = {}
for line in open(os.path.join(HERE, "steeds.txt"), encoding="utf-8"):
    line = line.strip()
    if not line or line[0] == "#":
        continue
    head, *says = [x.strip() for x in line.split("|")]
    who, moment = head.split()
    assert moment in MOMENTS and says and moment not in scenes.setdefault(who, {}), line
    scenes[who][moment] = says
assert len(scenes) == 10
for who, mine in scenes.items():
    assert list(mine) == MOMENTS, who
    path = os.path.join(HERE, "stories", who + ".txt")
    text = open(path, encoding="utf-8").read()
    text = re.sub(r"\n*\[steed\.\w+\]\n(?:(?!\[).+\n?)*", "\n", text).rstrip("\n") + "\n"
    for moment in MOMENTS:
        text += "\n[steed.%s]\n%s\n" % (moment, "\n".join(mine[moment]))
    open(path, "w", encoding="utf-8").write(text)
print("직업", len(scenes), "장면", sum(len(m) for m in scenes.values()))
