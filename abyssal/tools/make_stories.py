#!/usr/bin/env python3
"""tools/stories/*.txt 를 resources/stories/*.tres 로 옮긴다."""
import glob, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REGIONS = ["crypt", "frost", "sunken", "void", "ash", "grove", "origin", "ink"]
NEED = [f"steed.{m}" for m in ("meet", "tame", "ride", "pet")] + [f"pit.{r}" for r in REGIONS] + [f"draft.{d}" for d in ["first", "full"] + REGIONS] + [f"answer.{e[:-5]}" for e in sorted(os.listdir(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "resources", "events"))) if e.endswith(".tres")] + ["vow.take", "vow.kept", "foil.meet", "foil.half", "foil.won", "road.save", "road.lost", "road.trade", "prologue.open", "prologue.guide", "prologue.look", "prologue.fight", "prologue.end", "world", "ending.light", "ending.dark"] + [f"{r}.{s}" for r in REGIONS for s in ("arrive", "rest", "boss", "half", "after", "trace", "again")] + [f"{k}.{i}" for k in ("camp", "trail") for i in (1, 2, 3)] + [f"home.{h}" for h in ["first", "hearth", "dummy", "garden", "table", "full"] + REGIONS] + [f"walk.{w}" for w in ["night", "dawn", "snow", "coast", "dust", "grove", "void", "lord", "won", "fallen", "siege", "saved"]]


def quote(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


def main():
    out = os.path.join(ROOT, "resources", "stories")
    os.makedirs(out, exist_ok=True)
    total = 0
    for path in sorted(glob.glob(os.path.join(ROOT, "tools", "stories", "*.txt"))):
        name = os.path.basename(path)[:-4]
        text = open(path, encoding="utf-8").read()
        head, body = text[: text.index("[")], text[text.index("["):].strip()
        info = dict(line.split("=", 1) for line in head.splitlines() if "=" in line)
        scenes = re.findall(r"^\[(.+)\]$", body, re.M)
        missing = [n for n in NEED if n not in scenes]
        if missing:
            sys.exit(f"{name}: 빠진 장면 {missing}")
        for number, line in enumerate(body.splitlines(), 1):
            if line and not re.match(r"^(\[.+\]|> .+|\? [+\-=] .+ :: \S+: .+|[^:>?\[]{1,14}: .+)$", line):
                sys.exit(f"{name}: {number}번째 줄을 읽을 수 없다: {line}")
        total += sum(1 for line in body.splitlines() if line and line[0] != "[")
        color = info["partner_color"].split(",")
        fields = [
            'script = ExtResource("1")', f'id = &"{name}"', f'hero = {quote(info["hero"])}', f'epithet = {quote(info["epithet"])}',
            f'background = {quote(info["background"])}', f'partner = {quote(info["partner"])}', f'partner_note = {quote(info["partner_note"])}',
            'partner_icon = ExtResource("2")', f'partner_color = Color({", ".join(color)}, 1)', f'home = {quote(info["home"])}', f'trail = {quote(info["trail"])}', f'foil = {quote(info["foil"])}', f"script_text = {quote(body)}",
        ]
        with open(os.path.join(out, name + ".tres"), "w", encoding="utf-8") as file:
            file.write('[gd_resource type="Resource" script_class="StoryData" load_steps=3 format=3]\n\n[ext_resource type="Script" path="res://scripts/world/story_data.gd" id="1"]\n[ext_resource type="Texture2D" path="res://assets/icons/' + info["partner_icon"] + '.svg" id="2"]\n\n[resource]\n' + "\n".join(fields) + "\n")
    print("대사", total, "줄")


main()
