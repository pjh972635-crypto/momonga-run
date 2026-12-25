#!/usr/bin/env python3
"""tools/stories/people.npc 를 resources/npcs/*.tres 로 옮긴다.

머리줄: 이름표 | 이름 | 하는 일 | x,z | 각도 | 몸:옷@얼굴[+hood] | 키 | service=일:글
"""
import glob, os, re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
out = os.path.join(ROOT, "resources", "npcs")
IDLE = ("mage", "cleric", "warlock")


def quote(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


for old in glob.glob(os.path.join(out, "*.tres")):
    os.remove(old)
count = 0
for part in open(os.path.join(ROOT, "tools/stories/people.npc"), encoding="utf-8").read().split("=== ")[1:]:
    head, body = part.split("\n", 1)
    name, title, role, spot, facing, look, height, extra = [x.strip() for x in head.split("|")]
    wear, skin, face, hood = re.match(r"(\w+):(\w+)@(\w+)(\+hood)?$", look).groups()
    lines = body.rstrip().split("\n")
    own = dict(re.match(r"class (\w+): (.+)", l).groups() for l in lines if l.startswith("class "))
    talk = "\n".join(l for l in lines if not l.startswith("class ")).replace("\n---\n", "\n\n")
    fields = ['script = ExtResource("1")', f'id = &"{name}"', f"display_name = {quote(title)}", f"role = {quote(role)}", f"spot = Vector2({spot})", f"facing = {facing}.0", f'body = &"{wear}"', 'outfit = ExtResource("2")', f'face = &"{face}"', f'idle = &"m/{wear}_idle"' if wear in IDLE else 'idle = &"Idle"', f"height = {height}", f"talk = {quote(talk)}"]
    if hood:
        fields.append("covered = true")
    if own:
        table = ", ".join('&"%s": %s' % (k, quote(v.replace("\\n", "\n"))) for k, v in own.items())
        fields.append(f"to_class = Dictionary[StringName, String]({{{table}}})")
    if extra:
        service, text = extra.removeprefix("service=").split(":")
        fields += [f'service = &"{service}"', f"service_text = {quote(text)}"]
    with open(os.path.join(out, name + ".tres"), "w", encoding="utf-8") as file:
        file.write('[gd_resource type="Resource" script_class="NpcData" load_steps=3 format=3]\n\n[ext_resource type="Script" path="res://scripts/story/npc_data.gd" id="1"]\n[ext_resource type="Texture2D" path="res://assets/characters/outfits/%s.png" id="2"]\n\n[resource]\n%s\n' % (skin, "\n".join(fields)))
    count += 1
print("사람", count)
