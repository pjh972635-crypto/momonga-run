#!/usr/bin/env python3
"""fellows.txt와 pairs.txt를 읽어 resources/fellows/*.tres 를 만든다."""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CLASSES = ["knight", "mage", "rogue", "ranger", "cleric", "berserker", "abyssal", "shade", "warlock", "chainer"]
NEED = ["join", "wait", "visit", "down", "rise", "win", "crypt", "frost", "sunken", "void", "ash", "grove", "origin", "ink"]


def quote(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


def scenes(text, where):
    out, now = {}, None
    for line in text.splitlines():
        line = line.strip()
        if not line:
            continue
        if line[0] == "[":
            now = line[1:-1]
            if now in out:
                sys.exit(f"{where}: {now}이 두 번 나온다")
            out[now] = []
        elif not re.match(r"^[^:>]{1,8}: .+$", line):
            sys.exit(f"{where}: 읽을 수 없는 줄 {line}")
        else:
            out[now].append(line)
    return out


def main():
    pairs = scenes(open(os.path.join(ROOT, "tools", "pairs.txt"), encoding="utf-8").read(), "pairs")
    for i, a in enumerate(CLASSES):
        for b in CLASSES[i + 1:]:
            for kind in ("meet", "bond"):
                if f"{a}+{b}.{kind}" not in pairs:
                    sys.exit(f"빠진 장면 {a}+{b}.{kind}")
    out = os.path.join(ROOT, "resources", "fellows")
    os.makedirs(out, exist_ok=True)
    count = sum(len(v) for v in pairs.values())
    text = open(os.path.join(ROOT, "tools", "fellows.txt"), encoding="utf-8").read()
    blocks = re.split(r"^@", text, flags=re.M)[1:]
    if sorted(b.split()[0] for b in blocks) != sorted(CLASSES):
        sys.exit("동행 열 사람이 모두 있지 않다")
    for block in blocks:
        head, body = block.split("\n", 1)
        name, place, after, aid = head.split(" ", 3)
        own = scenes(body, name)
        missing = [n for n in NEED if n not in own]
        if missing:
            sys.exit(f"{name}: 빠진 장면 {missing}")
        count += sum(len(v) for v in own.values())
        # 두 사람의 장면은 "상대.meet"으로 옮겨 담는다.
        for key, lines in pairs.items():
            who, kind = key.split(".")
            if name in who.split("+"):
                other = [w for w in who.split("+") if w != name][0]
                own[f"{other}.{kind}"] = lines
        script = "\n".join(f"[{k}]\n" + "\n".join(v) for k, v in own.items())
        title, note = aid.split("|")
        with open(os.path.join(out, name + ".tres"), "w", encoding="utf-8") as file:
            file.write('[gd_resource type="Resource" script_class="FellowData" load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://scripts/world/fellow_data.gd" id="1"]\n\n[resource]\n' + "\n".join([
                'script = ExtResource("1")', f'id = &"{name}"', f'place = &"{place}"', f"after = {after}",
                f"aid_name = {quote(title)}", f"aid_note = {quote(note)}", f"script_text = {quote(script)}"]) + "\n")
    print(f"동행 {len(blocks)}명, 대사 {count}줄")


main()
