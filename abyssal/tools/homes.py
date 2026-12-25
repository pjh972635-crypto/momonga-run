#!/usr/bin/env python3
"""나의 터의 대사를 tools/stories/*.txt 끝에 붙인다. 한 번만 쓰는 도구가 아니라 다시 돌리면 그 부분을 갈아 끼운다."""
import glob, os, re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCENES = ["first", "hearth", "dummy", "garden", "table", "crypt", "frost", "sunken", "void", "ash", "grove", "origin", "ink", "full"]


def main():
    book = open(os.path.join(ROOT, "tools", "homes.txt"), encoding="utf-8").read()
    for part in re.split(r"^@", book, flags=re.M)[1:]:
        head, body = part.split("\n", 1)
        name, title = head.split(" ", 1)
        scenes = dict(re.findall(r"^\[(\w+)\]\n((?:(?!\[).+\n)+)", body, re.M))
        missing = [s for s in SCENES if s not in scenes]
        assert not missing, (name, missing)
        path = os.path.join(ROOT, "tools", "stories", name + ".txt")
        text = open(path, encoding="utf-8").read()
        text = re.sub(r"^\[home\.\w+\]\n(?:(?!\[).+\n?)+", "", text, flags=re.M).rstrip() + "\n"
        text = re.sub(r"^home=.*\n", "", text, flags=re.M).replace("\ntrail=", f"\nhome={title}\ntrail=", 1)
        for s in SCENES:
            text += f"[home.{s}]\n{scenes[s]}"
        open(path, "w", encoding="utf-8").write(text)


main()
